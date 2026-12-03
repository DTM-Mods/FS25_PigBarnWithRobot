# Savegame (SAVE)
What the barn saves with the savegame and reads back, and how a barn saved by an older version (whose crops lay
in the robot itself) gets its stock into the hoppers.

## Saving
- **SAVE-001** For each hopper the barn saves an entry `hopper(i)` with `#group` (the hopper's marker crop),
  `#fillLevel` (its level plus the feed the robot hasn't dropped yet) and `#lastFillType` (the name of the crop
  last tipped, left out when none).
- **SAVE-002** The barn saves `#robotSpots="visual"`: the robot's own saved spots only hold copied bin levels.
- **SAVE-003** These paths are registered in the savegame schema, so the game doesn't warn about them.
- **SAVE-004** Each hopper entry also saves `#robotLoad`: that group's feed the robot carries and hasn't dropped
  yet (0 when none), so `#fillLevel` minus `#robotLoad` is the hopper's own level. An older version of the mod,
  which reads only `#fillLevel`, gets the same value as before.

## Loading
- **SAVE-010** Entries are matched to the hoppers by marker crop, whatever their order; an entry whose marker no
  hopper has is ignored.
- ~~**SAVE-011**~~ Retired in 1.0.0.17, replaced by SAVE-013 and SAVE-014 (a level above the capacity was cut off,
  and with it the robot's load).
- **SAVE-012** A loaded last crop is only kept when it is a known fill type of the hopper's group.
- **SAVE-013** The hopper gets `#fillLevel` minus `#robotLoad`, held between 0 and its capacity; the robot gets
  the rest of `#fillLevel` back as that group's load, so nothing saved is lost, even when the hopper was refilled
  while the robot still carried feed. A missing or negative `#fillLevel` counts as 0, and so does a missing or
  negative `#robotLoad`.
- **SAVE-014** A savegame of 1.0.0.16 or older (no `#robotLoad`; its `#fillLevel` holds the hopper and the robot's
  load together) fills the hopper up to its capacity and puts what is above it back on the robot as that group's
  load.
- **SAVE-015** A load read back from the savegame starts a new load (see FEED-019): it is dropped on the robot's
  next round, or goes into the barn after 5 minutes (FEED-016) or at the next hour (FEED-018). A remainder under
  0.001 l counts as 0.

## Older versions
- **SAVE-020** A barn whose savegame doesn't say `robotSpots="visual"` (older versions, or a new barn) has the crops
  in the robot's own storage moved into the hoppers once, on the server, before the bins are first drawn or the
  first feeding: per group and crop, as much as fits in the hopper.
- **SAVE-021** A barn saved with `robotSpots="visual"` moves nothing.
