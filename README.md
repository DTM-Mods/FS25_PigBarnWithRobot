<p align="center">
  <a href="https://github.com/DTM-Mods"><img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/dtm-header.jpg" alt="DTM Mods by PropaineX & Fennell" width="100%"></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/icons/FS25_PigBarnWithRobot.png" alt="Pig Barn With Feeding Robot" width="256">
</p>

<h1 align="center">Pig Barn With Feeding Robot (GEA)</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Farming%20Simulator-25-2E6B4F" alt="Farming Simulator 25">
  <a href="https://github.com/DTM-Mods/FS25_PigBarnWithRobot/releases/latest"><img src="https://img.shields.io/github/v/release/DTM-Mods/FS25_PigBarnWithRobot?label=version&color=D9A441" alt="Latest version"></a>
  <img src="https://img.shields.io/badge/multiplayer-supported-2E6B4F" alt="Multiplayer supported">
  <a href="https://github.com/DTM-Mods"><img src="https://img.shields.io/badge/DTM-Mods-143326" alt="DTM Mods"></a>
</p>

<p align="center">
  <b>The big Hörmann barn with the GEA feeding robot, converted for pigs.</b>
</p>

<p align="center">
  <a href="https://github.com/DTM-Mods/FS25_PigBarnWithRobot/releases/latest"><img src="https://img.shields.io/badge/Download-latest%20release-D9A441?style=for-the-badge&logo=github&logoColor=143326&labelColor=E9C77A" alt="Download the latest release"></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/features.jpg" alt="Features" width="100%">
</p>

### The feeding robot

Fill the robot's four hoppers and the barn is fed from them every hour:

| Hopper | Takes | Share of the diet |
| --- | --- | --- |
| Silo outside | Base feed (corn or sorghum) | 50% |
| Grain bin | Grains (wheat or barley) | 25% |
| Protein bin | Protein (soybeans, canola or sunflowers) | 20% |
| Root crop bin | Root crops (potatoes or sugar beet) | 5% |

- Each hopper takes every crop of its group, including the ones your map adds, and nothing else.
- Each group feeds its own share, so an empty hopper only stops that part of the diet.

### Feed alley, manure and straw

- Bought-in Pig Food is tipped straight into the feed alley inside the barn, like TMR in the cow barn. The robot only mixes crops. Loose pig crops can go into the feed alley too.
- Manure is stored in the barn and loads at the slurry point. A manure heap nearby adds storage.
- Straw bales can be dropped in the feed alley; they go into the straw storage.
- The barn's info box shows how long the feed in the alley, each hopper and the straw last, and you get a warning when one runs low (under a month left) or empty.

### Specs

| | |
| --- | --- |
| Price | 800,000 |
| Upkeep | 700 / month |
| Pigs | up to 1,500 |
| Food | 800,000 l |
| Straw | 1,000,000 l |
| Liquid manure | 1,500,000 l |
| Manure | 1,200,000 l |
| Protein bin | 400,000 l |
| Root crop bin | 120,000 l |
| Grain bin | 500,000 l |
| Base feed silo | 1,000,000 l |
| Robot mixer | 30,000 l |
| Water | Automatic supply |

<!-- dtm-screenshots -->

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/screenshots.jpg" alt="Screenshots" width="100%">
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/screens/FS25_PigBarnWithRobot/shop.jpg" alt="Pig Barn With Feeding Robot" width="100%">
</p>

<!-- /dtm-screenshots -->

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/installation.jpg" alt="Installation" width="100%">
</p>

Put `FS25_PigBarnWithRobot.zip` in `Documents/My Games/FarmingSimulator2025/mods`. In multiplayer, install it on the server and on every player's game.

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/patch-notes.jpg" alt="Patch notes" width="100%">
</p>

### 1.0.0.19

- Fixed: a map whose pig food mixture has no ingredients now logs one warning instead of four.
- Fixed: when several bins can't show their crops yet, the log names each of them, not only the first.

### 1.0.0.18

- Fixed: the barn's info box ("Feed alley lasts", "Straw lasts", "Pigs eat", "Productivity", the times left) and the low supply warnings were English in every language; they now come from the mod's texts, in English and German (other languages show the English).
- Fixed: the barn no longer asks the feeding robot to start when it can't read the robot's state (it only ever starts a parked robot).

### 1.0.0.17

- Fixed: feed the robot was still carrying was lost on saving and loading when its hopper had been refilled. The savegame now keeps the robot's load on its own (`robotLoad`), and older savegames put what doesn't fit into the hopper back on the robot.
- Fixed: feed the barn doesn't take (feed alley full) is no longer deleted when its hopper was topped up meanwhile; what doesn't fit back into the hopper stays on the robot and is fed later.

### 1.0.0.16

- Description in GIANTS' ModHub layout (category, price, upkeep or hotkeys at the top).
- New mod icon in the ModHub standard.

### 1.0.0.15

- Updated for the current game version: modDesc descVersion 116 (the game build of 2026-10-27; GIANTS TestRunner 0.9.24 accepts only 116).

### 1.0.0.14

- Meets the GIANTS ModHub checks (TestRunner): textures, icon and modDesc brought up to date.
- Errors are no longer hidden: they show in the log.

### 1.0.0.13

- The author now shows as **DTM Mods, Fennell** in the mod list.

### 1.0.0.12

- The barn's info box has a new line, **Feed alley lasts**: how long the feed lying in the alley lasts at the pigs' full rate, without the hoppers.
- The barn's saved data (hopper levels, last crop in each bin, robot spots) is registered properly, so the game no longer warns about it in the log.

### 1.0.0.10

- First release on GitHub.

<p align="center">
  <img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/license.jpg" alt="License" width="100%">
</p>

MIT, see [LICENSE](LICENSE). The base-game models, textures and sounds the mod uses belong to GIANTS Software and are not covered by it.

---

<p align="center">
  <a href="https://github.com/DTM-Mods"><img src="https://raw.githubusercontent.com/DTM-Mods/.github/main/assets/dtm-intro.gif" alt="DTM Mods by PropaineX & Fennell" width="420"></a><br>
  <sub>Part of <a href="https://github.com/DTM-Mods">DTM Mods</a> (Designed To Manage) by PropaineX & Fennell</sub><br><br>
  <a href="https://ko-fi.com/dtmmods"><img src="https://img.shields.io/badge/Ko--fi-support%20DTM%20Mods-1F4D3A?logo=kofi&logoColor=F4F1E8" alt="Support DTM Mods on Ko-fi"></a>
  <a href="https://www.paypal.com/donate/?business=dtmmods%40gmail.com&amp;no_recurring=0&amp;item_name=DTM+Mods&amp;currency_code=USD"><img src="https://img.shields.io/badge/PayPal-donate-1F4D3A?logo=paypal&logoColor=F4F1E8" alt="Donate to DTM Mods with PayPal"></a><br>
  <a href="https://www.youtube.com/@DTMMods"><img src="https://img.shields.io/badge/YouTube-videos-1F4D3A?logo=youtube&logoColor=F4F1E8" alt="DTM Mods on YouTube"></a>
  <a href="https://dtmmods.itch.io"><img src="https://img.shields.io/badge/itch.io-our%20mods-1F4D3A?logo=itchdotio&logoColor=F4F1E8" alt="DTM Mods on itch.io"></a>
  <a href="https://www.kingmods.net/en/profile/dtmmods"><img src="https://img.shields.io/badge/KingMods-our%20mods-1F4D3A" alt="DTM Mods on KingMods"></a>
</p>