# Live commentary with ElevenLabs: plan (2 January 2027)

Step 1 is done (owner: "go ahead with the voice test"): three recordings, 349 credits each, 1,047 together, in `docs/voice/test/`. Steps 2 to 4 wait for the owner's yes to script 2.

**What is missing.** The studio, press room and the men's shouts already speak (open voices, free, 1,570 recordings). During the match nobody comments. That is the one thing worth paid credits.

**Chosen by the owner:** Mark is the commentator, Nathaniel speaks beside him. No whispering. Compare with real commentators first.

**Compared with real commentary**
| | Real | Our test | Done about it |
|---|---|---|---|
| Ordinary voice, men | 109 to 172 Hz | Mark 126, Nathaniel 120 | nothing, it fits |
| First shout at a goal, men on TV | 337 to 361 Hz on average; radio 365 to 393 | Mark 271, Nathaniel 250: flat | one long word, as high as it goes |
| The same when the *other* side scores | 246 to 289 Hz | where ours was | as above |
| Climb before a goal | one to two octaves | Mark 1.4 octaves from calm to "in behind" | kept: calm, confident, excited, shouting |
| Ten seconds after a goal on TV | half of it silence, about 20 syllables, first word held, then quick | all in one breath | first part, two seconds of crowd, second part |
| Goal calls | commentators avoid a signature call: it "sounded rehearsed" | fixed jokes | jokes out; 8 first parts go with 23 second parts |
| Beside the commentator | speaks after the event, says why | he also cheered | he explains, briefly |
| Penalty | nothing found in writing | whisper | owner's ear: ordinary voice, then silence |

Sources: J. Trouvain, "Between Excitement and Triumph: Live Football Commentaries in Radio vs. TV" (2011, read in full: 7 German commentators, 28 goal calls, World Cup 2010); J. Trouvain 2015 (summary only); MLSsoccer.com on goal calls; FourFourTwo on Barry Davies and silence. Our numbers: measured from the test recordings. Not compared: English commentators by measuring (no recording that we may use was at hand), and the wording only from general knowledge.

**What it costs.** One character is one credit. 40,000 a month, 1,047 used for the voice test.

| Step | What | Credits |
|---|---|---|
| 2a | Mark's shouted lines only (goals, post, great saves, penalty). Measured: the first shouts must average 330 Hz or more. Sent to the owner | about 870 |
| 2b | The rest of Mark, 152 lines, only after the owner's yes to 2a | about 6,000 |
| 3 | Nathaniel, 26 lines | about 1,550 |
| 4 | Kept back for lines that came out badly | at most 1,500 |
| | **Together, at most** | **9,920** |

**Step 2a, first part** (owner: "go ahead with Mark's 22 shouted lines"): the 8 goal shouts, 244 credits, `test/4-mark-goals.mp3`. The goal of 330 Hz was **not reached**: measured with a proper pitch tracker (WORLD) 281 Hz in the first shout, 228 to 275 in the others; the first test 263. He starts at 400 Hz like a real one and falls at once. The other 14 lines were not generated. `art/hold.py` makes the fall smaller, without credits: 336 in the first, 280 to 341 in the others. Whether it still sounds like a man is for the owner's ear. The pitches in the table above come from a simpler measure and are up to about 10 Hz too high for the test recordings.

**The owner listened: "It doesn't sound human."** Stretched words (GOOOOAL), single shouts one after the other and a pitch held by the computer are out; `art/hold.py` is removed. Mark is a radio presenter and not made for goals. Used so far: 1,291 credits. The 14 other shouted lines and everything after them wait.

**Next, 2b:** listen to the free samples of six commentators in the library, choose, then ONE passage that runs on like a real match, from quiet play to the goal, 345 credits. If it sounds human the whole script is written as such passages and cut apart; if not, no live commentary from ElevenLabs.

    [calmly] Patient, this. Side to side, looking for the gap... [excited] and now he's slipped it through! He's in here! He must score... [shouting] and he DOES! Oh, what a finish! The keeper had no chance! [pause] [calmly] So. Just him and the goalkeeper now. He waits for the whistle... [excited] up he comes... [shouting] SAVED! Oh, what a save!

**2b done.** Owner chose Nathaniel for the match and Mark beside him ("Nathaniel and mark"). To keep to the 345 credits both share one passage: Nathaniel up to the goal (203, `test/5-nathaniel-match.mp3`), Mark on it (138, `test/6-mark-beside.mp3`); the penalty was left out. Measured: 144 Hz calm, 243 "slipped it through", 275 at the goal: a steady climb, still below the 337 and more of the commentators in the study. Used in all: 1,632 credits. The owner's ear decides; script 2 has the two men the other way round and is written anew as passages only after their yes.

**How nothing is wasted**
- The script (`SCRIPT.txt`) is fixed before step 2. Changing a word afterwards costs again.
- Lines spoken in the same manner are generated together in groups and cut apart here, so the direction ("shouting") is paid once.
- One take each. Only a line that is wrong is made again, never a whole group.
- Every recording is stored in the project. The game never calls ElevenLabs, so players cost nothing and it works offline.
- No music, no sound effects, no pictures from these credits. The ball, net and post sounds are free recordings (CC0).

**In the game**
- A line is chosen only from what the match has really booked (one ledger of events). He names no player and no club, so he cannot name the wrong one. The score is said only from the booked score.
- A goal or a save interrupts quiet talk; the same line does not come again until the others of its kind have been used; at least some seconds of silence between quiet lines.
- COMMENTARY on/off and loudness in the settings. Check: a thousand simulated events, no line that does not fit what happened.

**Later, only if wanted:** surnames (the game has many; about 10 credits each), other languages.

**Terms** (read 2 January 2027: Terms of Service dated 9 October 2026, the first two thirds word for word; Voice Library Addendum dated 21 December 2026, whole): a paying user may use what is made commercially and outside the service; what was made before a voice is withdrawn stays usable. Nothing found against games and no duty to name the voice. Not seen: the help page, the Prohibited Use Policy, and any limit shown only on a voice's own page; nothing says expressly that it holds for a sold game after the subscription has ended. To be asked at ElevenLabs before the game is sold.
