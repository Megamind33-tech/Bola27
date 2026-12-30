# Bola27 Training

A separate Godot 4.8 project. The match game in `../game` does not use it yet. It is built one stage at a time, and each stage is approved on a phone before the next begins:

1. **Running alone** (now): stand, walk, jog, run, sprint, turn, start, stop
2. Running with the ball
3. Kicking
4. Warming up
5. Passing

Rules: plain training clothes and grass only; real recorded movement; at least 30 frames a second on the test phone (Helio G85).

| File | What it does |
| --- | --- |
| `art/runner.py` | Packs the body and its recordings into `assets/runner.glb` with Blender's Python module. Takes out the forward travel, lines strides up by foot, mirrors starts and stops |
| `scripts/runner.gd` | Moves the player: pace, turning, which recording plays |
| `scripts/plant.gd` | Keeps a landed boot where it landed |
| `scripts/gaze.gd` | Turns the head and chest toward where he is going |
| `scripts/main.gd` | Training ground, touch controls, cameras, the self-running demo |

Without a touch for 6 seconds he trains by himself.

## Work by others

- Body, clothes and all movement: [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), (c) 2020 Microsoft, MIT (`assets/LICENSE-Rocketbox.txt`)
- Grass: [ambientCG Grass005](https://ambientcg.com/view?id=Grass005), CC0. Sky: Poly Haven, CC0
