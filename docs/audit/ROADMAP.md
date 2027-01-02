# Feature inventory, risks and proposed order (Phase 0)

## Inventory and status register

States: Not started, In discovery, In development, Implemented, Testing, Passed, Blocked. "Passed" only with a check that runs in `tools/check.sh`. "Old" = exists in `game/`, not in the live game.

| Area | Live game | Status |
|---|---|---|
| Movement, feet, turns | full | Testing (owner reports aimless runs, men through each other) |
| Ball flight, pass, shot, keeper | full | Testing (owner reports poor ball physics) |
| Loading and broadcast in step | present | Testing (owner reports faults) |
| Clock, halves, golden goal | 2 x 150 s | Implemented |
| Event ledger | `ledger.gd`, one for each match | Testing (checks in `check.sh`) |
| Substitutions | owner's club and injuries | Testing |
| Injuries | length only | Implemented, thin |
| Cards, bans | yellow, red, bans, man short in futsal | Testing |
| Offside, advantage, handball, video review | none; offside Old | Not started |
| Skills | tricks, special shots, traits | Implemented, few |
| Leagues | 6 x 6 on the street, played; 20 leagues of 15 countries beside them, simulated | Passed (`tools/universe.gd`); playing in the 20 is Phase 4 |
| Cups, continental, world, qualifiers | 4 cups, 5 country contests | Implemented; 16 cups of clubs simulated: Passed; countries Old |
| Calendar, windows, contracts, loans | among the simulated clubs | Passed there; not yet for the owner's two careers |
| Player career, country call-up | yes | Implemented |
| Owner career | yes, own world | Implemented; coach, founder Old |
| One shared world with IDs | `universe.gd`, `globe.gd` | Passed (ten seasons, save and load; both careers write into it); on a phone: Testing |
| Profiles | pages, every man and club of the world | Implemented, plain |
| Face and body making | choice of faces, builds | Implemented, shallow |
| Stadiums | 2 big places, 5 courts | Implemented; 116 grounds Old |
| Ceremony, lift, studio, press | yes | Implemented |
| Commentary | open voices, names | Implemented |
| Live events, network | none | Not started |

## Risks

| Risk | Weight | Answer |
|---|---|---|
| The size of the whole: many months of work | high | phases, each playable and tested; nothing half-built is kept |
| Two games drift on | high | decide now: `training/` is the game, `game/` is the quarry |
| `fives` and `runner` touch everything | high | checks before and after, one commit for each step |
| Phone speed with more men and bigger grounds | high | measure on the owner's phone at each gate |
| Real names, badges, tournaments, faces | high | own names; real structures only. The names in `game/data/clubs.json` come from open data with changes and must be checked before use |
| Old saves | medium | version number in the save, conversion, a copy kept |
| Faces like EA's | medium | MetaHuman on a PC, or bought scans; cannot be done here |
| Running costs (voices, servers) | medium | files made beforehand; live events last |

## Proposed order

| Phase | Content | Done when |
|---|---|---|
| 1 Stability | P1 to P4; then one event ledger with IDs from which score, report, statistics, commentary and careers are read; C1 to C4; S1 to S7 | each fault has a check; 500 simulated matches with score = ledger = report = career |
| 2 World | bring `world.gd` into `training/` as the one database with IDs; men for all clubs; old saves converted | ten seasons simulated, no contradiction, save and load the same |
| 3 Competitions | divisions, cups, super cups, six confederations, qualifiers, from data files; season from 30 June | every format finishes, tables add up |
| 4 Careers | player and manager in the same world; contracts, windows, staged transfers, loans, staff, youth, board | a made player can be bought by a manager |
| 5 Match | more men a side up to eleven, offside and the other laws, skills, injuries with types, advantage, video review | the same checks with 22 men, phone speed holds |
| 6 Grounds and looks | own grounds, making a man, faces | each club knows its ground |
| 7 Broadcast | build-up, half-time, ceremonies, news from real events, voices | no line without an event |
| 8 Live events | separate from offline | game whole without it |
| 9 Release | everything again, phones, rights | |

Each phase ends with a report, the checks, a speed measurement and an APK.

## Decisions for the owner

1. `training/` stays the game; the world of `game/` is brought into it. Recommended.
2. Small-sided until Phase 5, then up to eleven. Recommended, because the world does not depend on the number of men.
3. Own names for all competitions and clubs. Recommended; real ones need licences.
