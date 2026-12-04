# Hoppers (HOP)
The four robot hoppers of `scripts/PlaceablePigFeedRobot.lua`. Each hopper takes one pig food group of the map's
PIGFOOD mixture, with every crop the map counts in that group, and stores it in the barn's specialization (not in
the robot). The specialization is part of the placeable type `pigHusbandryFeedingRobot` (see MOD-012).

## The hoppers
- **HOP-001** There are four hoppers, in this order: the base feed silo (group of `MAIZE`, 1,000,000 l, robot spot
  4, triggers starting with `exactFillRootNodeMineralFeed`, no bin fill volume), the grain bin (WHEAT, 500,000 l,
  spot 3, `exactFillRootNodeHay`, `fillVolumeHay`), the protein bin (SOYBEAN, 400,000 l, spot 1,
  `exactFillRootNodeSilage`, `fillVolumeSilage`) and the root crop bin (POTATO, 120,000 l, spot 2,
  `exactFillRootNodeStraw`, `fillVolumeStraw`).
- **HOP-002** A hopper's group is the PIGFOOD mixture ingredient that contains its marker crop; the hopper takes
  every fill type of that ingredient, including the ones a map adds, and nothing else. When several ingredients
  contain the marker, the last one wins.
- **HOP-003** A group's share is its ingredient's weight divided by the sum of all the mixture's ingredient
  weights (0 when that sum is 0); its food fill type is the ingredient's first fill type.
- **HOP-004** A marker crop that no ingredient contains logs the warning "PigBarnWithRobot: no pig food group
  contains <crop>, its hopper stays empty", and that hopper has no group: it takes nothing and isn't listed.
- ~~**HOP-005**~~ Retired in 1.0.0.19, replaced by HOP-009 (a mixture with an empty ingredient list logged four
  "no pig food group" warnings instead of one).
- **HOP-006** A group's title is the title of the PIG animal food group holding its first fill type (e.g. "Grain");
  without one, the titles of its crops joined with ", " ("?" for a crop without a title).
- **HOP-007** A new barn starts with every hopper empty and no crop tipped yet.
- **HOP-008** The specialization needs the game's feeding robot husbandry (`PlaceableHusbandryFeedingRobot`), and
  replaces the barn's `updateFeeding` and `updateInfo`.
- **HOP-009** When the map has no PIGFOOD mixture, one without ingredients (no list or an empty one), no PIGFOOD
  fill type or no animal food system, the script logs "PigBarnWithRobot: the map has no PIGFOOD mixture, the
  hoppers can't take anything" once and nothing else (no HOP-004 warnings), and the barn has no hoppers.

## Tipping
- **HOP-010** A hopper accepts a crop only when it belongs to its group; every tool type (trailer, shovel, ...) may
  tip.
- **HOP-011** A hopper's free capacity for one of its crops is its capacity minus its level, never below 0; for any
  other crop it is 0.
- **HOP-012** Tipping adds as much as fits (the amount tipped, at most the free capacity) and reports that amount;
  a foreign crop, an amount of 0 or less, or a full hopper takes nothing and reports 0.
- **HOP-013** After a tip the hopper remembers the crop as the one last tipped, the server marks the levels for
  sending to clients (see MP-010), and that hopper's bin shows the new level (see BIN-001).

## Triggers
- **HOP-020** When the barn is placed or loaded, every unload trigger of the robot, anywhere under the barn's root
  node, whose fill root node name starts with a hopper's trigger prefix is pointed at that hopper: its fill types
  become exactly the group's crops, its fill type conversions are cleared, and its target is the hopper. Triggers
  that point elsewhere stay as they are.
- **HOP-021** This happens only once per barn, and only when the barn has a feeding robot.
- **HOP-022** The robot's own ingredient lines in the info box are removed; the hopper lines take their place (see
  INFO-001).
- **HOP-023** When fewer triggers than two per bin and one for the silo (2 x groups - 1) are found, the script logs
  "PigBarnWithRobot: only <n> hopper triggers found for <m> pig food groups".
