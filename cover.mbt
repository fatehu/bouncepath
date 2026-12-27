///|
/// A witness from a sampled angle grid. Each launch starts at the same
/// origin. The targets listed include contacts from both rays, if present.
#derive(Debug, Eq, ToJson)
pub struct Aim {
  bin : Int32
  angle : Double
  targets : ReadOnlyArray[Int32]
}

///|
fn Survey::aim(self : Survey, i : Int32) -> Aim {
  let ids = []
  for j in 0..<self.targets {
    if (self.masks[i] & (1 << j)) != 0 {
      ids.push(j)
    }
  }
  {
    bin: i,
    angle: sample_angle(self.phase, i, self.masks.length()),
    targets: ReadOnlyArray::from_array(ids),
  }
}

///|
/// Record a center bin for each constant-coverage run. Then propagate
/// witnesses down the subset lattice so any requested subset can be looked up.
fn Survey::witnesses(self : Survey) -> Array[Int32] {
  let count = 1 << self.targets
  let chosen = Array::make(count, -1)
  let widths = Array::make(count, 0)
  let n = self.masks.length()
  let mut start = 0
  while start < n && self.masks[start] == self.masks[n - 1] {
    start += 1
  }
  let mut k = start
  while k < start + n {
    let m = self.masks[k % n]
    let mut end = k + 1
    while end < start + n && self.masks[end % n] == m {
      end += 1
    }
    let width = end - k
    let center = (k + (width - 1) / 2) % n
    if width > widths[m] || (width == widths[m] && center < chosen[m]) {
      widths[m] = width
      chosen[m] = center
    }
    k = end
  }
  for bit in 0..<self.targets {
    let flag = 1 << bit
    for mask in 0..<count {
      if (mask & flag) != 0 {
        continue
      }
      let bigger = mask | flag
      if widths[bigger] > widths[mask] ||
        (widths[bigger] == widths[mask] && chosen[bigger] < chosen[mask]) {
        chosen[mask] = chosen[bigger]
        widths[mask] = widths[bigger]
      }
    }
  }
  chosen
}

///|
/// Minimum number of reset shots that cover all targets on this finite
/// grid. None means a target was absent from the grid. Some([]) means the
/// goal was already satisfied. Contacts never consume or move a sensor.
pub fn Survey::shortest(self : Survey) -> Array[Aim]? {
  let full = (1 << self.targets) - 1
  if full == 0 {
    return Some([])
  }
  let witness = self.witnesses()
  if witness[full] >= 0 {
    return Some([self.aim(witness[full])])
  }
  for i in 0..<self.targets {
    if witness[1 << i] < 0 {
      return None
    }
  }
  // Partition targets by which shot is credited for their first hit.
  // Choosing the least bit as pivot skips permutations of the same groups.
  let cost = Array::make(full + 1, self.targets + 1)
  let group = Array::make(full + 1, 0)
  cost[0] = 0
  for mask in 1..<=full {
    if witness[mask] >= 0 {
      cost[mask] = 1
      group[mask] = mask
      continue
    }
    let pivot = mask & -mask
    let rest = mask - pivot
    let mut sub = rest
    while true {
      let cover = pivot | sub
      if witness[cover] >= 0 && 1 + cost[mask - cover] < cost[mask] {
        cost[mask] = 1 + cost[mask - cover]
        group[mask] = cover
        if cost[mask] == 2 {
          break
        }
      }
      if sub == 0 {
        break
      }
      sub = (sub - 1) & rest
    }
  }
  let result = []
  let mut left = full
  while left != 0 {
    let cover = group[left]
    result.push(self.aim(witness[cover]))
    left -= cover
  }
  Some(result)
}
