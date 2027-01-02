
## The broadcast picture, measured beside PES 2021 (0.21.0)
Same screen size, same kind of moment. Average colour of the grass: PES 95/125/22, before 110/145/47, now 91/122/19; its fine grain 1.13, before 3.02, now 1.28.
- [x] Crowd squashed into streaks and nearly all blue -> people drawn upright to the camera, mixed clothes
- [x] Lime grass with loud grain -> olive, calm grain, light falling off to the corners
- [x] Hard black shadows, the net throwing one like a solid sheet -> softer, shorter; the net throws none
- [x] Kits like poster paint -> deeper cloth colours
- [x] Between boards and stand: banners, rail, stewards, photographers, ball boys, dugouts, a tunnel **Settled (0.70.0):** that ground was replaced; banners, rail, stewards and the tunnel are there.
- [x] Corner of the stand still smears; stairs too plain **Settled (0.70.0):** that stand was replaced by `hall.gd` and `fans.gd`.
- [x] Night light with four faint shadows a man; score line like television's **Settled (0.70.0):** the score line is like television's; the light was done anew in 0.66.0.
- [ ] Reading of a whole match on the phone

### Verdict, 30 pictures in a row of one runner and one stand, beside PES 2021 (do these next, in this order)
- [x] STAND (0.22.0): 96 photographed people from Rocketbox (art/fans.py), each an upright picture turning to the camera with his own lot, place and height; rows overlap; rail, banners, stewards, photographers. About 4% more drawing. Open: assistant referee, dugouts.
- [x] RUNNER (0.22.0): legs passed before and are untouched. Upper body measured against the recorded runner ours was made from (CMU 09_01 to 09_08, tools/stride.gd): shoulders against hips real 18-24 degrees, ours was 12, now 25 at a run and 28 at a sprint; chest up and down real 5-7, ours was 3, now 5; lean with the ball 21-22, now 18. Elbows now pass the ribs to the front.
- [x] MEN OFF THE BALL (0.23.0): share of time still/walk/jog/run/sprint in PES (1820 frames, 3 scenes) 1-8/20-31/29-36/15-26/9-21 %, ours was 8-13/15-18/47-53/14-21/3-9, now 0-4/17-28/35-45/21-24/11-20 (tools/pace.py on the csv of brain.gd). Four gears instead of one trot; backing off with eyes on the ball; ready stance with the weight going from foot to foot; men move at stoppages; a stroll starts as a stroll; they turn as they step off; heads follow the ball at television distance. Open: PES men swing their arms wider at a run; still jog a little more than PES; the PES scenes had nobody standing or backing off to compare with.
- [x] MAP (0.24.0): the camera follows further to the near side, the map fades when the ball, its owner or the thrower is under it; near-side banners and stewards are not drawn from behind.
- [x] TACKLING (0.24.0, tools/tackles.gd, 8 matches): tackles won 36 -> 51 %, ball then kept by the winner's side 28 -> 54 %, men standing inside a man on the ground 6 times in 50 tackles -> 1 in 102. Nobody goes in when the pass is already leaving; the leg follows the ball; the winner is off after it at once, the beaten man is wrong-footed; men on the ground are hopped over or gone round. Open: no PES tackle at close range on film to compare with; after a won tackle a team mate, not the winner, often takes the ball.
- [x] RECEIVING (0.25.0, tools/takes.gd, 16 matches): measured against new PES film at 60 pictures a second. PES: with nobody near he slows, sets himself wide and low, half turned, kills it, then goes. Ours ran at every ball and knocked it on. Now a free man (5 m) sets himself 28 times in 69 (was 3 in 66) and keeps it 38 times in 43; when pressed, the first touch goes away from the nearest opponent instead of straight on. Ball kept after 1.5 s: 78 % (was 79 %, within chance).
- [x] Receiving, still open: PES sits deeper into it (needs a recorded movement); one in three who set himself still shuffles round on the spot for half a second; free men still take many balls on the run. **Settled (0.70.0):** treading on the spot is now 4 of 142 balls (`tools/settle.gd`). On the run: about 4 in 10, left as it is. The deeper pose still needs a recorded movement.
- [ ] PES tackles in play are now on film (defending tutorial, Internet Archive): judge ours against them.
- [x] THE GOALKEEPER (0.26.0, tools/saves.gd: shots at the keeper from everywhere, inside a match). PES: he stops and sets himself as the shooter draws back his leg, sits low with his hands in front of his knees, takes a step, then goes at full stretch. Ours was still running at half of the shots, stood nearly upright, went for wide high balls with a standing hop, and stayed on all fours for 2.3 s. Now: set at 42 of 44; the low stance; a dive also for high balls (up to half a metre higher); up again in 1.4 to 1.7 s unless he holds the ball. Saves 43 of 69 before, 46 of 63 after; on the fresh half 25 of 37 and 22 of 31, so about the same there, but 8 held instead of 4. Also fixed: an error when the game stopped a keeper who had been stopped already.
- [x] Keeper: long sleeves and padded gloves with a strap, in matches and in the keeper drill (0.27.3, art/keeper.py).
- [x] THE CONTROLS ANSWER (0.28.0; the owner's report). The stick was only read at his next touch and a kick waited for a perfect step. Now he turns on the tick it is asked and the first boot in the air sends the ball the new way (`_turn_now`); the longer a key is down the less he minds how the kick looks (`_urge`); a set-up touch may not outrun him (`_line_up`); running into his own ball no longer boots it away (`_off_boots`); a shot goes to a spot on the goal line, not a direction half a second old (`goal_at`). Sixteen fresh thumb matches (0.27.4 to 0.28.1): key to kick 1.5 to 0.6 s, stick to ball 1.0 to 0.5 s, balls past a man 24 to 12, passes that arrive 52 to 63 % (the 0.3 s first noted for 0.28.0 came from eight lucky matches).
- [x] THROW-IN (0.29.0, reported with a phone film). He runs to the ball, bends, takes it up, turns with it at his chest, walks to the line and throws (`_fetch`, `_throw`; `tools/throws.gd`).
- [x] LAZY BALL (0.29.0). 102 balls on PES 2019's radar: 8-14 m at 11.7 m/s on the way, 14-20 m 13.3, 20 m and more 15.1; ours were 8.4 / 11.1 / 9.6, now about 11.2 / 13.2 / 13.6. Of the thumb's passes 66 % arrive (63 % before).
- [ ] FRAME RATE OF A MATCH: the phone film shows 29-35 pictures a second, 41 % size. The corrections of the bones run after what "play" measures, about as long again: the processor is what is slow, not the drawing. Done in 0.29.0: `settle` works out speeds only at a change and leaves out fingers of far men, a far man who is not posed is not prepared either, shadows from 560 corners instead of 2000, the picture is made sharper again when a smaller one brought nothing (`quality.gd`), the small numbers show bones and drawing too. Sharing the bones over the cores was tried: same result, no faster. 
  0.30.0: the body corrections and the choice of the recorded pose are machine code (`native/`, built with `native/build.sh`, no phone kit needed). A picture of a match costs 4.26 ms here before 0.29.0, 2.56 ms now. The scripts stay as the readable original and as the fallback; `tools/native.gd` compares both in a match (largest difference 0.4 degrees for a moment in a forearm, the mix of two gaits up to 1.2), `native/mock.cpp` runs the phone's own library on an emulated phone processor. What is left is thin and wide: a man's own logic 0.45, the thinking 0.4, dressing 0.3, bones 0.5. Not measured on the phone yet: the small numbers there decide what is next (the drawing, or the logic in machine code too).
- [x] TURNING RIGHT ROUND (0.28.1). His rehearsal copy (`Mover.copy`, KEEP) did not carry `match_` and `mass`: he planned one turn and did another, and the boot was not where the ball came. With one man alone, turns over 1 s: 34 to 11 of about 190. New variables that change how he moves belong in KEEP.
- [x] THE MARK (0.28.0, `_pick`, `_soon`). PES 2018, 67 changes looked at: on the receiver within 3 pictures of the kick; when the ball is lost, at once on the man next to it or goal side of him; in defence it moves often, also while the stick is held. Ours does the same.
- [x] SHIELDING (0.28.0, `foe`, `shield`): stick let go with a man on him, he turns his back and keeps the ball on the far foot.
- [x] Open: at a sprint one touch in ten still runs 2.3 m from him; one turn in ten in a match still takes a second or more; shielding while the stick is held is hardly better than chance; the computer's sides shoot too seldom; PES 2016 and 2019 film is here but not yet measured. **Settled (0.70.0):** at a sprint the ball is at most 1.5 m away; turns and shielding: see 0.70.0.
- [x] KEEPER'S HANDS (0.27.4, scripts/grab.gd; the owner saw it). When he had missed, or tipped it on, his hands still closed as if on a ball: now they come apart, his arms drop and he looks after the ball. Reaching for it his palms turn to the ball and his fingers spread also when it is too far away; afterwards the hands hang in line with the forearm, fingers loosely bent.
- [x] Keeper, still open: whole matches bring very few shots on goal (1 in 200 s of play), too few to judge him there; crosses and one-on-ones not yet held against PES. **Settled (0.70.0):** of the game that was taken out in 0.32.0; today `tools/rush.gd`, `tools/rebound.gd`.
- [x] WHY SO FEW SHOTS (0.27.0, tools/attacks.gd, tools/passes.gd). Causes: passes chosen behind the man or blocked before he struck them; receivers letting the ball run past them; the ball taken off a man in passing; a defender always within a metre; and men who would not carry the ball into open grass, so attacks died in midfield. Passes kept 43 -> 66 % (same 8 matches: 49 of 114, 69 of 104); first touches kept 78 -> 89 %. Shots on 16 fresh matches of 80 s: 19 before, 22 now, within chance; attacks 169 -> 97, so shots per attack 11 -> 23 %. The earlier "1 shot in 200 s" was an unlucky sample: it was about 7 to 8 in a full match, both sides together.
- [x] Attacks, still open: two in three die in midfield; hardly any ball behind the last man; a free man sets himself for the ball less often than in 0.25.0 (10 of 41, was 28 of 69); few men in the box. Tried without gain: more runs in behind, wider gaps between the defending lines. **Settled (0.70.0):** of the game that was taken out in 0.32.0; today `tools/team.gd`.
- [x] WHEN DEFENDERS GO IN (after 0.27.0, tools/tackles.gd, tools/near.py). PES (554 frames, 3 clips): the nearest defender is typically 5.2 m from the man on the ball, ours 2.6 m (the PES radar cannot tell men apart under about 2.5 m, so its closest cases are missing). So standing off is right, and ours are if anything too near. In 0.27.0 they waited too long before going in: tackles in 8 matches of 80 s 56 (0.26.0) -> 24. Now they go in early in the other half and in midfield, and stay patient near their own goal: 32 tackles, 16 won. Shots in 24 matches 29 -> 37, within chance; passes kept 65 %. A short wait everywhere gave 38 tackles but fewer shots (12 against 22). No PES film shows a count of tackles, so the right number is not known.
- [x] BALL MOVED BY NOBODY (0.27.2, tools/ghost.gd; the owner saw it: "kicked by the wind"). Causes: a planned touch was carried out though he had turned since and his boot was up to 80 cm away; a kick was begun, or struck, though the ball had come off him to another place; a shoulder charge pushed a ball lying metres away. Now the ball only moves with a boot at it, otherwise it rolls on. No boot within a boot's thickness, 8 matches of 80 s: 39 of 531 before, 13 of 482 now (8 of those are throw-ins, headers and high balls, where the measured points lie further from the ball). Passes kept 62 % (was 65 %, within chance), first touches kept 87 %.
- [x] SHARP TURNS WITH THE BALL (0.27.4, tools/turns.gd, tools/turns.py; five PES turns and ours, every picture at 30 a second). PES: 0.35 to 0.5 s, the ball turned by one clear touch, hips low over wide feet, the whole body leaning 25 to 45 degrees, arms out. Ours: 0.62 s, too upright, arms by the sides. Now, 8 fresh matches of 50 s: 0.55 s, fastest 217 -> 307 degrees a second, turns over 0.7 s 40 -> 24 %, hips 6 cm lower, lean 21 -> 29 degrees, hands 15 cm further apart; the clumsy man still takes longer. Passes kept 65 % (68 % before on the same seeds: within chance).
- [x] Sharp turns, still open: still slower than PES; only a little over half have a touch in them; when the ball runs away from him he has to go round after it instead of turning with it; his body is not yet kept between the ball and the opponent on purpose. **Settled (0.70.0):** see 0.69.0 and 0.70.0.

## Reference film (Internet Archive; for measuring only, never committed)

Earlier games (Internet Archive): PES 2016 `pes-16-gameplay`, `youtube-b9xkQ5M5yM8`; PES 2018 `supercopa-final-2nd-leg-vs-real-madrid-h-pes-2018-barcelona-master-league-s-1-e-2`; PES 2019 `youtube-cB62MdhFAoQ`.
- PES 2021: youtube-Mc_N-i5IrE4, youtube-BaqnVfiN29E, youtube--9B9Bsh_lzM, youtube-5-25oz_990g, youtube-tDLFMd_GXL4, pes-2021-gameplay, bestfreekickpes21 (free kicks, celebrations), trailerfifa21epes21 (trailer, close-ups).
- PES 2020 (2021 was sold as its season update): youtube-kGsj0XS03qA (matches, 720p at 60 a second: the best for movement), pes-2020_202204 (720p matches), highlights-final-esports-world-championship-pes-2020-udi-japan-vs-hasan-pajani (tutorials on receiving, defending, dribbling, passing), ayo-main-pes-2020-sambil-ngobrol (matches, goals).

## The game grows inside training (0.31.0, the way ahead)
Order given by the user: training is the base; first five a side in it, then more men up to eleven, and the stadium in the same place. The eleven a side that was built apart (`match.tscn`, `match.gd` and its 30 checks) was taken out in 0.32.0 at the user's word; its rules (offside, throw-ins, corners, free kicks, cards) are in the history at a2cd43a, to be taken from there when the pitch grows.
- `scripts/fives.gd`: ten men on the training ground with training's keys, camera, ball and moves. 48 by 32 m, boards all round, so the ball cannot run out. The men have no `job`.
- The drills are unchanged. With opponents about (`Runner.brisk`) a man kicks at once, keeps the ball closer and turns to a ball behind him instead of running round it. Measured on 12 seeds, off then on: key to boot for a shot 0.97 -> 0.43 s, for a pass 0.62 -> 0.47 s, lobs to a mate 63 -> 83 %, goals 9:3 -> 16:5.
- In the run-up his last steps follow the ball (`Touch._home_in`): kicks into thin air 3 of 75 -> 1 of 103.
- Grass slows the ball as measured in PES 2019 (`Ball._loses`); a pass is struck so that it arrives.
- A clumsy thumb (`tools/fives.gd`), 14 fresh seeds of 50 s: passes to a mate 83 %, goals 16:4. The same kind of thumb in the old match (0.30.0): 49 %, goals 0:5.
Open here: every fifth pass still takes about 1.5 s (he has to turn right round first); two standing and turning poses sink a foot up to 5.5 cm into the grass (older than this version, seen only when measured densely); no celebration after a goal; fouls give a simple free kick; the goalkeeper keeps the ball up to 7 s; Gameplay Football's goalkeeper recordings are not converted yet (28 in `data/media/animations/deflect`); then seven a side, then eleven.

### 0.32.0
The user on 0.31.0: it plays naturally; wanted: always in control of whoever has the ball, the goalkeeper too; no ball through legs; keys that change with possession, with the signs of an old console pad; pressing; more of a real game; and it had crashed.
- **Fault found:** `Runner._weigh` worked a stiff spring out once a picture. Above about 70 ms a picture it kicked harder each time until its numbers burst; that man's feet, then the ball, then everybody stopped being numbers. Now worked out in bits of 20 ms at most. The body code cannot read outside its tables any more and never writes a number that is none. NOT proven to be the crash on the phone: the app now notes every two seconds where it is (`user://last.txt`) and shows it at the next start if it was cut off.
- Whoever of side 0 has the ball is never played by the game. Goalkeeper: `Keeper.waits`, `steer`, `order`; from the key to the throw 1.0 s.
- `Fives._legs`: men other than the one on the ball let it through their feet 17 -> 1 times in 6 minutes. The man on the ball still steps over his own ball about 5 times in 90 s: open.
- A clumsy thumb on 12 fresh seeds (79-90): passes to a mate 78 %, shots 18:6, goals 12:5. Harder than 0.31.0 (90 %, 10:2 on seeds 71-78) because men now stop what hits them.
After 0.32.0 (not in an app yet): a receiver stops a ball that reaches him before he had a touch ready (`_legs`; through his feet 5 -> 3 in 5 minutes). Of the times the man on the ball has it between his feet about half are heel passes, which is how they are played; most of the rest are sharp turns: open. After a goal the scorer runs to the corner with his mates after him, the others walk back (`_joy`): plain running, no gesture recorded yet. Fresh seeds 91-102: passes to a mate 76 %, shots 14:10, goals 12:5.
Next here: free kicks that look like it, a celebrating gesture (Kimodo), sharp turns over the ball, goalkeeper recordings, then seven a side.

### 0.33.0
The user on 0.32.0: the goalkeepers stay in the goal and do nothing, even when the ball comes their way.
- **Fault found, in training and five a side:** a free ball and the goalkeeper moved one sixtieth of a second per *picture*, the men by the clock. At 30 pictures a second a ball rolled 5.2 m in a second instead of 9.3, and his hands closed at the wrong moment. Now `main.beats` steps are worked per picture (`tools/rate.gd`: the same at 30, 45, 60, 72). ALWAYS test at 30-35 pictures a second too, not only at 60.
- `Keeper.roams`: further off his line, goes at once to a loose ball he reaches first (`claims`), cuts out what rolls past him, throws himself on it, pulls in what lies beside him. `hunts`: runs at a man who is through with nobody on him.
- `tools/comes.gd`, 24 each at 35 pictures a second, before -> after, he has it: rolls his way 12 -> 21, lies in front of goal 0 -> 21, drops in front of him 0 -> 16; alone against him, goals 20 -> 7. A clumsy thumb, seeds 103-114 at 60: goals 7:1.
- `tools/legs.gd` used to step the game at 30, so its older counts (17 -> 1 and so on) were taken with the ball at half speed. At 60, 2 games of 60 s: others 0, the man on the ball 6.

### 0.34.0
- The laws for the goalkeeper: a ball his own man has kicked to him, or that he has just let go himself, is not for his hands (`Fives.kicked`, `Keeper.barred`); nor is any ball outside the 8 m line (`Fives.AREA`). Then he plays it with his feet as every other man does (`Fives._own` takes his gloves off, `_back_in_goal` puts them on again), led by the thumb on side 0. A mate can be passed to who is the goalkeeper (`aim`).
- Everybody runs to meet a pass now (`Touch._go_and_meet` had been off for men without a job).
- `tools/comes.gd`, 20 each at 35 pictures a second: passed back 0 in his hands, 0 goals, 1 lost; loose outside his area 19 cleared, 0 goals, 1 lost.
- Reported by the user: an update stops half way and the old app stays. The files are whole, all signed with the same key, numbers rising: not found from here. The version now stands on the screen, and `apk.sh` refuses to build if it does not match.
Open: no free kick is given for a goalkeeper's hand ball, because he never does it.

### 0.35.0
Three a side and a goalkeeper each (`Fives.N`, `Fives.HOME`) on a hard court of 40 x 20 m (`court.gdshader`, `wire.gdshader`), goals 3 x 2 m, the ball of futsal. `Goal.court`, `Ball.court` switch the sizes; `Fives.start` and `stop` do it, so the drills keep the big goal and the ball on grass. Keepers measure from `Goal.W` now.
- One player (`Fives.one`, the key at the top): the thumb keeps the same man, the game plays his mates and goalkeeper, PASS without the ball is CALL (`Fives.wants`). Camera key: from the side, or close behind (view 7).
- Against a seeded user (fives.gd 155-162, 8 min): shots 18 to 5, goals 5 to 1; led by the game on both sides (151-154): shots 8 to 8, goals 2 to 3. Loose ball outside his area: 14 of 16 kept, 0 goals. `tools/one.gd`, 8 minutes at 35 pictures a second: he never became another man; 21 of 44 calls brought him the ball within 4 s.
Open: the big stadium still stands round the small court.

### 0.36.0
- The league (`scripts/league.gd`, last in the DRILL list): four divisions of six made-up teams, five matches a season, first two up, last one down, stars (win 3, draw 1, clean sheet and three goals 1 more each when won). Kept in `user://league.cfg` after every match; a match left half way is not counted. `tools/league.gd [folder]` plays it by touch.
- How good the others are: `Fives.level` 0 to 1 (`_dress`, `RIVAL`): pace, passing, pressing, shooting, goalkeeper. `LEVEL=0.97` before `tools/fives.gd`. Seeds 201-216, 15 min each: weakest shots 46 to 9, goals 21 to 4; best shots 29 to 18, goals 12 to 3. Whether the top is hard enough only the owner can say.
- CALL: `tools/calls.gd`. When he was free 11 of 12 calls brought him the ball, when a man stood between 27 of 42. Tried and dropped, no better: waiting for the way to open, walking toward him, firmer passes. The arrow over him turns green when he is free.
- Pass back to the goalkeeper: lost 2 in 20 at 35 pictures a second, 1 in 20 at 60, no goals. `comes.gd back` had put the others 30 m away; they now stand where a match has them. A ball coming fast no longer slips under him on the run.
Open: stars buy nothing yet; no career of one man yet (names, his own abilities).

### 0.37.0 (built)
Stadium and crowd removed; four real places (`place.gd`, photographs) and the training field; glass in `hud.gd` (keys rendered by `art/keys.py`), the stick stands still. Pages in `menu.gd` made like a television broadcast (`art/keyart.py`, `art/pages.py` make the pictures): home, face to face before every match, line-ups, CLUB (`club.gd`: squad of at most 8, market, scout, store, paid with league stars only), my player, training, league, pause. Television pictures: goal strip, replay from beside the goal (`replay.gd`), card at half and full time. Checked by `tools/menu.gd`, `tools/league.gd` (also the club), `tools/fuzz.gd`; pictures by `tools/pages.gd`.
Measured, a scripted hand on the keys: EASY 7:1 (2 games), FAIR 12:1 (3 games), TOP 1:3 (2 games). **FAIR is far too easy.** THROUGH finds a mate 40 of 40.

### 0.38.0 (built): one more match
FAIR is level 0.78 now: 13:6 for the scripted hand in 8 matches (was 12:1 in 3). STRONG 0.88, 4:0 in 4 and 6:7 in 4: too few matches to tell it from FAIR. The league starts a little harder. Friendly matches that end level go to a golden goal (2 minutes at most); the league keeps its draws. A goal: time nearly stands for a moment (`Fives.pace_`), the ball in the net is heard, the phone shakes, the keys leave the glass, the side camera goes to the scorer. After a league match the page says what is nearest to be bought; whoever beat him is remembered, and beating them brings 2 stars more. Fixed: as a kick began, the boot's jump to its new pose flicked the ball away and he swung at nothing (`tools/misses.gd` 0 of 67, was 1 of 20).

### 0.39.0 (built): the celebration and the street challenges
After a goal the picture cuts to the scorer (`main.gd`, `_at_him`): he comes toward the camera and celebrates, his mates come one to each side and do as they feel, opponents keep 4.5 m off (`Fives._joy`); touch to go on; the replay starts at 5.4 s (`SHOW`) and does not keep the celebration. Four movements made with Kimodo from a sentence each (arms up, two fists, arms wide, leaping punch), packed by themselves: `JOY=1 python art/runner.py -- ROCKETBOX OUT RECORDINGS` gives `joy.glb` and `joy.json`; the 101 others are untouched. `tools/joy.gd` makes ten pictures a second of it and prints how near two men come (0.62 m at least: shoulder to shoulder).
`daily.gd`: three challenges a day out of 15, 1, 2 and 3 stars, 2 more for all three; the date picks them; kept in `league.cfg`; nothing is lost by a missed day. `tools/daily.gd` checks each one, that it is paid once, and a real goal and full time.
Checks: MENU, LEAGUE, DAILY, KEYS 5-8, fuzz 81-84. FAIR, scripted hand, 2 matches: 9 to 4.
Open: a mate and an opponent can still stand close behind the scorer; only four movements, no embrace, no slide.

### 0.40.0 (done)
The owner's list after 0.39: the old TOP (0.97) is now EASY, and FAIR 1.25, STRONG 1.5, TOP 1.75, LEGENDS 2.0 stand above it (`edge` in fives.gd: patient tackling, no risks near their own goal, two to the ball in front of it, a leg in the way of a shot, corners aimed at like the owner's men do). Goalkeepers: hop with the boot and one-legged leap out; new overarm throw and underarm roll; long kick, THROUGH ball; the best-placed man is chosen, never toward his own goal (tools/gives.gd); arms solved with a true elbow hinge (grab.gd `_elbow`). Boards are solid for boots, hands and heads (tools/walls.gd). Men bend their runs instead of cutting all the time (tools/gait.gd). Beach rebuilt: sea, nets on poles, parasols, sand at the boots, waves. No footsteps. Hug after a goal.
Measured with the scripted thumb (14 games each): 33:9 on EASY, 14:29 on STRONG, 15:24 on LEGENDS.

### 0.41.0 (done)
Men grow by playing (`Club.learn`, `Fives.did`): each man gets better at what he does in a match, at most 2 points in one thing from one match and 10 above what he came with (97 the top); every point costs more than the last; harder rivals teach more. Shown at full time and on his page in the club.
Tournament (`scripts/cup.gd`, tools/cup.gd): four cups, eight teams each, quarter-final to final, whoever loses is out, level = golden goal without a time limit, the next cup opens when the one before is won.
Fixed: after a goal the wrong side could kick off if the ball touched somebody behind the line.
Difficulty with the scripted thumb on fresh seeds: 28:11 EASY, 14:20 STRONG, 10:14 LEGENDS (12 games each).

### 0.42.0 (done)
Career of one player (`scripts/career.gd`; tools/career.gd, tools/career_play.gd): made by his owner (face, place, name), one player in every match, a mark out of ten, a task from the coach, trust (below 40 he comes on at half time), learns what he does, offers from better clubs at the end of a season, four divisions up to professional. Not yet: a career as goalkeeper, a name typed by hand.

### 0.43.0: futsal rules, countries, a world cup, television, and clubs of one's own
- `futsal.gd`: kick-ins, corners, goal clearances, free kicks, 10 metre kicks, penalties, four seconds. Checks `tools/laws.gd`, `tools/futsal.gd -- seed seconds`. The keeper's four seconds with his feet, cards and time-outs are missing.
- `nations.gd`, `worldcup.gd`: 32 countries, flags only. Check `tools/world.gd`.
- `tv.gd`: the wipe, the title while the camera flies in; the score strip, the goal strip, the line-ups and the full-time card move. Film `tools/tv.gd -- folder a|b|c`.
- `emblem.gd` + `emblem.gdshader`: 56 signs, 12 badges, 11 grounds, 20 colours. `kit.gd` + `design.gdshaderinc`: 20 patterns, used by the men, the portraits and the design room alike. `studio.gd`: CLUB, DESIGN. Rebuild the art with `art/emblems.py`. Checks `tools/design.gd`, pictures `tools/kits.gd -- folder`.
- A friendly ends with MAIN MENU, CHANGE TEAMS, PLAY AGAIN; it never starts again by itself.

### 0.44.0: light on the men, and the real men in the menus
- `man.gdshader`: light from the sky comes from above (AO by the way the skin or cloth looks), strong colours are held back (`tame`), so pale skin is no longer burnt yellow. `contact.gd`: soft darkness under boots, bodies and ball, one drawing. Rooftop a little lighter.
- The portraits were old renders with a grey, waxy scalp. `tools/photo.gd -- folder`, then `art/photos.py folder`, takes them from the men of the game. `hero.gd`: the big man of the first page and of MY PLAYER is the owner's own defender in the club's kit, drawn once.
- `tools/look.gd -- folder place seed`: the match as the player sees it. Runs looked at in 12 strips of 14 pictures: no fault found.

### 0.45.0: quick turns without the ball
- **Fault found:** the quick reactions of a match hung on `Runner.playing`, which nothing had set since the eleven a side was removed. Every man without the ball, the one under the thumb too, moved as on the training ground. Now `brisk` is enough (`mind.match_`).
- `Mover.keen` (1 for the owner's men; rivals 0.2 on EASY to 1 from 1.75 up): brakes harder, starts his cut sooner, plays it up to 1.65 times as fast. `tools/about.gd`, until he runs the new way: 90 degrees at 4.2 m/s 0.98 -> 0.63 s, 180 degrees 1.42 -> 1.08; at 6.4 m/s 1.33 -> 0.90 and 1.78 -> 1.35.
- `tools/slip.gd -- seed seconds`: how far a planted boot drifts, as drawn: 3 cm in the middle in cuts, the same as in running (`Plant.hard`, in script and in `native/body.cpp`).
- Scripted thumb, 100 s games: EASY 20:7 (16 games), STRONG 6:11 (8 games).
- Softer shadows on faces in close shots; the soft spots under the boots follow the boots as drawn.
Open: a man who turns right round out of a full sprint still takes 1.35 s.
Seen in the film (`tools/matchfilm.gd`), **next**: five of the six men crowd round the ball at times; mates should hold their distance.

### 0.45.1: the ball that disappeared
- **Seen in the owner's film:** after a goal was shown again the ball was drawn up to 63 m from where it was. Under 60 pictures a second the game takes two steps in one picture; `Replay.begin()` came in the first, the kick-off in the second, and after the replay the drawn ball was put back in the goal. Now the steps stop when a replay begins, and `put()` and `stop()` draw the ball where it is.
- The replay stands at the goal of the side that scored (`_won`), not of who touched it last.
- `tools/lostball.gd -- 60 45 30 20`: run it at a slow phone's rates too. Every check at exactly 60 had missed this.

### 0.46.0: room round the ball, and the manager
- **Crowding:** four or more of the six men within 4 m of the ball 12.8 % of the time -> 5.3 % (`tools/crowd.gd -- seed seconds level`, seeds 601-608). What did it was the pass: `_plain()` asked for a job that only the eleven a side gave out, so every pass in a match was a soft one of the training ground (5 to 7 m/s) and the receiver came back for it. Now it arrives with 5.4 to 8 m/s (`Touch.FIRM`); passes that arrive 76 -> about 85-90 %. Also: he who has passed walks out of it in a bend, mates do not swap sides each time the ball crosses the middle, no pass to a man beside him, a second defender covers 4.6 m off.
- Firm passes made the rivals keep the ball and not shoot (STRONG: 1 to 5 shots in 8 minutes). Now: back only in trouble, first-time shots for good men. STRONG, scripted thumb, 16 games of a minute: goals 6:5, shots 31:21.
- **Manager** (`scripts/manager.gd`; `scripts/season.gd` is what it shares with the career): eight to ten men with age, freshness and goals, a market in coins that are only earned by playing, training, a board, promotion, offers. In the match `Fives.watched`: the game plays both sides, `Five.plan` holds the orders (`_attack`, `_defend`, `_play` read it), the other manager changes his when he is behind. Men sent on come on at the next kick-off. Check: `tools/manager.gd`.
- Measured: ATTACK with PRESS HIGH against HOLD BACK with DROP OFF: his men stand 4 m further up, the nearest 2.7 instead of 3.3 m from their ball. SHORT against DIRECT: no clear difference yet.
Open: LEGENDS is hardly harder than STRONG; passing orders are weak; orders and substitutions in futsal come with the next kick-off too, not at a ball that is out.

### 0.47.0: the power shot, clubs with men of their own, and own goals
- **Power shot** (`Touch.drive()`, `blast`): thumb slid up on SHOOT (the key turns red and says POWER; back down takes it back). About 120 km/h instead of 87, struck 0.43 s after the key instead of 0.34, half as much again off line. `tools/power.gd -- seed shots level`. With a longer swing (72 shots each, 0.85 s) from 11 m 33 went in, plain 6; from 15 m 4 and 0. A move that can be switched off (MY PLAYER). Rivals use it when they have room, and beyond 13 m only it.
- **Clubs** (`scripts/clubs.gd`): the twenty made-up clubs each have four men with names and faces, a star who is better than the rest, and a way of playing (`plan`, read by the same code as the manager's orders). Before, all had the same four faces and no names. No real club or player, and no real name with a letter changed.
- **Goals nobody shot:** at LEGENDS about ten of 26 goals against them rolled in: a goalkeeper let a back pass run past him, a defender who won the ball near his own goal ran it in, a pass across the goal counted as the receiver's and the goalkeeper did not move. `Fives._ends_in`, `_rolls_in`, and a sharp turn away from his own goal. `tools/owngoals.gd`, 30 games of 2 minutes: 8 late goals -> 4.
- The levels (scripted thumb, games of a minute, several sets of seeds together): EASY 48:22 in 64, STRONG 30:25 in 64, LEGENDS 51:52 in 104. LEGENDS is still only a little harder than STRONG; single sets of 32 went from 12:23 to 27:17, so never judge by one.
Open: about one shot in eight with the ball half a metre off takes over a second (KEYS seed 22, the same in 0.46.0); some balls still roll in late.

### 0.48.0: cards, restarts like on television, a bigger court, and the ball gets to your man
- **Cards in futsal** (`scripts/futsal.gd`): yellow and red, two yellows are a red; a man short for 30 s, then a substitute comes on. TV strip for both. Rivals never slide, so theirs come only from trips.
- **Restarts:** kick-in, corner, goal clearance and free kick cut to a second camera while the ball and the men are placed (`_scene`). Kick-offs and street free kicks wait until everybody stands in his place, then the whistle goes (1.5 s at the least, 7 s at the most). A key pressed before it is kept.
- **Keys:** square SHOOT, without the ball CLEAR; triangle THROUGH, without the ball KEEPER; TRICK without the ball SWITCH.
- **Court** 50 x 26 m instead of 40 x 20 (`Fives.L`, `Fives.B`); the four places were made larger with it.
- **Getting to the ball:** `Touch._meet` works out the first place on the ball's way where he can be in time from the run he is in. Before, he ran for where the ball was, and crossed its line. `tools/gets.gd -- seed tries`, passes to the man under the thumb whatever the stick says, his AND kept half a second: 79 % -> 90 % of 660. And `_help` puts a leg out for a ball that passes within about a metre (`tools/nearly.gd -- seed seconds level [nohelp]`).
  In matches with rivals round him far less of it shows. A ball comes within a metre of his man; a rival is nearest to it 0.75 s later (32 games of 90 s each, level 1.25): without the leg 27 %, with it 24 %, with the leg but the old running 22 %. All within chance. The rivals receive better too: their shots 29 -> 52, ours 81 -> 85.
  Tried and worse: taking a near meeting place he can only just miss (82 %, 80 %), going on meeting a ball that is long past him (87 %).
- Levels on the new court (scripted thumb, 24 games of a minute, one set of seeds only): EASY 14:3, LEGENDS 5:10; no game stood still.
- Found on the way: a kick-off by the rivals froze for 8 s (5 to 9 in 48 to 72 games) because the man under the thumb stood where nobody could send him to his place.
Open: one pass in ten still gets away from him, and one ball in four near him is lost when a rival is there; the rest of the list under 0.47.0.

### Asked for next, in this order
1. More real and believable: judged frame by frame from the game's camera (runs, turns, touches, faces, light). 2. Manager. 3. Friends online (server: the owner decides).
No real money, no lucky boxes.

## Trial: Gameplay Football's match engine against ours (after 0.30.0)
Source github.com/google-research/football (original public domain, Google's changes Apache 2.0). Built outside this repository; nothing of it is in the game. Scripts in `tools/trial/`. Computer against computer, 8 matches each (ours 150 s, theirs 300 s); PES 2021 from 33 s of its radar, of which only 73 looks have a man on the ball, so its last three rows are rough.

| | PES 2021 | ours 0.30.0 | theirs |
|---|---|---|---|
| still/walk/jog/run/sprint % | 3/29/35/18/15 | 6/19/39/21/15 | 9/8/37/22/24 |
| top speed m/s | 7.7 (99th percentile) | 7.3 to 9.7 | 8.0 to 8.8 |
| somebody running ahead of the ball | 34 % | 39 % | 41 % |
| mates within 15 m | 2.3 | 2.3 | 3.1 |
| nearest opponent, m | 5.9 | 5.0 | 3.0 |
| changes of side in 150 s | too few seen | 7 | 20 |
| goals in 20 (ours) and 40 (theirs) minutes | - | 8 | 6 |
| thumb: key to kick, half within | - | 0.72 s | 0.54 s |
| thumb: ball turned, half within | - | 0.33 s | 0.38 s |
| thumb: passes that arrive | - | 63 % | 80 % |
| processor for a picture here | - | 2.6 ms with the bones | 1.0 ms without drawing |

Not alike: the two thumbs press at different moments and theirs plays against a weaker side (0.6), so read those three rows as a hint. Their movement IS their 293 recordings: a man goes where the chosen recording takes him, so our bodies would have to be driven by theirs or our recordings turned into their form.

## 0.49.0: the show before a match, venues with people, own names

- `entrance.gd`: the intro is a list of shots played by the game's own men on the game's own clock (step-over, keeping the ball up, bicycle kick in slow motion, chests out, eye to eye); a ball in the air is laid through the places where foot, thigh and head will be (`_rehearse`). Countries walk out first. Drums: `art/drums.py`. SETTINGS has the short one; tests that go through the menu set `m.short`.
- `fans.gd`, `place.gd` VENUES: GRAND STADIUM and NATIONAL ARENA for countries, stands full in both colours. The street places keep nobody. 88 draw calls against 79.
- `names.gd`: clubs and men renamed by the owner; everything that is written passes `Names.said`. Check `tools/names.gd`.
- Goals: street 4 x 2.2 m, futsal 3 x 2 m.
- A man near whom a rival stands keeps first right to his ball for 0.7 s; balls lost at futsal level 1.25: 27 % before, 21 % now (32 games). Rivals slide, about once in 90 s.
- Shots from a ball off the foot, hard cases (`tools/late.gd`, 600): later than 1.0 s 21 % before, 10 % now; the rest have the goal behind them. In games over 0.8 s: 6 of 95.
- Levels, scripted hand, 12 minutes: EASY 5 : 1, STRONG 5 : 4. check.sh: only the known 4.9 cm in fit_pass.

## 0.50.0: a faster, wilder show; living faces
- Show (`scripts/entrance.gd`): thirteen pictures in 13.7 s, every cut on the beat of `art/drums.py` (140 a minute, `Entrance.BEAT`). New ones: eyes (he stares into the lens), blast (the ball smashed into the lens), keeper (at full stretch), scream. The camera is whipped in and out of every picture, hand held, and shaken by every blow; slow motion only around the blow itself.
- Faces: `art/faces.py` takes the photographs of the 24 heads (more of the picture is given to the face), the real oil map, and four movements (blink, shout of joy, grin, grit) from the Rocketbox facial shapes, carried over to every head. Order: `shapes`, `make`, `--import`, `tools/heads.gd`, `order`. `assets/men/pores.png` was made by ourselves from noise; its little script was not kept.
- `scripts/mood.gd`: blinks, eyes that follow the ball (or `mirror`), a face for what he does. It has its own dice: with the game's dice every seeded check played another match.
- Seen close the movements are worked out in the vertex shader, for near men only. Draw calls are unchanged (stadium 88).
- Pictures on the pages retaken: `tools/photo.gd`, `art/photos.py` (eyes open, looking at the reader). `art/keyart.py` still cuts heads_color.jpg by the OLD layout: put it right before running it again.
- Not real yet: short hair has a hard outline, teeth are one strip, the same four movements for everybody.
- `tools/fives.gd` takes LEVEL as a number (0.97 EASY, 1.5 STRONG), not a name: a name gives the weakest level without a word.

## 0.51.0: the passing orders count
Each order has its own shape, tempo and pass (`_attack`, `_play` in `scripts/fives.gd`): SHORT brings two men close and gives it on after one or two touches, DIRECT keeps one right up the court and plays it over the top. Whoever plays DIRECT finds the man by the goal guarded closer (`wary` in `_defend`): without that it won 21:6 and was no choice. `tools/orders.gd -- order seed seconds`, 24 games of 90 s each:

| order | passes to a mate | length | forward | high balls | his goals : theirs |
|---|---|---|---|---|---|
| SHORT | 11.9 | 8.0 m | 1.2 m | 0.7 | 11 : 5 |
| MIXED | 8.8 | 8.7 m | 1.0 m | 0.5 | 11 : 10 |
| DIRECT | 7.4 | 9.5 m | 2.9 m | 0.8 | 15 : 8 |

## 0.52.0: people round the court, and courts that look used
Asked: fans and grounds as in the newest three against three games, and realistic. Their pictures were only looked at; nothing of them is in here.
- **People** (`scripts/folk.gd`, `folk.gdshader`, `art/folk.py`): sixteen Rocketbox people (MIT) in everyday clothes, 820 triangles each, five recorded movements each (stand, wait, clap, cheer, sit) as places of corners in a texture, 32 pictures a movement. One mesh for each side of the court, nothing worked out per person outside the shader. Head and shoulders follow the ball. `joy` / `woe` from `_cheer`, the two kinds of arms never half mixed for long (that shrinks the forearm). Loose groups right behind the boards, two small planks stands on the far side; a closed front line in the two big venues, before the seated crowd (`scripts/fans.gd`, as it was).
- **Courts** (`_rim`, `_people` in `scripts/place.gd`, `court.gdshader`, `art/street.py`): worn white boards with steel posts, a mural behind the left goal (estate, roof), a painted border, old B27 paint in the middle, joints of the slabs, shade of trees on the estate.
- Draw calls: street 79 -> 84, beach 84 -> 86, stadium 88 -> 90. Triangles in the match picture 27 000 -> about 85 000. Texture of the movements 19 MB.
- Left: sixteen people only, so the same one is seen again; faces are coarse from nearer than about 3 m; nobody films with a phone yet.

## 0.53.0: what stands round the street courts is built, not photographed

- `art/parts.py` makes the small things once (windows and doors, leaves, props) from free models; `art/town.py <parts> <downloads> assets sheet|estate|roof|beach|school` builds a place, follows rays for its light (sun, sky, bounce) and writes `assets/town/<place>.bin` (four directions, leaves apart), `<place>.png` (light on large faces), `<place>_court.png` (shade on the court), `<place>_sky.jpg`. About half a minute for a place. The sun in `town.py` and in `Town.LIST` must be the same.
- `scripts/town.gd` shows it: one draw call for each direction (and one for leaves), all surfaces in one texture array. `seen()` in `pano.gdshaderinc` shows a colour worked out in light as it is, through the film curve.
- The sun stands behind the side camera, so that the house fronts are lit; nothing tall may stand between it and the roof court (`free`).
- Stadium and arena still have a photograph far behind their built stands.

## 0.54.0: street clothes, light on the men, and the goalkeeper as the player

- On street courts the men wear hoodies, T-shirts and track suits in their team's colour, with number and badge; goalkeepers, futsal and internationals keep the kit. SETTINGS has "ON THE STREET THEY WEAR". Made by `art/rocket.py ... wear` from Rocketbox Male_Adult_16, 17 and 20.
- A man in the shade of a house or a tree is in the shade (`Place.sunlit`), cloth swings with his steps, colours are calmer, the ball no longer flickers far away.
- The thumb can be the goalkeeper: in a friendly (YOU PLAY AS: KEEPER) and for a whole career (IN GOAL: reach, reflexes, hands, kicking). The stick moves him along his line, DIVE throws him to the side of the stick, COME OUT, CALL, THROW, LONG, KICK, THROUGH. While a hard shot is on its way time runs slower. He is seen from inside his own goal. `tools/gloves.gd -- seed level keys [division]`: against 1.25, 24 games each: 2.4 goals let in and 4.5 saves with dives 250 ms after the shot, 4.1 and 2.9 without; the computer's own goalkeeper 2.8 and 4.6 (12 games). Without the key he only takes what comes within half a metre.
- QUIT in a match that counts asks once more and then the match is lost. A career player who is sent off sees no more of the match. The manager's substitutes come on when a goalkeeper has the ball or play stops.
- LEAVE THE CUP in the world cup asked for ever and never left: fixed.
- Left: foot 4.9 cm in the grass in fit_pass; few faces; spectators coarse from close by; nobody walks in the streets.

## 0.55.0: more faces, soft short hair, people in the streets

- **Foot in the ground:** the passing drill had a foot 5.2 to 5.7 cm deep; now 1.9 cm, 3.4 cm in the worst seed.
- **Faces:** 40 heads instead of 24 (`art/more.py` -> `assets/men/more.*`; 16 new ones, Rocketbox). Who may be drawn: `Career.FACES`, `KEEPERS`, `Nations.FIELD`, `KEEPERS`. New portraits by `tools/photo.gd -- folder from to` (in parts) and `art/photos.py`.
- **Short hair** grows as fine strands (`assets/men/locks.gdshader`), thinner and shorter towards the forehead; how much grows where is in the blue of `heads_normal.jpg`, the colour comes from `DYE` in `scripts/men.gd`. Some heads have no fur (0 in `SHORT`): theirs looked patchy.
- **Spectators:** 24 people, 2100 triangles near and 620 far (the engine chooses, `NEAR` in `scripts/folk.gd`), eight movements: stand, wait, clap, cheer, sit, walk, film with a phone, talk. The head is one stiff piece, so that a face keeps its shape. `art/folk.py bake / pack`.
- **Walkers:** `ROADS` in `scripts/place.gd`: both pavements on the estate, the shore of the beach, the corridor of the school; people on the next roof (`BALCONY`). They go to the end of their road and come back, worked out in the shader.
- A substitute with a face that is in nobody's club had no name (error in `tools/laws.gd`): he now has one from `Career.MATES` that nobody beside him has.
- Draw calls in the match picture 89 to 94, triangles 81 000 to 129 000 (estate most). `folk_moves.bin` 23.8 MB.
- Left: people in the big stands are still flat pictures behind the first rows; no cars drive; two alike people can sit near each other.

## 0.56.0: real people in the stands, cars that drive

- **Stands** (`scripts/fans.gd`): the first `REAL` = 4 rows are the same modelled people as on the street, in blocks (`_block`), on real steps and seats (`_steps`); they look at the ball (`look`), clap, and get up after a goal. Behind them still pictures, now as bright as the real ones. `stands`, `dim` in `folk.gdshader`.
- **Getting up** after a goal: one by one within a second (`stir` in `scripts/folk.gd`), before that the whole stand was up within one picture.
- **Cars** (`scripts/cars.gd`, `car.gdshader`, shapes from `art/town.py ... cars` -> `assets/town/cars.bin`): eight on the estate (both streets), six on the beach road. Each lane has one speed, so nobody runs into anybody. Wheels turn, the paint and glass mirror the sky. Parked cars on the beach road had sunk into it: fixed.
- **Far people were torn:** the coarse pictures of a spectator had holes at the crown, shoulders and waist, because the two sides of a seam moved apart. `art/folk.py` now uses meshoptimizer (MIT; only when baking), which keeps seams closed and faces readable, and there is a third picture of 190 triangles. The engine chooses (`NEAR`, `FAR` in `scripts/folk.gd`).
- The low boards before the camera cut their words in half: they now show a smaller whole one.
- MultiMesh in the compatibility renderer: with custom data but no instance colours COLOR arrives black. Ask for both.
- Triangles in the match picture: stadium and arena 74 000 to 79 000, estate 91 000 (was 129 000); close camera towards a full stand 164 000. Places open in 0.3 to 0.4 s (computer, without drawing).
- Left: rows behind the fourth are flat pictures; above the stands still a photograph; cars are simple shapes and drive straight on, without people in them; not measured on the phone.

## 0.57.0: the ball at his feet, low shots, no wall in the sky, built roofs

- **Ball at his feet** (`scripts/touch.gd`): his plan is checked against where his boot and the ball really will be (`_still_on`); a ball under or behind him is taken along at once (`_gather`); he does not run faster than the ball lets him (`_mind`). Ball behind a running man: 0.6 % of the time under the thumb, 2.0 % for the computer's men (`tools/drib.gd`).
- **Goalkeepers** (`scripts/keeper.gd`): a shot in flight is always watched, whoever has been told to run after the ball (`loose`): that was the real fault, he often did not see it. Low balls near him are met with hands and legs, his reaction is quicker when he is set. Placed low shots that go in (`tools/shots.gd`), easy / strong / legends: 60 / 54 / 46 % before, 15 / 9 / 8 % now. In 16 whole matches: 39 % of the shots before, 27 % now.
- **Over the boards** (`scripts/ball.gd` `tops`, `out`, `ground`): the boards only turn a ball that hits them. Above them it flies on, lands outside, and the referee gives a kick-in, a corner or the goalkeeper's ball (`scripts/futsal.gd` `over`). `tools/overs.gd` hits balls over on purpose in all six places.
- **Roofs** (`scripts/hall.gd`): the stadium has a second tier, a ring of roof on girders and lights under an open sky; the arena a closed roof and a score cube. The photographs are gone (7 MB). 78 to 98 draws, 142 000 to 170 000 triangles in the widest views.
- **People outside** (`scripts/folk.gd`) step aside for one another.
- Cost of one tick of the game at level 1.5: middle 0.62 ms, one in a hundred 2.6 ms, as in 0.56.0; one in twenty 1.5 ms (was 1.2).
- Left: the second tier and the rows behind the fourth are flat pictures of people; not measured on the phone.

## 0.58.0: a career worth coming back for, men who tire, big evenings

- **Own player** (`scripts/career.gd`): name, place (no goalkeeper), face, better foot; no attributes, no rules, no tactics to choose. Everything he can do comes from his matches. He belongs to no one career: he moves from club to club as the same man. The coach sends out whoever is better at the moment (`order`), the bench and "not in the squad" exist; clubs, an agent and sponsors come to him; home, food and how he spends the week change his mood, his wind and how he learns (`LIFE`, `WEEK`).
- **Growth is slow** (`tools/grow.gd`): 60 on the first day, 65 after 21 matches, 70 after 45, 80 after 145, 90 after 312. Playing badly for long loses points, gently, never below where he began. Each match gives marks in parts (attack, defence, for the team, alone).
- **Club owner** (`scripts/manager.gd`): owns the club and plays the matches himself; buys and sells, offers for his men, ground, school and doctor to build. Leagues are one **pyramid** (`scripts/pyramid.gd`) with promotion and relegation. Old saved files are carried over (`tools/owner.gd`).
- **Tired, hurt, banned** (`scripts/fit.gd`): wind for the match, breath for the last half minute, injuries, three yellows a ban; carried over between matches, shown in MY TEAM, league, cups, world cup, career. What a man is bad at is felt (`scripts/trait.gd`, `able.gd`).
- **Special shots** (`scripts/flair.gd`): passes, beaten men and tricks fill a bar; the next SHOOT is the striker's own: THUNDERBOLT, THE BANANA, THE GHOST, MOONDROP, SKY HIGH. `tools/flair.gd`.
- **Ends are changed** at half time (`Fives.ends`), `tools/ends.gd`.
- **Coins, trophies, store** (`scripts/pages.gd`, `goods.gd`): coins only by playing. Player page with attributes, form, traits, condition.
- **Grounds:** LED boards, stalls and screens of invented firms, the sides' show on the floor and the screen before a match; a tunnel with a gate that opens (`scripts/tunnel.gd`).
- **Sound** (`scripts/air.gd`): each place has its own air (people talking, traffic, birds, sea, children); the house in the big places follows the match. Measured only (`tools/hear.gd`), nobody here can listen.
- **Fire** (`scripts/blaze.gd`, `blaze.gdshader`, `art/fire.py`): fireworks over the stadium, which now plays in the evening; fountains of sparks at the walk out and after a goal; flares in the stands; coloured smoke on the street in daylight. Three draws at the most, none when nothing burns.
- **Countries:** African sides have African men; eight faces more (40 to 47); supporters look like where they come from. Each goalkeeper has a colour unlike either side and the other goalkeeper (`_guards`).
- **Neck** (`Gaze._hold`, native and script): limits for each side; beyond them half of the turn goes back into the head.

## 0.61.0: the sound of a match, and clubs that play their own way
- [x] RIVALS WITH A WAY OF THEIR OWN (`Clubs.HABITS`, hooks in fives.gd, `tools/habits.sh`): give and go 58 % passes returned (39 without), down the line 39 % wide (27), the break 9.2 m won in 3 s (5.9), one man show 56 % through the star (39), from far out 36 % long shots (0), the hunt 42 % won back within 5 s. Shown in the line-ups with how to play against it, drawn and spoken of in the studio.
- [x] THE "RADIO" BESIDE THE COURT (the owner heard it). The bed was a 30 s loop of whole spoken sentences; a speech recogniser could write them down. Now `murmur0` and `murmur1` (`art/murmur.py`): many voices cut into bits shorter than a word and put together in another order, over a real chatting crowd; 43 and 31 s, so they do not come round together. The recogniser finds one doubtful word. They chat while nothing is on and go 4 to 10 dB down when the ball rolls.
- [x] ONE THING AT A TIME (`Air._react`): the crowd had up to six sounds on top of each other. Now what was going on makes room, nothing small within 2.4 s of something else, several recordings of each, no murmur under the singing. Children and dogs every 38 to 80 s instead of 14 to 34.
- [x] THE MEN SHOUT (`scripts/calls.gd`, `art/calls.py`, `art/shout.py`): 508 shouts, 11 voices, 18 reasons (free, through, man on, shoot, press, ref!, unlucky ...), each only when it is so; from where he stands; one at a time; the same words not within 38 s. Spanish, Portuguese and Italian speaking countries in their own language. CALL is heard. Measured with `tools/hear.gd`: about 14 to 17 a minute.
- [x] NAMES (`scripts/spoken.gd`, `art/called.py`): all 323 names the game came with, by both analysts and by the announcer of the big grounds ("Goal! Scored by ..."). A man made or renamed by his owner is not named.
- [ ] Open: the names are said before the sentence, not inside it; the announcer does not name cards; the shouts are made from speaking voices, recorded footballers would be better. **0.70.0:** the announcer names cards. In the studio the name still comes before the sentence; recorded footballers are still missing.
- [x] Next: scenes for the owner of a club (one man speaks to him, three answers, each with consequences). Done in 0.70.0.

## 0.62.0: roads to the cups, a final that is one, and men who run for the ball
- [x] THE GREEN SCREEN ON TELEVISION: after SKIP in the highlights the next studio was empty. `tools/show.gd` looks for it now.
- [x] THE KEEPER'S HANDS: he fetches the ball and the ball stays where it is until he has it (`tools/jumps.gd`: 5.66 m was the worst jump, now 0.18 m).
- [x] THE BALL: posts and bar are solid along the whole way of the ball (`tools/frame.gd`: 0 of 1,596 through them, 1,023 before), a boot meets it at every stop (`tools/boots.gd`), cuts do not freeze any more, spin.
- [x] MEN RUN FOR A FREE BALL (`tools/lazy.gd`: of the nearest men to a free ball, 5 to 8 % walk; 10 to 11 % before).
- [x] QUALIFIERS FIRST (`scripts/worldcup.gd`, kinds wq, world, cq, cont, champ): world qualifiers -> world cup, continental qualifiers -> continental cup, the winners meet in the cup of champions. Each round is harder than the one before (`tools/world.gd`, `tools/final.gd`: 0.05 to 0.36).
- [x] THE ONE PLAYER IS CALLED UP (`scripts/duty.gd`, `tools/duty.gd`): choose a country; who plays well for his club is called, who does not watches.
- [x] THE FINAL: the cup stands between the captains, big ground, fireworks, smoke, loud crowd, the rival presses. Afterwards the captain takes the cup and lifts it with both hands, his team round him, confetti, a picture, an anthem (`scripts/lift.gd`, `art/anthem.py`, `tools/lift.gd`: hands at most 7 cm from it). A lost final shows the others lifting it.
- [x] MORE TO SAY (`art/lines2.py`, `tools/words.gd`): 646 sentences in 192 situations (327 in 137 before): qualifiers, semi-finals, finals, first cap, call and dropped, talks with coach, agent, physio, director and scout. New voices: `art/say.py`, then pack.
- [x] PACE (`Fives._eases`, `tools/pace.gd`, 12 matches each): men away from the ball walk and jog, and sprint to get back, when it burns, and into the break. 226 -> 180 m a minute while the ball is in play, sprint 25 -> 12 % of the time; passes that arrive 65 -> 69 %.
- [x] TWO MORE JUMPS OF THE BALL, found by the changed matches: after a foul near the goal line it was put up to 5 m away at once (now the kick is taken where the foul was; out of the goal area it rolls to the line), and on a fingertip save it moved twice in one tick.
- [x] Open: 180 m a minute is still above the aim of 110 to 150 (sprint is inside 8 to 15 %): what is left is mostly the man on the ball and the one who presses him. Team play, goalkeeper, controls and the look of the men are the next steps of the audit, in this order. **Settled (0.70.0):** done in 0.65.0.
- [ ] Open: not built for the phone and not measured on one.

## 0.63.0
- [x] BOOTS THAT GLIDE (`scripts/plant.gd` and its twin in `native/body.cpp`, `tools/skate.gd`): a boot takes hold while two movements are mixed, a heel that lands counts, a boot pulled too far (20 cm) is lifted into a step instead of dragged, and one that lifts off is not pulled back over the floor. Pictures in which a man glides: 16.8 -> 9.3 %, way glided 270 -> 150 m in four times 50 s. What is left is mostly the last one to three pictures of a boot lifting off. Both libraries were built again (`native/build.sh`).
- [x] TEAM PLAY (`scripts/fives.gd`, `scripts/touch.gd`, `tools/team.gd`): now and then one runs in behind them (`_runs`), also he who has just passed, and is given the ball into his run; when every way is shut the nearest one comes and shows himself (`_shows`). Whether a pass gets there is a race along its whole way (`_race_to`), not only whether somebody stands in it. A mate who stands clearly better gets the ball instead of a shot, and a shot that is hardly a chance waits (`chance`). Who marks whom is shared out over all of them at once (`_share`), and a man within 14 m of the goal is followed step for step (`_tight`). He who gets a ball from behind him on the run no longer stops for it (`_go_and_meet`), which is also the thumb's THROUGH. 24 matches of 110 s, old against new: passes that arrive 71 -> 75 %, passes 462 -> 393, through balls 0 -> 45 (7 of 10 arrive), runs in behind twice as many, men free in front of a goal 59 -> 40 %, shots 58 -> 59. It costs 0.16 ms, six times a second.
- [x] The busier game has a third more sharp turns, and so boots glide a little more than in the line above: 11.6 % over eight matches (16.8 before all of it). No single part of it is the cause. The gate in `check.sh` is the mean of two matches now, at most 13 %, instead of one at 12.5. **Settled (0.70.0):** 3.3 % since 0.69.0.

## 0.64.0: the goalkeeper
- [x] LOOSE BALLS (`scripts/keeper.gd`, `Fives._race`, `tools/rush.gd`): he counts the metre he can throw himself, runs to where he and the ball meet (`meets`) and not to where it is now, goes down on it straight or to either side when somebody is near (`_hot`, `_smother`) instead of slowing down to bend for it, and does not stop half way. A ball that rolls at him by itself he waits for and takes like a shot (`_lets`); before, he could run past it or bend too early while it rolled in. 120 set up cases, old -> new: balls he can have first 15 -> 25 of 28, even ones 11 -> 21 of 39. In matches of the game against itself such a ball is rare (most of what is loose there are shots and rebounds), so nothing can be proven from their counts.
- [x] SHOTS: he has to see it and make up his mind (`REACT`), men in his sight hide the strike (`_hid`), he throws himself at most 1.6 times as fast as the man who was recorded (`SNAP`, was 2.0; not for an owner who keeps goal himself), and he misjudges a ball at full stretch a little more (`READS`). Placed shots with nobody in the way that go in at FAIR, 432 shots: from 5 / 7 / 10 / 13 m 48 / 36 / 20 / 5 % (before 41 / 20 / 8 / 1; aim 45 / 30 / 15 / 7). LEGENDS 18 % of all, before 9. A man alone with him scores 33 of 120 times or so, before 12.
- [x] His side step gathers pace in an eighth of a second (first picture 2.0 -> 0.7 m/s).
- Tried and left out: running out at a man who is through as soon as he is 15 m away. He was still running when the shot came, and twice as many went in. Pushing off harder after a loose ball: no more balls won.
- `Mover.match_` is never true for a man with gloves; what is meant for him asks for `Mover.roams`.
- Gates in `check.sh`: `rush` (loose balls, men through), `shots` (14 to 34 % go in). Shoes in the ball is the sum of two matches now, same limit of 1.5 %. `tools/keepers.gd` no longer counts a ball as the opponent's while he only runs after it.
- [x] Open: opponents often get the rebound after a save; he still comes out for only about one in four men who run through. **Settled (0.70.0):** rebounds in 0.65.0. Of 120 men who run through 25 score, and of 28 loose balls he can have first he gets 22; coming out more often brought nothing twice, so it stays.

## 0.65.0: ball flight, controls, and what was still open
- [x] SPIN (`Ball._lift`, `tools/spin.gd`): lift from backspin and dip from topspin were about four times too weak. Now the lift coefficient is at most 0.25, as measured for footballs (NASA after Goff and Carre; Goff and others, arXiv 1710.02784), and little spin does much already. At 18 m/s and 0.4 rad: 24.4 m with backspin, 21.7 without, 16.8 with topspin. `Ball.kick`, `lob` and `rise` take `back`; high passes are cut under (`CUT`), chips more (`CHIP`), shots meant to go in high dip (`DIP`, better finishers more). What is foreseen and what the ball does are the same to 0.0000 m.
- [x] HIGH BALLS that reach a mate (`tools/lobs.gd`): 27 % at the audit, 63 % before this version, 65 to 70 % now.
- [x] THE THUMB: he takes a less perfect moment for a kick sooner (`Touch._urge`, full after 6 ticks instead of 16) and swings from nearer. `tools/late.gd`, 240 shots: typical 0.55 -> 0.36 s, with the goal ahead 0.40 -> 0.29. One in ten still takes 0.85 s: the ball is 1 to 1.8 m from his boot, or the goal behind him. In matches the gain is small (0.57 -> 0.55), as he often stands with his back to goal there; high passes are not quicker.
- [x] THROUGH (`Fives._gap`): looks for the gap in front of each mate the way the thumb points, and sends him into it. At any odd moment, with any mate: 39 -> 51 % arrive.
- [x] KEYS: a little smaller and nearer to the corner, and thin while a man or the ball is behind them (`Hud._clears`).
- [x] REBOUNDS (`Keeper._clear_of`, `tools/rebound.gd`): soft hands let a shot drop in front of him, a parry goes to where none of them is. Of 220 stopped shots he has 55 -> 97, they 88 -> 66; goals from them 14 -> 7.
- [x] BOOTS: one on its way through the air clears the floor (`Plant.CLEAR`, and in `native/body.cpp`; both libraries built again): gliding 11.1 -> 10.1 % of pictures, 45 -> 38 m in 50 s.
- [x] A ball between two shins is pushed out at most 8 cm in a tick (`Flesh.clear`).
- Tried and left out: the goalkeeper coming out earlier (14, 17 m) or less far (0.36 of the way): 35 to 41 goals of 120 against 32. Most shots come from about 9 m, before he can be there: he is right to stay. Calmer runs off the ball and with it: 196 -> 194 m a minute, nothing.
- PACE: 110 to 121 m a minute are measured for five a side on 40 by 20 m. Three outfield men on 50 by 26 m have more ground each, and the ball changes sides every few seconds, when everybody has to run. So about 190 in play stays; slower would be the lazy men of 0.61 again.
- Gates in `check.sh`: `spin`, `lobs` (half of them arrive), `reb` (he has a third of what he stops, they at most 42 %), shoes in the ball.
- [x] LEGENDS let in only about 10 to 18 % of placed shots: see 0.67.0.

## 0.69.0: boots in sharp turns
- [x] A LEG THAT STAYED OUT (`Runner.step`): a man who puts a foot out to stop the ball (`Fives._reaches`) was told so by `plant.kick_in`, which only ran down while he had the ball. Without it that boot stayed drawn up to 42 cm towards where the ball had been until he next played it. It runs down for everybody now. It was a quarter of all gliding in turns.
- [x] SHARP TURNS (`scripts/plant.gd`, `native/body.cpp`, both libraries built again): the recorded boots dip up to 2.6 cm into the ground there, which used up the lift of 0.68.0. They are lifted by as much more, a little higher and sooner in a turn, and a boot takes hold at up to 4 m/s (3).
- [x] Measured over eight matches: gliding pictures in turns 680 -> 336 (40 s each, script twin); all movements, as the game runs, 4.0 -> 3.3 % and 76 -> 64 m (30 s each). Jumps of a boot, dribbling and ankles as before. Gate in `check.sh` 6 % (7); it reads 3.0 and 3.0.
- [ ] Open: most of what is left in turns is the one picture in which a boot lands. Not measured on a phone.

## 0.68.0: boots that glide
- [x] BOOTS (`scripts/plant.gd` and its twin in `native/body.cpp`; both libraries built again): a boot that is down and slides, by `tools/skate.gd`, over eight matches of 30 s: 9.5 -> 4.0 % of pictures, 173 -> 76 m. Most of it was the last pictures of a boot lifting off, and the right one more than the left. What changed:
  - the standing foot for a trap (`sole_foot`, nearly always the right) was never lifted clear of the floor, not even with no ball near: now only while it is busy with the ball;
  - the same for the foot he plans to kick with: now only just before and after the kick (0.2 and 0.3 s);
  - a boot in the air clears the floor by its heel as well as its toe, by up to 5 cm (2.8), the faster he goes the more (`0.5` to `2 m/s`), and not at all next to the ball, so dribbling stays as it was;
  - a boot that is held may begin to rise (1.5 m/s, 0.7 before) without letting go of its place.
- [x] Nothing else moved: boots jump up, down or sideways no more often than before (8.6 % of pictures over 20 mm, 8.1 before), dribbling over twelve runs the same, one of 110 movements beyond an ankle as before.
- [x] `tools/native.gd` never gave the native code the ball close by (`any`), so the two seemed to differ by up to 9 degrees: they are the same to 0.6.
- [x] The gate in `check.sh` for gliding is 7 % (13 before); it reads 4.6 and 3.5.
- [x] A RARE CRASH since 0.67.0, where a man is made on several threads (`Men._each`): the script engine settles how an untyped sum is done when it first runs, and two threads at it together crash. All numbers in `Men.grown` and `Men.shape` are typed now. `tools/race.gd` runs them for the first time over and over: untyped it crashed 4 times out of 4, typed 30,000 first runs went well. It is in `check.sh`. The men are the same to the last corner.
- [ ] Open: about 4 % still glide: see 0.69.0. Not measured on a phone.

## 0.67.0: what was still not right
- [x] HEADS (`Men.LOOK`, `Men.shape`, `art/heads.py`): every man has a head of his own: jaw, length, nose, cheekbones, chin, brow, ears, lips. The two most alike were 0.3 mm apart, now 2.1; each man and his nearest 2.0 -> 3.3 mm on average. His hair goes with it.
- [x] TEETH (`man.gdshader`, `Men.BITE`): drawn one by one, in a dark mouth. On about half the men the upper row hid behind the lip when they cheered; it comes down or forward then, and only then.
- [x] MAN 31 wore a woollen cap in his photograph: he has the scalp of man 6 in his own skin colour, curls, and a clean face (`art/scalp.py`, done to the picture, costs nothing). After `art/more.py` it has to run again.
- [x] SKIN: face and arms 4.4 -> 1.8 apart (2 can just be seen). No more red blotches where light turns into shadow; the neck no longer shines.
- [x] NIGHT: more of the lamps reaches the men. Against the ground: estate 48 -> 51, roof 41 -> 44. Ball and goals throw four shadows too (`Pitch.lamps`).
- [x] KEEPERS: EASY let in no more than FAIR. Placed shots that go in: EASY 27 -> 40 %, FAIR 26 % (28 before), STRONG 26, TOP 21, LEGENDS 12 -> 21 % (288 shots each, STRONG and TOP 144, so a few points either way).
- [x] LOADING: making a man 33 ms with the new heads, now 21 (22 before them): the sums are shared out over the cores (`Men._each`), the same to a thousandth of a millimetre for all 48 men in all clothes.
- [x] SLOW PHONES (`Runner.plain`, `Quality`): in the rain and at night the likeness in the floor and the three extra shadows go first, before the picture gets blurred.
- Portraits and posters taken again (`tools/photo.gd`). New tools: `tools/faces.gd` (faces near, calm or cheering), `tools/load.gd`, `tools/plain.gd`. New gates in `check.sh`: no two heads alike, arms belong to the face.
- [ ] Open: faces and bodies like those of EA FC need bought or commissioned scans. Nothing of this was measured on a phone. Boots glide: see 0.68.0.

## 0.66.0: the look of the men (step 8 of the audit)
- [x] SKIN (`assets/men/man.gdshader`, `Men.TONES`, `art/skin.py`): arms and legs were pinker or paler than the face: 7.1 apart on average, 6.3 of it hue (2 can just be seen); now 4.3, 2.7 of it hue. Skin had next to no highlight, which made it look like wax: now a soft one, broken by the pores, that gets wetter as the match goes on, as he tires (`Runner.heat`, `Able.wind`) and in the rain. Short hair thins out at its edge instead of ending like a cap (`locks.gdshader`). No seam is seen at the neck any more.
- [x] BUILDS (`Men.grown`, `Men.FORM`): shoulders, chest, belly, seat, thighs, calves, arms and neck of one body are shaped for five builds and a little for each man, by up to 17 mm, once when he is loaded (12 ms a man here). He is as tall as his card says (0.955 to 1.035, `Runner.tall`): all were the same height before. Gliding over eight matches 8.9 -> 8.8 %.
- [x] HANDS (`Runner._hands`, `grab.gd`): half shut when he runs, more when he sprints or cheers, open and spread when he falls, tackles, kicks or waits in goal. Only from near, so nothing in the match view pays for it.
- [x] NIGHT: four lamps light him and his edges, and he throws four shadows, each as long and dark as its lamp is far (`shade.gdshader`, `Pitch.masts`, one drawing as before).
- [x] RAIN: a lighter court and lighter men, wet cloth, and everybody mirrored in the floor, clearer in puddles (`mirror.gdshader`, one more drawing for each man, in the rain alone).
- Contrast of the men against the ground (`tools/people.gd`, Lab distance): rain 38 -> 41, night 49 -> 47, clear day 53 -> 53. The gain in the rain is real but small; the night looks different, it does not stand out more.
- New tools: `tools/people.gd` (match, face, neck, hands, body, with the contrast), `tools/lineup.gd` (eight men side by side), `art/skin.py`. New gate in `check.sh`: two matches are drawn (needs xvfb), because without a screen no shader is compiled and a broken one passed.
- [x] One head shape in several men, teeth one strip, face 31's cap: see 0.67.0.


## 0.70.0: the rest of the open points, one by one
Each was measured first. Some were no longer true; they are ticked above with what was found.
- [x] SHIELDING was dead since 0.32.0: nobody told a man who was at him (`Touch.foe`), and the conditions asked for a `job` that nobody has. Now `Fives._at_him` tells him, and `_leans` lets him hold his man off for 4 to 8 seconds, by his strength; then he has to get away or loses it. Thumb off, one man at him (`tools/shield.gd`, 80 tries of 5 s): body between ball and man 40 -> 93 % of the pictures, kept 72 -> 80. Over 20 s kept about 45 -> 90 %. Thumb held: no difference. Tricks with a man near him count for the bar again, too (`flair.gd`).
- [x] TURNS: a ball brought round with him left faster than he came out of the turn, and he had to run after it. Now at most 0.8 m/s faster than he is (`Touch._gathering`). `tools/turns.gd`, 576 fresh cases: over a second 2 -> 1 %, from a run 3 -> 0 %, never turned 5 -> 2. The ball goes the new way after 0.24 s in the middle.
- [x] WHOEVER OWNS A CLUB IS ASKED THINGS (`scripts/desk.gd`, `art/lines3.py`, 50 new spoken sentences): after every second match at most, in place of the press. Ten questions (money for his best man, the school that wants the court, a bar on the boards, tired legs, tickets, a bad run, a good run, a boy behind the bus station, the storm, the youngest on the bench), three answers each, with the price on them. They change money, trust, freshness, what the men can do, the squad, or who plays next. He can promise a win: kept +10 trust, broken -12. What the club cannot pay cannot be chosen. Older saves are read as before. `tools/desk.gd`.
- [x] THE ANNOUNCER names who is booked or sent off, and the side if he cannot say the name (`Air.booked`; seven new pieces in `names_d.ogg`, made again as a whole by `art/called.py`).
- [x] SOMEBODY SITS IN THE CARS: a driver, in some a second one, drawn by the glass itself (`car.gdshader`), without another model.
- [x] LEVELS, scripted thumb, 20 games of a minute each, same seeds: EASY 13:0 (shots 33:2), STRONG 5:5 (19:8), LEGENDS 4:11 (11:15). LEGENDS is clearly harder than STRONG now; nothing was changed for it.
- `check.sh` has four more: `shield`, `turns`, `settle`, `desk`.
- [ ] Open: not measured on a phone. Faces and bodies like EA FC need bought or commissioned scans. Shouts of recorded footballers, and a deeper pose when receiving, need recordings.
