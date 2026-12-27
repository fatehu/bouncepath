///|
test "a one-shot witness replays on the same table" {
  let level = @bouncepath.example()
  let table = level.build()
  let grid = table.survey(level.launch, bins=720)
  guard grid.shortest() is Some([aim]) else {
    fail("expected one covering shot")
  }
  let shot = table.fire(level.launch, aim.angle)
  assert_true(shot.complete)
  assert_eq(shot.entries.length(), 3)
  assert_eq(aim.bin, 482)
  let path = shot.paths[0]
  assert_eq(path.between(-1, path.length), [0, 1, 2])
  assert_eq(path.at(0), Some(level.launch.origin))
}
