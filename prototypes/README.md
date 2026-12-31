# Prototypes

Looks only: a stadium, a field and players standing in their stances. No rules, no gameplay, no league. They wait here until the owner says that work on these sports starts.

| Folder | What it shows | Start |
|---|---|---|
| `baseball` | A ballpark with MLB field measurements, 16 people right before a pitch | `Play.cmd` |
| `football` | A stadium with NFL field measurements, 22 players and 7 officials right before a snap | `Play.cmd` |

`menus` is different: it holds four franchises that can really be played (baseball and football, pro and college), simmed, without a 3D viewer. See its own README.

Keys 1 to 8 pick a camera, 0 goes back to the tour, and holding the right mouse button with W A S D flies about.

- `field/` holds everything made for the sport. `players/`, `core/`, `sim/`, `leagues/`, `court/`, `ui/` and `assets/` are copies from `games/basketball` of 2026-12-30; only `players/limb.gdshader` and `players/uniform.gdshader` were changed.
- `bse` is linked, not copied: run `sh prototypes/link.sh` once after a checkout.
- Teams, names and sponsors are made up. Pictures and a video are in each `pictures/`.
- After a change to `football/field/paint.gd`, run it as a script to draw `field/paint.png` again.
- To do before a real game: other body types than basketball's, shoes, looser backs on bent football trousers, and fewer draw calls per player.
