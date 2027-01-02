# Development log

## 2 January 2027: 0.76.0, the feel of the match
- Owner, with two videos: the ball feels attached to the legs; work on "the realistic physics, sound and net physics as well" and the camera before any new phase.
- **Ball at the feet** (`touch.gd`, `ball.gd`, `mover.gd`). It leaves the boot and he runs on to it: it goes out and comes back by 0.12 to 0.15 m (was 0.10 to 0.12), with 2.3 to 2.7 touches a second (was 2.9 to 3.3). Longer pushes looked freer but made turning slow (tried, not kept). He steps off sooner when he turns on the spot.
- **Boots move the ball** (`fives._brushed`, `duel.meet`): an opponent's boot that reaches the ball moves it. Without effect before: 8 of 20; now 0 of 8.
- **Net** (`net.gd`, `net.gdshader`): 23 by 11 knots that pull at each other. It bulges where the ball presses (up to 0.9 m), brakes the ball, swings for about a second and a half, or for as long as the ball leans on it, and lets it drop. 720 shots of 4 to 34 m/s: none through, none out again, none left hanging (`tools/net.gd`).
- **Sounds** (`sounds.gd`, `art/ball.py`): touch, boot, bounce, boards, post, net, slide, gloves and body, several of each, louder the harder the blow, from CC0 recordings. Each is played by what the ball really met. No footsteps (owner's wish). Judged here by measuring only: nobody has listened to them yet.
- **Camera SIDE** (`main.gd`): on a rail beside the court. It goes along with the game, comes half the way when the ball crosses the court and turns only a little, so boards and people stay in the picture. The edges of the picture are darker than the court.
- **Book of the match:** a goal rolled in more than five seconds after the man's last shot was a shot in the ledger and not in the numbers. Put right.
- **Crowd, whistle and roar** are read before the match begins and kept (`Sounds.ready_`), not at the moment of the goal.
- `check.sh`: ALL PASS. After it only the line above was changed; sounds, ledger, loading and final were checked again.
- **Speed**, one minute of play here, without drawing, against 0.75.0: 0.74 to 0.80 ms a picture against 0.68 to 0.84. Not measured on a phone.
- **Seen and left:** single pictures that take longer here: about 16 ms when the wipe after a goal begins (0.75.0 has it too), up to 37 ms when a hurt man is being replaced.
- Checks new in `check.sh`: net, ball at the feet, what is heard.
- **Live commentary:** plan and script in `docs/voice/`. The voice test is made (1,047 credits, `docs/voice/test/`); the rest waits for the owner.

## 2 January 2027: 0.75.0, one football world (Phase 2, W1)
- Owner: "go ahead with the slow passes, then Phase 2".
- **`scripts/universe.gd`**, brought over from `game/scripts/world.gd`: the same leagues (15 countries, 5 of them with two divisions), cups, super cups, two cups of Europe, the champions of Africa, the Intercontinental Cup, market, contracts, loans, injuries, bans, growth, farewells and academies. New is what it stands on: every man, club, competition and match has a number; a man stands in one club or is free; who scored and who set it up is written into the match and everything else is counted from that.
- **W1 repaired.** Every club has 24 men for every place (482 clubs, 11,568 men at the start), so no goal is without a scorer; goals belong to the competition and stay there when a man is sold.
- **All of it is made up.** `game/data/clubs.json` (made from the squads of real clubs) was *not* brought over. Names are put together by chance from `assets/names.txt`; 304 of 16,763 pairs would be the name of a real player and are never made (`art/names.py`, checked against 51,073 names).
- **The street belongs to it.** The 36 clubs of the two careers are clubs of this world with eight men each (the four known names and four more). Who plays for a street club, and for each of the 32 countries, comes from there, also the team mates and the rival for the place in the player's career. The player's own man and the owner's squad have numbers too. Men grow old and are followed by new ones.
- **`scripts/globe.gd`** joins the two: after each round a note goes to the world (who played, who scored, who set up, cards, his mark; the other two matches of the round get scorers there). The world plays on in a thread of its own, 36.4 days for each round of the career that is furthest. Notes are stored with the career and numbered: none is lost when the game is closed, none counts twice.
- **Old saves** come along by themselves at the first start: career man with all he has done, the owner's squad, both where they stand. The save as it was is kept beside it (`league.cfg.before`).
- **Pages** (`scripts/atlas.gd`, THE WORLD on the first page): leagues and tables, cups, scorers, news, transfers, every club and every man.
- **Found on the way:** who walked away from a match in the player's career did not have that match, nor the goals he had scored until then, in his own book; the same for the owner's men and for caps. Put right (`walked`).
- Checks: `tools/universe.gd` (ten seasons of 6,905 matches: every table, scorers' list, man's book, squad and calendar counted again from the matches; then stored, read, and both played on for 60 days: byte for byte the same world), `tools/globe.gd` (both careers, matches on the court and by lot, sales, purchases, changes of club, walking away, closing in the middle; careers and world say the same after every round). Both in `check.sh`.
- Measured here: made in 0.4 s, a season about 6 s, a round about 0.6 s, stored in 0.3 s, file 1.6 to 2.5 MB. Not measured on a phone.
- **Not yet, on purpose:** the two careers still have a league pyramid and a clock each (Phase 4 puts them into one); nobody in the big leagues can be signed yet (Phase 4); how good a street club or a country is on the court still comes from its league or its country and not from the numbers of its men; single matches, the street league and the cups outside the careers are not written into the world; the 121 to 169 national teams and their competitions of the old world come with Phase 3.
- Seen and left: over ten seasons goals a match creep up from 2.9 to 3.1 and the best club from 87 to 91.

## 2 January 2027: 0.74.1, a pass is met (P12)
- Cause: with an opponent near, the man a pass was meant for sprinted to the meeting place at full speed, could not stop there, the place moved on in front of him, and he ran away from his own ball for two to three seconds while it died.
- `touch._meet`: he goes flat out only if he would otherwise be late; if he would be there long before the ball he brakes.
- `tools/slow.gd`, five matches of 90 to 100 s led by the game, before and after: passes along the ground 67 and 95; had by the man they were meant for 39 (58 %) and 85 (89 %); by nobody for four seconds 14 and 0; on the way 2.1 s and 1.1 s.
- In `check.sh`: four matches of a minute, three quarters must arrive, at most one may lie there.
- `check.sh`: ALL PASS, for 0.74.0 and again for 0.74.1.

## 2 January 2027: 0.74.0, one book for every match (S1 to S7, C1 to C4)
- Owner: "First follow our earlier plan that you did after the audit". Order of the roadmap, Phase 1.
- **`scripts/ledger.gd`**: every goal, shot, save, card, foul, injury, change, award and final whistle is one entry with its own number, the number of the match, the man's identity and the time. `Five.score` is counted from it and can no longer be written by the game. `Tale` (report, studio, press, highlights), the career's goals and assists and the manager's goals and matches are read from it.
- **Who scored** (`fives.author`): off a defender it stays the goal of him who shot, off a mate it is the mate's; a ball the defenders put in themselves is an own goal; a clearance off an attacker is the attacker's. A shot off target that a defender turns in still counts for him who shot (simplification).
- **Goals nobody watched** (he was sent off, hurt, or came on at half-time) have a scorer, a time and sometimes an assist, drawn by lot among men who were on the court. A level knock-out match without him now gets a winner.
- **Walking away** books the score it shows, and says so.
- **Cards, fouls** belong to the man, not to the body. Who was sent off or is hurt cannot be put on again.
- **Changes** go through one function (`fives.swap`). Before, the kick-off dressed all four again and could bring a hurt man back.
- **Found on the way, an old fault:** `if a: x; if b: y` on one line with `else:` under it: GDScript gives the else to the inner if. So outside the player career a man who was hurt or sent off on the street was never replaced, and the wind of a club's men was not carried into the next match. Five places (two in the game's rules, three in the checks; a third in the game: the aim of a run-up) are put right; `tools/traps.py` looks for more.
- A change waits for the ball in the keeper's hands or a stop, and after 5 s (9 s while the thumb has the ball) also takes place in midfield. Before: 2 to 46 s and once not within 50 s. Now: see `tools/ledger.gd cards`.
- Checks: `tools/ledger.gd` draws (520 matches by rule: every kind of goal, changes, injuries, walking away; score = ledger = report = shots = career = manager = table), play (3 whole matches), cards.
- Tools that were out of date before this and still are: `manager`, `league`, `career`, `cup`, `menu` (they press buttons of an older first page). They are not part of `check.sh`.

## 2 January 2027: 0.73.0, the recording from the phone (P6 to P12)
- Owner sent a screen recording (made with an older build) and three more reports: men running from the ball to the boards, the overhead kick of the show missing the ball, and the led man running on to the wall while the thumb pulls him back. Gone through frame by frame.
- **Thumb refused** (`fives._hears`, `_runs_off`, `touch._meet`, `_under_it`): a man a pass is meant for listened to the ball only. Now a thumb that is moved after the pass counts: he meets the ball on that side, or leaves it. `tools/turnback.gd`, 72 passes each: ran on more than 3 m 14 before, 7 now; furthest 16.3 m before, 5.3 m now.
- **Running from the ball:** under a high ball the held thumb led him away from where it lands. `tools/meets.gd`: lobs received 7 of 12 before, 12 of 12 now.
- **Back pass into the own goal** (`keeper._foot`, `fives._feet`): the keeper left the ball alone. Passes he secures 10 of 40 before, 57 of 60 now; of balls that merely roll at him 47 of 60, 5 of 60 go in. `tools/back.gd`.
- **Own goals:** the nearest man of the other side shouted as the scorer, was named by the announcer and was credited in the manager's book. Now nobody is.
- **Overhead kick and hard shot of the show:** boot to the middle of the ball 0.49 and 0.34 m before, 0.13 and 0.20 m now (the ball's radius is 0.11). `tools/tricks.gd`, and looked at in pictures.
- **Standing still at the first goal:** six shader programs were built in the middle of play. They are built behind the curtain now: none left in play. Turning the sun's shadow off on a slow phone built 20, now 3. Changing the picture's scale still builds 19 in the test, which starts at scale 1.0; the phone starts at 0.62.
- **Work per picture:** the ball's way ahead is remembered (`ball.flight`, `tools/road.gd`: 0 of 9000 differ): 2.34 to 2.06 ms on average here.
- **Bodies:** two who run at each other are pushed apart as quickly as they run.
- Ball out of the picture or under a button at the lines: not found in this version (14,816 moments in the shape of a phone).
- Check `lazy` changed: six matches instead of two, limit 22 instead of 18. With two matches the result swung from 13 to 19 by chance; over six matches 0.72.0 gives 18.3 and this version 19.3, so pressing is no better and not clearly worse.
- Not known from here: frame rate and the length of any stop on the phone.
- Next: the event ledger (S1 to S7), then C1 to C4.

## 2 January 2027: 0.72.0, a calmer match (P5)
- Owner: "the speed does not look like normal speed, our game feels very busy". Found: time runs true (`pace_` 1.00 at every picture rate); the men ran 157 to 208 m a minute and sprinted 5 to 15 % of the time, about twice the walking a match should have.
- Changed in `fives.gd`: a man already near his place walks or trots to it; the presser runs at a settled ball and sprints only after a loss or near his goal; the man on the ball jogs when he has time and bursts after winning it, near goal or when pressed. Full effort back towards the own goal is kept: without it too many were free there (a check caught it).
- Measured, game led by itself, 4 x 70 s: 149 m a minute, sprint 9 %, walk or stand 40 %. Passes arriving 89 % of 129 (before 76 %).
- The check `people` failed in rain (6 to 7 % of the men nearly lost, before 5): grey joggers on a wet green court. They are lighter under a grey sky (`man.gdshader`): 1 %.
- Next: the event ledger (S1 to S7), then C1 to C4.

## 2 January 2027: 0.71.0, the first phone report (P1 to P4)
- **Loading:** `scripts/curtain.gd`. KICK OFF shows a curtain at once; pictures are unpacked on the other cores from the match page on; court, shots of the show and studio are each drawn once behind it; clock and sound start only when pictures come evenly, or after 4 s. Title and wipes run on the match's clock.
- **Loading, measured** with the packed pictures, no screen, fast processor: behind the curtain 0.94 s, longest stop 0.74 s; with the men and the ground made while the line-ups are read (`fives.ahead`) 0.30 to 0.41 s, longest stop 0.12 to 0.21 s. The line-ups page itself stops once for 0.3 to 0.5 s. A phone takes several times longer.
- **Running:** a man with his side on the ball keeps to a run for 1.1 s (`fives._sticks`). Tried and dropped: holding both teams within 12 m of the ball (passes arriving fell from 79 to 68 %, no fewer odd runs), and the same commitment for defenders (marking got worse).
- **Bodies:** `fives._apart`, `_bump`, `_round_them`: room from hips and chest, pace lost by weight and strength, a stumble, steering round each other.
- **Ball:** street bounce, drag, low flight, boards.
- Passes arriving 76 % (before 79 %, samples of about 140: no clear difference).
- Checks added: `curtain`, `bodies1/2`, bounce in `spin`; `rush` has a third seed because 12 cases swung by chance; `people` looks at nine moments instead of three. Limits unchanged. `spin` now works out the landing point between two ticks.
- Not known from here: loading time and frame rate on the phone.
- Next: the event ledger (S1 to S7), then C1 to C4.

## 2 January 2027: Phase 0, audit
- No game code changed. Read, run and measured: see `docs/audit/`.
- Reproduced: score above report (S1, S2), wrong scorer (S3, S4), cards, injuries and changes on the wrong man (C1 to C4).
- Found a whole football world in `game/` that the live game does not use.
- First report from a phone: slow loading with the broadcast out of step, aimless running, men passing through each other, poor ball physics (P1 to P4). These go first.
- Next: P1 to P4, then the event ledger.
