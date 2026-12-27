///|
/// Serializable input. Public data is checked by build before any shot.
#derive(Debug, Eq, FromJson, ToJson)
pub(all) struct Level {
  rails : Rails
  radius : Double
  bumpers : Array[Disc]
  targets : Array[Disc]
  launch : Launch
  bins : Int32
  phase : Double
}

///|
/// Compact machine-readable certificate. Counts are per-target sample
/// frequencies. A missing plan means the grid did not cover every target.
#derive(Debug, Eq, ToJson)
pub struct Report {
  bins : Int32
  phase : Double
  counts : ReadOnlyArray[Int32]
  missing : ReadOnlyArray[Int32]
  windows : ReadOnlyArray[Window]
  plan : ReadOnlyArray[Aim]?
  replays : ReadOnlyArray[Shot]
}

///|
/// Parse one scene. Duplicate JSON keys are errors, including nested ones.
pub fn parse_level(text : StringView) -> Level raise {
  let raw = @json.parse(text, reject_duplicate_keys=true)
  let parsed : Level = @json.from_json(raw)
  guard ToJson::to_json(parsed) == raw else {
    fail("unexpected Level field or encoding")
  }
  parsed
}

///|
/// Construct a validated collision table from the input snapshot.
pub fn Level::build(self : Level) -> Table raise TableError {
  table(
    self.rails,
    radius=self.radius,
    bumpers=self.bumpers,
    targets=self.targets,
  )
}

///|
/// Return an optimal discrete plan, counts, and all its physical paths.
/// Survey errors propagate so a truncated query is not a negative result.
pub fn Level::analyze(self : Level) -> Report raise {
  let scene = self.build()
  let survey = scene.survey(self.launch, bins=self.bins, phase=self.phase)
  let counts = Array::make(self.targets.length(), 0)
  for mask in survey.masks {
    for i in 0..<counts.length() {
      if (mask & (1 << i)) != 0 {
        counts[i] += 1
      }
    }
  }
  let missing = []
  for i, n in counts {
    if n == 0 {
      missing.push(i)
    }
  }
  let plan = survey.shortest()
  let replays = []
  if plan is Some(aims) {
    for aim in aims {
      replays.push(scene.fire(self.launch, aim.angle))
    }
  }
  {
    bins: self.bins,
    phase: self.phase,
    counts: ReadOnlyArray::from_array(counts),
    missing: ReadOnlyArray::from_array(missing),
    windows: ReadOnlyArray::from_array(survey.windows()),
    plan: plan.map(xs => ReadOnlyArray::from_array(xs)),
    replays: ReadOnlyArray::from_array(replays),
  }
}

///|
/// Small, solvable circular puzzle. All three targets are reachable in one shot.
pub fn example() -> Level {
  {
    rails: Ring(286),
    radius: 18,
    bumpers: [],
    targets: [disc(-72, 29, 19), disc(-143, -161, 19), disc(111, -29, 19)],
    launch: launch(vec(0, 158), distance=780, bounce_cost=12),
    bins: 720,
    phase: 0,
  }
}
