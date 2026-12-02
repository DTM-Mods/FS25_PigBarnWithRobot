# Specs

What this mod must do, as numbered requirements. The offline tests in `tests/` name the IDs they check;
`spec_coverage.py` lists the requirements no test covers (DTM-Mods/.github, `ci/README.md`, section "Specs").
Run everything with `python tests/run_all.py` from the mod's root.

New work starts here: change the spec first, then the code and the tests. A requirement that is dropped is
struck through and stays (`~~**HOP-012**~~ Retired in 1.1.0.0, replaced by HOP-031.`); its number is never used again.

| File | Area | IDs |
|------|------|-----|
| [mod.md](mod.md) | The mod package: modDesc.xml (title, author, scripts, placeable type, texts, description), README figures, the zip | `MOD-` |
| [store.md](store.md) | The shop entry and the building: store data, configurations, placement, doors, lights, i3d mappings | `STORE-` |
| [barn.md](barn.md) | The husbandry data of `pigBarnRobot.xml`: pigs, storage, straw, manure, water, feed alley, robot link | `BARN-` |
| [robot.md](robot.md) | The feeding robot data `pigFeedRobot.xml` and its i3d: mixer, unloading spots, round, mappings | `ROBOT-` |
| [recipe.md](recipe.md) | `scripts/PigFeedRecipe.lua`: the PIGFOOD feeding robot recipe built from the map's pig food mixture | `RCP-` |
| [hoppers.md](hoppers.md) | The four hoppers of `scripts/PlaceablePigFeedRobot.lua`: pig food groups, shares, tipping, triggers | `HOP-` |
| [feeding.md](feeding.md) | The hourly feeding: the robot's load, dropping it in the feed alley, starting the robot, the hour watchdog | `FEED-` |
| [info.md](info.md) | The barn's info box lines and the low supply warnings | `INFO-` |
| [bins.md](bins.md) | How the bins show their hopper levels and crops | `BIN-` |
| [savegame.md](savegame.md) | What the barn saves and reads back, and stock from older versions | `SAVE-` |
| [multiplayer.md](multiplayer.md) | What the server sends to clients | `MP-` |

Tags at the end of a requirement: `[manual]` only checkable in the game (no test needed), `[todo]` planned, not built.

Written in American English, like everything the player reads (color, center, liter; corn, not `maize`): the spec
check reports British spellings and terms. Fill type names such as `MAIZE` are the game's identifiers and stay as
they are.
