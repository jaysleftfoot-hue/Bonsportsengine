# Ball sports: a physics prototype

One snapped football play and one pitched baseball, worked out live from bodies, balls and a bat. No menus, no league, nothing in `games/` uses it. What came out of it: [FINDINGS.md](FINDINGS.md).

- `sh link.sh` once after a checkout: links the shared engine as `bse`.
- `sh film.sh name seconds run|pass|baseball [side|wide|close|behind] [seed=N] [slow=N]` films into `out/`.
- `sh run.sh seconds tests/check_plays.gd run from=1 to=5` and `tests/check_baseball.gd from=1 to=8` check without a window; `quick` leaves the overlap checks out.
- `tests/same_print.gd pass 7 421` gives the fingerprint to compare with a film.
