# ForeverCube

A 3D magic cube puzzle for **World of Warcraft Forever** (Interface 16001): from 2x2 up to 10x10,
with tutorials that teach you how to solve it. English and German.

## Features

- **Real 3D cube** in the game window, 2x2 to 10x10, with smooth turn animations.
  A flat net view shows all six faces at once (and is used automatically if 3D is not available).
- **Views:** bird's eye, top view and net. Drag the background (or right-drag) to orbit, mouse wheel to zoom.
- **Turning:** drag a sticker, use the keyboard or the buttons. The cube only knows real layer turns,
  so the puzzle rules can never be broken.
- **Always scrambled:** every size starts with a random pattern. Its state is kept for the session
  and scrambled again after `/reload`.
- **Tutorials (2x2, 3x3, 4x4)**
  - *Beginner* - every turn is shown on the cube: glowing layer, arrows, "2x" for half turns and the key to press.
    A wrong turn first shows the way back.
  - *Advanced* - only the stage and the pattern (algorithm) are shown.
  - *Speed* - cross, F2L, 2-look OLL and 2-look PLL; about 73 turns instead of 110 on a 3x3.
  - *4x4* - reduction: centres, edge pairing, solve like a 3x3, OLL and PLL parity.
    The same ideas work for every bigger cube.
- **Move book:** typical moves to place colours, top layer patterns, PLLs and patterns to build
  (checkerboard, dots, cube in a cube, superflip). Play them forwards or in reverse.
- **Middle lock:** optionally lock the middle slice of odd cubes so the centres never move.
- **Records:** move counter, stopwatch, undo, best time per size, leaderboard with guild members and friends.
- **Options:** animation speeds, window size, sound, hide in combat, minimap button, middle lock,
  keyboard on/off (keep walking while the window is open) and free key bindings.

## Commands

| Command | Action |
| --- | --- |
| `/fcube` | open / close the window |
| `/fcube new` | scramble the current cube |
| `/fcube size 2-10` | cube size |
| `/fcube view bird\|top\|net` | view |
| `/fcube tutorial off\|beginner\|advanced\|speed` | tutorial mode |
| `/fcube options` | options window |
| `/fcube lb` | leaderboard |
| `/fcube keys` | keyboard on / off |
| `/fcube sound`, `/fcube minimap`, `/fcube scale 1.0`, `/fcube resetpos` | misc |

German aliases also work (`/fcube neu`, `/fcube ansicht netz`, `/fcube tastatur`, ...).

## Keys (default, relative to the current view)

| Key | Turn |
| --- | --- |
| W / S | top / bottom face |
| A / D | left / right face |
| Q / E | front / back face |
| Shift + key | counter-clockwise |
| 1-9, 0 | inner layer for the next turn |
| Arrows | camera |
| Backspace | undo |
| V | switch view |
| Space | tutorial: do the next turn |
| M | move book |

All of them can be changed in the options.

## Leaderboard and privacy

Best times are exchanged only with guild members and character friends who also use ForeverCube,
through hidden addon messages (no chat messages, no external services). Times are self-reported.
Received messages are size-limited and strictly validated.

## Development

Tests run the addon in a small WoW API mock with a Lua 5.1 runtime:

```
pip install lupa==2.8
python tests/run_tests.py          # add --full for more scrambles
```

Releases are built by the [BigWigs packager](https://github.com/BigWigsMods/packager) when a tag
like `v1.0.0` is pushed (see `.github/workflows/release.yml`).

## License

MIT, see [LICENSE](LICENSE). No third-party media is bundled; textures, icons and sounds come from the game client.
