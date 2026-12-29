# Bola27

A realistic football game for Android. First slice: one match ball, one main stand with a full crowd, one pitch, by floodlight or by day.

- `game/` is the Godot 4.8 project (Mobile renderer). Open it, or run `godot --path game`.
- `art/` holds the scripts that generate every model, texture and light bake (Blender 5.2 as a Python module).
- `CREDITS.md` lists every outside asset and its licence.

## Commands

    godot --headless --path game --import
    godot --headless --path game -s tests/test_ball.gd          # ball physics checks
    godot --headless --path game -s tests/test_touch.gd         # swipe controls
    godot --path game -- --shots=/some/folder                   # one picture per camera
    godot --headless --path game --export-debug Android ../build/bola27.apk

## How the look is made

The stand is a repeated 8 m bay. Its light is path-traced offline and stored in a second UV set, so phones only read a texture.
Each seat carries its own paint and baked light. Each fan is one pre-rendered card with its own pose, clothes, skin and baked light.
The main light is live for the ball and pitch only.
Units are metres. In the game the near touchline is z = 0, the pitch runs to z = 68, and the stand is on the negative side.

The `art/` scripts expect to run from one working folder in this order: fetch, ball_tex, ads, export (`0`, `1`, `n0`, `n1`, `misc`), crowd, pack. `pack.py` writes into `game/assets`.
`crowd.py` needs MakeHuman's `base.obj`, `default.mhskel` and `default_weights.mhw` in `mh/`.
