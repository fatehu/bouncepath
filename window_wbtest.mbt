///|
test "sort separated circular runs by width and then by first bin" {
  let wide : Survey = {
    targets: 1,
    phase: 0,
    masks: [1, 0, 1, 1, 0, 1, 0, 1, 1, 0, 1, 1],
  }
  assert_eq(wide.windows().map(w => (w.first_bin, w.bins)), [
    (10, 3),
    (2, 2),
    (7, 2),
    (5, 1),
  ])
}

///|
test "an invalid launch aborts the entire angle scan" {
  let scene = table(Rect(10, 10))
  let spec = launch(vec(20, 0), distance=8)
  let res = Ok(scene.survey(spec, bins=2)) catch { e => Err(e) }
  assert_true(res is Err(InvalidLaunch(Outside)))
}

///|
test "a near miss at the end of an oblique segment is not a sensor entry" {
  let t = table(Ring(10), targets=[disc(3.8, 0.9, 1.0)])
  let r = t.trace(vec(0, 0), vec(1, 0), distance=3)
  assert_eq(r.hits.length(), 0)
}
