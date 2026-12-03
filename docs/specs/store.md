# Shop entry and building (STORE)
How the barn appears in the shop and what the building does around the husbandry: store data, configurations,
placement, doors, lights and the node mappings. The values live in `placeables/pigBarnRobot.xml`; the building's
model is the base game's big Hörmann cow barn.

## Store data
- **STORE-001** The shop lists the barn as `$l10n_storeItem_pigBarnRobot` ("Pig Barn With Feeding Robot (GEA)"),
  brand RUDOLFHOERMANN, species PLACEABLE, in the category Animal Pens (`animalpens`).
- **STORE-002** Its function lines are, in order, the mod's `function_pigBarnRobot` and the game's
  `function_animalPenPig` and `function_adjustableMeadow`.
- **STORE-003** The price is 800,000, the daily upkeep 700 and the lifetime 1000.
- **STORE-004** The construction brush puts the barn under husbandry, category animals, tab pigs.
- **STORE-005** The shop image is `store_pigBarnRobot`: the XML names `placeables/store_pigBarnRobot.png`, the mod
  ships the `.dds` the game loads in its place, 512x512, DXT5, without mipmaps.
- **STORE-006** The building is the base game's `$data/placeables/rudolfHormann/cowBarnBig/cowBarnBig.i3d`, and the
  barn can be renamed.

## Configurations
- **STORE-010** There are 13 color configurations on the material slot `mainColor_mat`, in this order:
  RUDOLFHOERMANN_GREEN, BEIGE, RED, BLUE, DARKGREY, LIGHTGREY, WHITEALU, GREYALU, OXIDRED, WOODDARK, WOODBRIGHT,
  LIGHTGREEN and DARKBEIGE (the game's color names).
- **STORE-011** There are two solar panel configurations: "No" (`$l10n_ui_no`, inactive, hides the `solarPanels`
  node) and "Yes" (`$l10n_ui_yes`, active, +187,500, an income of 652 per hour).

## Placement
- **STORE-020** The barn is placed with manual rotation (no random rotation), with two test areas and three clear
  areas.
- **STORE-021** Placing it levels four areas to dirt (max slope 75, max edge angle 30, smoothing distance 10),
  paints three areas gravel and the whole feeding robot yard (level area 2) concrete.
- **STORE-022** The barn has two tip occlusion areas, also used as AI update areas, and seven indoor areas, five of
  them along the robot's path.

## Building
- **STORE-030** Nine doors and gates open and close by hand (`ACTIVATE_HANDTOOL`) with the game's open and close
  texts: `milk`, `rollingDoor1`, `rollingDoor2`, `door2` to `door6` and `slidingDoor`; the sliding door depends on
  animated object 6 being closed (time 0).
- **STORE-031** The lights belong to one group that is on at night: 22 LED floodlights, 6 fluorescent tubes and the
  real lights for the low and high settings.
- **STORE-032** The barn shows markers for food, animals and liquid manure, a PIG map hotspot with a teleport node,
  and an info trigger at `infoTriggerVector`.
- **STORE-033** The cow barn's milking parts are deleted: the milk trigger, its AI loading node, the three milking
  robots, the milk container, the milk marker, and the cow barn's own info trigger.
- **STORE-034** The building, its doors, lights, switch and control panel look and sound like the base game's cow
  barn. [manual]
- **STORE-035** The barn loads the base game's TerraLED light switch (`switch.i3d`) at `lightSwitch` and the Rudolf
  Hörmann control panel (`controlPanel.i3d`) at `control`, whose two parts are turned to -120 and 120 degrees about
  the Y axis.

## Node mappings
- **STORE-040** Every node name the barn's XML uses (in `node`, `startNode`, `endNode`, `widthNode`, `heightNode`,
  `linkNode`, `triggerNode`, `teleportNode` and `exactFillRootNode` attributes) has an i3d mapping, and no mapping
  id is defined twice.
- **STORE-041** Every mapping resolves to its node in the base game's `cowBarnBig.i3d`, which isn't in the mod.
  [manual]
