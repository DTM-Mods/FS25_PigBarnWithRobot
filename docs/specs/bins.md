# Bin look (BIN)
The hoppers store in the barn, not in the robot, so `scripts/PlaceablePigFeedRobot.lua` copies their levels into the
robot's unloading spots and draws the bins itself where the robot doesn't. Only the look depends on this: the
robot never feeds from the copied levels (see FEED-007).

## Spot levels
- **BIN-001** Each hopper's level is copied into its robot spot as whole liters, held between 0 and the spot's
  capacity, and the robot redraws that spot when the level changed.
- **BIN-002** A tip only updates its own hopper's bin; the hourly feeding, a return from the feed alley and new
  levels from the server update all bins.
- **BIN-003** On a client the bins are brought up to date as soon as the barn is placed; on the server the
  watchdog's first frame does it (see FEED-033).

## Drawing the bins
- **BIN-010** On a machine that draws (not a dedicated server), the first time a bin holds something the script
  checks whether the robot shows the bin's fill volume; when it stays hidden, the barn draws the pile itself from
  then on.
- **BIN-011** The barn draws a pile by adding the change in liters to the bin's fill plane over a 3 x 3 m square
  centered on it, when the change is 1 l or more, and hides the fill plane when the bin is empty.
- ~~**BIN-012**~~ Retired in 1.0.0.19, replaced by BIN-014 (the warning came once per barn and named only the first
  bin without a fill plane).
- **BIN-013** The silo has no fill volume, so nothing is drawn for it.
- **BIN-014** The fill plane is the first child of the bin's fill volume node; when there is none yet the script
  logs "PigBarnWithRobot: no fill volume found in the <bin>, the bins can't show their crops" once for each bin
  that has none, naming that bin, and looks again next time.

## Crop look
- **BIN-020** On a machine that draws, a bin shows the crop last tipped into it: every shape under its fill volume node, and the spot's own
  fill volume shape, that has the shader parameter `fillTypeId` gets that crop's texture array index minus 1.
- **BIN-021** The crop is set again whenever the level changed or another crop was tipped; nothing changes while no
  crop has been tipped or the crop has no texture.
- **BIN-022** The piles and crop textures look right in the bins. [manual]
