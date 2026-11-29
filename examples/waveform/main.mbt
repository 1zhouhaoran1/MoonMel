///|
fn tone(freq : Double, sample_rate : Int32, count : Int32) -> Array[Double] {
  Array::makei(count, index => {
    @math.sin(
      2.0 * @math.PI * freq * index.to_double() / sample_rate.to_double(),
    )
  })
}

///|
fn interior_rms(samples : Array[Double]) -> Double {
  // Exclude the 100 samples at both boundaries so this measures alias rejection.
  let mut energy = 0.0
  for i in 100..<(samples.length() - 100) {
    energy = energy + samples[i] * samples[i]
  }
  (energy / (samples.length() - 200).to_double()).sqrt()
}

///|
fn main raise {
  let low = tone(1000.0, 48000, 9600)
  let high = tone(11000.0, 48000, 9600)
  let passband = @moonmel.resample_polyphase(low, 48000, 16000).unwrap()
  let polyphase = @moonmel.resample_polyphase(high, 48000, 16000).unwrap()
  let linear = @moonmel.resample_linear(high, 48000, 16000).unwrap()
  let alias_ratio = interior_rms(polyphase) / interior_rms(linear)
  let alias_db = 20.0 * @math.log10(alias_ratio)
  assert_eq(passband.length(), 3200)
  assert_true((interior_rms(passband) - 0.5.sqrt()).abs() < 0.02)
  assert_true(alias_ratio < 0.02)
  println("48 to 16 kHz: 1 kHz output RMS \{interior_rms(passband)}")
  println("11 kHz alias, polyphase relative to linear: \{alias_db} dB")

  // The transform grid remains exactly 400 points through analysis and synthesis.
  let config = @moonmel.FeatureConfig::whisper()
  let frames = @moonmel.stft_complex(passband, config).unwrap()
  let recovered = @moonmel.istft(frames, config~, length=passband.length()).unwrap()
  assert_eq(frames[0].length(), 201)
  assert_eq(recovered.length(), passband.length())
  let mut max_error = 0.0
  for i in 0..<passband.length() {
    let error = (recovered[i] - passband[i]).abs()
    if error > max_error {
      max_error = error
    }
  }
  assert_true(max_error < 1.0e-9)
  println(
    "400-point STFT/ISTFT: 201 one-sided bins, max sample error \{max_error}",
  )
}
