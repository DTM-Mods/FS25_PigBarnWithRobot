# Multiplayer (MP)
The server owns the hoppers. Clients get the hopper levels and the crop last tipped, for the info box, the bins and
the warnings. Feeding only runs on the server (see FEED-001).

## Joining
- **MP-001** A joining client gets, per hopper in hopper order, the level as a 32-bit float and the crop last tipped
  as a fill type index of the game's fill type bit size (0 for none).
- **MP-002** The client reads them in the same order (0 means no crop) and updates its bins.

## Updates
- **MP-010** When the levels changed (tipping, feeding, a return from the feed alley), the server sends a flag and,
  when it is set, the same data as on joining.
- **MP-011** A client that reads the flag set takes the new levels, updates its bins and checks the warnings; with
  the flag clear it changes nothing.
- **MP-012** Only the server writes these updates and only clients read them.
- **MP-013** The robot's load isn't sent: only the server drops it, so the stream holds the hopper levels and crops
  only, also while the robot carries feed it kept (FEED-041) or got back from the savegame (SAVE-013).
