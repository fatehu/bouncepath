///|
/// A uniform, finite search grid. A mask at bin i has bit j set if
/// launch i entered target j. No result implies anything between bins.
#derive(Debug, Eq, ToJson)
pub struct Survey {
  phase : Double
  targets : Int32
  masks : ReadOnlyArray[Int32]
}

///|
/// Checked grid limits keep the downstream subset solver finite.
#derive(Debug, Eq)
pub suberror SurveyError {
  BadResolution
  BadPhase
  TooManyTargets
  Incomplete(Int32)
  InvalidLaunch(ShotError)
}

///|
/// One run of adjacent successful samples on a circle, including the seam.
/// A run of even length chooses the earlier of the two middle bins.
#derive(Eq, Debug, ToJson)
pub struct Window {
  first_bin : Int32
  bins : Int32
  middle_bin : Int32
  angle : Double
}

///|
fn sample_angle(phase : Double, i : Int32, bins : Int32) -> Double {
  phase + 2.0 * @math.PI * i.to_double() / bins.to_double()
}

///|
/// Scan exactly bins equally spaced launch angles. A trace cut short by
/// the rebound limit stops the survey, rather than becoming an assumed miss.
pub fn Table::survey(
  self : Table,
  spec : Launch,
  bins~ : Int32,
  phase~ : Double = 0,
) -> Survey raise SurveyError {
  guard bins > 0 && bins <= 65536 else { raise BadResolution }
  guard phase.is_finite() && phase.abs() <= 2.0 * @math.PI else {
    raise BadPhase
  }
  guard self.targets.length() <= 16 else { raise TooManyTargets }
  let masks = Array::make(bins, 0)
  for i in 0..<bins {
    let shot = self.fire(spec, sample_angle(phase, i, bins)) catch {
      e => raise InvalidLaunch(e)
    }
    if !shot.complete {
      raise Incomplete(i)
    }
    let mut mask = 0
    for e in shot.entries {
      mask = mask | (1 << e.hit.target)
    }
    masks[i] = mask
  }
  {
    phase,
    targets: self.targets.length(),
    masks: ReadOnlyArray::from_array(masks),
  }
}

///|
/// The exact launch angle for a recorded bin.
pub fn Survey::angle(self : Survey, bin : Int32) -> Double? {
  if bin < 0 || bin >= self.masks.length() {
    return None
  }
  Some(sample_angle(self.phase, bin, self.masks.length()))
}

///|
fn Survey::window(self : Survey, first : Int32, n : Int32) -> Window {
  let mid = (first + (n - 1) / 2) % self.masks.length()
  {
    first_bin: first,
    bins: n,
    middle_bin: mid,
    angle: sample_angle(self.phase, mid, self.masks.length()),
  }
}

///|
/// Maximal runs of angles that hit all targets with one launch.
/// Sorted by decreasing sample count, then ascending first bin.
pub fn Survey::windows(self : Survey) -> Array[Window] {
  let size = self.masks.length()
  let all = (1 << self.targets) - 1
  let mut split = 0
  while split < size && self.masks[split] == all {
    split += 1
  }
  if split == size {
    return [self.window(0, size)]
  }
  let result : Array[Window] = []
  let mut n = 0
  for i in 1..<=size {
    let k = (split + i) % size
    if self.masks[k] == all {
      n += 1
    } else if n > 0 {
      result.push(self.window((k + size - n) % size, n))
      n = 0
    }
  }
  result.sort_by(fn(a, b) {
    if a.bins == b.bins {
      a.first_bin.compare(b.first_bin)
    } else {
      b.bins.compare(a.bins)
    }
  })
  result
}
