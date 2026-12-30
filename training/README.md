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
| `art/runner.py` | Packs the body and all recordings into `assets/runner.glb` with Blender's Python module. Takes out the travel, lines strides up by foot, mirrors starts, stops and cuts |
| `art/real.py` | Carries a recorded person onto the body, joint by joint, and mends frames where the cameras lost a foot |
| `scripts/runner.gd` | Moves the player: pace, turning, which recording plays |
| `scripts/settle.gd` | Joins one recording to the next: joints keep their speed and ease into the new movement |
| `scripts/plant.gd` | Keeps a landed boot where it landed |
| `scripts/gaze.gd` | Turns the head and chest toward where he is going |
| `scripts/main.gd` | Training ground, touch controls, cameras, the self-running demo |

Without a touch for 6 seconds he trains by himself.

## Work by others

- Walking, running, sprinting, starts, stops and cuts: [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), free for any use. The data was obtained from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. Recordings 09_06, 16_21, 16_47, 16_51, 16_52, 104_53, 104_56. The trot, jog and full sprint are recording 09_06 played with less or more effort (`art/real.py`)
- Body, clothes, standing and turning on the spot: [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), (c) 2020 Microsoft, MIT (`assets/LICENSE-Rocketbox.txt`)
- Grass: [ambientCG Grass005](https://ambientcg.com/view?id=Grass005), CC0. Sky: Poly Haven, CC0
