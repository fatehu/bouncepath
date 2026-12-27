///|
test "independent reset shots cover opposite targets and replay exactly" {
  let t = @bouncepath.table(Ring(20), targets=[
    @bouncepath.disc(8, 0, 1),
    @bouncepath.disc(-8, 0, 1),
    @bouncepath.disc(-5, 0, 1),
  ])
  let spec = @bouncepath.launch(@bouncepath.vec(0, 0), distance=10)
  let survey = t.survey(spec, bins=360)
  guard survey.shortest() is Some(plan) else { fail("expected two shots") }
  assert_eq(plan.length(), 2)
  let lit = Array::make(3, false)
  for aim in plan {
    assert_eq(survey.angle(aim.bin), Some(aim.angle))
    let shot = t.fire(spec, aim.angle)
    for h in shot.entries {
      lit[h.hit.target] = true
    }
    assert_eq(shot.entries.length(), aim.targets.length())
  }
  assert_eq(lit, [true, true, true])
}

///|
test "already solved and missed sample grid have distinct results" {
  let spec = @bouncepath.launch(@bouncepath.vec(0, 0), distance=4)
  let empty = @bouncepath.table(Ring(10))
  assert_eq(empty.survey(spec, bins=8).shortest(), Some([]))
  let t = @bouncepath.table(Ring(10), targets=[@bouncepath.disc(2, 2, 0.03)])
  assert_eq(t.survey(spec, bins=4).shortest(), None)
  guard t.survey(spec, bins=8).shortest() is Some(plan) else {
    fail("diagonal missing")
  }
  assert_eq(plan[0].bin, 1)
}
