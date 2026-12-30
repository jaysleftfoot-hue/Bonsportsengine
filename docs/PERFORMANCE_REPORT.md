# Performance

Measured on 2026-12-30 with `stage.tscn -- exhibition seed=3 seconds=35 measure`, in a real window at 1920x1080, without waiting for the screen, from the fifth second on. NVIDIA GeForce RTX 5070, AMD Ryzen 7 8700F, Godot 4.8. Other tests were running on the same computer all the time (processor load 46 to 100%), so a quiet computer should do better. That wasn't measured.

| Milliseconds a picture | Mean | 95 of 100 under | Worst | Graphics card, mean |
|---|---|---|---|---|
| Hockey, 2 on 2 with goalies, load 46% | 7.4 | 10.1 | 22.3 | 1.8 |
| Hockey, the same, load 100% | 9.9 | 13.0 | 27.9 | 1.8 |
| Basketball, 3 on 3, before the change below | 22.7 | 26.6 | 36.8 | 2.5 |
| Basketball, 3 on 3, now, load 100% | 12.9 | 16.0 | 19.7 | 2.4 |

60 pictures a second need 16.7 ms. Both exhibitions reach that, apart from single slow pictures.

## Whole games, combined build, 2026-12-30 12:39

Five a side with benches, officials and crowd: `stage.tscn -- game seed=3 seconds=25 measure`, same computer and window. Seven other Godot programs were running.

| Milliseconds a picture | Mean | 95 of 100 under | Worst | Graphics card, mean |
|---|---|---|---|---|
| Hockey | 13.9 | 19.1 | 30.0 | 2.3 |
| Basketball | 8.4 | 10.1 | 17.2 | 2.6 |

Hockey is over 16.7 ms in some pictures. The processor is what holds it up, most of it the skaters' arms, sticks and joints (about 7 ms when measured with the computer fully loaded).

Skaters out of the picture work out their arms in every third picture: 14.3 and 14.4 ms against 15.2 and 15.1 without it, two runs each, taken in turns.

## What was slow

Basketball, milliseconds a picture, measured inside the game:

| Part | Before | Now |
|---|---|---|
| Bodies of 19 men on the bench | 6.1 | 1.3 |
| Bodies of 6 players | 1.5 | 1.5 |
| Moving the figures | 0.6 | 0.7 |
| Bodies pushing each other aside | 0.1 | 0.1 |
| The game itself | 0.14 | 0.07 |
| Shared engine: recorder, bounds and diagnostics | 0.06 | 0.03 |

A man on the bench moves in every fifth picture, but his body was worked out in all of them. Now it is worked out when he moves (`live/live_figure.gd`, `_still`). The total fell by more than these 5 ms; the rest is probably Godot updating the skins of bodies that hadn't changed, which wasn't measured by itself.

## Not measured

- Either game on a quiet computer.
- A mid-grade computer. The numbers above are from a strong graphics card, and the processor does most of the work here.
- Memory over a long game.
