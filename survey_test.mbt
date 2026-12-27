///|
test "seamless run around zero and witness replay" {
  let t = @bouncepath.table(Ring(20), targets=[@bouncepath.disc(8, 0, 2)])
  let s = @bouncepath.launch(@bouncepath.vec(0, 0), distance=12)
  let grid = t.survey(s, bins=36)
  let windows = grid.windows()
  assert_eq(windows.length(), 1)
  assert_eq(windows[0].first_bin, 35)
  assert_eq(windows[0].bins, 3)
  assert_eq(windows[0].middle_bin, 0)
  assert_eq(t.fire(s, windows[0].angle).entries.length(), 1)
  assert_eq(grid.angle(36), None)
  assert_eq(grid.angle(-1), None)
  assert_eq(grid.angle(0), Some(0.0))
}

///|
test "all bins, one bin and no successful bin" {
  let s = @bouncepath.launch(@bouncepath.vec(0, 0), distance=1)
  let t = @bouncepath.table(Ring(20), targets=[@bouncepath.disc(0, 0, 1)])
  assert_eq(t.survey(s, bins=5).windows()[0].bins, 5)
  assert_eq(t.survey(s, bins=1).windows()[0].middle_bin, 0)
  let far = @bouncepath.table(Ring(20), targets=[@bouncepath.disc(8, 0, 1)])
  assert_eq(far.survey(s, bins=360).windows().length(), 0)
}

///|
test "invalid surveys never yield a negative feasibility claim" {
  let s = @bouncepath.launch(@bouncepath.vec(0, 0), distance=100, max_bounces=0)
  let t = @bouncepath.table(Ring(10))
  let bad = Ok(t.survey(s, bins=0)) catch { e => Err(e) }
  let phase = Ok(t.survey(s, bins=1, phase=8)) catch { e => Err(e) }
  let cap = Ok(t.survey(s, bins=8)) catch { e => Err(e) }
  let huge = @bouncepath.table(
    Ring(10),
    targets=Array::make(17, @bouncepath.disc(0, 0, 1)),
  )
  let large = Ok(huge.survey(s, bins=8)) catch { e => Err(e) }
  assert_true(bad is Err(@bouncepath.BadResolution))
  assert_true(phase is Err(@bouncepath.BadPhase))
  assert_true(cap is Err(@bouncepath.Incomplete(0)))
  assert_true(large is Err(@bouncepath.TooManyTargets))
}
