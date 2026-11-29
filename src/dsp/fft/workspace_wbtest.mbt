///|
test "Bluestein workspace can alternate forward and inverse without retaining samples" {
  let size = 19
  let workspace = TransformWorkspace::new(size).unwrap()
  let re = Array::make(size + 1, 53.0)
  let im = Array::make(size + 1, -61.0)
  for batch in 0..<3 {
    let original_re = Array::makei(size, i => {
      @math.sin((i + 2 * batch).to_double() * 0.37)
    })
    let original_im = Array::makei(size, i => {
      @math.cos((i - batch).to_double() * 0.19)
    })
    for i in 0..<size {
      re[i] = original_re[i]
      im[i] = original_im[i]
    }
    workspace.apply(re, im, false).unwrap()
    for k in 0..<size {
      let mut expected_re = 0.0
      let mut expected_im = 0.0
      for i in 0..<size {
        let angle = -2.0 * @math.PI * (i * k).to_double() / size.to_double()
        let cosine = @math.cos(angle)
        let sine = @math.sin(angle)
        expected_re = expected_re +
          original_re[i] * cosine -
          original_im[i] * sine
        expected_im = expected_im +
          original_re[i] * sine +
          original_im[i] * cosine
      }
      assert_true((re[k] - expected_re).abs() < 1.0e-9)
      assert_true((im[k] - expected_im).abs() < 1.0e-9)
    }
    workspace.apply(re, im, true).unwrap()
    for i in 0..<size {
      assert_true((re[i] - original_re[i]).abs() < 1.0e-9)
      assert_true((im[i] - original_im[i]).abs() < 1.0e-9)
    }
    assert_eq(re[size], 53.0)
    assert_eq(im[size], -61.0)
  }
  assert_true(workspace.apply([1.0], [0.0], false) is Err(_))
  assert_true(TransformWorkspace::new(536870913) is Err(_))
}
