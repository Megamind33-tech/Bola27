# Critical bugs (Phase 0)

"Reproduced" = made to happen in the running game code by a test script. "Read" = seen in the code only. "Reported" = seen by the owner on a phone.

| # | Fault | Evidence | Cause | Phase |
|---|---|---|---|---|
| P1 | Loading is slow; the broadcast starts before there is a picture, the match starts under it | Cause found: everything loaded in one frozen picture, drums and title started during it, and the graphics ran on a slower clock than the match below 20 pictures a second | Fixed in 0.71.0: `curtain.gd`, one clock. Checked with `tools/curtain.gd` at 60 and 10 pictures a second. Not confirmed on a phone | 1, first |
| P2 | Men run without aim, away from ball and position, to the boards | Partly. 14 to 19 % of running went away from the man's own target, which jumped over 3 m about 45 times a minute. No single moment like the one reported was reproduced | Improved in 0.71.0: 11 to 14 %, 32 to 41 jumps; the led man no longer runs off without the thumb. Open until seen on the phone | 1, first |
| P3 | Players pass through each other | Reproduced: up to 25 cm deep, 3.05 s in 90 s of play, without losing pace | Fixed in 0.71.0: 0.50 s in the same 90 s (`tools/bodies.gd`). Sliding tackles still overlap | 1, first |
| P4 | Ball physics still poor | Reproduced in part: street games used the low futsal ball (50 cm back up from 2 m); under 12 cm off the ground the ball was braked as if it rolled; one air drag for all speeds | Fixed in 0.71.0: 85 cm on the street, free flight to 3 cm, drag by speed, boards take pace and spin. Open until seen on the phone | 1, first |
| P5 | The match feels too fast and busy | The clock runs true; the men ran 157 to 208 m a minute and hardly walked | Calmer in 0.72.0: 149 m a minute, 40 % walking or standing, 89 % of passes arrive. Open until felt on the phone | 1, first |
| P6 | The led man runs on to the wall although the thumb pulls him back | Reproduced: up to 16 m the wrong way | Improved in 0.73.0: 5.3 m at most, over 3 m in 7 of 72 (before 14). Open until felt on the phone | 1, first |
| P7 | A man runs from a high ball to the boards | Reproduced: 5 of 12 lobs not received | Fixed in 0.73.0: 12 of 12 | 1, first |
| P8 | A pass back to the keeper rolls into the goal | Reproduced: 10 of 40 secured | Fixed in 0.73.0 for passes: 57 of 60. Loose balls that roll at him: 5 of 60 still go in | 1, first |
| P9 | An own goal is given to a man who did not touch it (voice, screen, manager's book) | Reproduced | Fixed in 0.73.0 | 1, first |
| P10 | The overhead kick of the show misses the ball | Reproduced: 0.49 m from the ball | Fixed in 0.73.0: 0.13 m | 1, first |
| P11 | The picture stands still at the first goal | Cause found: six shader programs built in play | Fixed in 0.73.0: none in play. Not confirmed on a phone | 1, first |
| P12 | Slow passes that the receiver does not come to meet | Seen in the recording (66 to 69 s) | He ran past the meeting place and away from the ball. **Fixed in 0.74.1** (`tools/slow.gd`) | 1 |
| S1 | Full-time score higher than the goals in the report | Reproduced 30 of 30 | Career man sent off or hurt: the rest is drawn by lot into `score` only (`fives._without_him`). **Fixed in 0.74.0:** goals have scorers from the ledger | 1 |
| S2 | The same when he comes on at half-time | Reproduced 40 of 40 (3-3, no goal listed) | `fives.start` sets the score, no goals written. **Fixed in 0.74.0:** the same | 1 |
| S3 | Goal given to a man who never touched it | Reproduced | Nobody has kicked since a keeper held it: the nearest man of that side is named. **Fixed in 0.74.0:** the last who touched it is named, never the nearest | 1 |
| S4 | Deflections: a shot or clearance that goes in off another man | Reproduced: a clearance off our man became an own goal of the man who cleared | `_kicker` is the last who kicked, not who touched; no rule for deflections. **Fixed in 0.74.0:** rule in `fives.author` | 1 |
| S5 | Goals, assists and nth goals are matched by name, not by identity | Read | no player IDs. **Fixed in 0.74.0:** by identity within a match; **0.75.0:** and over the whole world | 1, 2 |
| S6 | Giving up books another result than the one shown | Read | `give_up` writes at least three goals down. **Fixed in 0.74.0:** books and says what it shows | 1 |
| S7 | Studio card shows four scorers a side at most | Read | `board.gd` cuts the list. **Fixed in 0.74.0:** all scorers, smaller if many | 1 |
| C1 | A card stays with the shirt: the substitute counts as booked | Reproduced 3 of 3 | `fit.cards` is keyed by body; `manager.field` does not clear it. **Fixed in 0.74.0:** by man, not by body | 1 |
| C2 | The healthy substitute is entered as injured, the injured man is free to play | Reproduced 3 of 3 with the state set by hand | `fit.change` reads the face after the change. **Fixed in 0.74.0:** the hurt man is remembered by face | 1 |
| C3 | A change takes long: 2 to 46 s, one of nine not within 50 s (a half is 150 s) | Reproduced | waits for a keeper to hold the ball or a kick-off. **Fixed in 0.74.0:** after 5 to 9 s also in midfield | 1 |
| C4 | A man who was taken off gets no match and learns nothing | Reproduced | `manager.played` looks only at the last four. **Fixed in 0.74.0:** everybody who was on the court, by his share of it | 1 |
| C5 | A man hurt or sent off on the street is never replaced outside the player career; the wind of a club's men is not carried over | Reproduced; found with the ledger | `else` bound to the inner `if`. **Fixed in 0.74.0** (`tools/traps.py`) | 1 |
| W1 | Old world: goals in tables 17,800, credited to scorers 6,500 to 7,000 | Reproduced, all 20 leagues | clubs without men score without scorers; leavers take goals along. **Fixed in 0.75.0** in the world of `training/` (`tools/universe.gd`); `game/` is left as it is | 2 |
| W2 | Walking away from a match: neither the match nor the goals until then are in the career's own book | Reproduced with `tools/globe.gd` | `give_up` only booked the table. **Fixed in 0.75.0** | 2 |

Checked and right: ten ordinary goals in one match gave ledger 10, score 5-5, all names. In one hour of simulated play (32 goals) score and list never differed; 4 goals had another last touch than the man named.

"Ten goals reported as eight" is most likely S1 or S2. It could not be tied to the owner's own match, whose record we do not have.

What is missing rather than broken: injuries have only a length (1 to 3 matches), no type, no risk of it coming back; no advantage, handball, offside, appeals or video review in `training/`.
