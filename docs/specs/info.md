# Info box and warnings (INFO)
What the barn's info box adds to the game's lines, and the warnings the owner gets when a hopper or the straw runs
low or empty. The requirements quote the English texts; INFO-030 says where every text comes from.

## Info box
- **INFO-001** After the game's own lines the info box adds, in this order: "Feed alley lasts", one line per hopper
  titled with its group's title (see HOP-006), "Straw lasts", "Pigs eat" and "Productivity".
- **INFO-002** "Feed alley lasts" shows the food in the feed alley (`getTotalFood`) and how long it lasts at the
  pigs' full rate (the hopper groups' rates together, see INFO-007), without the hoppers: "<liters> l (<time>)".
  The line is left out when the barn reports no number.
- **INFO-003** Each hopper line shows "<liters> l (<time>)": its level and how long it lasts at its group's rate.
- **INFO-004** "Straw lasts" shows how long the straw lasts at the straw use per hour (`inputLitersPerHour` times the
  time adjustment); the line is left out when the barn can't report its straw level.
- **INFO-005** "Pigs eat" shows "<liters> l / month": the hopper groups' rates together (see INFO-007) times the
  hours of a month. A share of the mixture that no hopper takes (see HOP-004) isn't counted, and a barn without
  hoppers shows 0.
- **INFO-006** "Productivity" shows the barn's production factor in percent, rounded: "<n> %"; the line is left out
  when the barn has no production factor.
- **INFO-007** A group's rate is the pigs' food per hour times the time adjustment times the group's share (1.0x,
  what the barn uses up in the long run, not the 1.5x the robot loads); 0 when the barn reports no number.

## Formats
- **INFO-010** Liters are rounded to whole liters with commas between thousands ("1,234,567"); below 0 shows 0.
- **INFO-011** A time left of a month or more shows "<x.x> months", of a day or more "<n> days", below that "<n> h"
  (days and hours rounded down); with no use it shows "-". A month is 24 hours times the days per period.

## Warnings
- **INFO-020** The barn's owner gets a critical notification when a hopper or the straw gets low, "Pig barn: the
  <name> is low, <time> left", or runs empty (under 1 l), "Pig barn: the <name> is empty". The names are "base
  feed silo", "grain bin", "protein bin", "root crop bin" and "straw".
- **INFO-021** Low means less than one month left (`LOW_SUPPLY_MONTHS` = 1) at the current rate. Each hopper and
  the straw warn once when they get low and once when they run empty; after a refill they can warn again.
- **INFO-022** Nothing warns while it isn't used (a rate of 0), for players of other farms, or on a dedicated
  server.
- **INFO-023** Warnings are checked after each hourly feeding and on clients whenever new hopper levels arrive (see
  MP-011).

## Languages
- **INFO-030** Every word the info box and the warnings show comes from the mod's texts in modDesc.xml, in English
  and German: the four line titles (`pigBarn_infoAlley`, `pigBarn_infoStraw`, `pigBarn_infoFoodUse`,
  `pigBarn_infoProductivity`), the times (`pigBarn_timeMonths`, `pigBarn_timeDays`, `pigBarn_timeHours`), the
  month figure (`pigBarn_perMonth`), the two warnings (`pigBarn_warnLow`, `pigBarn_warnEmpty`) and the five names in
  them (`pigBarn_baseFeedSilo`, `pigBarn_grainBin`, `pigBarn_proteinBin`, `pigBarn_rootCropBin`,
  `pigBarn_strawName`). A text the game doesn't have falls back to the English of INFO-001 to INFO-020.
- **INFO-031** In German the lines read "Futtergang reicht", "Stroh reicht", "Schweine fressen" and "Produktivität",
  the times "<x.x> Monate", "<n> Tage" and "<n> Std.", the month figure "<liters> l / Monat", and the warnings
  "Schweinestall: <name> wird knapp, noch <time> übrig" and "Schweinestall: <name> ist leer", with the names "das
  Grundfuttersilo", "der Getreidebehälter", "der Eiweißbehälter", "der Hackfruchtbehälter" and "das Stroh".
- **INFO-032** The titles are read when the barn loads, the times, figures and warnings whenever they are shown.
- **INFO-033** In the game's other languages the info box and the warnings show the English texts. [manual]
