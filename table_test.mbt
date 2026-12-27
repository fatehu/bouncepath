///|
test "no launch from a wall or from a solid expanded by the disc" {
  let t = @bouncepath.table(Rect(10, 8), radius=1.0, bumpers=[
    @bouncepath.disc(3, 0, 1),
  ])
  assert_true(t.can_start(@bouncepath.vec(0, 0)))
  assert_false(t.can_start(@bouncepath.vec(1, 0)))
  assert_false(t.can_start(@bouncepath.vec(0, -7)))
  assert_false(t.can_start(@bouncepath.vec(9, 0)))
  assert_false(t.can_start(@bouncepath.vec(0.0 / 0.0, 0)))
}

///|
test "reject scenes with ambiguous simultaneous solid contacts" {
  let a = @bouncepath.disc(-2, 0, 1)
  let b = @bouncepath.disc(2, 0, 1)
  let r = Ok(@bouncepath.table(Ring(8), radius=1, bumpers=[a, b])) catch {
    e => Err(e)
  }
  assert_true(r is Err(@bouncepath.BlockedGap(0, 1)))
  let edge = Ok(@bouncepath.table(Ring(5), radius=1, bumpers=[a])) catch {
    e => Err(e)
  }
  assert_true(edge is Err(@bouncepath.BumperAtWall(0)))
}

///|
test "overlapping sensors are legal and input arrays are copied" {
  let a = @bouncepath.disc(0, 0, 1)
  let targets = [a, a]
  let t = @bouncepath.table(Ring(8), targets~)
  targets[0] = @bouncepath.disc(7, 7, -2)
  assert_eq(t.targets[0], a)
  assert_eq(t.targets.length(), 2)
}

///|
test "validate finite rails, radii and passive targets" {
  let bad = Ok(@bouncepath.table(Ring(1.0 / 0.0))) catch { e => Err(e) }
  let r = Ok(@bouncepath.table(Rect(5, 6), radius=5)) catch { e => Err(e) }
  let b = Ok(@bouncepath.table(Ring(8), bumpers=[@bouncepath.disc(0, 0, -1)])) catch {
    e => Err(e)
  }
  let t = Ok(@bouncepath.table(Ring(8), targets=[@bouncepath.disc(4, 7, 1)])) catch {
    e => Err(e)
  }
  assert_true(bad is Err(@bouncepath.BadRails))
  assert_true(r is Err(@bouncepath.BadRadius))
  assert_true(b is Err(@bouncepath.BadBumper(0)))
  assert_true(t is Err(@bouncepath.BadTarget(0)))
}
