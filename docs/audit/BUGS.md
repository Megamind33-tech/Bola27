# Critical bugs (Phase 0)

"Reproduced" = made to happen in the running game code by a test script. "Read" = seen in the code only. "Reported" = seen by the owner on a phone.

| # | Fault | Evidence | Cause | Phase |
|---|---|---|---|---|
| P1 | Loading is slow; the broadcast starts before there is a picture, the match starts under it | Reported | being worked on | 1, first |
| P2 | Men run without aim, away from ball and position, to the boards | Reported | being worked on | 1, first |
| P3 | Players pass through each other | Reported | being worked on | 1, first |
| P4 | Ball physics still poor | Reported | being worked on | 1, first |
| S1 | Full-time score higher than the goals in the report | Reproduced 30 of 30 | Career man sent off or hurt: the rest is drawn by lot into `score` only (`fives._without_him`) | 1 |
| S2 | The same when he comes on at half-time | Reproduced 40 of 40 (3-3, no goal listed) | `fives.start` sets the score, no goals written | 1 |
| S3 | Goal given to a man who never touched it | Reproduced | Nobody has kicked since a keeper held it: the nearest man of that side is named | 1 |
| S4 | Deflections: a shot or clearance that goes in off another man | Reproduced: a clearance off our man became an own goal of the man who cleared | `_kicker` is the last who kicked, not who touched; no rule for deflections | 1 |
| S5 | Goals, assists and nth goals are matched by name, not by identity | Read | no player IDs | 1, 2 |
| S6 | Giving up books another result than the one shown | Read | `give_up` writes at least three goals down | 1 |
| S7 | Studio card shows four scorers a side at most | Read | `board.gd` cuts the list | 1 |
| C1 | A card stays with the shirt: the substitute counts as booked | Reproduced 3 of 3 | `fit.cards` is keyed by body; `manager.field` does not clear it | 1 |
| C2 | The healthy substitute is entered as injured, the injured man is free to play | Reproduced 3 of 3 with the state set by hand | `fit.change` reads the face after the change | 1 |
| C3 | A change takes long: 2 to 46 s, one of nine not within 50 s (a half is 150 s) | Reproduced | waits for a keeper to hold the ball or a kick-off | 1 |
| C4 | A man who was taken off gets no match and learns nothing | Reproduced | `manager.played` looks only at the last four | 1 |
| W1 | Old world: goals in tables 17,800, credited to scorers 6,500 to 7,000 | Reproduced, all 20 leagues | clubs without men score without scorers; leavers take goals along | 2 |

Checked and right: ten ordinary goals in one match gave ledger 10, score 5-5, all names. In one hour of simulated play (32 goals) score and list never differed; 4 goals had another last touch than the man named.

"Ten goals reported as eight" is most likely S1 or S2. It could not be tied to the owner's own match, whose record we do not have.

What is missing rather than broken: injuries have only a length (1 to 3 matches), no type, no risk of it coming back; no advantage, handball, offside, appeals or video review in `training/`.
