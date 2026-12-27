///|
test "mirror launch orders by arc length, coalesces targets, and resolves ties" {
  let t = @bouncepath.table(Rect(12, 8), targets=[
    @bouncepath.disc(1, 0, 0.5),
    @bouncepath.disc(-1, 0, 0.5),
    @bouncepath.disc(0, 0, 0.5),
  ])
  let spec = @bouncepath.launch(@bouncepath.vec(-5, 0), distance=8, mirror=true)
  let shot = t.fire(spec, 0)
  assert_eq(shot.paths.length(), 2)
  assert_eq(shot.entries.length(), 3)
  assert_eq(shot.entries[0].hit.target, 0)
  assert_eq(shot.entries[0].ray, 1)
  assert_eq(shot.entries[1].ray, 0)
  assert_eq(shot.entries[2].hit.target, 2)
  assert_eq(shot.entries[2].ray, 0)
  assert_true(shot.complete)
}

///|
test "mirror uses real asymmetric obstacle geometry" {
  let t = @bouncepath.table(Ring(15), bumpers=[@bouncepath.disc(2, 0, 1)])
  let shot = t.fire(
    @bouncepath.launch(@bouncepath.vec(-6, 0), distance=4, mirror=true),
    0,
  )
  assert_eq(shot.paths[0].legs.length(), 1)
  assert_eq(shot.paths[1].legs[0].surface, Some(Bumper(0)))
  let bad = Ok(
    t.fire(
      @bouncepath.launch(@bouncepath.vec(-2, 0), distance=4, mirror=true),
      0,
    ),
  ) catch {
    e => Err(e)
  }
  assert_true(bad is Err(@bouncepath.Outside))
}

///|
test "either truncated path marks the combined shot incomplete" {
  let t = @bouncepath.table(Ring(15), bumpers=[@bouncepath.disc(2, 0, 1)])
  let shot = t.fire(
    @bouncepath.launch(
      @bouncepath.vec(-6, 0),
      distance=4,
      mirror=true,
      max_bounces=0,
    ),
    0,
  )
  assert_false(shot.complete)
  assert_eq(shot.paths[0].stop, Spent)
  assert_eq(shot.paths[1].stop, BounceLimit)
}
