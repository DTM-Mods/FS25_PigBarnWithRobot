# Feeding robot data (ROBOT)
The robot the barn links in, `placeables/pigFeedRobot.xml` with its model `placeables/pigFeedRobot.i3d`: a copy of
the base game's GEA robot with pig feed bunker signs. Its four stops are the hoppers; the script points their
triggers at its own storage (see HOP-020), so the robot's own spot storage only holds copied levels for the look.

## Robot
- **ROBOT-001** The robot's model is `placeables/pigFeedRobot.i3d`; the robot node is `dairyFeedRobot` (trigger
  `geaTrigger`) with max speed 5, acceleration 1 and deceleration 2, and a discharge door `doorRight` that opens to
  50 degrees in 1 second.
- **ROBOT-002** The mixer uses the recipe `PIGFOOD`, the one `PigFeedRecipe.lua` registers (see RCP-001).
- **ROBOT-003** The mixer's fill plane holds 30,000 l, and the discharge effect at `effectGrainDoorRight` shows pig
  food by default.
- **ROBOT-004** A player detection trigger (`playerDetectionTrigger`) holds the robot back while someone stands in
  its way.

## Unloading spots
- **ROBOT-010** The robot has four unloading spots, in this order: 1 protein bin (marked SOYBEAN, 400,000 l, triggers
  `exactFillRootNodeSilage` and `exactFillRootNodeSilageGround`, fill volume `fillVolumeSilage`), 2 root crop bin
  (POTATO, 120,000 l, the two `exactFillRootNodeStraw` triggers, `fillVolumeStraw`), 3 grain bin (WHEAT, 500,000 l,
  the two `exactFillRootNodeHay` triggers, `fillVolumeHay`), 4 base feed silo (`MAIZE`, 1,000,000 l, only the
  trigger `exactFillRootNodeMineralFeedGround`, no fill volume).
- **ROBOT-011** The spots agree with the script's hopper table: the same marker crop, capacity, spot number, trigger
  name prefix and fill volume node for each hopper (see HOP-001).
- **ROBOT-012** Each spot's marker is its bunker sign decal, in spot order: `iconSilageDecal`, `iconStrawDecal`,
  `iconHayDecal` and `iconMineralFeedDecal`.

## The round
- **ROBOT-020** The robot's state machine goes LOADING to PAUSED, then on a start PAUSED, RESET, to the protein bin,
  fill, wait, to the root crop bin, fill, wait, to the grain bin, fill, wait, to the base feed silo, fill, wait,
  DRIVING, FINISHED and back to PAUSED. The mixing animation starts on the way to the root crop bin and stops for
  DRIVING.
- **ROBOT-021** Each fill stop adds a fixed amount to the mixer's look: protein 6,000 l, root crops 1,500 l, grains
  7,500 l and base feed 15,000 l, which is 20%, 5%, 25% and 50% of the 30,000 l mixer and adds up to it.
- **ROBOT-022** Every wait between stops takes 2 seconds; the bin fills take 6 seconds and the silo fill 3.

## Model
- **ROBOT-030** Every i3d mapping in `pigFeedRobot.xml` resolves in `pigFeedRobot.i3d` to a node of the same name,
  and every node the XML uses has a mapping.
- **ROBOT-031** The robot's i3d loads its textures from the base game (`$data`, and the game's fill type icons for
  wheat, corn, soybeans and potatoes from `$dataS` for the bunker signs) and its shapes from
  `pigFeedRobot.i3d.shapes`, which the mod ships.
- **ROBOT-032** The bunker signs show the pig feed groups, and the robot drives, mixes and drops its feed like the
  base game's GEA robot. [manual]
