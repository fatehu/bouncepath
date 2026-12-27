///|
/// Use JSON strings at the boundary so JS callers never depend on
/// MoonBit's internal representation of algebraic data types.
fn failure(err : Error) -> String {
  let output : Json = { "error": err.to_string() }
  output.stringify()
}

///|
/// Return a checked JSON report or a single error field.
#export_name("solve")
pub fn solve(source : String) -> String {
  let level = @bp.parse_level(source) catch { e => return failure(e) }
  let report = level.analyze() catch { e => return failure(e) }
  ToJson::to_json(report).stringify()
}

///|
/// Fire one launch, without scanning the grid.
#export_name("fire")
pub fn fire(source : String, radians : Double) -> String {
  let level = @bp.parse_level(source) catch { e => return failure(e) }
  let table = level.build() catch { e => return failure(e) }
  let shot = table.fire(level.launch, radians) catch { e => return failure(e) }
  ToJson::to_json(shot).stringify()
}

///|
/// A ready-to-edit level as a JSON string.
#export_name("example")
pub fn example() -> String {
  ToJson::to_json(@bp.example()).stringify(indent=2)
}
