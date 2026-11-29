///|
/// Scratch and immutable coefficients for a reusable Bluestein convolution.
priv struct BluesteinWorkspace {
  chirp_re : Array[Double]
  chirp_im : Array[Double]
  kernel_re : Array[Double]
  kernel_im : Array[Double]
  work_re : Array[Double]
  work_im : Array[Double]
}

///|
/// Reusable FFT state for buffers with a fixed transform length.
/// Create separate workspaces for simultaneously executing transforms.
pub struct TransformWorkspace {
  priv size : Int32
  priv bluestein : BluesteinWorkspace?
}

///|
pub fn TransformWorkspace::new(
  size : Int32,
) -> Result[TransformWorkspace, @types.MelError] {
  if size <= 0 {
    return Err(InvalidFftSize(size))
  }
  if is_power_of_two(size) {
    return Ok({ size, bluestein: None, })
  }
  // The smallest power of two >= 2*size-1 must fit a signed array length.
  if size > 536870912 {
    return Err(InvalidFftSize(size))
  }
  let convolution_size = next_power_of_two(2 * size - 1)
  let chirp_re = Array::make(size, 0.0)
  let chirp_im = Array::make(size, 0.0)
  let kernel_re = Array::make(convolution_size, 0.0)
  let kernel_im = Array::make(convolution_size, 0.0)
  let period = (2 * size).to_int64()
  for k in 0..<size {
    let index = k.to_int64()
    let angle = -pi * (index * index % period).to_double() / size.to_double()
    let real = @math.cos(angle)
    let imag = @math.sin(angle)
    chirp_re[k] = real
    chirp_im[k] = imag
    kernel_re[k] = real
    kernel_im[k] = -imag
    if k != 0 {
      kernel_re[convolution_size - k] = real
      kernel_im[convolution_size - k] = -imag
    }
  }
  fft_in_place(kernel_re, kernel_im, convolution_size, false)
  Ok({
    size,
    bluestein: Some({
      chirp_re,
      chirp_im,
      kernel_re,
      kernel_im,
      work_re: Array::make(convolution_size, 0.0),
      work_im: Array::make(convolution_size, 0.0),
    }),
  })
}

///|
/// Transform the first workspace-size elements of separate real/imaginary buffers.
pub fn TransformWorkspace::apply(
  self : TransformWorkspace,
  re : Array[Double],
  im : Array[Double],
  inverse : Bool,
) -> Result[Unit, @types.MelError] {
  let size = self.size
  if re.length() < size || im.length() < size {
    return Err(DimensionMismatch("FFT buffers are shorter than n"))
  }
  match self.bluestein {
    None => fft_in_place(re, im, size, inverse)
    Some(work) => {
      let convolution_size = work.work_re.length()
      for k in 0..<size {
        let imag = if inverse { -im[k] } else { im[k] }
        work.work_re[k] = re[k] * work.chirp_re[k] - imag * work.chirp_im[k]
        work.work_im[k] = re[k] * work.chirp_im[k] + imag * work.chirp_re[k]
      }
      for k in size..<convolution_size {
        work.work_re[k] = 0.0
        work.work_im[k] = 0.0
      }
      fft_in_place(work.work_re, work.work_im, convolution_size, false)
      for k in 0..<convolution_size {
        let real = work.work_re[k]
        let imag = work.work_im[k]
        work.work_re[k] = real * work.kernel_re[k] - imag * work.kernel_im[k]
        work.work_im[k] = real * work.kernel_im[k] + imag * work.kernel_re[k]
      }
      fft_in_place(work.work_re, work.work_im, convolution_size, true)
      let scale = if inverse { 1.0 / size.to_double() } else { 1.0 }
      for k in 0..<size {
        let real = work.work_re[k]
        let imag = work.work_im[k]
        let transformed_im = real * work.chirp_im[k] + imag * work.chirp_re[k]
        re[k] = (real * work.chirp_re[k] - imag * work.chirp_im[k]) * scale
        im[k] = if inverse { -transformed_im * scale } else { transformed_im }
      }
    }
  }
  Ok(())
}
