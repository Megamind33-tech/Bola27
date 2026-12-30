# Bola27

A realistic football game for Android: eleven-a-side matches with touch controls, a broadcast camera, replays, referee and assistants, and careers around them.

- Kick Off, internationals, training and penalties, with a choice of ground.
- Dynasty as coach, owner or founder of a club: squad, transfer market with exchanges, staff, board, tables and calendar.
- Player career: join a club, win a place, play as that one man and earn a national call-up.
- Press conferences, pundits, photographers, signings and awards are 3D scenes that follow what happened in the matches.
- Players grow through games and training only.

Clubs and players are built from open data with changed names and emblems, and their faces are generic, not likenesses. Not yet tested on a phone.

- `game/` is the Godot 4.8 project (Compatibility renderer, OpenGL ES 3). Open it, or run `godot --path game`.
- `engine/` is the match engine in C++ (public domain and Apache 2.0) and our bridge to Godot, see `engine/CHANGES.md`.
- `art/` holds the scripts that generate every model, texture and light bake (Blender 5.2 as a Python module).
- `CREDITS.md` lists every outside asset and its licence.

## Commands

    godot --headless --path game --import
    godot --headless --path game -s tests/test_match.gd         # simulated thumbs play the real match for three minutes
    godot --headless --path game -s tests/test_feet.gd          # planted boots do not slide, knees bend the right way
    NDK=/path/to/android-ndk sh engine/build.sh                 # rebuild the match engine for this computer and Android
    godot --headless --path game --export-debug Android ../build/bola27.apk

## How the look is made

The stand is a repeated 8 m bay. Its light is path-traced offline and stored in a second UV set, so phones only read a texture.
Each seat carries its own paint and baked light. Each fan is one pre-rendered card with its own pose, clothes, skin and baked light.
The main light is live for the ball, pitch and players. Their shadows are flattened copies of a simple body, one per floodlight direction.
Colour maths goes through `shaders/colour.gdshaderinc`, because the Compatibility renderer works in sRGB.
Players move with recorded motion on the skeleton it was recorded for. Walk, jog and sprint are matched step for step, and playback follows the ground covered, so boots stay planted.
Units are metres. In the game the near touchline is z = 0, the pitch runs to z = 68, and the stand is on the negative side.

The `art/` scripts expect to run from one working folder in this order: fetch, ball_tex, ads, export (`0`, `1`, `n0`, `n1`, `misc`), crowd, pack. `pack.py` writes into `game/assets`.
`crowd.py` needs MakeHuman's `base.obj`, `default.mhskel` and `default_weights.mhw` in `mh/`.
`rbclip.py` reads the motion and `athlete.py` builds the players; both need a checkout of Microsoft Rocketbox and Blender as a Python module. `measure.py` and `clips.py` prepare the kick. `rko.py` reads the bought-in football motion, `faces_cache.py` the face shapes, `snd.py` cuts the sounds and `sky8.py` the skies.

## Controls

Left thumb moves. Right thumb has four buttons: Through, Shoot, Pass and Dash with the ball; Switch, Tackle, Press and Dash without it.

- Hold a kick button for more weight; it is struck when you let go. Press it before the ball arrives and it is struck first time.
- Flick Pass or Through up to loft the ball. Flick Shoot sideways to curl it, or up to chip the goalkeeper. Shoot becomes Clear near your own goal.
- Hold Dash while passing and the passer keeps running. Tap Dash twice for a burst.
- Hold Press to jockey and call a second man. Flick it up and the players nearby hunt the ball for a few seconds.
- The button beside pause changes the side between Balanced, Attack and Defend.
