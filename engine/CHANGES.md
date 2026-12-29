# Match engine

`src/` is the match engine of [Google Research Football](https://github.com/google-research/football) 2.10.2 (Gameplay Football by Bastiaan Konings Schuiling). The original engine is public domain (`LICENSE-original-engine.txt`), Google's changes are Apache 2.0 (`LICENSE-Apache-2.0.txt`). Its animation and player data are packed by `pack.py` into `game/assets/match.bin`.

`bridge/` (the interface to Godot, body mapping, measuring program) and `stubs/` (small stand-ins for the parts of SDL and Boost it used) are ours, apart from `bridge/gdextension_interface.h`, which is Godot's (MIT).

Changed in `src/`:

- Drawing, windows and Python are gone; files are read from one bundle in memory; Boost threads, signals and file system calls are replaced by the C++ standard library.
- Pitch 105 x 68 m instead of 110 x 72 m, goals moved to match.
- Teams, heights and 22 abilities per player come from the game (`data/teamdata`, `data/playerdata`).
- A kick can be asked for when the finger lifts, with its weight (`humancontroller.hpp`).
- Live matches: play goes on during the pause before a restart, a goal is celebrated for six seconds, and chance is not reset at every set piece (`referee.cpp`, `match.cpp`).

Build: `NDK=/path/to/android-ndk sh engine/build.sh`. Data: `python3 engine/pack.py <engine data folder> match.bin && gzip -9 match.bin`.
