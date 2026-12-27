///|
/// All walls are centered at (0, 0). Rectangle dimensions are half extents.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) enum Rails {
  Ring(Double)
  Rect(Double, Double)
}

///|
/// In a checked table all solids are separated in the moving disc's
/// center space. Targets are passive and are allowed to overlap.
#derive(Debug)
pub struct Table {
  rails : Rails
  radius : Double
  bumpers : ReadOnlyArray[Disc]
  targets : ReadOnlyArray[Disc]
  priv eps : Double
}

///|
/// A scene error identifies the failing element by zero-based index.
#derive(Debug, Eq)
pub suberror TableError {
  BadRails
  BadRadius
  BadBumper(Int32)
  BumperAtWall(Int32)
  BlockedGap(Int32, Int32)
  BadTarget(Int32)
}

///|
/// Positive distances are inside the wall.
fn Rails::clearance(self : Rails, point : Vec) -> Double {
  match self {
    Ring(r) => r - @math.hypot(point.x, point.y)
    Rect(w, h) => (w - point.x.abs()).min(h - point.y.abs())
  }
}

///|
fn Vec::finite(self : Vec) -> Bool {
  self.x.is_finite() && self.y.is_finite()
}

///|
fn Disc::valid(self : Disc, eps : Double) -> Bool {
  self.center.finite() &&
  self.radius.is_finite() &&
  self.radius > eps &&
  self.radius <= 1.0e9
}

///|
/// Validate and copy the geometry once. Lengths use a single world unit.
/// The radius shrinks the walls and expands both solids and trigger discs.
pub fn table(
  rails : Rails,
  radius~ : Double = 0.0,
  bumpers~ : ArrayView[Disc] = [],
  targets~ : ArrayView[Disc] = [],
) -> Table raise TableError {
  let (width, height) = match rails {
    Ring(r) => (r, r)
    Rect(w, h) => (w, h)
  }
  guard width.is_finite() &&
    height.is_finite() &&
    width >= 0.001 &&
    height >= 0.001 &&
    width <= 1.0e9 &&
    height <= 1.0e9 else {
    raise BadRails
  }
  let eps = width.max(height) * 1.0e-11
  guard radius.is_finite() && radius >= 0 && width.min(height) > radius + eps else {
    raise BadRadius
  }
  for i, b in bumpers {
    guard b.valid(eps) else { raise BadBumper(i) }
    guard rails.clearance(b.center) > b.radius + 2.0 * radius + eps else {
      raise BumperAtWall(i)
    }
    for j in 0..<i {
      let other = bumpers[j]
      if b.center.distance(other.center) <=
        b.radius + other.radius + 2.0 * radius + eps {
        raise BlockedGap(j, i)
      }
    }
  }
  for i, t in targets {
    guard t.valid(eps) && rails.clearance(t.center) >= 0.0 else {
      raise BadTarget(i)
    }
  }
  {
    rails,
    radius,
    bumpers: ReadOnlyArray::from_array(bumpers),
    targets: ReadOnlyArray::from_array(targets),
    eps,
  }
}

///|
/// True if a shot may start here. Exact wall and solid contacts are excluded.
pub fn Table::can_start(self : Table, point : Vec) -> Bool {
  guard point.finite() && self.rails.clearance(point) > self.radius + self.eps else {
    return false
  }
  for b in self.bumpers {
    if b.center.distance(point) <= b.radius + self.radius + self.eps {
      return false
    }
  }
  true
}
