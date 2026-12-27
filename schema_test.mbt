///|
test "reject unrecognized JSON fields in nested objects" {
  let text = ToJson::to_json(@bouncepath.example()).stringify()
  let bad = text.replace(
    old="\"mirror\":false",
    new="\"mirror\":false,\"mirror_axis\":\"y\"",
  )
  assert_true(bad != text)
  let attempt = Ok(@bouncepath.parse_level(bad)) catch { e => Err(e) }
  assert_true(attempt is Err(_))
}
