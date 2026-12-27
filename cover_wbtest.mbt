///|
test "greedy counterexample takes two launches rather than three" {
  let grid : Survey = { phase: 0, targets: 6, masks: [15, 19, 44], }
  guard grid.shortest() is Some(plan) else { fail("no cover") }
  assert_eq(plan.length(), 2)
  assert_eq(plan.map(p => p.bin), [1, 2])
}

///|
test "subset DP agrees with exhaustive bin subsets for small coverage families" {
  for seed in 1..<121 {
    let n = 1 + seed % 7
    let full = (1 << n) - 1
    let masks = ReadOnlyArray::makei(8, i => {
      ((seed * 47 + i * 31) * (seed + i * 3)) & full
    })
    let survey : Survey = { phase: 0, targets: n, masks, }
    let mut brute = 9
    for subset in 0..<256 {
      let mut union = 0
      for j in 0..<8 {
        if (subset & (1 << j)) != 0 {
          union = union | masks[j]
        }
      }
      if union == full {
        brute = brute.min(subset.popcnt())
      }
    }
    match survey.shortest() {
      None => assert_eq(brute, 9)
      Some(plan) => {
        assert_eq(plan.length(), brute)
        let mut actual = 0
        for a in plan {
          actual = actual | masks[a.bin]
        }
        assert_eq(actual, full)
      }
    }
  }
}

///|
test "sixteen independent targets exercise the documented upper bound" {
  let s : Survey = {
    phase: 0,
    targets: 16,
    masks: ReadOnlyArray::makei(16, i => 1 << i),
  }
  guard s.shortest() is Some(plan) else { fail("expected cover") }
  assert_eq(plan.length(), 16)
}
