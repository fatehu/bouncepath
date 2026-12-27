///|
/// Why tracing stopped. A limit is observable and cannot silently certify a miss.
#derive(Eq, Debug, ToJson)
pub(all) enum Stop {
  Spent
  BounceLimit
}

///|
/// A piece of path. Distances are physical arc length, excluding bounce fees.
#derive(Debug, Eq, ToJson)
pub struct Leg {
  start : Vec
  end : Vec
  direction : Vec
  offset : Double
  length : Double
  surface : Surface?
}

///|
/// Continuous replay data. Each contact belongs to the leg that reaches it.
#derive(Debug, Eq, ToJson)
pub struct Trace {
  legs : ReadOnlyArray[Leg]
  hits : ReadOnlyArray[Hit]
  length : Double
  stop : Stop
}

///|
/// Trace a launch until its distance budget is spent. Each reflection
/// additionally consumes bounce_cost. max_bounces counts allowed reflections,
/// so a zero limit still follows the shot up to its first impact.
pub fn Table::trace(
  self : Table,
  origin : Vec,
  direction : Vec,
  distance~ : Double,
  bounce_cost~ : Double = 0.0,
  max_bounces~ : Int32 = 64,
) -> Trace raise ShotError {
  guard distance.is_finite() &&
    distance > 0.0 &&
    bounce_cost.is_finite() &&
    bounce_cost >= 0.0 else {
    raise BadBudget
  }
  guard max_bounces >= 0 && max_bounces <= 100000 else { raise BadLimit }
  guard self.can_start(origin) else { raise Outside }
  guard direction.unit() is Some(unit) else { raise NoDirection }
  let mut p = origin
  let mut v = unit
  let mut remaining = distance
  let mut offset = 0.0
  let legs : Array[Leg] = []
  let mut reason = Spent
  while remaining > 0.0 {
    let hit = self.next_contact(p, v)
    let reached = hit.distance <= remaining
    let length = hit.distance.min(remaining)
    let end = if reached { hit.point } else { p.along(v, length) }
    if offset + length <= offset {
      raise Stalled
    }
    legs.push({
      start: p,
      end,
      direction: v,
      offset,
      length,
      surface: if reached {
        Some(hit.surface)
      } else {
        None
      },
    })
    offset += length
    remaining -= length
    if !reached || remaining <= bounce_cost {
      break
    }
    if legs.length() > max_bounces {
      reason = BounceLimit
      break
    }
    remaining -= bounce_cost
    p = hit.point
    v = hit.outgoing
  }
  {
    legs: ReadOnlyArray::from_array(legs),
    hits: self.collect_hits(legs),
    length: offset,
    stop: reason,
  }
}

///|
/// Find a replay position in O(log number_of_segments). Outside the trace
/// and non-finite distances have no position. Both endpoints are included.
pub fn Trace::at(self : Trace, distance : Double) -> Vec? {
  if !distance.is_finite() || distance < 0.0 || distance > self.length {
    return None
  }
  let mut lo = 0
  let mut hi = self.legs.length()
  while lo + 1 < hi {
    let mid = lo + (hi - lo) / 2
    if self.legs[mid].offset <= distance {
      lo = mid
    } else {
      hi = mid
    }
  }
  let leg = self.legs[lo]
  if distance == self.length {
    Some(leg.end)
  } else {
    Some(leg.start.along(leg.direction, distance - leg.offset))
  }
}
