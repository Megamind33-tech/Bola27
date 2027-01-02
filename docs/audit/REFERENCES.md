# References and tools (Phase 0, opened 2 January 2027)

Nothing is copied from these: no assets, marks, layouts, names or texts.

## Opened and read

| Reference | What we take from it | What follows for us |
|---|---|---|
| [FIFA 14 manual, PlayStation 2](https://eaassets-a.akamaihd.net/eahelp/manuals/fifa-14-manuals_Sony%20Playstation%202.pdf) (controls, defending and set pieces; not every page) | 21 skill moves split into standing and jogging; only skilled men can do the hard ones; first touch, shielding, jockey, call a second defender; kick aim, spin, wall | skills by pace, tied to an attribute; defending keys |
| [EA: which mode](https://www.ea.com/games/ea-sports-fc/fc-27/news/which-fc27-mode-is-right-for-you) (first part) | modes and their purpose; lessons and skill games | small offline modes before live events |
| [EA: career deep dive](https://www.ea.com/games/ea-sports-fc/fc-27/news/pitch-notes-fc27-career-mode-deep-dive) (transfers to development) | transfers in stages; fee parts and clauses; clubs buy by philosophy; form, morale and fitness move the rating; growth profiles; light injuries that can get worse | model for Phase 4, in steps |
| [FM27: football world](https://www.footballmanager.com/fm27/features/deeper-more-immersive-world) (first half) | every club, competition and nation page shows past, present, next, key people | template for our profile pages |
| [ElevenLabs text to speech](https://elevenlabs.io/docs/overview/capabilities/text-to-speech) | models and languages; the voice library needs a paid plan | generate beforehand, store as files |

## Only the address answered, not studied

Godot [CPU](https://docs.godotengine.org/en/stable/tutorials/performance/cpu_optimization.html), [general optimisation](https://docs.godotengine.org/en/stable/tutorials/performance/general_optimization.html), [features](https://docs.godotengine.org/en/stable/about/list_of_features.html) (to be read before the performance work); CAF, AFC, CONMEBOL, Concacaf, OFC home pages (competition rules still to be read, Phase 3).

## Not available from here

uefa.com did not answer; fifa.com sends an empty page without a browser. Replacement: openfootball data for formats, and the browser in Phase 3. No videos were watched.

## Tools

"Here" = runs in this cloud environment. Only what is marked tried was tried.

| Tool | For | Licence and cost | Here / Godot 4.8 | Limits |
|---|---|---|---|---|
| Microsoft Rocketbox | bodies, in use | MIT, free ([source](https://github.com/microsoft/Microsoft-Rocketbox)) | yes / yes, tried | dated faces |
| [MetaHuman](https://www.metahuman.com/license) | faces close to EA quality | free under 1 million USD revenue; page says usable with any engine | needs Unreal Editor and a graphics chip, so not here | **best lead for faces**; must be made on a PC, thinned for phones; read full terms first |
| [MakeHuman / MPFB](https://static.makehumancommunity.org/about/license.html) | bodies, shape changes | tool GPL, core assets CC0 | yes / yes | less real; check add-ons singly |
| [SMPL-X](https://smpl-x.is.tue.mpg.de/modellicense.html), [AMASS](https://amass.is.tue.mpg.de/license.html) | bodies, motion | research only, commercial by contract | not used | **not allowed for a product** |
| Ubisoft LAFAN1 | motion | CC BY-NC-ND | not used | **not allowed** |
| CMU motion | motion | page did not answer | open | check before use |
| Mixamo | motion | page refused us | open | check before use |
| Blender | rigging, cloth, baking, in use | GPL, results are ours | yes / yes, tried | none |
| [Poly Haven](https://polyhaven.com/license), [ambientCG](https://docs.ambientcg.com/license/) | grounds, materials | CC0 | yes / yes | none |
| Kokoro-82M | voices, in use | Apache 2.0 | yes / yes, tried | flatter than ElevenLabs |
| [ElevenLabs](https://elevenlabs.io/pricing) | commentary | [commercial use on paid plans only](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform) | connected, not tried / plain files | costs credits; the page does not name games; terms to read before shipping |
| [openfootball](https://github.com/openfootball/football.json) | league shapes, dates | public domain | yes / yes | real club names: use structure only |
| [Wikidata](https://www.wikidata.org/wiki/Wikidata:Licensing) | countries, towns | CC0 | yes / yes | marks and persons stay protected |
| [OpenLigaDB](https://www.openligadb.de/lizenz) | results | ODbL, share-alike | not needed | obligations on the database |
| football-data.org, [StatsBomb open data](https://github.com/statsbomb/open-data) | results; match events for tuning | free tier, source must be named; StatsBomb speaks of research | not in the game | commercial terms not clear |
| gdUnit4 | tests | MIT | not tried | our own checks already run; no need now |

Live events need accounts, a server and money every month. They come last, and the game works without them.
