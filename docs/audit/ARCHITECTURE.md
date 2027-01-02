# Architecture and dependency map (Phase 0, 2 January 2027, version 0.70.0)

Godot 4.8 stable, Compatibility renderer (OpenGL ES 3), GDScript plus one small C++ library for the body. No plug-ins.

## The repository holds two games

| | `training/` (the live game, the APK) | `game/` + `engine/` (older, untouched since 30 December 2026) |
|---|---|---|
| Match | 3 outfield men and a keeper a side, 50 x 26 m, own physics and AI | 11 a side, 105 x 68 m, C++ engine (Gameplay Football) |
| Laws | street or futsal: kick-ins, corners, free kicks, penalties, cards, short-handed | offside, throw-ins, corners, free kicks, penalties, cards, added time, extra time, shoot-out, 5 changes in 3 stoppages |
| World | 36 clubs of 4 men, 6 leagues of 6, 32 countries | 474 clubs (116 with full squads, the rest get men when needed), 15 countries with leagues, 5 of them with two divisions, 38 to 39 competitions, 121 to 169 national teams |
| Careers | one player, one owner, separate from each other | coach, owner, founder, player in one shared world |
| Calendar, contracts, windows, loans, bids | none | all present, day by day |
| Look | better bodies, faces, feet, ball, keeper, broadcast | plainer |

**Main finding: what the directive asks for in sections 3 to 7 exists in large part in `game/scripts/world.gd` and `career.gd`, but the live game does not use it.** It should be brought over and repaired, not written a third time.

## How `training/` hangs together

```
main.gd (one scene, built in code)
 |- fives.gd      match, score, AI, stats ------- futsal.gd (laws)  fit.gd (wind, injuries, cards, changes)
 |   |- runner / mover / touch / keeper / men     bodies, ball at feet, kicks, saves (native/body.cpp)
 |   |- ball / goal / flesh / contact             flight, net, ball against body
 |   '- tale.gd   what happened: goals, shots, cards, hurt
 |- shown after:  hud, board, show, replay, lift, led, air, calls, spoken
 |- contests:     league | cup | worldcup | career (+ duty) | manager   <- season <- pyramid, clubs, nations
 |- menus:        menu, pages, studio, desk, ui
 '- places:       place, town, hall, fans, folk, tunnel, weather, cars, trade
saved: league.cfg (one file, sections by contest), player.cfg, last.txt
```

Scripts by how many others lean on them: runner 29, club 21, fives 20, pic 19, ball 18, kit 16, ui 14, league 14, season 13. 51 of 85 scripts sit in a circle of references; `fives` uses 34 others. A change to `fives` or `runner` can reach almost everything, which is why `tools/check.sh` runs after every step.

## The world (since 0.75.0)

```
universe.gd   clubs, men, competitions, matches, calendar, market; no pictures, no nodes; world.sav
globe.gd      the thread it runs in; notes from the careers to it; who plays for a street club or a country
atlas.gd      its pages
```
Look at `globe.u` only while `globe.idle()`. On the court use `Globe.now` (names, heads, numbers of the fours), which is always there. Write into the world only with a note.

## Where one fact is kept several times

| Fact | Kept in |
|---|---|
| A goal | `sides[].score`, `tale.goals`, `tally.goals`, `manager.goals`, career and country totals |
| A card | `fit.cards` (by body), `futsal`, `tale.cards`, `fit.book` |
| Shots, passes, saves | `fives.stats`, `tally`, `did`, `tale.shots` |
| A player | `Clubs.ALL` (names only), `Club`, `Career`, `Manager.squad`, `Nations`: five lists that do not know each other |

Score is read or written in 8 scripts, `stats` in 6, `tale` in 7. This is the root of the scoring faults, see BUGS.md.
