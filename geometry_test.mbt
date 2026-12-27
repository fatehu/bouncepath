///|
test "normalization and finite zero" {
  let v = @bouncepath.vec(3.0, 4.0)
  assert_eq(v.unit(), Some(@bouncepath.vec(0.6, 0.8)))
  assert_eq(@bouncepath.vec(0.0, 0.0).unit(), None)
  assert_eq(v.distance(@bouncepath.vec(0.0, 0.0)), 5.0)
}

///|
test "non-unit normal and repeated reflections" {
  let v = @bouncepath.vec(1.25, -4.5)
  let n = @bouncepath.vec(0.0, 3.5)
  guard v.reflect(n) is Some(reflected) else { fail("missing normal") }
  assert_eq(reflected, @bouncepath.vec(1.25, 4.5))
  assert_eq(reflected.reflect(n), Some(v))
  assert_eq(reflected.reflect(@bouncepath.vec(0.0, 0.0)), None)
}

///|
test "mirror preserves norm and changes sign of normal velocity" {
  for i in 0..<120 {
    let v = @bouncepath.heading(i.to_double() * 0.31)
    let normal = @bouncepath.heading(i.to_double() * 0.017)
    guard v.reflect(normal) is Some(q) else { fail("no reflection") }
    assert_true((v.dot(normal) + q.dot(normal)).abs() < 1.0e-12)
    assert_true((q.dot(q) - 1.0).abs() < 1.0e-12)
  }
}
