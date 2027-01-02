# Development log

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
