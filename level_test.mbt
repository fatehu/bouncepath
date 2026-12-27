///|
test "JSON scene round-trip and independently replayable report" {
  let src = @bouncepath.example()
  let scene = @bouncepath.parse_level(ToJson::to_json(src).stringify())
  assert_eq(scene, src)
  let r = scene.analyze()
  guard r.plan is Some(plan) else { fail("no solution") }
  assert_eq(plan.length(), 1)
  assert_true(r.windows.length() > 0)
  assert_true(r.counts[0] > 0)
  assert_eq(r.missing.length(), 0)
  let replay = scene.build().fire(scene.launch, plan[0].angle)
  assert_eq(replay, r.replays[0])
  assert_eq(replay.entries.length(), 3)
}

///|
test "missing target is indexed and no plan is fabricated" {
  let scene = @bouncepath.example()
  let tiny = {
    ..scene,
    launch: @bouncepath.launch(scene.launch.origin, distance=1),
  }
  let r = tiny.analyze()
  assert_eq(r.missing.length(), 3)
  assert_eq(r.plan, None)
  assert_eq(r.replays.length(), 0)
}

///|
test "broken scene inputs cannot masquerade as empty tables" {
  let a = Ok(@bouncepath.parse_level("{}")) catch { e => Err(e) }
  let b = Ok(@bouncepath.parse_level("{\"rails\":123,\"rails\":0}")) catch {
    e => Err(e)
  }
  assert_true(a is Err(_))
  assert_true(b is Err(_))
}
