# Assets of all games

| Folder | Pro | College | Both levels (`shared`) |
|---|---|---|---|
| `hockey` | Players, arenas, menu themes, jersey templates, sounds, cover | | |
| `baseball` | Cover and pictures | Cover and pictures | Portraits, stars, gloves, helmets, catcher's gear |
| `football` | Studio, cover and pictures | Cover and pictures | Portraits, stars, depth chart, stands |
| `basketball` | Portraits, cover and pictures | Arenas, cover and pictures | |
| `shared` | | | Faces, body, coaches, clothes, fonts, crowd sounds |

A file that is only for one level belongs in `pro` or `college`. After adding a new folder, list it in `tools/assets.txt` and run `sh tools/link.sh`.
A branch from before this folder: run `node tools/sort_assets.mjs` on it before it is merged.
