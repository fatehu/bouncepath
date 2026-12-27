///|
/// The first entry of the moving disc into a target. An initial overlap
/// counts at zero. Simultaneous entries are ordered by target index.
#derive(Debug, Eq, ToJson)
pub struct Hit {
  target : Int32
  leg : Int32
  distance : Double
  point : Vec
}

///|
/// A passive target counts tangency, unlike a solid. Orthogonal projection
/// prevents tunnelling when two successive replay frames straddle a target.
fn Leg::entry(self : Leg, t : Disc, radius : Double, eps : Double) -> Double? {
  let r = t.radius + radius
  let delta = t.center.minus(self.start)
  let mag = @math.hypot(delta.x, delta.y)
  if mag <= r + eps {
    return Some(0.0)
  }
  let along = delta.dot(self.direction)
  if along <= 0.0 || along > self.length + r + eps {
    return None
  }
  let side = (delta.x * self.direction.y - delta.y * self.direction.x).abs()
  if side > r + eps {
    return None
  }
  let root = ((r - side).max(0.0) * (r + side)).sqrt()
  let d = if side >= r { along } else { (mag - r) * (mag + r) / (along + root) }
  if d <= self.length + eps {
    Some(d.min(self.length))
  } else {
    None
  }
}

///|
fn Table::collect_hits(self : Table, legs : Array[Leg]) -> ReadOnlyArray[Hit] {
  let hits : Array[Hit] = []
  for target, sensor in self.targets {
    for leg, segment in legs {
      if segment.entry(sensor, self.radius, self.eps) is Some(d) {
        hits.push({
          target,
          leg,
          distance: segment.offset + d,
          point: segment.start.along(segment.direction, d),
        })
        break
      }
    }
  }
  hits.sort_by(fn(a, b) {
    if a.distance == b.distance {
      a.target.compare(b.target)
    } else if a.distance < b.distance {
      -1
    } else {
      1
    }
  })
  ReadOnlyArray::from_array(hits)
}

///|
/// Ordered target indices in a half-open replay interval (after, through].
/// Use a negative start to include sensors already active at launch.
pub fn Trace::between(
  self : Trace,
  after : Double,
  through : Double,
) -> Array[Int32] {
  let ids = []
  for h in self.hits {
    if h.distance > through {
      break
    }
    if h.distance > after && h.distance <= through {
      ids.push(h.target)
    }
  }
  ids
}
