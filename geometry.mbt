///|
/// A position or displacement in world units.
#derive(Eq, Debug, ToJson, FromJson)
pub(all) struct Vec {
  x : Double
  y : Double
}

///|
/// Build a vector without rounding its components.
pub fn vec(x : Double, y : Double) -> Vec {
  { x, y, }
}

///|
/// Unit direction at the given angle, measured in radians from +x.
pub fn heading(radians : Double) -> Vec {
  vec(@math.cos(radians), @math.sin(radians))
}

///|
/// Scalar product.
pub fn Vec::dot(self : Vec, other : Vec) -> Double {
  self.x * other.x + self.y * other.y
}

///|
/// Translate along a direction by a signed distance.
pub fn Vec::along(self : Vec, direction : Vec, distance : Double) -> Vec {
  vec(self.x + distance * direction.x, self.y + distance * direction.y)
}

///|
/// Displacement from another position to this one.
pub fn Vec::minus(self : Vec, other : Vec) -> Vec {
  vec(self.x - other.x, self.y - other.y)
}

///|
/// Euclidean distance between points.
pub fn Vec::distance(self : Vec, other : Vec) -> Double {
  @math.hypot(self.x - other.x, self.y - other.y)
}

///|
/// Reject a zero or non-finite vector instead of inventing a direction.
pub fn Vec::unit(self : Vec) -> Vec? {
  let length = @math.hypot(self.x, self.y)
  if !length.is_finite() || length == 0.0 {
    None
  } else {
    Some(vec(self.x / length, self.y / length))
  }
}

///|
/// Mirror across the tangent of a surface with the given normal.
/// The normal need not have unit length.
pub fn Vec::reflect(self : Vec, normal : Vec) -> Vec? {
  guard normal.unit() is Some(n) else { return None }
  Some(self.along(n, -2.0 * self.dot(n)))
}

///|
/// Static circle in world coordinates.
#derive(Eq, Debug, ToJson, FromJson)
pub(all) struct Disc {
  center : Vec
  radius : Double
}

///|
/// Place a disc at (x, y).
pub fn disc(x : Double, y : Double, radius : Double) -> Disc {
  { center: vec(x, y), radius, }
}
