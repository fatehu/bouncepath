///|
/// Launch settings that do not change while aiming. The optional second
/// disc mirrors origin and velocity about x=0 and shares the same table.
#derive(Debug, Eq, ToJson, FromJson)
pub(all) struct Launch {
  origin : Vec
  distance : Double
  bounce_cost : Double
  max_bounces : Int32
  mirror : Bool
}

///|
/// Create shared shot parameters. The table validates them on fire.
pub fn launch(
  origin : Vec,
  distance~ : Double,
  bounce_cost~ : Double = 0,
  max_bounces~ : Int32 = 64,
  mirror~ : Bool = false,
) -> Launch {
  { origin, distance, bounce_cost, max_bounces, mirror, }
}

///|
/// One hit per target across all paths. ray=0 is the primary shot.
#derive(Debug, Eq, ToJson)
pub struct Entry {
  ray : Int32
  hit : Hit
}

///|
/// An immutable replay and a completeness flag. The two rays are independent.
#derive(Debug, Eq, ToJson)
pub struct Shot {
  paths : ReadOnlyArray[Trace]
  entries : ReadOnlyArray[Entry]
  complete : Bool
}

///|
fn Table::send(
  self : Table,
  launch : Launch,
  origin : Vec,
  v : Vec,
) -> Trace raise ShotError {
  self.trace(
    origin,
    v,
    distance=launch.distance,
    bounce_cost=launch.bounce_cost,
    max_bounces=launch.max_bounces,
  )
}

///|
/// Fire at an angle in radians. First crossing wins, primary shot wins ties.
/// Mirroring is applied only to the launch, never to the targets or obstacles.
pub fn Table::fire(
  self : Table,
  spec : Launch,
  angle : Double,
) -> Shot raise ShotError {
  guard angle.is_finite() else { raise NoDirection }
  let v = heading(angle)
  let paths = [self.send(spec, spec.origin, v)]
  if spec.mirror {
    paths.push(
      self.send(spec, vec(-spec.origin.x, spec.origin.y), vec(-v.x, v.y)),
    )
  }
  let mut complete = true
  let first : Array[Entry?] = Array::make(self.targets.length(), None)
  for ray, trace in paths {
    if trace.stop == BounceLimit {
      complete = false
    }
    for hit in trace.hits {
      if first[hit.target] is Some(old) && old.hit.distance <= hit.distance {
        continue
      }
      first[hit.target] = Some({ ray, hit, })
    }
  }
  let entries = first.filter_map(x => x)
  entries.sort_by(fn(a, b) {
    if a.hit.distance == b.hit.distance {
      a.hit.target.compare(b.hit.target)
    } else if a.hit.distance < b.hit.distance {
      -1
    } else {
      1
    }
  })
  {
    paths: ReadOnlyArray::from_array(paths),
    entries: ReadOnlyArray::from_array(entries),
    complete,
  }
}
