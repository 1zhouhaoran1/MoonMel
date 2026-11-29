///|
/// JavaScript callers pass ordinary numeric arrays and Uint8Array WAV buffers.
/// FixedArray has a documented JS representation; growable Array stays internal.
#export_name("process_audio")
pub fn export_process_audio(
  samples : FixedArray[Double],
  sample_rate : Int32,
  n_fft : Int32,
  hop_length : Int32,
  n_mels : Int32,
  n_mfcc : Int32,
) -> String {
  process_audio(
    Array::from_fixed_array(samples),
    sample_rate,
    n_fft,
    hop_length,
    n_mels,
    n_mfcc,
  )
}

///|
#export_name("process_audio_config")
pub fn export_process_audio_config(
  samples : FixedArray[Double],
  sample_rate : Int32,
  n_fft : Int32,
  hop_length : Int32,
  win_length : Int32,
  n_mels : Int32,
  n_mfcc : Int32,
  center : Bool,
  power : Double,
) -> String {
  process_audio_config(
    Array::from_fixed_array(samples),
    sample_rate,
    n_fft,
    hop_length,
    win_length,
    n_mels,
    n_mfcc,
    center,
    power,
  )
}

///|
#export_name("decode_wav_audio")
pub fn export_decode_wav_audio(bytes : FixedArray[Byte]) -> String {
  decode_wav_audio(Array::from_fixed_array(bytes))
}

///|
#export_name("process_wav_bytes")
pub fn export_process_wav_bytes(
  bytes : FixedArray[Byte],
  n_fft : Int32,
  hop_length : Int32,
  n_mels : Int32,
  n_mfcc : Int32,
) -> String {
  process_wav_bytes(
    Array::from_fixed_array(bytes),
    n_fft,
    hop_length,
    n_mels,
    n_mfcc,
  )
}
