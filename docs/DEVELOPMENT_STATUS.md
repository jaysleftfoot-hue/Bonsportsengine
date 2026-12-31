# Where it stands: 2026-12-31

**Start:** `Start.cmd`. Branch `main`: hockey, college basketball and the franchise program (baseball, football, pro basketball), installed in the real projects.

## Works

- One shared engine folder, loaded by both games and the launcher: clock, body contact, flight and solid things, limbs and joints, rating curves, recorder, bounds check, trials, diagnostics.
- Everything finished in hockey and basketball up to today (CHANGELOG.md).
- Whole games, exhibitions and the Simulation Lab, with trials that repeat a shot, a pass, a check or a jump many times.
- Both games go the same way watched and not watched, and at any speed (without a picture, two seeds each).
- Every stored rating checked again on this build: 0 differences.

## Open

- **For the owner:** OWNER_DECISIONS.md.
- Watched hockey games have 7.0 goals (16 games, give or take 0.4), simmed ones 6.1.
- Tests that fail are listed in TEST_RESULTS.md.
- A hockey game takes 13.9 ms a picture on a strong computer, and more than 16.7 in some pictures. A mid-grade computer was not measured.
- Every skater is drawn left-handed. Snap shot and one-timer have no motion of their own.
- Passes in the hockey lab trial are taken less often when they are harder. In five whole games better passers did complete more.
- A hockey save is still a chance worked out from reach and time, not the puck meeting the body.
- Replays, cameras, models and what decides a play are still each game's own.
- The league and the 3D view use different game engines, in hockey and in basketball. See AUDIT_2026-12-31.md.

## If something looks wrong

`sh tools/godot.sh hockey res://bse_sport/tests/trace.gd "$PWD" check 1 set=combined-2026-12-30` finds the first step where a hockey game differs from this build. The ratings check is `tools/ratings/<game>.gd ... check`. Never write the baseline again to make a check pass.
