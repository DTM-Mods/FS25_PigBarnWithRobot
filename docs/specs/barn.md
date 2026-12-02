# Pig husbandry (BARN)
The husbandry data in `placeables/pigBarnRobot.xml`: how many pigs, what the barn stores, where straw, manure and
feed go in and out, and how the feeding robot is linked. These values are read by the game's own husbandry
specializations; the mod's scripts only add the hoppers (see HOP-001).

## Animals
- **BARN-001** The barn holds pigs (`PIG`), up to 1500 (`baseMaxNumAnimals` and `maxNumAnimals` 1500), with a
  navigation mesh and an animal loading trigger; its save id is `Animals_PIG` and it keeps no statistics.

## Storage, straw and manure
- **BARN-010** The barn's own storage (not an extension) holds liquid manure 1,500,000 l, straw 1,000,000 l and
  manure 1,200,000 l, and nothing else.
- **BARN-011** Straw is tipped at the straw bin's trigger (`exactFillRootNodeStraw`, straw only); manure and liquid
  manure can be tipped into the barn too. The unloading station uses storage extensions within 65 m and is hidden
  from the prices menu.
- **BARN-012** Straw bales dropped in the feed alley (the cow barn's bale trigger) go into the straw storage: the
  bale trigger names `fillTypes="STRAW"`, without which the unloading station errors while loading.
- **BARN-013** Manure and liquid manure load at the slurry point (`lqiuidManureTrigger`) at 2000 l per second, with
  an AI loading node; the loading station uses storage extensions within 50 m, so a manure heap nearby adds storage.
- **BARN-014** The pigs need straw, which turns into manure at a factor of 1.5; the straw plane shows the bedding.
- **BARN-015** The barn produces liquid manure, and its water comes from an automatic supply to four water places.

## Feed alley
- **BARN-020** The feed alley holds 800,000 l of food over eight food places; its food plane shows pig food by
  default.
- **BARN-021** Food can be tipped straight into the feed alley (`exactFillRootNodeFood`) with no fill type list of
  its own, so bought-in Pig Food and loose pig crops are taken as the husbandry allows.

## Feeding robot
- **BARN-030** The barn's feeding robot is `placeables/pigFeedRobot.xml`, class `FeedingRobot`, linked at
  `dairyFeedF4500`.
- **BARN-031** The robot drives nine splines in this order: reverse (direction -1), a fake spline of length 1, to the
  protein bin, the root crop bin, the grain bin and the base feed silo (each stopping at its end), to the barn, the
  feeding spline (the only one marked `isFeeding`) and back to the garage.
- **BARN-032** The robot opens animated object 2 on its way.

## Fence and meadow
- **BARN-040** The barn has a customizable cow fence section of four nodes and a meadow on dirt.
