# Savegame (SAVE)
What the barn saves with the savegame and reads back, and how a barn saved by an older version (whose crops lay
in the robot itself) gets its stock into the hoppers.

## Saving
- **SAVE-001** For each hopper the barn saves an entry `hopper(i)` with `#group` (the hopper's marker crop),
  `#fillLevel` (its level plus the feed the robot hasn't dropped yet) and `#lastFillType` (the name of the crop
  last tipped, left out when none).
- **SAVE-002** The barn saves `#robotSpots="visual"`: the robot's own saved spots only hold copied bin levels.
- **SAVE-003** These paths are registered in the savegame schema, so the game doesn't warn about them.

## Loading
- **SAVE-010** Entries are matched to the hoppers by marker crop, whatever their order; an entry whose marker no
  hopper has is ignored.
- **SAVE-011** A loaded level is held between 0 and the hopper's capacity (missing: 0).
- **SAVE-012** A loaded last crop is only kept when it is a known fill type of the hopper's group.

## Older versions
- **SAVE-020** A barn whose savegame doesn't say `robotSpots="visual"` (older versions, or a new barn) has the crops
  in the robot's own storage moved into the hoppers once, on the server, before the bins are first drawn or the
  first feeding: per group and crop, as much as fits in the hopper.
- **SAVE-021** A barn saved with `robotSpots="visual"` moves nothing.
