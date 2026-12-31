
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
- [ ] Same test still to do on: receiving, the goalkeeper; sharp turns with the ball.
