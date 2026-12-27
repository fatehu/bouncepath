///|
test "sensors trigger once in distance order, including duplicates and tangent hits" {
  let t = @bouncepath.table(Rect(10, 8), radius=1, targets=[
    @bouncepath.disc(4, 2, 1),
    @bouncepath.disc(1, 0, 0.5),
    @bouncepath.disc(4, 2, 1),
    @bouncepath.disc(-5, 0, 1),
    @bouncepath.disc(4, 2.001, 1),
  ])
  let r = t.trace(@bouncepath.vec(0, 0), @bouncepath.vec(1, 0), distance=70)
  assert_eq(r.between(-1, 70), [1, 0, 2, 3])
  assert_eq(r.between(0, 4), [0, 2])
  assert_eq(r.between(4, 21), [3])
  assert_eq(r.hits[3].leg, 1)
  assert_eq(r.hits[3].point, @bouncepath.vec(-3, 0))
  assert_eq(r.hits[3].distance, 21.0)
}

///|
test "endpoint hits and narrow targets survive coarse playback" {
  let t = @bouncepath.table(Ring(1000), targets=[
    @bouncepath.disc(807, 0, 7),
    @bouncepath.disc(123, 0, 0.001),
    @bouncepath.disc(807.01, 0, 7),
  ])
  let r = t.trace(@bouncepath.vec(0, 0), @bouncepath.vec(1, 0), distance=800)
  assert_eq(r.between(-1, 800), [1, 0])
  assert_true((r.hits[0].distance - 122.999).abs() < 1.0e-9)
  assert_eq(r.hits[1].point, @bouncepath.vec(800, 0))
}

///|
test "playback partition does not drop or duplicate a contact" {
  let targets = Array::makei(41, i => {
    @bouncepath.disc(i.to_double() - 20, 0, 0.25)
  })
  let t = @bouncepath.table(Ring(25), targets~)
  let trace = t.trace(
    @bouncepath.vec(0, 0),
    @bouncepath.vec(-1, 0),
    distance=120,
  )
  let full = trace.between(-1, 120)
  assert_eq(full.length(), 41)
  for frames in [1, 3, 7, 12, 24, 48, 60, 90, 144] {
    let result = []
    let mut start = -1.0
    for i in 1..<=frames {
      let end = 120.0 * i.to_double() / frames.to_double()
      for target in trace.between(start, end) {
        result.push(target)
      }
      start = end
    }
    assert_eq(result, full)
  }
}
