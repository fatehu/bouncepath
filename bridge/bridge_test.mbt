///|
test "interchange preserves nested plans, shots and structured failures" {
  let demo = @bridge.example()
  let report = @bridge.solve(demo)
  assert_true(report.find("\"counts\":[") is Some(_))
  assert_true(@bridge.fire(demo, 4.2).find("\"paths\":[") is Some(_))
  assert_true(@bridge.solve("{}").has_prefix("{\"error\":"))
  assert_true(@bridge.fire(demo, 0.0 / 0.0).has_prefix("{\"error\":"))
}
