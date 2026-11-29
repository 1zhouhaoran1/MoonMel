///| Real-time streaming audio feature extractor.
/// Reuses FFT buffers and a filterbank. Arbitrary-length FFT scratch is reused within each batch.
/// Streaming uses left-aligned complete frames, independent of config.center.

///|
pub(all) struct StreamingExtractor {
  config : @types.FeatureConfig
  window : Array[Double]
  filterbank : @types.FeatureMatrix
  mut buffer : Array[Double]
  mut buffer_start : Int32
  fft_re : Array[Double]
  fft_im : Array[Double]
  spec_buffer : Array[Double]
}

///|
/// Three views of the same consumed batch. dB clipping is local to this batch.
pub(all) struct StreamingFeatures {
  mel : @types.FeatureMatrix
  log_mel : @types.FeatureMatrix
  mfcc : @types.FeatureMatrix
}

///|
/// Create a new streaming extractor with precomputed window and filterbank.
pub fn StreamingExtractor::new(
  config~ : @types.FeatureConfig = @types.FeatureConfig::default(),
) -> Result[StreamingExtractor, @types.MelError] {
  match config.validate() {
    Ok(_) => ()
    Err(e) => return Err(e)
  }

  let n_fft = config.n_fft
  let n_bins = n_fft / 2 + 1
  let win = @window.create_window(config.window, config.win_length)
  let fb = match @mel.mel_filterbank(config) {
    Ok(f) => f
    Err(e) => return Err(e)
  }

  Ok({
    config,
    window: win,
    filterbank: fb,
    buffer: [],
    buffer_start: 0,
    fft_re: Array::make(n_fft, 0.0),
    fft_im: Array::make(n_fft, 0.0),
    spec_buffer: Array::make(n_bins, 0.0),
  })
}

///|
/// Push newly arrived audio samples to the streaming buffer.
pub fn StreamingExtractor::push_samples(
  self : StreamingExtractor,
  chunk : Array[Double],
) -> Unit {
  let gap = self.buffer_start - self.buffer.length()
  let skip = if gap > 0 {
    if gap < chunk.length() {
      gap
    } else {
      chunk.length()
    }
  } else {
    0
  }
  self.buffer_start = self.buffer_start - skip
  for i in skip..<chunk.length() {
    self.buffer.push(chunk[i])
  }
}

///|
/// Validate a complete chunk before appending any samples. Empty chunks are no-ops.
/// Use this API for untrusted input; legacy push_samples accepts unchecked PCM.
pub fn StreamingExtractor::try_push_samples(
  self : StreamingExtractor,
  chunk : Array[Double],
) -> Result[Unit, @types.MelError] {
  if chunk.is_empty() {
    return Ok(())
  }
  match @types.validate_samples(chunk) {
    Ok(_) => ()
    Err(error) => return Err(error)
  }
  self.push_samples(chunk)
  Ok(())
}

///|
/// Number of retained samples, excluding any pending gap for hop > n_fft.
pub fn StreamingExtractor::buffered_samples(self : StreamingExtractor) -> Int32 {
  let count = self.buffer.length() - self.buffer_start
  if count > 0 {
    count
  } else {
    0
  }
}

///|
/// Returns the number of ready full frames available for extraction.
pub fn StreamingExtractor::available_frames(self : StreamingExtractor) -> Int32 {
  let n_fft = self.config.n_fft
  let hop = self.config.hop_length
  let len = self.buffer.length() - self.buffer_start
  if len < n_fft {
    0
  } else {
    (len - n_fft) / hop + 1
  }
}

///|
/// Process and consume ready frames, returning a Mel Spectrogram matrix [n_mels][n_frames].
pub fn StreamingExtractor::pop_mel_frames(
  self : StreamingExtractor,
) -> @types.FeatureMatrix {
  let n_frames = self.available_frames()
  let n_mels = self.config.n_mels
  if n_frames == 0 {
    return @types.FeatureMatrix::zeros(n_mels, 0)
  }

  let n_fft = self.config.n_fft
  let hop = self.config.hop_length
  let n_bins = n_fft / 2 + 1
  let transform = match @fft.TransformWorkspace::new(n_fft) {
    Ok(value) => value
    Err(_) => abort("Validated streaming FFT size is inconsistent")
  }
  let out = @types.FeatureMatrix::zeros(n_mels, n_frames)

  for frame = 0; frame < n_frames; frame = frame + 1 {
    let offset = self.buffer_start + frame * hop

    @framing.window_frame(self.buffer, offset, self.window, self.fft_re)
    self.fft_im.fill(0.0)
    match transform.apply(self.fft_re, self.fft_im, false) {
      Ok(_) => ()
      Err(_) => abort("Validated streaming FFT buffers are inconsistent")
    }
    for i in 0..<n_bins {
      let p2 = self.fft_re[i] * self.fft_re[i] + self.fft_im[i] * self.fft_im[i]
      self.spec_buffer[i] = if self.config.power == 2.0 {
        p2
      } else if self.config.power == 1.0 {
        p2.sqrt()
      } else {
        @math.pow(p2, self.config.power / 2.0)
      }
    }

    // Dot product with Mel filterbank
    for m in 0..<n_mels {
      let mut mel_energy = 0.0
      for k in 0..<n_bins {
        let weight = self.filterbank.at(m, k)
        if weight > 0.0 {
          mel_energy = mel_energy + weight * self.spec_buffer[k]
        }
      }
      out.set(m, frame, mel_energy)
    }
  }

  // The cursor can pass the current buffer for hop > n_fft. Preserve that
  // gap so the next arriving chunks resume on the original sample timeline.
  let last_start = self.buffer_start + (n_frames - 1) * hop
  let remaining_from_last = self.buffer.length() - last_start
  if hop >= remaining_from_last {
    self.buffer_start = hop - remaining_from_last
    self.buffer = []
  } else {
    self.buffer_start = last_start + hop
    if self.buffer_start >= self.buffer.length() / 2 {
      let remaining = self.buffer.length() - self.buffer_start
      let compacted = Array::make(remaining, 0.0)
      for i in 0..<remaining {
        compacted[i] = self.buffer[self.buffer_start + i]
      }
      self.buffer = compacted
      self.buffer_start = 0
    }
  }

  out
}

///|
/// Process and consume ready frames, returning an MFCC matrix [n_mfcc][n_frames].
pub fn StreamingExtractor::pop_mfcc_frames(
  self : StreamingExtractor,
) -> @types.FeatureMatrix {
  match self.pop_features() {
    Ok(features) => features.mfcc
    Err(_) => abort("Validated streaming feature batch is inconsistent")
  }
}

///|
/// Consume ready frames once and derive Mel, Log-Mel and MFCC from shared Mel data.
/// Calling separate pop methods consumes different batches; use this for aligned outputs.
pub fn StreamingExtractor::pop_features(
  self : StreamingExtractor,
) -> Result[StreamingFeatures, @types.MelError] {
  let mel_mat = self.pop_mel_frames()
  let log_mel = match @mfcc.log_mel_from_mel(mel_mat, self.config) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let mfcc = match @mfcc.mfcc_from_log_mel(log_mel, self.config) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok({ mel: mel_mat, log_mel, mfcc, })
}

///|
/// Clear remaining samples in buffer.
pub fn StreamingExtractor::reset(self : StreamingExtractor) -> Unit {
  self.buffer = []
  self.buffer_start = 0
}
