# Hourly feeding (FEED)
How `scripts/PlaceablePigFeedRobot.lua` feeds the barn from the hoppers. Every in-game hour the server loads the
robot with each group's share of what the pigs need; the robot drops that load along the feed alley on its round.
A group that runs empty only stops its own share.

## The hour's feed
- **FEED-001** Every in-game hour, when the game updates the barn's feeding, the server feeds from the hoppers
  first and then runs the game's own feeding; a client takes nothing from the hoppers.
- **FEED-002** The hour's need is what the pigs eat per hour (`getFoodLitersPerHour`) times the time adjustment
  (1 when the environment has none) times 1.5, like the base game's feeding robot.
- **FEED-003** Each group gives its share of the need, at most what its hopper holds: an empty hopper gives
  nothing, and the other groups still give their full share.
- **FEED-004** When the groups together would give more than the feed alley has room for (the free food capacity
  for the first group's food fill type), every group's amount is scaled down by the same factor to fit.
- **FEED-005** What the groups give leaves the hoppers (never below 0) and becomes the robot's load, per group; the
  server marks the levels for sending to clients.
- **FEED-006** With no need (no pigs) nothing leaves the hoppers; the supply warnings are still checked (see
  INFO-020). A barn without hoppers does nothing.
- **FEED-007** The game's own feeding runs with every robot spot's level set to 0, so the base robot can't mix feed
  from the copied hopper levels; the spot levels are put back afterwards, and the game's results are passed on.

## Dropping the load
- **FEED-010** While the robot drives its feeding spline, the load is dropped in step with its progress: at a
  feeding factor f (held between 0 and 1) a fraction f of the load it started with has been dropped.
- **FEED-011** The load lands at the robot's discharge door (`effectGrainDoorRight` under the robot node, or the
  robot node without one), over 1 x 1 m, for the barn's owner farm.
- **FEED-012** Each drop is shared over the groups in proportion to what is left of each group's load, and goes into
  the barn as that group's food fill type.
- ~~**FEED-013**~~ Retired in 1.0.0.17, replaced by FEED-040 and FEED-041 (what didn't fit back into a full hopper
  was deleted).
- **FEED-014** A load remainder under 0.001 l counts as 0.
- **FEED-015** When the feeding spline is done (the factor is back to 0 after it was above 0), the rest of the load
  is dropped at the door.
- **FEED-016** When the robot finished its round without feeding (it left PAUSED and is PAUSED again), or the load
  is older than 5 minutes (300,000 ms), the rest goes into the barn where the game puts food.
- **FEED-017** Without a robot, or a robot without a feeding spline, the load goes into the barn right away.
- **FEED-018** At the next hour, a load left over from the last one goes into the barn first, unless the robot is
  still on its round (fast forward): then the new feed joins the load it is dropping.
- **FEED-019** Feed that doesn't join a load starts a new one: its 5-minute clock (see FEED-016) starts at 0, the
  robot counts as not having fed it yet (see FEED-015), and as having left PAUSED only when it is already on its
  round, so a round that ends with the new load still on board drops it into the barn.

## Starting the robot
- **FEED-020** After loading feed, the barn asks the robot to drive its round. The robot only starts from PAUSED;
  while it is LOADING the start stays pending, and in any other state it is already on its round.
- **FEED-021** When the robot holds the start back (someone in its detection zone: it stays PAUSED and its start
  request is false), the start stays pending and is tried again on the next frame, then every 500 ms.
- **FEED-022** Without a robot, or one without a start function, nothing is pending.
- **FEED-023** A robot whose state can't be read (no state index, or no PAUSED state) is not asked to start and
  nothing stays pending; its load still goes into the barn (FEED-016, FEED-018).

## Hour watchdog
- **FEED-030** On the server a watchdog runs every frame from placement until the barn is deleted; clients have
  none.
- **FEED-031** The barn's hour key is the monotonic day times 24 plus the hour. The server records it when the barn
  is placed and whenever the barn gets its hourly update.
- **FEED-032** When the clock reaches a new hour key and the barn's hourly update still hasn't arrived two frames
  after the watchdog first saw it (another mod failed while the game sent the hour), the watchdog logs "PigBarnWithRobot:
  the hourly update for hour <h> did not arrive (another mod failed while handling it), running it for this barn"
  and runs the barn's hourly update itself, once.
- **FEED-033** The watchdog's first frame brings the bins up to date; every frame it drops the robot's load (see
  FEED-010) and retries a pending robot start (see FEED-021).

## Feed the barn doesn't take
- **FEED-040** What the feed alley doesn't take (full) goes back into its hopper as far as the hopper has room, up
  to its capacity; when anything went back, the server marks the levels for sending and updates the bins. When the
  barn reports nothing about what it took, it counts as having taken nothing.
- **FEED-041** What doesn't fit back into its hopper (it was topped up meanwhile) stays on the robot as that group's
  load, so no feed is lost: it is dropped again with the rest of the load (FEED-010, FEED-015, FEED-016), goes into
  the barn first at the next hour (FEED-018) and is saved with the barn (SAVE-004). Nothing is marked for sending
  for it, because the hopper levels didn't change.
