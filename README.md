# Bon Sports Engine

## Play the games

**[Download the installer](../../releases/latest)**: take `BonSportsSetup.exe` and start it. It installs all seven games and looks for a new version every time you play. Windows may warn about an unknown publisher: choose "More info", then "Run anyway".

Your saves and your own mods survive every update.

## Work on the games

The shared engine of **Bon Sports: Pro Hockey Manager** and **Bon Sports: College Basketball**, with exact copies of both games that use it.

**Start:** double-click `Start.cmd`. After a fresh checkout run `sh tools/link.sh` once, and `sh tools/import.sh` so that Godot knows the files.

| Folder | What it is |
|---|---|
| `assets` | Every picture, model, sound and font, in one place: `assets/<sport>/<pro, college or shared>`, and `assets/shared` for what several sports use. `tools/assets.txt` says which game gets which part |
| `engine/bse` | The shared engine. The only copy |
| `games/hockey`, `games/basketball` | Both games, with small hooks marked `BSE` |
| `games/franchise` | Baseball and football, pro and college. Simmed only |
| `prototypes` | The looks of a ballpark and a football stadium. Nobody plays in them yet |
| `launcher` | Starts everything |
| `docs` | Audit, ratings, physics, tests, status |
| `ratings` | What every rating was before this work. Never regenerate it |
| `recordings` | Fingerprints of the original games, step by step |

The games you play are not touched by anything here. Where things stand: `docs/DEVELOPMENT_STATUS.md`.
