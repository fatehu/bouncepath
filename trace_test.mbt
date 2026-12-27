///|
test "distance and bounce fees are separate in replay coordinates" {
  let t = @bouncepath.table(Ring(5))
  let r = t.trace(
    @bouncepath.vec(0, 0),
    @bouncepath.vec(1, 0),
    distance=24,
    bounce_cost=3,
  )
  assert_eq(r.length, 18.0)
  assert_eq(r.legs.length(), 3)
  assert_eq(r.stop, Spent)
  assert_eq(r.at(0), Some(@bouncepath.vec(0, 0)))
  assert_eq(r.at(5), Some(@bouncepath.vec(5, 0)))
  assert_eq(r.at(7), Some(@bouncepath.vec(3, 0)))
  assert_eq(r.at(15), Some(@bouncepath.vec(-5, 0)))
  assert_eq(r.at(18), Some(@bouncepath.vec(-2, 0)))
  assert_eq(r.at(19), None)
  assert_eq(r.at(-0.001), None)
  assert_eq(r.at(0.0 / 0.0), None)
}

///|
test "zero bounce cap reports contact but never assumes a miss" {
  let t = @bouncepath.table(Rect(4, 3))
  let p = @bouncepath.vec(0, 0)
  let v = @bouncepath.vec(1, 0)
  let capped = t.trace(p, v, distance=20, max_bounces=0)
  assert_eq(capped.stop, BounceLimit)
  assert_eq(capped.length, 4.0)
  assert_eq(capped.legs[0].surface, Some(Vertical))
  assert_eq(t.trace(p, v, distance=4, max_bounces=0).stop, Spent)
  assert_eq(t.trace(p, v, distance=3, max_bounces=0).legs[0].surface, None)
  assert_eq(t.trace(p, v, distance=6, bounce_cost=4).length, 4.0)
}

///|
test "analytic rectangular path equals a folded line after many rebounds" {
  let t = @bouncepath.table(Rect(8, 9), radius=1)
  let r = t.trace(
    @bouncepath.vec(0, 0),
    @bouncepath.vec(3, 4),
    distance=630,
    max_bounces=80,
  )
  assert_eq(r.stop, Spent)
  for i in 0..<630 {
    let d = i.to_double()
    let fold = fn(x : Int32, half : Int32) {
      let f = (x + half) % (half * 4)
      (half - (f - 2 * half).abs()).to_double() / 5.0
    }
    guard r.at(d) is Some(point) else { fail("missing replay point") }
    assert_true(
      point.distance(@bouncepath.vec(fold(3 * i, 35), fold(4 * i, 40))) < 1.0e-8,
    )
  }
}

///|
test "invalid physical budgets and invalid caps are errors" {
  let t = @bouncepath.table(Ring(1))
  let p = @bouncepath.vec(0, 0)
  let v = @bouncepath.vec(1, 0)
  let a = Ok(t.trace(p, v, distance=1, bounce_cost=-1)) catch { e => Err(e) }
  let b = Ok(t.trace(p, v, distance=1, max_bounces=100001)) catch {
    e => Err(e)
  }
  let c = Ok(t.trace(p, v, distance=0)) catch { e => Err(e) }
  assert_true(a is Err(@bouncepath.BadBudget))
  assert_true(b is Err(@bouncepath.BadLimit))
  assert_true(c is Err(@bouncepath.BadBudget))
}
