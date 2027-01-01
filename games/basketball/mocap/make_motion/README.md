# How live/motion.json is made

The recordings in `mocap/cmu` are turned into one small file that the game reads (`live/motion.json`, used by `live/live_motion.gd`).

1. `dump.gd` (Godot script) reads the FBX files and writes every bone, 60 times a second, to a folder `mo/` as JSON.
2. `node build.mjs` cuts the recordings into steps and dribbles and averages them into `lib_raw.json`.
3. `node final.mjs ../../live/motion.json` adds arms, dribbles, jump shots, the free throw and the layup, and writes the file.

4. `node landing.mjs mo ../../live/motion.json` adds how deep the hips give after a jump (three landings that agree within a few centimetres).

The folders at the top of `dump.gd` and in `mlib.mjs` say where things are read from and written to.
The credit in `mocap/cmu/TERMS.md` also covers `motion.json`.
