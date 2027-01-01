# How live/motion.json is made

The recordings in `mocap/cmu` are turned into one small file that the game reads (`live/motion.json`, used by `live/live_motion.gd`).

1. `dump.gd` (Godot script) reads the FBX files and writes every bone, 60 times a second, to a folder `mo/` as JSON.
2. `node build.mjs` cuts the recordings into steps and dribbles and averages them into `lib_raw.json`.
3. `node final.mjs ../../live/motion.json` adds arms, dribbles, jump shots, the free throw and the layup, and writes the file.

4. `node landing.mjs mo ../../live/motion.json` adds how deep the hips give after a jump (three landings that agree within a few centimetres).
5. `node moves.mjs <dump of cmu> <dump of cmu_2> ../../live/motion.json` adds what the hands and the back do in a pass, after a catch, in a layup and in a jump for
   the ball (`dump.gd -- <folder to write> cmu_2` reads the second one).
6. `node jumps.mjs <dump of cmu_3> ../../live/motion.json` adds the body of nine jumps off one foot, off both and from a stand, for dunks, layups and rebounds.

The folders at the top of `dump.gd` and in `mlib.mjs` say where things are read from and written to.
The credit in `mocap/cmu/TERMS.md` and `mocap/cmu_2/TERMS.md` (and `cmu_3`) also covers `motion.json`.
