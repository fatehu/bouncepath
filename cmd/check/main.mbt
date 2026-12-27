///|
#cfg(target="js")
fn args() -> ArrayView[String] {
  @env.args()[2:]
}

///|
#cfg(not(target="js"))
fn args() -> ArrayView[String] {
  @env.args()[1:]
}

///|
fn main {
  let input = args()
  if input is ["--example"] {
    println(ToJson::to_json(@bouncepath.example()).stringify(indent=2))
    return
  }
  let level = match input {
    [] => @bouncepath.example()
    [json] =>
      @bouncepath.parse_level(json) catch {
        e => {
          println(e)
          @env.exit(2)
        }
      }
    _ => {
      println("Usage: check [--example | '<level JSON>']")
      @env.exit(2)
    }
  }
  let report = level.analyze() catch {
    e => {
      println(e)
      @env.exit(2)
    }
  }
  println(ToJson::to_json(report).stringify())
  if report.plan is None {
    @env.exit(1)
  }
}
