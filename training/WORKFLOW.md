
## The broadcast picture, measured beside PES 2021 (0.21.0)
Same screen size, same kind of moment. Average colour of the grass: PES 95/125/22, before 110/145/47, now 91/122/19; its fine grain 1.13, before 3.02, now 1.28.
- [x] Crowd squashed into streaks and nearly all blue -> people drawn upright to the camera, mixed clothes
- [x] Lime grass with loud grain -> olive, calm grain, light falling off to the corners
- [x] Hard black shadows, the net throwing one like a solid sheet -> softer, shorter; the net throws none
- [x] Kits like poster paint -> deeper cloth colours
- [ ] Between boards and stand: banners, rail, stewards, photographers, ball boys, dugouts, a tunnel
- [ ] Corner of the stand still smears; stairs too plain
- [ ] Night light with four faint shadows a man; score line like television's
- [ ] Reading of a whole match on the phone

### Verdict, 30 pictures in a row of one runner and one stand, beside PES 2021 (do these next, in this order)
- [x] STAND (0.22.0): 96 photographed people from Rocketbox (art/fans.py), each an upright picture turning to the camera with his own lot, place and height; rows overlap; rail, banners, stewards, photographers. About 4% more drawing. Open: assistant referee, dugouts.
- [x] RUNNER (0.22.0): legs passed before and are untouched. Upper body measured against the recorded runner ours was made from (CMU 09_01 to 09_08, tools/stride.gd): shoulders against hips real 18-24 degrees, ours was 12, now 25 at a run and 28 at a sprint; chest up and down real 5-7, ours was 3, now 5; lean with the ball 21-22, now 18. Elbows now pass the ribs to the front.
- [x] MEN OFF THE BALL (0.23.0): share of time still/walk/jog/run/sprint in PES (1820 frames, 3 scenes) 1-8/20-31/29-36/15-26/9-21 %, ours was 8-13/15-18/47-53/14-21/3-9, now 0-4/17-28/35-45/21-24/11-20 (tools/pace.py on the csv of brain.gd). Four gears instead of one trot; backing off with eyes on the ball; ready stance with the weight going from foot to foot; men move at stoppages; a stroll starts as a stroll; they turn as they step off; heads follow the ball at television distance. Open: PES men swing their arms wider at a run; still jog a little more than PES; the PES scenes had nobody standing or backing off to compare with.
- [x] MAP (0.24.0): the camera follows further to the near side, the map fades when the ball, its owner or the thrower is under it; near-side banners and stewards are not drawn from behind.
- [x] TACKLING (0.24.0, tools/tackles.gd, 8 matches): tackles won 36 -> 51 %, ball then kept by the winner's side 28 -> 54 %, men standing inside a man on the ground 6 times in 50 tackles -> 1 in 102. Nobody goes in when the pass is already leaving; the leg follows the ball; the winner is off after it at once, the beaten man is wrong-footed; men on the ground are hopped over or gone round. Open: no PES tackle at close range on film to compare with; after a won tackle a team mate, not the winner, often takes the ball.
- [x] RECEIVING (0.25.0, tools/takes.gd, 16 matches): measured against new PES film at 60 pictures a second. PES: with nobody near he slows, sets himself wide and low, half turned, kills it, then goes. Ours ran at every ball and knocked it on. Now a free man (5 m) sets himself 28 times in 69 (was 3 in 66) and keeps it 38 times in 43; when pressed, the first touch goes away from the nearest opponent instead of straight on. Ball kept after 1.5 s: 78 % (was 79 %, within chance).
- [ ] Receiving, still open: PES sits deeper into it (needs a recorded movement); one in three who set himself still shuffles round on the spot for half a second; free men still take many balls on the run.
- [ ] PES tackles in play are now on film (defending tutorial, Internet Archive): judge ours against them.
- [x] THE GOALKEEPER (0.26.0, tools/saves.gd: shots at the keeper from everywhere, inside a match). PES: he stops and sets himself as the shooter draws back his leg, sits low with his hands in front of his knees, takes a step, then goes at full stretch. Ours was still running at half of the shots, stood nearly upright, went for wide high balls with a standing hop, and stayed on all fours for 2.3 s. Now: set at 42 of 44; the low stance; a dive also for high balls (up to half a metre higher); up again in 1.4 to 1.7 s unless he holds the ball. Saves 43 of 69 before, 46 of 63 after; on the fresh half 25 of 37 and 22 of 31, so about the same there, but 8 held instead of 4. Also fixed: an error when the game stopped a keeper who had been stopped already.
- [ ] Keeper, still open: gloves and long sleeves; whole matches bring very few shots on goal (1 in 200 s of play), too few to judge him there; crosses and one-on-ones not yet held against PES.
- [ ] Same test still to do on: sharp turns with the ball.

## Reference film (Internet Archive; for measuring only, never committed)
- PES 2021: youtube-Mc_N-i5IrE4, youtube-BaqnVfiN29E, youtube--9B9Bsh_lzM, youtube-5-25oz_990g, youtube-tDLFMd_GXL4, pes-2021-gameplay, bestfreekickpes21 (free kicks, celebrations), trailerfifa21epes21 (trailer, close-ups).
- PES 2020 (2021 was sold as its season update): youtube-kGsj0XS03qA (matches, 720p at 60 a second: the best for movement), pes-2020_202204 (720p matches), highlights-final-esports-world-championship-pes-2020-udi-japan-vs-hasan-pajani (tutorials on receiving, defending, dribbling, passing), ayo-main-pes-2020-sambil-ngobrol (matches, goals).
