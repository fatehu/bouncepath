///|
/// Rectangular corners reverse both components in one event.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) enum Surface {
  Rim
  Vertical
  Horizontal
  Corner
  Bumper(Int32)
}

///|
/// One event measured from its incoming segment's start.
#derive(Debug, Eq, ToJson)
pub struct Contact {
  surface : Surface
  point : Vec
  distance : Double
  outgoing : Vec
}

///|
/// Rejected shot parameters or loss of numerical resolution.
#derive(Debug, Eq)
pub suberror ShotError {
  Outside
  NoDirection
  BadBudget
  BadLimit
  Stalled
}

///|
/// Assumes a unit velocity, preserves that invariant on each bounce.
fn reflected(v : Vec, normal : Vec) -> Vec raise ShotError {
  guard v.reflect(normal) is Some(w) && w.unit() is Some(u) else {
    raise Stalled
  }
  u
}

///|
/// Positive exit from a circle. For an outward origin near the wall,
/// factor the quadratic's constant term to avoid subtracting close roots.
fn rim_distance(p : Vec, v : Vec, r : Double) -> Double {
  let h = (p.x * v.y - p.y * v.x).abs()
  let root = ((r - h).max(0.0) * (r + h)).sqrt()
  let along = p.dot(v)
  if along > 0.0 {
    let mag = @math.hypot(p.x, p.y)
    (r - mag) * (r + mag) / (along + root)
  } else {
    root - along
  }
}

///|
fn axis_distance(p : Double, v : Double, extent : Double) -> Double {
  if v > 0.0 {
    (extent - p) / v
  } else if v < 0.0 {
    (-extent - p) / v
  } else {
    1.0 / 0.0
  }
}

///|
fn Table::wall_event(self : Table, p : Vec, v : Vec) -> (Double, Surface) {
  match self.rails {
    Ring(r) => (rim_distance(p, v, r - self.radius), Rim)
    Rect(w, h) => {
      let tx = axis_distance(p.x, v.x, w - self.radius)
      let ty = axis_distance(p.y, v.y, h - self.radius)
      if (tx - ty).abs() <= self.eps {
        (tx.min(ty), Corner)
      } else if tx < ty {
        (tx, Vertical)
      } else {
        (ty, Horizontal)
      }
    }
  }
}

///|
/// First forward entry into a solid disc. A grazing ray has no normal impulse.
fn bumper_distance(
  p : Vec,
  v : Vec,
  b : Disc,
  extra : Double,
  eps : Double,
) -> Double? {
  let delta = b.center.minus(p)
  let proj = delta.dot(v)
  if proj <= 0.0 {
    return None
  }
  let h = (delta.x * v.y - delta.y * v.x).abs()
  let r = b.radius + extra
  if r - h <= eps {
    return None
  }
  let root = ((r - h) * (r + h)).sqrt()
  let mag = @math.hypot(delta.x, delta.y)
  let d = (mag - r) * (mag + r) / (proj + root)
  if d > eps {
    Some(d)
  } else {
    None
  }
}

///|
fn Table::next_contact(
  self : Table,
  p : Vec,
  v : Vec,
) -> Contact raise ShotError {
  let (wall_t, wall) = self.wall_event(p, v)
  let mut distance = wall_t
  let mut surface = wall
  for i, b in self.bumpers {
    if bumper_distance(p, v, b, self.radius, self.eps) is Some(d) &&
      d < distance {
      distance = d
      surface = Bumper(i)
    }
  }
  guard distance > 0.0 && distance.is_finite() else { raise Stalled }
  let point = p.along(v, distance)
  let outgoing = match surface {
    Rim => reflected(v, point)
    Vertical => vec(-v.x, v.y)
    Horizontal => vec(v.x, -v.y)
    Corner => vec(-v.x, -v.y)
    Bumper(i) => reflected(v, point.minus(self.bumpers[i].center))
  }
  { surface, point, distance, outgoing, }
}

///|
/// First contact at any positive distance, without advancing a clock.
pub fn Table::first_contact(
  self : Table,
  origin : Vec,
  direction : Vec,
) -> Contact raise ShotError {
  guard self.can_start(origin) else { raise Outside }
  guard direction.unit() is Some(v) else { raise NoDirection }
  self.next_contact(origin, v)
}
