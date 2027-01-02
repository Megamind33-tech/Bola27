# Bola27 workflow: from the training app to the finished game

This is the plan every work session follows. The next step is always the first unticked box, unless "Asked for" holds something newer.
Tick a box only when its check has passed and the proof (numbers, pictures or film) has been looked at. If something is left out or fails, write it under "Known faults", never leave it silent.

## Decided

- **One game, in Godot 4.8.** `training/` grows into the whole game. Players, movement, ball, tackling, goalkeeper and team play are new. Clubs, squads, competitions, careers, referee rules, grounds, crowd and sound come over from `game/` once checked. The C++ match engine in `engine/` is not carried over; its tactics and rules may be read as a guide.
- `game/` and `engine/` stay as they are until the new game beats them at everything and the owner says so.
- **60 pictures a second** on a Tecno Camon 19 class phone (Helio G85). Every addition is measured; what costs too much is made cheaper or left out.
- **Broadcast view first.** Most of a match is seen from the main camera, as in PES 2021. Camera angles are measured from footage of it.
- Movement is recorded, not driven by physics. Every action answers the situation. Nothing is stiff or generic.
- Skin is photographed, never painted. Faces are our own mixes and nobody's likeness. No two team mates share a face.
- Old moves stay beside new ones; only broken ones go. Players differ by position and from each other.
- No real club names, badges or sponsors.
- Screens and menus come last (stage 8).

## How each step is worked

1. Read "Asked for" and "Known faults", then take the next box.
2. Look at the reference for that thing and write down what is to be matched.
3. Build it.
4. Run `training/tools/check.sh`. Look at pictures close up and film at true speed, picture by picture.
5. Compare with the reference and with the last version. Fix, and go back to 4.
6. Measure the cost against the budget below.
7. Commit and push. Tick the box, with the numbers.
8. At the end of a stage: a test APK, a true-speed film, and a short plain report. Work goes on with the next stage; whatever the owner reports goes to the top.

### Checks that must pass every time

| Check | Limit |
|---|---|
| Feet and hands where the ball expects them | feet within 2.5 cm, hands within 1 cm |
| Any part of him in the grass | under 2 cm |
| A joint jumping between two pictures that the recording does not | under 30 degrees |
| Clothes or skin squeezed thin round a limb | never under 70% of their width |
| Play itself (duels, passes, shots, high balls, saves) | not worse than the last version |
| Script errors | none |

### Budget for one picture: 16.6 ms on the phone

| Part | At most |
|---|---|
| Thinking, movement and ball for 22 men and officials | 5 ms |
| Drawing men | 4 ms |
| Pitch, ground, crowd | 4 ms |
| Light, shadow, picture effects | 2 ms |
| Room to spare | 1.6 ms |

The computer here has no phone graphics chip, so frame rate is only proven on the phone. Builds show the rate, the slowest picture and the drawing size, and the owner's screenshot is the proof.

## Stages

### 1. The footballer
- [x] Master footballer: 72 bones, photographed skin, mixed face
- [x] Phone version, wearing every recorded movement, in the training app (0.15.0)
- [x] Frame rate of 0.15.0 read from the phone: 45 a second, drawn at 46%, slowest picture 40 ms, player 1.70 ms (0.13.0 gave 57)
- [ ] Back to 60 with two men, then with a full match
- [ ] Movement for each man worked out in C++ instead of script (22 men do not fit in script)
- [x] Three levels of detail: close, play, broadcast (all parts / 7,100 triangles in one draw / 3,100 in one draw)
- [ ] Life in the eyes: blinking, looking, moisture. Expressions: effort, pain, joy
- [ ] Hair: less even; eight styles, beards
- [x] At least 24 faces, in several skin tones, ages and five builds with their own weight in kilos (0.21.0, `men.gd`)
- [ ] Sweat, mud and grass stains that grow during a match

### 2. Kit and equipment
- [x] Real shirts, shorts and socks: cut, collar, piping, folds, numbers, badge, sponsor (0.21.0). Names still to do
- [x] Boots with studs and laces (0.21.0)
- [x] Goalkeeper gloves and long sleeves (0.27.3)
- [x] Controls answer at once, the mark goes to the man at the ball, aiming, shielding (0.28.0)
- [x] Sharp turns with the ball held against PES frame by frame; keeper's hands (0.27.4)
- [ ] Home, away and goalkeeper kits for every club, with invented badges
- [ ] Goalposts, a net that gives when the ball hits it, corner flags, benches, match ball

### 3. Movement and skills
- [x] Run, turn, kick, pass, first touch, dribble, step-over, sole roll, drag-back, thigh, chest, header, volley, bicycle kick
- [x] Standing tackle, slide, shoulder to shoulder, falls, goalkeeper saves, throws and kicks
- [ ] Jockeying, blocking, marking, holding a man off
- [ ] Curled and lifted shots, juggling, roulette, more feints
- [ ] Goalkeeper: low roll out, one against one, punch, coming for crosses
- [x] Throw-in, corner, free kick, goal kick, penalty
- [x] Defensive wall at free kicks; curled free kicks (0.19.0: 2 to 5 men by distance; of 42: 7 in, 9 saved, 7 into the wall)
- [ ] Celebrations, protest, injury, tiredness that can be seen
- [ ] What each position does best, and differences between men

### 4. Playing
- [x] 11 v 11 at once (far men turned out cheap enough), leading the game's first screen
- [ ] Team play: shape, runs, pressing, cover, offside line, set pieces
- [ ] Opponents that make choices like players, at several levels
- [ ] Thumb controls: every press answered, passes and shots go where meant
- [x] Referee, fouls, yellow and red cards, offside, throw-ins (0.19.0)
- [ ] Advantage, added time, substitutes, assistant referees
- [ ] A whole match, start to finish, played by simulated thumbs 20 times without a fault

### 5. Broadcast
- [x] Main camera measured from PES 2021 footage: height, distance, angle, zoom, how it leads the ball
- [x] Goal replays from two angles, close-up of the scorer (still to do: near misses, saves, fouls)
- [ ] Walk-out, line-up, half time, full time

### 6. Picture

| # | Technique | How, on this phone |
|---|---|---|
| 1 | Procedural noise | grass wear, mud, cloth and crowd variation; worked out ahead into textures |
| 2 | Normal maps | in use on skin and cloth; add pitch, ball, boots, stands |
| 3 | Roughness maps | in use on skin; add wet grass, ball, boots |
| 4 | Ambient occlusion | baked into men, kits and stands; a soft dark spot under each boot |
| 5 | HDRI sky | photographed skies light the scene: noon, evening, cloud, night |
| 6 | Soft shadows | soft edged shadow on the grass; several under floodlights |
| 7 | Planar reflection | too dear as a true mirror and grass is not one; wet pitches get a sky shine |
| 8 | Subsurface scattering | in use on skin (red light spreads further); add ears and nose against the light |
| 9 | Particles | turf, water spray, breath in the cold, rain, snow, confetti |
| 10 | Volumetric light | floodlight beams and haze from soft cards, not true volume |
| 11 | Motion blur | ball and fast limbs; full picture in replays only, so play stays sharp |
| 12 | Colour grade | one look per time of day, measured from broadcast footage |

- [ ] 1-4 surfaces
- [ ] 5, 6, 12 light and colour
- [ ] 7, 8, 10 wet, skin and floodlights
- [ ] 9, 11 particles and motion blur
- [ ] Each one switched off by itself, dearest first, if the phone falls under 60

### 7. Grounds, crowd and sound
- [ ] Pitch grass that holds up close and from the main camera
- [ ] A ground for every club in the manner of the ones it stands for, with town around it
- [ ] Crowd that reacts to play; flags, songs, home and away sections
- [ ] Weather and time of day
- [ ] Ball, boots, whistle, crowd and commentary sound

### 8. The game around the match
- [ ] Clubs, squads, competitions and calendar brought over and checked
- [ ] Player career, goalkeeper included; coach, owner and founder careers
- [ ] Buying skills and attributes; position cards
- [ ] Menus, team sheet, settings, saves
- [ ] First run lesson

### 9. Finish
- [ ] A season played through by simulated thumbs without a fault
- [ ] An hour on the phone: 60 pictures a second, heat, battery, memory
- [ ] Every licence in `CREDITS.md`; no likeness, badge or trade mark
- [ ] Side by side with the reference, picture by picture; faults fixed
- [ ] Owner says it replaces the old game; release build

## What only the owner can do
- Read the frame rate on the phone and judge how each build looks and plays
- Say when the new game replaces the old
- Buy anything, accept terms for anything, sign the store release

## Tools

`training/tools/setup.sh` makes a new machine ready, `check.sh` runs every check (about 40 seconds), `apk.sh` builds the app, `film.gd` films it at true speed. New tools are added when a stage needs them: `game.gd` plays a match without pictures, by itself or with a wild thumb on the real buttons; `shots.gd` and `near.gd` take pictures of one. Still to come: a comparison with broadcast footage for stage 5, a cost table per picture for stage 6.
The signing key is not in this repository. A machine without it makes an app the phone will not accept as an update, and the old one has to be removed first.

## 0.60.0 (in work): no day like the last one

- [x] Street challenges: 26 instead of 16, never one that came up in the last days, and one of the three out of his own history (his records, who beat him last, the court he is never on, a run of wins or defeats). Checked over a month of made-up matches: none came back within three days
- [x] The street courts have their own weather, other for every match: clear, late sun, cloud, rain with wet ground and its sound, night under lamps with lit windows (`scripts/weather.gd`)
- [x] After the studio the screen stayed empty for 7 s: the intro began at nought of its clock instead of its own first second. `tools/start.gd` walks the way into a match in all six places
- [x] The last marks of a maker are off the street clothes (track top, trainers, neck of the T-shirt: `art/plain.py`)
- [x] The app is a third smaller (188 -> 124 MB) and not a dot of it has changed: `tools/pack.py` packs pictures and movements (opened by `scripts/pic.gd`, compared byte for byte at every build), `tools/tight.py` the rest. Every picture has to be fetched with `Pic.of`, never with `load`. What is left: Godot itself 23 MB (only a Godot built by ourselves would be smaller), pictures 63, scenes 13, voices and sounds 9
- [x] The movements of the people in the studio and the press room (`talk.bin`) were missing from the app; `tools/whole.py` now looks at every build whether all files the scripts read are in it
- [ ] Rivals who each play in their own way; scenes for the club owner; cost of the weather on the phone not measured

## Asked for (newest first; goes before the stages)
- [x] 0.59.0: cups, flags, names and players standing in the stadium as 3D signs; a television studio with three analysts before and after a match, with live graphics (`scripts/show.gd`, `board.gd`); the best of the match again from five camera places (`replay.gd`); a press talk with three answers that change what people think of him; scenes of a career that only come when something has happened (`tale.gd`), nothing said twice before everything else was said (`told.gd`, `art/lines.py`: 361 spoken sentences); who set a goal up, second goal, hat-trick, scorers at half and full time
- [ ] More that is different every day: challenges made from what he has done so far, weather and light by match, ways of playing that change with the rival
- [ ] YouTube films about how the game is made, one a day for a week, about five minutes each
- [ ] DIRECTION: a realistic street and futsal game, THREE A SIDE and a goalkeeper led by the game first (the owner, after 0.34.0: easier and cheaper), with the feel of the console football of 2013 (weight, simple keys, quick to start, playable offline). No eleven a side any more. No real names, clubs or badges. All in `training/main.tscn`; the drills stay as they are.
  - [x] 1 (0.35.0, waits for the owner's word on how it plays). The court: 40 x 20 m, hard floor, goals 3 x 2 m, a futsal ball (smaller, heavier, low bounce), walls kept for street play. The size of pitch, goal and ball must become settings of the five a side, not constants shared with the drills. Then retune spacing, pressing, passes, shots and goalkeepers at 30-35 AND 60 pictures a second (`tools/comes.gd`, `fives.gd`, `keepers.gd`). An app for the user to try before going on.
  - [x] 2 (0.35.0, first version). "Be one player": the thumb keeps one man for the whole match, the game plays the other four; keys to call for the ball. Cheap to try, and the ground for the career and for online teams.
  - [ ] 3. Futsal laws beside street rules: kick-ins, corners, four seconds, counted fouls, penalties.
  - [ ] 4. One finished place to play; new futsal tricks and shots.
  - [x] 5a. League alone against the game (0.36.0).
  - [ ] 5. Modes offline, alone against the game (the owner: a full mode of its own, not only the online teams): exhibition, league, tournament, compete as one player (career: street to club to professional), manager.
  - [ ] 6. Online: first 1 against 1, then teams of five people, one man each, the goalkeeper a person or the game; empty places filled by the game; stars and leagues. Needs a server that costs money every month: the owner decides before anything is bought or opened.
- 2026-12-31, before sleeping: carry on without waiting, judge the work yourself against PES 2021, and have something playable to find in the morning. So: speed first, then the smallest real match (keepers, goals, score, broadcast camera), then more men

## Known faults
- The nape and collar differ a little in skin tone at the neck seam; the outline of the hair is a little too smooth right up close
- Keeper, one-handed save: for about half a second after landing the ball sits against his thigh with his hands off it
- Throw: the hand sinks into the ball as he winds up
- Balls left lying in a pile pass through the boots of a man standing among them
- Every man's movement is still worked out in script; how 22 of them run on the phone is not yet known
- Match: plain kits; faces do not move yet; one stadium, by day only
- Goalkeeper takes about one corner in three (23 of 72); he jumps with his arms up a little early
- A shot on the turn still takes up to 2-3 seconds (half of all shots within 0.8)
- Free kicks at goal: 7 of 42 go in, more than in real football; the wall does not jump
- No assistant referees, substitutes, injuries or added time; a man sent off disappears behind a wipe instead of walking off
- Fouls are rare: 0 to 3 in a match
- Whole match not yet measured on the phone
- Match: a hard shot that comes near is saved by the goalkeeper less often than it should be

## Football sense, measured against PES 2021 frame by frame (0.21.0)

Every frame of play in three PES 2021 clips (1,820 usable ones) was read off its radar: 22 men and the ball. The same questions are asked of our matches with `training/tools/brain.gd`.

| | PES 2021 | ours before | ours now |
|---|---|---|---|
| Goalkeeper off his line, ball 5-12 m from goal | 6.1 m | 1.0 m | 7.5 m |
| the same, ball 12-20 m | 7.0 m | 1.7 m | 5.3 m |
| the same, ball 20-30 m | 3.6 m | 1.8 m | 4.6 m |
| Second defender from the ball | 9.0 m | 8.5 m | 6.5 m |
| Third / fourth defender | 11.1 / 13.6 m | 11.8 / 14.5 m | 9.9 / 13.1 m |

- [x] The man a pass is meant for opens himself before it is struck and goes to meet it
- [x] First man presses, second covers or joins in, the rest hold together; they hunt in the seconds after losing the ball, at the touchline and in front of their own goal
- [x] The two nearest come to help a man under pressure; some who pass run on for the return
- [x] Goalkeeper comes out to a man alone, spreads himself, smothers at his feet, clears balls behind his last man
- [x] PRESS, TEAM PRESS and KEEPER to hold down; without the thumb the led man defends by himself
- [ ] A defender who backs off sideways with his eyes on the man; pointing and calling for the ball; chips over the goalkeeper; offside trap; tactics to choose

## 0.76.0: the feel of the match
- [x] Ball that leaves the boot, boots that move it, a net of cords, sounds of ball and men, camera on a rail (details in `docs/DEVLOG.md`)
- [ ] Owner listens to the sounds on the phone
- [ ] Live commentary: `docs/voice/PLAN.md`, waits for the owner's yes

## 0.75.0: one football world
- [x] `universe.gd`: 482 clubs with all their men, 36 competitions, ten seasons without a contradiction (`tools/universe.gd`)
- [x] Both careers write into it and take their opponents from it (`globe.gd`, `tools/globe.gd`); old saves come along
- [x] Pages: THE WORLD
- [ ] One pyramid and one clock for both careers, signing men from the big leagues (Phase 4); countries and their cups (Phase 3); measured on a phone
- Whatever counts for a man's record goes through a note to `Globe`. New names: `art/names.py`, which keeps real players' names out.

## 0.74.0: one book for every match
- [x] `ledger.gd`: score, report, studio, shots, career and manager read the same entries (`tools/ledger.gd`)
- [x] Whoever scores, is booked, hurt or changed is known by who he is, not by the body he has
- [x] One identity for a man over the whole world (0.75.0)
- Never write a score by hand in the game; add an entry. Never put `else:` under a one-line `if` that holds another `if` (`tools/traps.py`).

## 0.73.0: the recording from the phone
- [x] A thumb moved after the pass is obeyed (`tools/turnback.gd`), high balls are met (`tools/meets.gd`), the keeper stops a pass back (`tools/back.gd`), a newly marked man does not run off (`tools/switch.gd`)
- [x] The boot meets the ball in the show (`tools/tricks.gd`); nothing is built on the graphics chip at the first goal
- [x] Own goals belong to nobody on the other side
- [ ] Confirmed on a phone; slow passes that nobody comes to meet

## 0.72.0: a calmer match
Men walk and trot when nothing is at stake and sprint when something is. Aim: about 150 m a minute, sprint near 9 %. Measure with `tools/pace.gd`. Details in `docs/DEVLOG.md`.

## 0.71.0: loading, bodies, ball (first report from the phone)
- [x] A curtain from KICK OFF until everything is there; sound, graphics and match on one clock (`tools/curtain.gd`)
- [x] Bodies take room, collisions cost pace, men steer round each other (`tools/bodies.gd`)
- [x] A street ball on the street, a futsal ball under futsal laws
- [x] Men with the ball at their side finish a run before they begin another
- [ ] Confirmed on a phone; sliding tackles still go through legs
