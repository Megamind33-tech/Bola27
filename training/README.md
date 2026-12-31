# Bola27 Training

This Godot 4.8 project grows into the whole game; the plan and the next step are in [`../WORKFLOW.md`](../WORKFLOW.md). The older game in `../game` stays as it is until then. It is built one stage at a time, and each stage is approved on a phone before the next begins:

1. Running alone, 2. with the ball, 3. kicking, 4. warming up, 5. passing: done, kept as the training ground (`main.tscn`)
6. **The match** (now): eleven against eleven, `match.tscn`, the first thing the game shows

**The match.** Stick: move. With the ball: SHOOT, PASS, LOB, THROUGH (hold for power), SPRINT, TRICK. Without it: SLIDE, TACKLE, SWITCH, SPRINT. Goals, throw-ins, corners, goal kicks, free kicks, penalties, offside, two halves. After a goal it is shown again from two cameras on the grass (a tap skips it). Left alone for 15 seconds the game plays both sides itself.

Rules: plain training clothes and grass only; real recorded movement; 60 frames a second on the test phone (Helio G85).

**Step-overs and sole rolls** (TRICK). Stick ahead or let go: a step-over; pressed again while he does it: a second one with the other foot; stick to the side: he rolls the ball there under his sole. Both are the footballer of Anderson Rohr's pack (`Dribble_02`), who did them almost on the spot; `quick.stride` in `art/quick.py` lets him travel meanwhile with his standing foot still. `Mover.trick` plays them, `Touch._begin` plays the ball to where the move will find it.

**High balls** (LOW/HIGH PASSES). The team mate waits until his man looks up, then plays it high (`Ball.lob`). The other man knows the whole flight as soon as it is hit (`Ball.flight`), gets under it (`Touch._under_it`) and takes it on his thigh; told to SHOOT with the goal behind him, he goes for the bicycle kick. Out of reach, or with the move switched off, he lets it bounce. `Mover.air` brings thigh or boot to its spot at that tick, and most of a last correction is made in the air. `scripts/cross.gd` leads the two men in this drill.

**Moves stand side by side.** A new move never replaces an older one that is sound football. Each man has his own set (`Touch.has`, listed in `Touch.MOVES`) and his own habit (`Touch.style`: safe, mixed, flair); then the situation and the thumb decide. To add a move: put it in `MOVES`, ask `has` where it is chosen, and leave the plain way as it was.

**One skeleton.** Movement, ball contact and every correction are worked out on Microsoft Rocketbox's own skeleton (`assets/runner.glb`), and the men who are seen (`assets/men`, put together by `scripts/men.gd`) hang on that same skeleton: nothing is translated from one body to another. `scripts/twist.gd` runs last: it shares out the turn of an arm, keeps shoulders, elbows, hips and knees full with a bone half way round each joint, and keeps feet, hands and back out of the grass.

    bash tools/setup.sh    # a new machine: fetch Godot, import
    bash tools/check.sh    # every check, four at a time
    bash tools/apk.sh bola27-training-X.apk

| File | What it does |
| --- | --- |
| `art/keeper.py` | The goalkeeper's long sleeves and gloves, made from the kit and hands in `men.glb`; run it again after `rocket.py` |
| `art/rocket.py` | The men of a match out of Rocketbox: one kit body, 24 heads, three measures of detail, skin weights, the cloth in grey for dyeing. Needs Blender as a Python module and a Rocketbox checkout |
| `art/runner.py` | Packs the body and all recordings into `assets/runner.glb` with Blender's Python module. Takes out the travel, lines strides up by foot, mirrors starts, stops and cuts |
| `art/real.py` | Carries a recorded person onto the body, joint by joint, and mends frames where the cameras lost a foot |
| `scripts/pal.gd` | What a man does without a thumb to lead him: finds space, takes a pass, looks up, plays it back |
| `scripts/mover.gd` | Where he is and what he does next: pace, turning, which recording plays. Has no pictures, so a copy can be run ahead |
| `scripts/runner.gd` | Shows him: plays the recordings the mover asks for |
| `scripts/ball.gd` | The ball: skids, rolls and slows on grass. Only a boot moves it |
| `scripts/pitch.gd` | Grass, white lines and the shadows on the ground, made cheap for phones |
| `scripts/quality.gd` | On a phone: draws the picture smaller or larger to keep the frame rate |
| `scripts/warmup.gd` | The warm-up: cones, the list of exercises, and going from one to the next |
| `scripts/goal.gd` | The goal: posts, and a net that gives |
| `scripts/solid.gd` | His whole body is solid to his own hands and forearms: chest, hips, neck, head, legs and the other arm |
| `art/quick.py` | The quick side-foot and the heel pass, which no free recording has: made from the recorded side-foot pass (the leg turned across at the hip) and from a recorded walk (the leg swinging round the ball, then the same swing backwards) |
| `scripts/touch.gd` | Every kick: picks the run-up that fits his stride, with either foot, and pushes the ball to where the boot will strike it. Every touch: runs him ahead to find the next step that can play the ball, and strikes it so that it is there on time. Every pass: weighted to reach the team mate at a pace he can take, and taken with the open inside of the foot. How fast he turns is a skill: the player's (SKILL button) and the thumb's timing |
| `scripts/settle.gd` | Joins one recording to the next: joints keep their speed and ease into the new movement |
| `scripts/plant.gd` | Keeps a landed boot where it landed, brings the swinging boot onto the ball, and stops it going into the ball |
| `scripts/gaze.gd` | Turns the head and chest toward where he is going, and his eyes down to the ball |
| `scripts/arms.gd` | Makes the chest solid: an arm swung across the body goes round it, never through it |
| `scripts/swing.gd` | Adds what the recordings lack: in a shot, chest over the ball, pointed toes and the leg whipping through, as much as the power asks for; on the ball, a lower body and elbows out |
| `scripts/match.gd` | The match: who has the ball, what everybody does about it, the laws, the main camera |
| `scripts/men.gd` | Puts each man together: head, build and weight, kit colours, number, badge |
| `scripts/replay.gd` | Writes down the last five seconds of every man's finished pose and shows a goal again |
| `scripts/hud.gd` | Score, small map, stick and buttons of the match |
| `scripts/ground.gd` | Kits, light, stands, crowd and boards |
| `scripts/keeper.gd` | The goalkeeper: his place, his saves, and what he does with a ball he holds |
| `tools/game.gd` | Plays a match without a picture and counts what happened |
| `tools/saves.gd`, `tools/scores.gd` | Shots at a match's goalkeeper, one by one; shots, saves and goals of a whole match |
| `tools/near.py` | How near the closest defender is to the man on the ball, PES and ours |
| `tools/thumb.gd`, `tools/thumb.py` | A whole match led by a simulated thumb: is the mark on the man nearest the ball, how long from key to kick and from stick to turn, does a ball go past a man |
| `tools/reply.gd` | One man alone: the stick jumps, how soon does the ball go there, how soon does he |
| `tools/aim.gd` | One man alone passes and shoots by thumb: how soon, how straight |
| `tools/guard.gd`, `tools/shield.gd` | An opponent at the man with the ball: is his body in between, does he keep it |
| `tools/throws.gd` | Throw-ins one after the other: how long each part takes, does the ball jump, where his feet are |
| `native/build.sh`, `tools/native.gd`, `native/mock.cpp` | The bones' machine code: build it, compare it with the scripts in a match, try the phone's library on an emulated phone |
| `tools/prof.gd`, `tools/draws.gd` | What a picture of a match costs the processor, and what has to be drawn |
| `tools/turns.gd`, `tools/turns.py` | Every sharp turn with the ball: how long, how low, how far he leans, was there a touch |
| `tools/ghost.gd` | Every time the ball changes its way: was there a boot at it? |
| `tools/attacks.gd`, `tools/passes.gd` | Where attacks start, how far they get and how they end; what becomes of every pass |
| `tools/fives.gd`, `tools/fives.py` | Five a side played by an ordinary, clumsy thumb: do the passes arrive, how long from key to boot, can he score? Also makes a film |
| `tools/keys.gd` | Real touches on the glass in five a side, and in and out of every drill |
| `tools/easy.gd`, `tools/easy.py` | The same clumsy thumb in the old eleven a side |
| `tools/shots.gd`, `tools/near.gd` | Pictures of a match, from its own camera or close to the ball |
| `scripts/main.gd` | Training ground, touch controls, cameras, the self-running demo |

PASS goes to the team mate when the stick is let go or points his way; he plays it back. A man runs to meet a pass by himself, unless SPRINT is held. Without a touch for 6 seconds the two of them pass by themselves.

## Work by others

- The thigh control and the bicycle kick: motions from the [Cosindra](https://cosindra.ai) library, used under its library licence; the files themselves are not in this repository. In the bicycle kick `quick.scissor` sends the other leg up first. Getting up afterwards is two Carnegie Mellon recordings: 77_18 turns on to his side, 114_02 (mirrored, quicker) comes up over hands and one knee; `quick.palms` lays his open hands flat where those men leant on them, and he leans over them. `quick.brace` fills out his hollow back: that second man's hips are tipped forward in the recording even where he stands.
- Walking, running, sprinting, starts, stops, cuts and kicks: [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), free for any use. The data was obtained from mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. Recordings 14_14, 14_20, 42_01, 86_02 and 102_28 (warming up), 10_06 and 11_01 (kicks; the left foot is the same kick mirrored), 09_06, 16_21, 16_47, 16_51, 16_52, 104_53, 104_56. The trot, jog and full sprint are recording 09_06 played with less or more effort (`art/real.py`)
- The drag-back: a real footballer from the soccer motion capture pack by Anderson Rohr, <https://andersonrohr.gumroad.com/l/mocap_pack5>. Free for commercial use inside a game; the source files may not be passed on, so they are not in this repository. `../art/rko.py` reads `01_Dribble_01`; its output goes beside the CMU files as `rohr_dribble.npz`.
- Body, clothes, standing and turning on the spot: [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), (c) 2020 Microsoft, MIT (`assets/LICENSE-Rocketbox.txt`)
- Grass: [ambientCG Grass005](https://ambientcg.com/view?id=Grass005), CC0. Sky: Poly Haven, CC0
