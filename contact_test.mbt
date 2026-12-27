///|
test "axis rays, exact corners and moving-disc inflation" {
  let table = @bouncepath.table(Rect(8, 10), radius=2)
  let start = @bouncepath.vec(0, 0)
  let corner = table.first_contact(start, @bouncepath.vec(3, 4))
  assert_eq(corner.surface, Corner)
  assert_eq(corner.distance, 10.0)
  assert_eq(corner.outgoing, @bouncepath.vec(-0.6, -0.8))
  let top = table.first_contact(start, @bouncepath.vec(0, -10))
  assert_eq(top.surface, Horizontal)
  assert_eq(top.point, @bouncepath.vec(0, -8))
  let side = table.first_contact(start, @bouncepath.vec(2, 0))
  assert_eq(side.surface, Vertical)
  assert_eq(side.point, @bouncepath.vec(6, 0))
}

///|
test "nearest solid wins regardless of input order" {
  let table = @bouncepath.table(Ring(40), radius=1, bumpers=[
    @bouncepath.disc(18, 0, 2),
    @bouncepath.disc(8, 0, 1),
  ])
  let first = table.first_contact(
    @bouncepath.vec(-12, 0),
    @bouncepath.vec(1, 0),
  )
  assert_eq(first.surface, Bumper(1))
  assert_eq(first.distance, 18.0)
  assert_eq(first.outgoing, @bouncepath.vec(-1, 0))
}

///|
test "grazing a bumper has no impulse, a near miss on the inside does" {
  let t = @bouncepath.table(Ring(100), bumpers=[@bouncepath.disc(0, 0, 2)])
  let v = @bouncepath.vec(1, 0)
  assert_eq(t.first_contact(@bouncepath.vec(-12, 2), v).surface, Rim)
  assert_eq(t.first_contact(@bouncepath.vec(-12, 1.999), v).surface, Bumper(0))
}

///|
test "a grazing rim and a near-wall origin retain positive progress" {
  let t = @bouncepath.table(Ring(1000))
  let out = t.first_contact(
    @bouncepath.vec(999.99999, 0),
    @bouncepath.vec(1, 0),
  )
  assert_true((out.distance - 0.00001).abs() < 1.0e-10)
  let side = t.first_contact(
    @bouncepath.vec(999.99999, 0),
    @bouncepath.vec(0, 1),
  )
  assert_true(side.distance > 0.14 && side.distance < 0.142)
}

///|
test "invalid launch conditions are explicit" {
  let t = @bouncepath.table(Ring(8))
  let zero = @bouncepath.vec(0, 0)
  let bad = Ok(t.first_contact(zero, zero)) catch { e => Err(e) }
  let outside = Ok(t.first_contact(@bouncepath.vec(-9, 0), zero)) catch {
    e => Err(e)
  }
  assert_true(bad is Err(@bouncepath.NoDirection))
  assert_true(outside is Err(@bouncepath.Outside))
}
