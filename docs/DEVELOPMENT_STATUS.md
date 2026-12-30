# Where it stands: 0.1.0, Foundation, 2026-12-30

**Start:** `Start.cmd`. Branch `feature/bon-sports-engine-foundation`. The real projects were not changed.

## Works

- One shared engine folder, loaded by both games and the launcher: clock, body contact, rating curves, recorder, bounds check, trials, diagnostics.
- Simulation Lab with four measured trials in each sport, exhibitions 2 on 2 and 3 on 3, launcher.
- Every stored rating recorded and checked. None was changed.

## Open

- Hockey: 17 stored fields show no effect in a watched game, among them edge work, balance and a goalie's butterfly and stand-up. Basketball: age, and durability outside of injuries after a game. List in RATINGS_ENGINE_MAPPING.md. **The owner decides** whether they get connected, because games will go differently.
- The hooks have to go onto hockey's merged build once it is installed, with new recordings next to the old ones.
- A hockey save is still a chance worked out from reach and time, not the puck meeting the body.
- The faster basketball bench is only in this copy.
- Bodies, joints and replays are still each game's own. ANIMATION_SYSTEM.md and ROADMAP.md say what comes when.
- Suites that fail on the untouched games fail here too: TEST_RESULTS.md.

## If something looks wrong

`sh tools/godot.sh hockey res://bse_sport/tests/trace.gd "$PWD" check 1` finds the first step where a hockey game differs from the original. The ratings check is `tools/ratings/<game>.gd ... check`. Never write the baseline again to make a check pass.
