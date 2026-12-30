# Match engine

`src/` is the match engine of [Google Research Football](https://github.com/google-research/football) 2.10.2 (Gameplay Football by Bastiaan Konings Schuiling). The original engine is public domain (`LICENSE-original-engine.txt`), Google's changes are Apache 2.0 (`LICENSE-Apache-2.0.txt`). Its animation and player data are packed by `pack.py` into `game/assets/match.bin`.

`bridge/` (the interface to Godot, body mapping, measuring program) and `stubs/` (small stand-ins for the parts of SDL and Boost it used) are ours, apart from `bridge/gdextension_interface.h`, which is Godot's (MIT).

Changed in `src/`:

- Drawing, windows and Python are gone; files are read from one bundle in memory; Boost threads, signals and file system calls are replaced by the C++ standard library.
- Pitch 105 x 68 m instead of 110 x 72 m, goals moved to match.
- Teams, heights and 22 abilities per player come from the game (`data/teamdata`, `data/playerdata`).
- A kick can be asked for when the finger lifts, with its weight (`humancontroller.hpp`).
- Live matches: play goes on during the pause before a restart, a goal is celebrated for six seconds, and chance is not reset at every set piece (`referee.cpp`, `match.cpp`).
- The keeper dives at a hard ball flying at his goal even if a team mate touched it last (`playercontroller.cpp`).
- Switch gives you another man on every press, a third one if it crosses an automatic switch, and your choice holds for 1.2 seconds (`team.cpp`, `bridge/match_api.cpp`).
- Your man listens to the stick wherever the ball is, and a pass or shot may cut short the end of a touch. A throw-in winds up over the head; men get up slowly from the ground (`humanoid.cpp`).
- Your man can play a pass or shot 0.3 s after his last touch instead of 0.6 s, so he kicks out of a turn (`humanoid.cpp`).
- Two step-overs on request: your man slows, follows the path of a recorded footballer while the ball rolls between his feet, then pushes off to one side; opponents within 4 m may fall for it and stand still for a moment (`bridge/match_api.cpp`, `humancontroller.cpp`, `elizacontroller.cpp`, `gamedefines.hpp`).
- The man a pass is meant for runs to it; volleys, a flick-up and pass weight (`humancontroller.cpp`, `humanoid.cpp`).
- A light bump no longer takes back a pass or shot you have asked for while the ball is at your man's feet, and he can kick his way out of a light stumble (`match.cpp`, `humanoid.cpp`).
- Penalties by Law 14: the keeper stays on his line until the kick; everyone else stays outside the area, behind the mark and 9.15 m away. You choose where your keeper dives, the other keeper has to guess, and a right guess can stop the ball (`mentalimage.cpp`, `gamedefines.hpp`, `elizacontroller.cpp`, `bridge/match_api.cpp`). He remembers your last kicks, and a low straight ball can hit his trailing legs.
- Opponents keep 9.15 m from kick-offs, free kicks and corners, 2 m from a throw-in and out of the area at a goal kick; nobody is offside straight from a goal kick (`bridge/match_api.cpp`, `referee.cpp`).
- Formation posts, a substitution and a set piece can be asked for from the game (`player.cpp`, `referee.cpp`, `bridge/`).

Build: `NDK=/path/to/android-ndk sh engine/build.sh`. Data: `python3 engine/pack.py <engine data folder> match.bin && gzip -9 match.bin`.

## Laws and balance (0.9.9)
- `referee.cpp`: fouls for standing challenges judged by closing speed, direction and tackling (Law 12); cards for stopping an obvious chance or a promising attack; no fixed half-time, the game calls halves, added time and extra time itself.
- `match_api.cpp`: a keeper who holds the ball eight seconds gives a corner (Law 12); in a shoot-out everybody else waits in the centre circle and the game names the taker (Law 10), and nobody is offside (`referee.cpp`).
- `match.cpp`: fewer stumbles from shoulder contact; half-time restores a little stamina, not all of it.
- `playerbase.cpp`: a wider spread of top speeds.
- `humanoid.cpp`: a keeper at full stretch turns the ball round the post; handling decides whether he holds it; challenges near the touchline put the ball out.
- `elizacontroller.cpp`, `playercontroller.cpp`: crosses from wide, shots from distance, more sliding tackles, passers who watch the offside line, clearances towards the touchline.
- `AIfunctions.cpp`: of two targets in the same direction the player's pass prefers the one with an open lane.
- One man under the thumbs for a whole match (`match_only`, `bola_one_man`): the others play the ball, dribble, pass, shoot and slide by themselves.
- A team-mate gives him the ball when he calls for it (`M_CALL`, `bola_called`).

## Laws (0.10.0)
- `referee.cpp`: the man who takes a kick or a throw may not play the ball twice (Laws 8, 13 to 17); a kick-off waits for its taker like any other kick, so it is passed first time.
- `match.cpp`: no goal straight from a throw-in, nor into a side's own goal from its own restart; it becomes a goal kick or a corner.

## Kick-off (0.11.0)
- `bridge/match_api.cpp` `KickOffWaits`: until the ball is kicked everybody but the taker stays in his own half and the other side stays out of the circle (Law 8). The other side also holds off until the pass reaches a second player, or for 2.5 seconds at most: this part is our own rule, not the Law's.

## Passing and running (0.11.1)
- `teamAIcontroller.cpp`: the side without the kick-off starts outside the circle instead of running out of it.
- `elizacontroller.cpp` `GetLazyVelocity`: men away from the ball stand and jog more, sprint less.
- `elizacontroller.cpp` passing: a pass that arrives counts for more, high balls for less, the men at the back also play sideways and back, and clear it only with an opponent close.

## Passing, marking and headers (0.13.0)
- `teamAIcontroller.cpp`, `playercontroller.cpp`: five opponents are marked, not three, and the marker stands goal side of his man, tighter the nearer the goal.
- `elizacontroller.cpp`: more passes and an earlier decision to pass; opponents back away from a keeper who holds the ball; the side that let in a goal turns and walks back.
- `player.cpp`, `humanoid.cpp`: a ball at head height counts as within reach, and passes, clearances and challenges go up for it (it used to have to drop below 1.5 m first).
- `referee.cpp`: the wait before a restart depends on the kind of restart, the score and the time left.

## Playing in goal (0.14.0)
- `team.cpp`, `bridge/match_api.cpp`: the thumbs can hold the goalkeeper for a whole match, with a dive to a side that has to be timed.

## Weight, passing and the keeper (0.15.0)
- `humanoidbase.cpp`: how fast a man can change his speed is limited, so he leans into a run and out of it: about a third of the old limit while he runs, seven tenths when he plays the ball or goes to meet it. Keepers, slides and falls are as before.
- `AIfunctions.cpp`: the thumb's pass picks the man by the direction first, then by whether anyone can cut the ball out, and is played to where he gets it first. `humanoid.cpp`, `gamedefines.hpp`: its weight follows from the distance. Keepers keep the original choice.
- `humancontroller.cpp`: a dive called while the shot is on its way counts until the ball is there; a stick held the right way makes the keeper shuffle across square to the ball.
- `elizacontroller.cpp`: the computer's men take a half chance they used to pass up, and think of a shot from range more often: with weight they no longer shake a defender off in one step, and their shots had fallen by a third.

## Through balls (0.15.1)
- `AIfunctions.cpp`, `humanoid.cpp`: the thumb's through ball settles the place, the weight of the kick and the runner's arrival together. He has to turn and get up to speed first, the ball slows on the grass as it really does in this engine, men in an offside place are avoided, and with no room ahead it is played into his stride. 82 of 100 reach a team-mate in the measuring program instead of 64.
