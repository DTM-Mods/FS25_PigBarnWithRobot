# Pig feed recipe (RCP)
`scripts/PigFeedRecipe.lua`. The base game only defines a feeding robot recipe for cow TMR (FORAGE), which a pig
barn doesn't take. The script adds a PIGFOOD recipe built from the map's own PIGFOOD mixture, so the robot's
`mixer recipe="PIGFOOD"` loads and its crops and shares match whatever the map feeds pigs.

## When
- **RCP-001** When the game loads the map's animal food data (`AnimalFoodSystem.loadMapData`) and that doesn't
  return false, the script adds the PIGFOOD recipe right after; the load's result is passed on unchanged.
- **RCP-002** When the load returns false, no recipe is added.
- **RCP-003** Without `AnimalFoodSystem` or its `loadMapData` when the script loads, it hooks nothing and logs the
  error "PigBarnWithRobot: AnimalFoodSystem not found, the pig feeding robot will not work".

## What is skipped
- **RCP-010** Without a PIGFOOD fill type the script logs "PigBarnWithRobot: fill type PIGFOOD not found, the pig
  feeding robot will not work" and adds nothing.
- **RCP-011** When the map or another mod already has a PIGFOOD recipe, the script leaves it and adds nothing.
- **RCP-012** When the map has no PIGFOOD mixture, or one without ingredients, the script logs "PigBarnWithRobot: the
  map has no PIGFOOD mixture, the pig feeding robot will not work" and adds nothing.
- **RCP-013** When the in-memory recipe XML can't be created, the script logs "PigBarnWithRobot: could not create
  the recipe xml" and adds nothing.

## The recipe
- **RCP-020** The recipe is written into an in-memory XML file (`pigFeedRecipe`, root `animalFood`, the game's
  animal food schema) under `animalFood.recipes.recipe(0)` with `fillType="PIGFOOD"`, read by the game's own
  `loadRecipes` with the mission's base directory (none without a mission), and deleted afterwards; it is never
  saved.
- **RCP-021** The recipe has one ingredient per mixture ingredient, in the mixture's order, named `pigFeed1`,
  `pigFeed2`, ..., with the ingredient's fill type names separated by spaces.
- **RCP-022** Each ingredient's share is its mixture weight in percent: `minPercentage` 0 and `maxPercentage` the
  weight times 100, rounded, at least 1.
- **RCP-023** Each ingredient's title is the title of the PIG animal food group that holds its first fill type;
  without one, the titles of its fill types joined with ", " (a fill type without a title shows its name, and "?"
  without either).
- **RCP-024** After loading, the script logs "PigBarnWithRobot: registered PIGFOOD feeding robot recipe (N
  ingredients)" when the recipe is there, or the error "PigBarnWithRobot: failed to register the PIGFOOD recipe, the
  pig feeding robot will not work" when it isn't.
