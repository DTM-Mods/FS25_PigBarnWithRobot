# Mod package (MOD)
What modDesc.xml tells the game about the mod, the figures the description and the README promise, and what the
built zip contains. The mod adds one placeable: the base game's big Hörmann cow barn with the GEA feeding robot,
converted into a pig barn whose robot is fed from four crop hoppers.

## modDesc
- **MOD-001** The mod list shows the title "Pig Barn With Feeding Robot (GEA)" and the author "DTM Mods, Fennell".
- **MOD-002** modDesc.xml has descVersion 116 (the current game version; GIANTS TestRunner 0.9.24 accepts only 116).
- **MOD-003** The mod declares multiplayer support (`<multiplayer supported="true">`), so it runs on a dedicated
  server.
- **MOD-004** The mod icon is `icon_pigBarnRobot.dds`: 512x512, DXT1, without mipmaps.
- **MOD-005** The mod adds exactly one store item, `placeables/pigBarnRobot.xml`.
- **MOD-010** modDesc loads `scripts/PigFeedRecipe.lua` as its only extra source file, so the recipe hook is in
  place before the map's animal food data loads.
- **MOD-011** modDesc registers one placeable specialization, `pigFeedRobot` (class `PlaceablePigFeedRobot` from
  `scripts/PlaceablePigFeedRobot.lua`).
- **MOD-012** modDesc registers the placeable type `pigHusbandryFeedingRobot`: the game's `baseHusbandry` (class
  `Placeable` from `$dataS/scripts/placeables/Placeable.lua`) plus, in this order, `husbandryLiquidManure`,
  `husbandryWater`, `husbandryStraw`, `husbandryMeadow`, `husbandryFeedingRobot` and `pigFeedRobot`. The barn's XML
  uses that type.
- ~~**MOD-013**~~ Retired in 1.0.0.18, replaced by MOD-015 (modDesc had only the two shop texts).
- **MOD-014** The mod has no l10n files, no input bindings, no actions and no console commands.
- **MOD-015** modDesc defines the English texts `storeItem_pigBarnRobot` = "Pig Barn With Feeding Robot (GEA)" and
  `function_pigBarnRobot` = "GEA feeding robot that mixes pig feed from your crops. Up to 1500 pigs.", and the
  fifteen info box and warning texts of INFO-030, each in English and German.

## Description
- **MOD-020** The English and the German description start with GIANTS' placeable template, in this order:
  category, price, monthly upkeep, production recipe, configurations (German: Kategorie, Preis, Monatliche
  Unterhaltskosten, Produktionsrezepte, Konfigurationen).
- **MOD-021** The template's figures match the barn's XML: the category Animal Pens (`animalpens`), the price
  $800,000 (German 800.000 €), the upkeep $700 (700 €, the store data's `dailyUpkeep`), 13 colors (as many as color
  configurations) and solar panels for +$187,500 (+187.500 €, the price of the solar panel configuration).
- **MOD-022** The recipe line's shares, base feed 50%, grains 25%, protein 20% and root crops 5%, are the robot's
  fill amounts per round: 15,000, 7,500, 6,000 and 1,500 of its 30,000 l mixer (see ROBOT-021). The hoppers
  themselves use the map's own shares (see HOP-003).
- **MOD-023** The capacity list in both descriptions matches the XML and the script: pigs up to 1500, food
  800,000 l, straw 1,000,000 l, liquid manure 1,500,000 l, manure 1,200,000 l, protein bin 400,000 l, root crop bin
  120,000 l, grain bin 500,000 l, base feed silo 1,000,000 l, robot mixer 30,000 l, and an automatic water supply.
- **MOD-024** Both descriptions name the four hoppers with their groups and shares: silo outside = base feed 50%,
  grain bin = grains 25%, protein bin = protein 20%, root crop bin = root crops 5%.
- **MOD-025** Both descriptions end with the changelog of the current modDesc version.
- **MOD-026** No modder name (PropaineX, Fennell) appears in the descriptions or in the texts of the placeable XML;
  the author field is the only place.

## README
- **MOD-030** The README's Specs table gives the same figures as the XML and the script: price 800,000, upkeep
  700 / month (the store data's `dailyUpkeep`, a month like the description's "Monthly upkeep", see MOD-021), pigs
  up to 1,500, food 800,000 l, straw 1,000,000 l, liquid manure 1,500,000 l, manure 1,200,000 l, protein bin
  400,000 l, root crop bin 120,000 l, grain bin 500,000 l, base feed silo 1,000,000 l, robot mixer 30,000 l, and
  automatic water.
- **MOD-031** The README's hopper table lists the four hoppers with the shares 50%, 25%, 20% and 5%, the same as
  the description.
- **MOD-032** The README's patch notes and PATCH_NOTES.md both start with the current modDesc version, and the
  README's patch notes list every version PATCH_NOTES.md lists, newest first.
- **MOD-033** modhub/README.md gives the current modDesc version in its Version field (`1` `0` `0` `19` style) and
  the same author as modDesc.

## The zip
- **MOD-040** The build's zip is named `FS25_PigBarnWithRobot.zip` (the repository name; build.yml sets no other
  `zip-name`), the name players and savegames already know.
- **MOD-041** Every file the modDesc, the two placeable XML files and the robot's i3d name without `$data` or
  `$dataS` exists in the mod: both scripts, `pigFeedRobot.xml`, `pigFeedRobot.i3d`, `pigFeedRobot.i3d.shapes`, the
  shop image and the icon.
