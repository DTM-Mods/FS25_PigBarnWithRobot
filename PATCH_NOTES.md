# Patch notes

## 1.0.0.19

- Fixed: a map whose pig food mixture has no ingredients now logs one warning instead of four.
- Fixed: when several bins can't show their crops yet, the log names each of them, not only the first.

## 1.0.0.18

- Fixed: the barn's info box ("Feed alley lasts", "Straw lasts", "Pigs eat", "Productivity", the times left) and the low supply warnings were English in every language; they now come from the mod's texts, in English and German (other languages show the English).
- Fixed: the barn no longer asks the feeding robot to start when it can't read the robot's state (it only ever starts a parked robot).

## 1.0.0.17

- Fixed: feed the robot was still carrying was lost on saving and loading when its hopper had been refilled. The savegame now keeps the robot's load on its own (`robotLoad`), and older savegames put what doesn't fit into the hopper back on the robot.
- Fixed: feed the barn doesn't take (feed alley full) is no longer deleted when its hopper was topped up meanwhile; what doesn't fit back into the hopper stays on the robot and is fed later.

## 1.0.0.16

- Description in GIANTS' ModHub layout (category, price, upkeep or hotkeys at the top).
- New mod icon in the ModHub standard.

## 1.0.0.15

- Updated for the current game version: modDesc descVersion 116 (the game build of 2026-10-27; GIANTS TestRunner 0.9.24 accepts only 116).

## 1.0.0.14

- Meets the GIANTS ModHub checks (TestRunner): textures, icon and modDesc brought up to date.
- Errors are no longer hidden: they show in the log.
