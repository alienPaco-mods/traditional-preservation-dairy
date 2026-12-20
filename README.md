# Traditional Preservation (Dairy) — Build 42 prototype (v0.0.61)

**Status: experimental.** The yogurt loop, from the Stone Hearth's cauldron to a cup of yogurt, and the starter crock have been played in the game with test timers. The latest changes (mixed milks, the cold-milk refusal, the jar weight after a reload) have only been checked offline so far (see the test plan). Back up your save before enabling.

Set your own yogurt the old way: milk brought to the steam in a Stone Hearth's cauldron, cooled in a lidded clay pot, then wrapped in cloth to set overnight. It ends in the same vanilla Yogurt you find in fridges, and every Yogurt eaten leaves its cup behind to fill again. When the last yogurt is gone, a crock of wheat and warm milk, or of soured milk, grows a new starter.

Milk goes off now, by the temperature of where it is kept: fresh milk sours, then rots. Soured milk still bakes cakes, muffins and cereal. Milk held at the steam is Scalded, which doesn't sour, and any pot, jar or bucket can be wrapped in cloth to carry its milk warm.

The first cheese is a fresh rennet cheese: calf or lamb rennet sets warm milk in a copper vat on the Stone Hearth, the curd is cut, drained in a cloth and unwrapped into Fresh Cheese, and the whey is kept. The same curd makes ricotta's whey, a brined white cheese, and, cooked in the vat and pressed, a hard cheese wheel that ripens for months and is cut into pieces.

Eggs keep half a year under limewater in a Brine Barrel in a cool cellar, as farms put them down in spring.

Butter comes from cream, as on a farm: raw milk left still for a day sets its cream, which is skimmed off and churned. The skim milk and buttermilk left over drink, bake and set into yogurt and kefir.

## History

Yogurt is milk soured by lactic bacteria that like it warm. Herders across the Balkans, Anatolia and the steppe kept it going for thousands of years without a thermometer: the milk was heated until it steamed, which kills what else is in it and thickens the result, then left to cool until a finger could stand it for a count of ten, about 45 C. A spoonful of yesterday's yogurt went in, and the pot was wrapped in a blanket or set by the hearth's embers overnight. By morning it had set.

A household that lost its starter borrowed one from a neighbour, or grew a new one. Old recipes from the Balkans start it from grain, a few wheat kernels or a crust of bread in warm milk, as the bacteria that sour milk also live on cereal. Cow's, sheep's and goat's milk from a mixed herd went into the same pot.

## Install

Copy this folder to `~/Zomboid/mods/TraditionalPreservationDairy`, as a real copy rather than a symlink. It needs the **TP Core** mod (`TraditionalPreservationCore`, the series' shared mod) installed and enabled the same way, and no other mods. The Stone Hearth is part of TP Core.

## Getting started

1. **Keep a cow or sheep in milk.** Cow's and sheep's milk both work, and mix.
2. **Build a Stone Hearth** (TP Core), fit TP Core's **Forged Cauldron** on it, and keep wood for it. 10 L take about 1.5 hours to steam, 20 L about 2, a full 60 L about 2.75. (No Stone Hearth yet: a pot of milk on any lit stove or fire scalds too; see Filling the Culturing Pot.)
3. **Throw a Lidded Clay Pot** on the wheel and fire it, then build it into a Culturing Pot within 2 tiles of the Stone Hearth.
4. **Keep one yogurt back.** Each batch takes one vanilla Yogurt, one portion of a Jar of Yogurt, or one Active Yogurt Starter. With none left, build a Starter Culture Crock.
5. **Save your Empty Yogurt Containers and jars.** Each cup of yogurt needs a container; a glass jar holds a litre, a ceramic jar or a ceramic pot 2.5 L, and you eat from the jar itself.
6. **Set it by the fire in winter.** A lit fire within 2 tiles indoors (the Stone Hearth, a fireplace, an antique stove) keeps the pot at 28 C: it sets in about 6 hours in any month. A porch fire or a campfire outside gives less in the cold months.
7. **Mind the milk.** Raw milk sours in about a day and a half in a warm room; scald it or keep it cold (see Milk goes off).
8. **For butter, set the cream first.** Leave raw milk untouched for 24 hours, skim the cream off, and churn the cream (see Cream, skim milk and churning). A Setting Pan gives the full cream in a warm room; a bucket does as well only in the cold.

## The loop at a glance

| # | Step | Where | In | Out | Time |
|---|---|---|---|---|---|
| 1 | Pour into the Cauldron | Stone Hearth's right-click menu | milk, from any container | up to 60 L in the cauldron | a moment |
| 2 | Bring to the steam, and hold it | Lit Stone Hearth | | milk at 85 C, Scalded after 20 minutes there | about 1.5 hours for 10 L, 2 for 20 L, 2.75 for 60 L, then 20 minutes |
| 3 | Pour from the Cauldron | Culturing Pot's menu, Stone Hearth within 2 tiles | scalded, steaming milk | up to 5 L in the pot | a moment |
| 4 | Add Starter | Culturing Pot's menu | 1 Yogurt, a jar's portion, or an Active Yogurt Starter | | a moment |
| 5 | Cool | Culturing Pot, lid on | | milk at 45 C, the wrap goes on | about 2 hours* |
| 6 | Set | Culturing Pot, wrapped | | 5 L of yogurt | 6 hours at 40 to 45 C* |
| 7 | Collect | Culturing Pot's menu | empty jars, or Empty Yogurt Containers | Jars of Yogurt (glass 1 L, clay 2.5 L), or Yoghurts | a moment |
| 8 | Eat a Portion | Jar's menu | Jar of Yogurt | 250 ml eaten, a quarter litre of its milk's food | as eating |
| 9 | Fill a Yogurt Cup | Jar's menu | Jar of Yogurt, Empty Yogurt Container | 1 vanilla Yogurt | a moment |

\* In a 20 C room, or by a fire. Colder places take longer; see Temperature and places.

| One full pot | |
|---|---|
| Milk | 5 L, cow's, sheep's or both |
| Starter | 1 Yogurt, 1 portion of a Jar of Yogurt, or 1 Active Yogurt Starter |
| Wood | about 1.5 hours of fire to steam 10 L (two pots), 2 hours for 20 L (four), 2.75 for 60 L (twelve) |
| Yogurt | 5 L: 5 glass jars, 2 ceramic jars or pots, or 20 cups (250 ml portions) |
| Cooking XP | 2 per litre collected |

## Stations

| Station | Where | Skill | Materials |
|---|---|---|---|
| **Stone Hearth** (TP Core) | Build menu, Masonry | Masonry 2 | 12 Stone Blocks, 12 Clay, a trowel (kept) |
| **Forged Cauldron** (TP Core), fitted on the Stone Hearth | Forge Cauldron at a forge, then Fit Cauldron on the Stone Hearth's menu | Blacksmith 4 | 2 Steel Sheets, 3 Charcoal, 1 Wire; to fit, 2 Iron Pipes, 1 Heavy Chain, 1 Large Hook, pliers (kept) |
| **Culturing Pot** | Build menu, Pottery; floor | none | 1 Lidded Clay Pot, 2 Ripped Sheets, 1 Twine |
| **Starter Culture Crock** | Build menu, Pottery; floor, counter or table | Cooking 4 | 1 Ceramic Jar, Glazed Ceramic Jar or Ceramic Pot, 1 Ripped Sheet, 1 Twine |
| **Copper Vat**, fitted on the Stone Hearth | Forge Copper Vat at a forge, then Fit Copper Vat on the Stone Hearth's menu | Blacksmith 4 | 2 Copper Sheets, 4 quarter bars for its legs (Iron Bar, Steel Bar or Steel Rod, any mix), 3 Charcoal; to fit, nothing else |
| **Draining Board** | Build menu, Farming | Carpentry 1 | 1 Plank, 1 Long Stick, 1 empty Bucket, a hammer and a saw (kept) |
| **Brine Barrel** (TP Core), for the brined cheese and eggs in limewater | Build menu, Furniture | Carpentry 3 | 6 Planks, 10 Nails, 4 Twine, a hammer and a saw (kept) |
| **Cheese Press**, for the hard cheese | Build menu, Furniture | Carpentry 1 | 3 Planks, 4 Nails, 2 Stone Blocks (its weights), a hammer and a saw (kept) |
| **Setting Pan** | Placed as furniture (vanilla's Place) on a floor, counter or table | none | thrown on the wheel (Pottery 2, 4 Clay, a little water) and fired in a kiln: the fired pan is the station |

The **Lidded Clay Pot** is thrown on the pottery wheel (Pottery 2, 6 Clay, a little water) and fired in a kiln. Wrapped in a Sheet and tied with Twine (crafting menu, Cooking) it becomes a **Wrapped Clay Pot**, which carries 5 L of hot milk and loses only about 15 C an hour. Unwrap it when empty to get the pot, sheet and twine back.

Any **cooking pot, forged pot, jar, ceramic jar or bucket** wraps the same way (**Wrap**, crafting menu, Cooking, empty only) and keeps its own capacity: it shows as a "Wrapped Pot", "Wrapped Jar" or "Wrapped Bucket", catches no rain, and keeps milk hot as the Wrapped Clay Pot does, a small jar for less long (about 2.3 hours' time constant for 1 L against 4 for 5 L) and a full bucket longer (about 5). **Unwrap** gives the sheet and twine back. The mark is the item's own fluid-container name (saved by the game) plus `tpdWrapped` in its ModData.

A wrapped container **looks bundled in towels**: its icon is its own vanilla icon wrapped in a striped towel, gathered at a twine neck, with a bucket's bail or a pot's ears still showing (one per look: pot, forged pot, glass jar, ceramic jar, metal bucket, carved bucket; the two glass jars share vanilla's icon, as do the two metal buckets). On the ground every one lies as the same towel bundle, sized to the container inside it, from a small bundle for a jar to a big one for a ceramic jar. The Wrapped Clay Pot looks the same way. Both come from the item's ModData (`customInventoryIcon`, `worldStaticModel`, `M.WRAPPED_LOOKS`), set on wrapping and cleared on unwrapping. In the hand a wrapped vanilla container still shows its own model.

**Keep the cloth off the heat.** A wrapped pot, jar or bucket (or a Wrapped Clay Pot) in a hot stove, oven, barbecue, fireplace, Stone Hearth or campfire burns its wrap within a game minute: the sheet and twine are gone. On a stove, oven or barbecue that sets the kitchen alight, as burnt food does; in an open fire it burns away in the flames. A Wrapped Clay Pot burns down to a bare Lidded Clay Pot, which holds no fluid, so its milk is lost.

You can walk through the Culturing Pot, the crock and the Setting Pan. Both work anywhere, but pouring straight from the cauldron needs the Stone Hearth within 2 tiles.

## How it works

### 1. The Stone Hearth's cauldron

The Stone Hearth is TP Core's station, documented in full in TP Core's `README.md` and guide (`6_Core_Guide.md`): a vanilla fireplace (Add Fuel, Light, cooking, room heat), here with TP Core's 60 L Forged Cauldron fitted over its hole. Right-click it for **Pour into the Cauldron**, **Fill from the Cauldron** (into your own containers), **Empty the Cauldron**, **Bank the Fire** / **Stoke the Fire** and **Stone Hearth Info**.

- The cauldron holds one fluid at a time. Cow's and sheep's milk count as one: they mix freely, and a blend keeps its shares in the cauldron, a container and the pot. Any other mix is refused, shown in red with the reason.
- Poured milk mixes its temperature with what's already in the cauldron, by volume.
- While the fire burns, the cauldron heats towards 95 C: 10 L go from 20 C to 85 C in about 1.5 hours, 20 L in about 2, a full 60 L in about 2.75, less milk faster. With the fire out it cools towards the room over a few hours, as the stone holds heat.
- **Bank the Fire** burns a third of the wood, holds the cauldron at about 50 C and cooks a third as fast. **Stoke the Fire** brings it back.
- At 85 C the cauldron steams, in its sprite and in the Stone Hearth window ("Steaming: Yes"). **Held at 85 C or more for 20 minutes** in all (`M.SCALD_HOLD_HOURS`; the cauldron counts it, `CauldronFluid.heldHours`), its milk reads Scalded. Pouring more milk in starts the 20 minutes over.

### 2. Filling the Culturing Pot

Right-click the Culturing Pot:
- **Pour from the Cauldron** draws steaming, scalded milk from a Stone Hearth within 2 tiles, up to the pot's 5 L. Steaming milk that hasn't had its 20 minutes is refused, with the minutes still to go.
- **Pour Scalded Milk** takes scalded milk from any container: milk that has been held at 85 C or more for 20 minutes in all, in the cauldron, or in a pot on a lit stove, fireplace, barbecue or campfire (vanilla's lowest stove setting already gets there), or store milk poured out of its carton. It goes in at the heat it has now: off the heat an open pot or bucket cools in minutes (85 to 45 C in about a quarter hour), a Wrapped Clay Pot in hours, and a pour between containers carries the heat over. Milk that isn't scalded is refused as "Not scalded".
- **Add Starter** takes one vanilla Yogurt, one portion (250 ml) of a Jar of Yogurt with a whole portion left (the rest stays; the empty jar comes back with the last), or one Active Yogurt Starter, before or after the milk. None gone off. One per batch.

Once the starter is in, milk that would leave the pot under 40 C is refused as too cold, so a set batch is never spoiled by a cold top-up.

### 3. Cooling, wrapping, setting

1. **Cooling** (lid on): the milk cools towards the temperature where the Culturing Pot stands, about 85 to 45 C in 2 hours at 20 C. Less than 2.5 L cools as slowly as 2.5 L, so a litre still sets.
2. **The wrap goes on by itself** at 45 C if a starter is in.
3. **Setting** (striped cloth on): wrapped, it loses only about 10 C overnight in a 20 C room. It sets in 6 hours at 40 to 45 C, slower when cooler, and stalls below about 18 C. Above 45 C it slows again, and stops at 55 C.

If the milk falls under 40 C with no starter in, it is **Too cold** (the lid slides half off). **Pour Out Milk** into a container and reheat it, in the cauldron or on a stove or fire, or top the pot up with steaming milk.

### 4. Collecting

When the status line reads **Ready**:
- **Collect into a Jar**: each empty jar is filled to its size, 1 L in a glass jar, 2.5 L in a Ceramic Jar, Glazed Ceramic Jar or Ceramic Pot (vanilla's, no Pottery skill: it holds no fluid in vanilla, but yogurt was set and sold in clay pots; it reads **Pot of Yogurt** and looks like a Ceramic Jar of yogurt, as vanilla draws the pot like the jar); the last one takes what is left. A **Jar of Yogurt** holds a 250 ml portion per quarter litre (4 in glass, 10 in clay), keeps the yogurt's age, stays fresh 10 days and is rotten at 15 in a cool cellar (Yogurt that keeps).
- **Fill Empty Yogurt Containers**: 250 ml each, straight into a vanilla Yogurt the same age as the batch.

Eat from the jar: **Eat a Portion** in its right-click menu eats 250 ml, a quarter litre of its milk's food: 153.75 kcal and -12.5 hunger from cow's milk, 205.75 kcal from sheep's, a mixed pot by its shares. A cup filled from the pot or the jar has the same, and vanilla Yogurt found from now on has the cow's figures (it had 30 kcal and -10 hunger); jars, cups and Yogurt from before keep theirs. The game's own Eat, Eat Half and Eat Quarter work too (they eat that share of a full jar). Or **Fill a Yogurt Cup** / **Fill All Cups** spoons portions into Empty Yogurt Containers. The jar gets lighter, its name shows the portions left (a part-portion after Eat Quarter makes a cup with that much food), and the last spoonful gives the empty jar back.

Every vanilla Yogurt eaten, or stirred into oatmeal, leaves an **Empty Yogurt Container**, so the cups go round.

**Skim milk sets too** (butter balance): scalded Skim Milk goes into the pot as milk does, and its yogurt has the skim's food, about half a whole milk portion's calories (78 kcal a cup of cow's). A pot that was more than half skim gives **Yogurt (Skim)** and **Jar of Yogurt (Skim)**, the same items under that name (`tpdSkim` in their ModData; a cup spooned from such a jar is one too).

### 5. The Starter Culture Crock

No yogurt left to start from? Grow a starter.

1. **Load Wheat and Warm Milk**: 20 wheat grains and 0.5 L of milk at 35 to 45 C, from a Stone Hearth within 2 tiles or a carried container (in practice a Wrapped Clay Pot, or a cauldron cooling with the fire out). Hotter milk kills the grain's culture; the menu says why it refuses.
2. **Cultivating**: 24 hours at its best (25 to 35 C), slower outside that. Keep it by the fire in winter.
   *Or* **Load Soured Milk** instead of steps 1 and 2: 0.5 L of soured milk, any warmth, no wheat (a clabber). It already holds lactic bacteria, so the crock goes straight to step 3. Rotten milk is refused.
3. **Feed Fresh Milk**: 0.5 L of any milk, fresh or scalded, warm or cold, from any container. Soured and rotten milk are refused.
4. **Developing**: 12 hours at its best.
5. **Collect 2 Starters**: two **Active Yogurt Starters**, fresh 5 days and rotten at 10 in a cool cellar (Yogurt that keeps). Each sets one batch.

The crock is small enough to stand on a kitchen counter or a table, as long as nothing else stands on it, or on the floor.

### 6. Milk goes off

Vanilla milk keeps for ever. Here it doesn't (TP Core's `FluidAgeing`; sandbox **Milk goes off**, on by default).

| Milk reads | When | Good for |
|---|---|---|
| Cow's Milk (Fresh) | Raw, young | Everything |
| Cow's Milk (Scalded, Fresh) | Has been held at 85 C or more for 20 minutes in all (the cauldron, or a pot on a lit stove or fire), poured out of the Culturing Pot, or poured out of a store carton | Everything. It never sours |
| Cow's Milk (Soured) | Raw milk after 36 hours' worth of 20 C | Drinking (its milk's food, a little unhappiness), Make Cake Batter, Prepare Muffins, Make Bowl of Cereal, and Load Soured Milk on an empty crock. The Culturing Pot, the crock's feed, Churn Butter and Make Mildew Cure refuse it |
| Cow's Milk (Rotten) | Any milk after 72 hours' worth of 20 C | Nothing: food poisoning. Pour it away |

Sheep's and the game's generic animal milk go the same way under their own names.

| Kept at | Raw milk sours | Any milk is rotten |
|---|---|---|
| 30 C | 1 day | 2 days |
| 20 C, a room in July | 1.5 to 2 days | 3 days |
| A basement in summer, about 13 C | 3½ days | 7 days |
| A basement in winter, about 5 C | 6 to 7 days | about 2 weeks |
| A powered fridge, 4 C | about 8 days | about 16 days |
| A powered freezer | never | never |

- Milk ages by the place it was last seen in (open air, under an open roof, a shut room, an aired room, a basement, by a fire, a fridge or freezer), also while you are away.
- Pouring never makes milk young: the older age wins, and raw milk mixed into scalded makes the whole lot raw again. Milking into a container emptied of its old milk starts afresh.
- Sealed store milk (carton, bottle, personal size) doesn't age until it is poured out; then it counts as scalded.
- Milk left in the cauldron ages there too. A cauldron that has steamed for 20 minutes scalds what is in it.
- A pot on a stove or fire counts its own minutes at 85 C (TP Core's `FluidAgeing`, `tpHeldHot` in its ModData): from the last time it was seen hot to the next, so time while you were away counts if it is still hot when seen again (in passing, or taken off the stove). If the fire went out and it cooled first, that stretch is lost. Taken off and put back, the minutes add up. Raw milk poured in starts them over.
- Any milk bakes: vanilla Make Cake Batter, Prepare Muffins and Make Bowl of Cereal take cow's, sheep's or animal milk, fresh, scalded or soured (vanilla took cow's only, cereal sheep's too), and skim milk and buttermilk the same way. Make Mildew Cure takes its milks scalded as well as fresh. Churn Butter takes cream (see Cream, skim milk and churning).
- Cream, skim milk and buttermilk go off on the same clock as milk: each sours (Cream (Soured), Cow's Skim Milk (Soured), Buttermilk (Soured)) and rots. Skim milk scalds as milk does (Cow's Skim Milk (Scalded, Fresh)); scalded cream and buttermilk keep their names and never sour.

## What the stations show

| Culturing Pot | When | What you see |
|---|---|---|
| Empty | Nothing in it | The open pot, its lid leaning against it |
| Cooling | Milk in, lid on | The lid on the pot |
| Too cold | Under 40 C with no starter | The lid slid half off, milk showing in the gap |
| Setting | Starter in, wrapped | A striped cloth over the pot, tied at the neck |
| Ready | Set | The lid off again, white yogurt in the pot |

| Crock | When | What you see |
|---|---|---|
| Empty | Nothing in it | The open clay crock |
| Cultivating | Wheat and warm milk in | A linen cap tied over the mouth |
| Developing | Fed fresh milk | Milk with plenty of wheat in it |
| Ready | Starters to collect | The thickened culture, a few grains left |

**Culturing Pot Info** and **Starter Culture Crock Info** (in the menu) open a small window with the stage, contents, temperature, place, progress, working speed and the time to the next change. With several stations under one click, the menu shows one entry for each, named with its status.

## Temperature and places

Time counts by the game clock, at any Day Length, and keeps counting while the area is unloaded. The milk's temperature follows where the station stands, recorded every 10 in-game minutes.

| | Stalls | Slow | Best | Slowing again |
|---|---|---|---|---|
| Setting (Culturing Pot) | below 18 C | 18–40 C | 40–45 C | above 45 C, stops at 55 C |
| Culture (crock) | stops at 0 C | below 25 C | 25–35 C | above 35 C, 10% at 45 C |

A frozen crock pauses (the Starter Culture Crock window says *Paused here (frozen)*) and goes on once it thaws; nothing is lost. The Culturing Pot's milk stalls long before it could freeze; on Forgiving, where cold only slows it, it still stops at 0 C and below.

Seven kinds of place (TP Core's):

- **Open air** and **under an open roof** (a porch, an open shed): the weather, hour by hour.
- **Indoors** (a shut room: every window to the outside shut or boarded): the average of the last 3 days, 2 C warmer in the cold months and up to 2 C warmer in summer (stuffy). 22 C while the power grid is on.
- **Aired room** (a room with a window to the outside open, smashed, without its glass or an empty frame): the day's average, at most 1 C warmer in winter; 22 C on the grid. Kefir grains on a Drying Cloth dry here, and wait in a shut room.
- **In a basement**: the ground, a month behind the season, two fifths as far from 10 C: about 5 C from January to March, 13 C from July to September.
- **By a fire**: any lit fire within 2 tiles (the Stone Hearth, a fireplace, an antique stove or a campfire; never an electric or gas stove) holds a station in a shut room at 28 C. While you're away it counts only until its fuel would have run out, then the room counts.
- **By banked embers**: a banked Stone Hearth within 2 tiles, 24 C in a shut room.

With a window open or outside, the air carries the heat off: in an aired room or under an open roof a fire gives the air +15 C, in the open +10 C, never past 28 C (banked embers +10 and +5, up to 24 C).

Hours for 5 L poured at 85 C at 18:00 with the starter in, cooling then setting, the grid off (`tools/season_report.lua`); "never" means it hadn't set after 72 hours. The fire columns are a shut room, and under a roof or in the open outside:

| Month | Open air | Indoors (shut room) | Aired room | Basement | By a fire | By banked embers | By a fire, under a roof | By a fire, in the open |
|---|---|---|---|---|---|---|---|---|
| Jan | never | never | never | 1.4 + 13.6 | 2.4 + 6.1 | 2.1 + 6.2 | never | never |
| Mar | never | never | never | never | 2.4 + 6.1 | 2.1 + 6.2 | 1.7 + 8.3 | 1.6 + 11.8 |
| May | 1.6 + 11.3 | 1.6 + 7.9 | 1.6 + 8.4 | 1.5 + 10.5 | 2.4 + 6.1 | 2.1 + 6.2 | 2.3 + 6.4 | 2.0 + 7.0 |
| Jul | 1.8 + 7.9 | 1.8 + 6.8 | 1.8 + 7.0 | 1.6 + 8.1 | 2.4 + 6.1 | 2.1 + 6.2 | 2.4 + 6.1 | 2.3 + 6.4 |
| Sep | 1.6 + 10.1 | 1.7 + 7.3 | 1.6 + 7.9 | 1.6 + 7.9 | 2.4 + 6.1 | 2.1 + 6.2 | 2.3 + 6.4 | 2.0 + 6.8 |
| Nov | never | 1.5 + 9.3 | 1.5 + 10.0 | 1.5 + 8.8 | 2.4 + 6.1 | 2.1 + 6.2 | 2.1 + 6.7 | 1.8 + 7.7 |

The wrap goes on the moment the milk crosses 45 C, not at the next ten-minute reading. In the full report (every month) a pot sets indoors from April to November, in a basement from April to January, by a porch fire from February to December, by a campfire in the open from February to November.

While the grid is on any room is 22 C in every month: 2.0 + 6.5 hours.

The long jobs, one started on the first of each month (the same report): a **salted stomach** is usable soonest with nothing lost when hung under an open roof in March (59 days) or in an aired room in March and April (75 and 59); from November to February a roof takes 81 to 132 days, still sound; from May to September flies, damp and the muggy season take a third to most of its keeping, and a July stomach in the open or under a roof rots in 10 days; a basement takes 83 to 138 days in any month and loses nothing. A **barrel of brined cheese** ripens in a basement in any month, in 55 days (July, August) to 144 (December), never too warm; indoors it is ripe in 31 to 39 days from May, June or August but a July barrel spoils on day 11 (under an open roof on day 9), and one sealed from October to February waits for spring (140 to 213 days).

The crock's first stage takes 24 hours by an indoor fire in any month, about 32 hours in a powered room, about 2 days indoors in summer, 4 to 5 in a basement from July to October (9 in November). A January crock takes about 7 days by a porch fire, 17 by a campfire, a month in a basement, and about 77 days in an unheated room, most of them paused below freezing.

## Skills

| Step | XP |
|---|---|
| Build a Stone Hearth (TP Core) | Masonry 8 |
| Forge the Forged Cauldron, fit it (TP Core) | Blacksmithing 35, 5 |
| Throw a Lidded Clay Pot | Pottery 20 |
| Build a Starter Culture Crock | Cooking 10 |
| Each litre of yogurt collected | Cooking 2 (a cup earns a quarter) |
| Collect the crock's starters | Cooking 2 |
| Throw a Setting Pan | Pottery 20 |
| Skim the Cream (Cooking 1 needed) | Cooking 2 |

### 7. Cream, skim milk and churning

Vanilla's churn made a Butter (3,200 kcal) out of 5 L of whole milk (3,075 kcal), so churning made food out of nothing, and butter became most of a homestead's calories. Real butter takes only the fat, about half of milk's energy; the rest stays in the skim milk. So here:

1. **The cream rises.** Raw cow's or sheep's milk, fresh or soured, left untouched (nothing poured in or out; carrying it is fine) sets all its cream: cow's **15%** of the milk, sheep's **25%**. The tooltip reads *Cream rising: 7 hours to go*, then *Cream risen: skim it (about 1.5 L of cream)*. Frozen, nothing rises and the hours wait. Scalded milk throws no cream, nor does milk mixed with anything else, or milk already skimmed.
2. **How long it takes** depends on the vessel and the warmth (it always gives all its cream, and what stays is plain Skim Milk):

| Where it stands | Cream rises in | 10 L of cow's milk gives |
|---|---|---|
| A **Setting Pan**, anywhere above freezing | 24 hours | 1.5 L of cream, 1 Butter |
| A deep vessel (bucket, pot, jar) at 10 C or colder: winter, a cold cellar, a fridge | 24 hours | 1.5 L, 1 Butter |
| A deep vessel at 15 C | about 36 hours | 1.5 L, 1 Butter |
| A deep vessel at 20 C or warmer | 48 hours | 1.5 L, 1 Butter |

   Each hour counts at the place's temperature (TP Core's places), so a bucket moved partway counts each part where it stood; the tooltip's hours to go are at where it stands now. Raw milk sours in about 36 hours at 20 C, so warm deep-set milk sours before its cream is up: the cream still rises, soured (it churns as well), and the skim is soured. Why: cold milk clumps its fat globules (a natural antibody, IgM, clear at 5 C, weak at 15, gone at 20) and clumps rise fast, so cold deep setting was the most thorough of the old ways; warm milk creams slowly over a deep vessel's height, which is what a wide, shallow pan avoids.
3. **Skim the Cream** (the milk's right-click menu, or the Setting Pan's; **Cooking 1**, 2 Cooking XP): the cream goes into an empty container you carry, one row a container, biggest first. A smaller container takes what it holds, and the rest stays on the skim as cream (*Cream risen: skim it*) for another container. Cream (Fresh), or Cream (Soured) from soured milk.
4. **Churn Butter** at the **churn** (below), which replaces vanilla's churn bucket: **1.5 L of Cream**, fresh or soured (ripened cream churns, as it always did), gives a Butter and **1 L of Buttermilk**, left in the churn. Whole milk no longer churns.
5. **Skim milk and buttermilk** drink, bake as milk does, and (skim) set into yogurt and kefir. Skim yogurt and kefir have the skim's food.

| Per litre | kcal | | Per litre | kcal |
|---|---|---|---|---|
| Cow's milk | 615 | | Cream | 2,330 |
| Sheep's milk | 823 | | Cow's skim milk | 312 |
| Butter (one) | 3,200 | | Sheep's skim milk | 321 |
| | | | Buttermilk | 300 |

Nothing is made from nothing: 10 L of cow's milk (6,150 kcal) is 1.5 L of cream (3,495) and 8.5 L of skim (2,652), and 1.5 L of cream is a Butter (3,200) and a litre of buttermilk (300). The long-keeping fat from a given herd is half what vanilla's churn gave; the other half is skim milk, which sours as milk does and has to be drunk, cultured or fed to pigs soon.

**The Setting Pan** is a wide, shallow glazed pan (5 L), thrown on the wheel and fired. The fired pan is furniture: place it (vanilla's Place) on a floor, a counter or a table, and pick it up again to carry it; not on a stove, a fridge, a freezer or a sink. Its milk is a plain fluid container: pour into it and out of it as into any container. Its right-click menu shows how the cream is doing and has Skim the Cream. It shows the milk standing in it, and the cream once risen. It can't be picked up while it holds anything. **Setting Pan Info** (its menu, and the main menu's bottom) shows its state at a glance (empty, setting with the hours to go, risen with the cream to skim, skimmed), the cream share it gives (full, any warmth), the milk as a tank with the risen cream as a band on top, and Skim the Cream and Pour Off as buttons; raw milk dragged onto the tank pours in.

**The churn** is a standing dash churn of wood, in place of vanilla's churn bucket (whose build and Churn Butter are hidden; a churn bucket already built does nothing more). It is built as that was: a hammer, 2 planks and 2 nails, no skill, Woodwork XP 10, from the Build menu (Farming). It holds up to 6 L: pour cream in as into any container, or drag a container of cream onto its tank in Churn Info. **Churn Butter** churns all of it, from 1.5 L: a Butter for each 1.5 L, the remainder a smaller Butter (its share of the food and weight), and a litre of buttermilk for each 1.5 L, which stays in the churn, soured if the cream was. Each Butter is its own action (vanilla's churning time each, 2 Cooking XP), so cancelling keeps the Butters made and the cream not yet churned; whatever cream is left then churns, however little. The churn takes only cream, and nothing while buttermilk is in it: **Pour Off** fills an empty container you carry (or pour it out as from any container). Its menu and **Churn Info** show what it holds, how long that keeps where it stands, and what it waits on. It shows its cream or its buttermilk, and can't be picked up while it holds anything.

### 8. Butter that keeps

Vanilla butter keeps for ever. Here it goes rancid by place (TP Core's `PlaceKeeping`, as Fish & Meat's Potted Meat; sandbox **Butter keeps by place**, on by default). Its days are a 15 C cellar's; a colder place counts a day as less, a warmer as more. Store or churned, a Butter gets them the first time it is seen.

| Kept at | Butter fresh / rotten | Salted Butter fresh / rotten |
|---|---|---|
| A cellar, 15 C | 30 / 45 days | 90 / 120 days |
| A powered fridge, 4 C | about 75 / 110 | about 225 / 300 |
| A room at 20 C | about 20 / 30 | about 60 / 80 |
| 25 C and over | about 15 / 22 | about 45 / 60 |
| Frozen hard, a powered freezer | never | never |

- **Salt Butter**: a Butter and a salt (anything tagged salt) make a **Salted Butter**, starting as far into its days as the butter was.
- **Clarify**: **Put Butter in a Pot** (a butter's right-click menu, a row per vessel, One or All; TP Core's `ItemFluid`): each Butter or Salted Butter goes into an empty Pot, Forged Pot, Saucepan or Copper Saucepan (or one holding melting butter) as a quarter litre of **Butter (Melting)**, 6 to a pot, 2 to a saucepan; no kettle. Kept steaming an hour on any stove or fire it is **Clarified Butter (Melted)**: **Strain Clarified Butter** through a cloth or a Strainer (Cheese Cloth, Dish Towel, Ripped Sheets, Sheet; kept), a quarter litre to a **Clarified Butter**. An hour more steaming burns it: the vessel becomes a burnt **Pot of Butter** / **Saucepan of Butter**, and **Scrape Out Burnt Butter** gives it back. Raw, it can't be poured into another container (Empty throws it away), and goes rancid when its oldest butter would have.
- **Many at once in the cauldron** (the same route at a bigger size): on a Stone Hearth with TP Core's cauldron, **Put Butter in the Cauldron** (one butter, the oldest, or all you carry, a quarter litre each, up to 240). Kept steaming an hour over a lit fire it is **Clarified Butter (Melted)**: fill any container from the cauldron and **Strain Clarified Butter** through a cloth, a quarter litre to a Clarified Butter. Left raw it goes rancid when its oldest butter would have (Empty the Cauldron). The Stone Hearth window says how it is doing.
- **A part butter counts for what is left of it**, by its uses (a food's uses are its hunger): a Butter partly used in baking, or the churn's last, smaller one. It salts into that share of a Salted Butter and goes into a pot or the cauldron as that share of a quarter litre (`M.butterShare`; TP Core's pieces take a share each). **Strain Clarified Butter** strains all the container holds at once: a Clarified Butter a quarter litre, the last a smaller one at its share (0.6 L: two and two fifths of one; `M.clarifiedShares`, the recipe's OnCreate; its fluid line asks a token 0.01 L).
- Every step but scraping a burnt pot takes **Cooking 2**. It never goes off, as Lard. The cauldron never burns. Salted butter clarifies too.
- Clarified Butter is 0.25 weight with all of the butter's food (the water had none). With Fish & Meat on, Potted Meat seals under it as under Lard.
- Each butter's clock is `tpdKeep` in its ModData, on the ledger `TraditionalPreservationDairyButter`; a pot's record is TP Core's `tpItemFluid`. The fluids `MeltingButter`, `MeltedClarifiedButter` and `RancidButter` keep their names once the mod is out.

**Yogurt that keeps.** A cup of Yogurt (vanilla's), a **Jar of Yogurt** and an **Active Yogurt Starter** keep by place too (TP Core's `PlaceKeeping`, as butter; sandbox **Yogurt keeps by place**, on). Their days are a 15 C cellar's, vanilla's own for yogurt. Real yogurt is sour, so it keeps a few days warm, about a week cool and two to three weeks cold:

| Kept at | Yogurt, Jar of Yogurt fresh / rotten | Active Yogurt Starter fresh / rotten |
|---|---|---|
| A cellar, 15 C | 10 / 15 days | 5 / 10 days |
| A powered fridge, 4 C | about 25 / 37 | about 12 / 25 |
| A room at 20 C | about 7 / 10 | about 3 / 7 |
| 25 C and over | about 5 / 7 | about 2 / 5 |
| A powered freezer | never | never |

Frost still thaws a yogurt frozen through (Thawed) and wears a starter down (see Frost). The tooltip says how long each keeps where it is. Each one's clock is `tpdYogKeep` in its ModData, on the ledger `TraditionalPreservationDairyYoghurt`.

### 9. Kefir

Caucasus milk kefir, from grains found as loot (a **Packet of Kefir Grains**: a farm's storage shelves, a Gigamart's farming shelf, very rarely a home fridge or kitchen cupboard). Open it for 10 **Dried Kefir Grains**.

- **In the Culturing Pot**, one culture at a time: **Add Kefir Grains** to an empty pot, then **Pour Milk**, or add them to milk already in the pot with no yogurt starter yet, once it is 45 C or cooler: any milk, raw or scalded, carried or from a Stone Hearth's cauldron within 2 tiles, up to 5 L. No scald, no cooling, no wrap. Milk over 45 C is refused; at 35 to 45 C the live grains come out Hungry.
- **Speed**: a live grain to every 40 ml (125 for 5 L) ferments it in 24 hours at 18 to 25 C; fewer take longer, more go no faster. Hungry and dried grains count half. By the place's temperature: 0.15 at 4 C, 0.35 at 10, 0.6 at 15, 1.3 at 28, 1.5 at 30 to 35, paused frozen. Indoors in a Kentucky winter it doesn't finish in 3 days (`tools/season_report.lua`).
- **Grains**: live ones grow a tenth a batch, by the share done at 15 to 28 C (the part-grain stays with the pot); hungry ones come back Live; dried ones come back over 2 batches. They are never made by a recipe and can't be eaten.
- **Strain Kefir** into empty containers through a Strainer, or a cloth at twice the time; the grains come out with the first strain. **Take Out Kefir Grains** works before the milk goes in.
- **Kefir** is a fluid: its milk's food less the lactose (cow's about 590 kcal a litre), cow's and sheep's mixed by share, both called Kefir (Fresh). Skim milk makes **Kefir (Skim, Fresh)**, the skim's food less the lactose (cow's 287 kcal a litre); a pot of whole and skim milk strains a mix of both. It ages as milk does, from the moment it is ready: **Kefir (Separated)** at about 3 days at 20 C (a little unhappiness), **Kefir (Rotten)** at about 10.
- **Fresh kefir eases food sickness**, 10 a litre drunk, only while sick, then not again for 3 game hours.
- **Grains starve out of milk**: on their own, in a pot with no milk, or left in a finished batch (from the moment it is ready), each grain on its own clock. They go **Hungry** at about 2 days and die at about 7 at 20 C, on milk's curve: a fridge about 5 times as long, frozen they don't starve (but frost turns them Hungry: see Frost). A place over 35 C turns live grains Hungry, over 45 C kills them. The name says the state: *Kefir Grains (Live)*, *(Hungry)*, *(Reviving)*, *(Dead)*. Grains coming back from dried don't go Hungry, but die at 7 days.
- **Dry them on TP Core's Drying Cloth** (a Sheet and 2 Stones in the inventory: right-click the floor, *Spread Drying Cloth*; TP Core's README, "The Drying Cloth"): right-click it, *Lay Kefir Grains on the Cloth* (One or All, as many as there is room for): a cloth takes fifty grains, or any mix with yeast cakes (a batch takes the room of ten grains); each lay is a lot with its own clock. They dry by the air where the cloth lies, about 2 days at 25 C, 2.5 at 20, 5 at 10, paused frozen, and wait in a shut room for a window. *Take Off the Finished Lots* gives Dried Kefir Grains, to keep or to bring back over 2 batches; taken off early they come back as live grains. Dead grains aren't laid. A Kefir Grains on a Cloth from an older save still dries where it lies, and **Collect Dried Kefir Grains** takes it up as before. The kind is registered in `TraditionalPreservationDairyKefir.lua` (`M.GRAINS_ON_CLOTH`, `M.GRAIN_ROOM` 1 of the cloth's 50), the grains' overlays are tiles 24 to 33.
- **Separated kefir bakes** as soured milk does: cake batter, muffins and cereal take it in place of milk.

### 10. Frost

Everything here freezes at 0 C, on TP Core's frost ledger by place (`Frost`; sandbox **Frost harms**, on by default). Six hours at or below it in all freeze a thing through (`Frost.THROUGH_HOURS`), and that changes it once:

| Thing | Frozen through (6 h in all) |
|---|---|
| Kefir Grains, loose, or wet on a Drying Cloth | Live ones go *Kefir Grains (Hungry)*, as overheated grains do; one milk change brings them back. Taken off a cloth wet, they come back Hungry |
| Grains in a kefir pot, in milk or out | The live ones go Hungry; a finished batch brings them back, and their frost starts over |
| Kefir, in a container or ready in the pot | Separates, as if 3 days at 20 C had passed: **Kefir (Separated)**, a little unhappiness. Strained, it takes the pot's frost hours with it |
| Yogurt and Jar of Yogurt | **Thawed**, once: unhappiness +10 (for a jar, the whole jar's, shared by its portions), named *Yogurt (Thawed)*, *Jar of Yogurt (Thawed) (4 portions)*. A cup spooned from a thawed jar is Thawed too |
| Active Yogurt Starter | No one-time change: each frozen hour takes it 1/48 of the way to rotten (`Frost.STARTER_RUIN_HOURS`), so two days of frost in all spend it |

- Nothing loses calories. Dried Kefir Grains, milk (fresh, scalded or soured), Butter, Salted Butter and Clarified Butter come to no harm: milk and butter only pause, as before.
- In the stations only a kefir pot's grains and kefir change. Milk setting in the Culturing Pot and the crock's culture pause, as before.
- Cooked or burnt food keeps vanilla's timers and never freezes.
- A basement never freezes, nor a place by a lit fire or banked embers. A powered fridge never freezes; a powered freezer keeps vanilla's own frozen food rules (no frost hours counted).
- A thing left alone catches up when next seen: a yogurt, a starter or loose grains when a container showing it opens, as they are moved and every hour you carry them; kefir in a container likewise, every ten minutes carried; a pot or a cloth whenever it is looked at.
- Off, frost does no harm; the records still run.

### 11. The copper vat

The cheese vat (rennet and the set: section 14; the fresh cheese: section 15). An open copper bell of 60 L that stands over the Stone Hearth's hole on four legs, in place of the cauldron (one at a time). It is forged from 2 Copper Sheets as the cauldron is from iron, with 4 quarter bars of any kind riveted on for its legs (a forge, Blacksmith 4; the same smithing magazine teaches it, or research it from the vat). Fitting it takes nothing else, no tool either: the vat is lifted onto the stone. Remove lifts it off once it is empty and the fire is out.

It holds one fluid, or the milks that blend, as the cauldron does: **Pour into the Vat**, **Fill from the Vat**, **Empty the Vat**, or drag containers onto its tank in the Stone Hearth window. Copper heats by its own numbers (`CopperVat.KETTLE`, through TP Core's kettle rules):

| Fire | Heads for | How fast |
|---|---|---|
| Banked | 35 C, rennet's heat, and holds it | 60 L of milk from 10 to 33 C in about 2 h 20, 20 L in about 1 h 35 (the cauldron settles at 50 C as slowly as it cools) |
| Stoked | 95 C (water boils) | 60 L of whey from 33 to 90 C in about 2 h 45; a little faster than the cauldron (0.6 against 0.75 h for 10 L) |
| Out | the air | cools at 1.5 h for 10 L (the cauldron 2.0: thin copper, no stone round it) |

Its milk ages where the Stone Hearth stands, as in the cauldron, and is used the same way: milk scalded in it (held at 85°C or more for 20 minutes, stoked) pours straight into a Culturing Pot within 2 tiles (**Pour from the Vat**), any milk the grains survive into a kefir pot, and milk at 35 to 45°C loads a Starter Culture Crock (**Load from the Vat**); banked, the vat sits at 35°C, the crock's heat. Putting fat, butter or tomatoes in is the cauldron's only.

### 12. The calf's and lamb's stomach

Rennet comes from the fourth stomach (the abomasum) of a young calf or lamb, where its milk curdles. Butcher a calf or a lamb, on the ground or on a Butchering Hook (vanilla hooks calves, not lambs), and you get its **Calf Stomach** or **Lamb Stomach** beside the meat: one a carcass, roadkill too, none from a rotten one or from one under 3 days old (an unborn calf or lamb left dead when its pregnant mother is butchered gives none). Its rennet strength, shown in its tooltip, is the animal's age when it died: full up to 60 days, falling evenly to a third at 180, the end of the calf and lamb stage (weaning swaps the young one's rennet enzyme for pepsin). A stomach is tripe, a small food; raw it keeps as a steak, 2 days.

Salt it in TP Core's **Salting Tub** before it goes off: put the stomachs in, then **Salt the Stomachs** (2 uses of salt a stomach, a plank and a flat stone), about 48 hours at full speed, slower in the cold (half at -5 C) and spoiling above 20 C, as the tub's fish and meat do. With Fish & Meat on, a stomach can go in a batch of meat as well and cures with it under Corn the Meat (not Country Cure: its ten days are for meat dried after; its 48 hours count as a cut's; the longest piece sets the time). Out of the tub it is a **Salted Calf Stomach** or **Salted Lamb Stomach**, its strength kept, fresh for a week.

Hang it to dry on TP Core's **Drying Frame** (Hang Stomachs, or drag it onto the frame's load in Drying Frame Info; only salted, only the frame). It dries by where the frame stands: usable at **30 days** at full speed, **fully dry at 60**. Full speed from 15 C, half at 5 C, a fifth at 0 C, very slow frozen; in the open and under a roof at full speed, through an open window at 0.65, in a shut room or a basement at 0.4 (still air: slower, but it dries); **by a fire** (a lit or banked fire within 2 tiles on its floor, TP Core's Fireside: 24 C banked and 28 C stoked in a room, the air plus 10 or 15 C elsewhere) at the fire's heat while its fuel lasts, a shut room or a basement at an aired room's 0.65 (the fire draws the air) and with no damp or muggy season (the fire's air is dry); damp outside air slows it down to 0.4, and in the open nothing dries while it rains. What can spoil it: a muggy season (above 22 C and humid) in 480 hours; while it is still fresh (its first nine days or so), rain on an open frame (5% each 48 hours, 25% at most) and flies above 15 C (rotten in 240 hours in the open, half as fast through an open window, none in a shut room or below ground). Above 35 C its rennet weakens, 2 points of strength an hour.

Take it down from 30 days (Take All) and it is a **Dried Calf Stomach** or **Dried Lamb Stomach**, its strength kept; the drier it was, the longer it keeps: 90 days at 30 days dried, about three years fully dry. Taken down sooner it comes off as it was hung, its drying kept on it: hang it again and it goes on.

| | Weight | Hunger | Keeps |
|---|---|---|---|
| Calf Stomach | 0.4 | -5 | 2 days fresh, rotten at 4 |
| Lamb Stomach | 0.15 | -3 | 2 days fresh, rotten at 4 |
| Salted (either) | the same | the same | 7 days fresh, rotten at 14 |
| Dried Calf Stomach | 0.15 | -5 | 90 days fresh (taken down at 30 days) to 1,095 (at 60) |
| Dried Lamb Stomach | 0.06 | -3 | the same |

The weights are our estimate of a milk-fed calf's and lamb's: no source gave one.

### 13. Liquid rennet

Rennet is soaked out of a dried stomach a slice at a time. A **Dried Calf Stomach** is 10 slices, a **Dried Lamb Stomach** 3; its tooltip says how many are left, and each slice cut takes its share of the weight. Right-click a dried stomach: **Soak Slices for Rennet**, with a sharp knife and a carried container of brine (Core's Stir In Salt makes it from clean water). Each slice needs 100 ml of brine; the brine may be topped up with clean water, but at least half of it must be Brine. A row a container: one slice, or all that fit. Cutting and soaking are one action. A part-cut stomach can still hang again on the Drying Frame to finish drying, its slices kept.

The brine turns to **Liquid Rennet (Steeping)**, which stays in its container (it can be thrown away, not poured) for **24 hours** at full speed: full from 15 C, half at 5 C, nothing while frozen. Then it is **Liquid Rennet (Fresh)**. Its strength is the slices' strength over the brine they soaked in: a slice in its 100 ml keeps its own strength, one slice in a litre makes a tenth of it.

Full strength sets 3,000 times its volume of milk: **20 ml sets a full 60 L vat**, so 100 ml is 5 vats, a calf stomach about 3,000 L and a lamb's about 900 L. A weaker rennet needs more (a third-strength one 60 ml a vat); the tooltip gives the strength and the dose. It loses **half its strength in about 6 months** at 10 C or cooler (a fridge counts as 4 C), twice as fast each 10 C warmer (3 months at 20 C, about 6 weeks at 30 C), a quarter as fast frozen outdoors, and not at all in a powered freezer. Below 10% strength it is **Liquid Rennet (Spent)**: about 20 months from full in a cool place. Poured together, two rennets mix their strength by volume: 900 ml at full strength and 100 ml at a third make a litre at 93%; enough fresh rennet poured onto spent makes it fresh again. Salty to drink, like brine. It sets milk in the copper vat (section 14).

### 14. Rennet in the vat and the set

The Stone Hearth window shows a **rennet slot** left of the vat's tank. A click or right click lists each carried container of liquid rennet with its strength, each with **A Full Dose** or **A Double Dose** for the milk in the vat, its strength counted (20 ml a full 60 L at full strength, so 17 ml of an 80% jar for 40 L); dragging a container onto the slot adds a Full Dose, and a container holding less gives all it has. The Stone Hearth's right-click menu has the same rows under **Add Rennet**. Spent and still-steeping rennet are refused with the reason.

Only raw milk takes rennet, whole or skim, cow's, sheep's or the game's animal milk, or a blend of them; scalded and soured milk are refused. Rennet goes in any time and waits for warm milk: the milk sets in **45 minutes at 32 C or warmer** with a full dose, half as fast at 28 C, not at all at 20 C or cooler (banked embers hold the vat at 35 C). The time goes with the dose: a double dose sets twice as fast and more is no faster; under a quarter of a dose nothing sets, and more rennet adds to what is in. Milk poured in afterwards thins the dose, milk taken out takes its share, and milk that sours before it sets loses the rennet. **Above 50 C before it has set the rennet is destroyed**: the slot clears, the milk stays milk, and it takes rennet again once cooler. Once set, heat no longer undoes the curd.

The set curd stays in the vat until it is cut and taken: nothing can be poured in or filled out, and the Culturing Pot, kefir pot and crock don't take it; Empty the Vat still pours it away. The vat's state is on its record (`tpdRennet` full-strength ml, `tpdRennetMl`, `tpdSet`, `tpdCurd`, `tpdRennetRuined`), and the lock is TP Core's kettle lock (`CauldronFluid` hook `locked`).

### 15. The fresh cheese

**Cut the Curd** (a button under the vat in the Stone Hearth window, and on its right-click menu) cuts the set curd with a sharp knife. The vat then holds **Whey (Fresh)** with the curd settled at its foot, settling 15 minutes. Per 10 L of milk:

| Milk | Curd (drained) | Whey left in the vat | Whey in the curd, dripping out |
|---|---|---|---|
| Cow's (or animal milk) | 1.2 kg | 7.8 L | 1 L |
| Sheep's | 2 kg | 7 L | 1 L |
| Skim cow's | 0.6 kg | 8.4 L | 1 L |
| Skim sheep's | 1 kg | 8 L | 1 L |

**Take the Curd** ladles all of it into a carried cloth (Cheesecloth, Dish Cloth, Ripped Sheets or Sheet): one **Fresh Cheese (Draining)**, weighing its curd, the whey still in it and the cloth. It drains **6 hours** anywhere, most of the whey in the first hours, and gets lighter as it goes; its tooltip counts down. **Unwrap the Cheese** (right-click, once drained) gives **Fresh Cheese** pieces of 0.25 kg, the last at its share, and the cloth back: Ripped Sheets dirty, a Dish Cloth wet, the others as they went in. A whole-milk piece is 750 kcal (hunger -20), a skim piece about 330. Fresh Cheese is a vanilla cheese for recipes and dishes, and keeps by place on TP Core's PlaceKeeping: about 4 days at 20 C and 7 at 5 C (its 6 / 9 days are a 15 C cellar's), nothing frozen; its clock is `tpdCheeseKeep`, on the ledger `TraditionalPreservationDairyCheese`. Whey (Fresh) drinks as water with a small food (about 245 kcal a litre) and a little cheer; filled out of the vat as any fluid once the curd is out.

### 16. The Draining Board

A grooved plank on legs sloping to a spout over a bucket. Up to **4 Fresh Cheese (Draining)** lie on it (**Put On the Board** on its right-click menu, or drag them onto its cells in Draining Board Info). They drain as they would anywhere, but the whey they drop runs into its **10 L bucket** instead of being lost (past full it runs to the floor). The bucket takes only that whey; fill containers from it with vanilla's fluid rows, **Drain Whey**, or by dragging an empty container onto its tank. **Unwrap Done** unwraps the drained bundles into the inventory, **Take All** gives every bundle back as it is. Hovering a bundle's row shows its tooltip as in the loot window (once drained the row goes on as its firming: *Fresh Cheese now; firming 60%, Firm Curd in 8 h*); a right click gives **Take Off** and **Unwrap** for that bundle alone. A board with bundles on it or whey in its bucket can't be picked up. Its record is `tpdBoard` in its movableData; tiles 190 to 201 (the board, its bundles one overlay a count, the whey in its bucket).

### 17. Whey sours

Whey never spoils: it sours. **Whey (Fresh)** is the sweet whey the curd leaves (ricotta wants it sweet); it turns to **Whey (Souring)**, then **Soured Whey**, which keeps for good (Iceland's sýra: summer whey kept in barrels in the larder floor, food stored in it a year or more). Growing sourer after that is flavour only. All three drink the same (about 245 kcal a litre, a little cheer). It ages by place on TP Core's FluidAgeing (the `whey` kind, `TraditionalPreservationDairyWhey.lua`), on its own curve, rate 1 at 20 C:

| Where | Sweet for | Soured in |
|---|---|---|
| 28 C (by a lit fire) | about 4.5 hours | about 5 days |
| 20 C | 6 hours | a week |
| 12 C | a day | about 4 weeks |
| 8 C (a cool larder) | about 2 days | about 2 months |
| 4 C (a fridge) | about 2.5 days | about 10 weeks |
| Frozen | stops | stops |

One age for the whole lot, the older winning: sweet whey poured onto souring whey sours with it, and the Draining Board's bucket ages its whey the same way (each drop takes the bucket's age). Its tooltip says *Sweet for ... here, soured in ...*, then *Souring: soured in ... here*. It always sours, whatever Dairy's milk settings say; vanilla's Food Spoilage sets its speed.

### 18. Ricotta

Once the curd is out, the whey left in the vat gives up its last protein when it is stoked hot: at **90 C** the **ricotta** forms and floats on what is left, **Scotta** (ricotta's whey). How much, by weight of the whey:

| Whey | No acid | Full dose of acid |
|---|---|---|
| Whey (Fresh) | 3.7% (0.32 kg from 8.8 L) | 5.5% (0.48 kg from 8.8 L) |
| Whey (Souring) | half | half |
| Soured Whey | none | none |

**Add Acid** puts in a full dose for the whey, or all there is when short: **vanilla Vinegar**, a use for every 6 L of whey (about 16 ml a litre), or **Soured Whey** from a carried container, a tenth of the whey's volume (Italy's *agra*, acid whey). Rennet and acid are either / or, so in the Stone Hearth window the vat's one slot is the acid's once it holds whey with the curd out, ricotta or scotta: a click or right click opens its menu (what is in, what a full dose takes, a row for vinegar and one for each Soured Whey container), dragging a Vinegar or a container of Soured Whey onto it gives a full dose; it shows what went in (*2 uses*, *1.2 L*) and the dose, amber when part, *no ricotta* in red for Soured Whey in the vat, *used* once the ricotta has risen. The vat's right-click menu has Add Acid too. It goes in any time before the ricotta forms, or while it rises (the slot reads *Add while rising*): then it tops the ricotta up to the full dose's and the rise starts over. The acid is counted on the vat (`tpdAcid`, the whey ml it doses; `tpdAcidMl`, its own ml), not poured as fluid: Soured Whey poured onto sweet whey would sour the lot. More whey poured in thins the dose, whey taken out takes its share; its litres join the scotta.

The ricotta **rises 10 minutes**, then **Skim the Ricotta** ladles all of it into a carried cloth while the vat is **85 C or hotter** (cooler, the tank says to heat it again): one **Ricotta (Draining)**, the fresh cheese's bundle. It drains **8 hours** (no whey drips out to collect), on the Draining Board too; **Unwrap the Ricotta** gives **Ricotta (Fresh)** pieces of 0.25 kg (375 kcal, hunger -15; about 150 kcal per 100 g) and the cloth back as the fresh cheese does. It keeps by place a little under the fresh cheese: about 3.3 days at 20 C and 5.7 at 5 C (its 5 / 7 days are a 15 C cellar's), on the same ledger. The ricotta locks the vat until it is skimmed. The scotta left drinks as water with a small food (about 190 kcal a litre), doesn't age, and is filled out or emptied as any fluid (pigs later). Vat keys: `tpdAcidUses`, `tpdAcidSouredMl` (what went in, for the slot), `tpdRicottaKg`, `tpdRicottaAt`, `tpdRicottaWheyMl`, `tpdRicottaFactor`; the module is `TraditionalPreservationDairyRicotta.lua`.

### 19. Culture and the firm curd

The brined cheese starts from a firmer, sourer curd than the fresh cheese, as feta and sirene do: the curd drains about a day, souring as it goes (feta's: about 20 hours, to pH 4.6-4.7; slower in winter). Traditional feta soured it with the raw milk's own bacteria, modern feta with a yogurt culture; here a culture is **optional** and makes it surer and sooner.

**Add Culture** (a window button under the vat while the raw milk has no rennet yet, and a row on its right-click menu) lists the cultures carried: a **Yogurt**, a **Jar of Yogurt**'s portion or the crock's **Active Yogurt Starter** (a cup's 250 ml each, used whole, the cup back empty), or **Whey (Souring)** or **kefir** from a container holding only that, up to a full dose. A full dose is **about 1% of the milk** (0.1 L for each 10 L; our estimate), counted on the vat as the milk it cultures (`tpdCulture`, `tpdCultureMl`), not poured in, so the milk stays milk for the rennet. Milk poured in after thins it, milk taken out takes its share, and **above 50 C the heat kills it**, as it does the rennet. The vat's tank says *no culture*, *cultured* or *cultured 50%*. Cutting the curd carries the dose into the curd (`tpdCurdCulture`) and into its cloth.

A Fresh Cheese (Draining) unwrapped once drained (6 hours) is **Fresh Cheese**, as always. **Left on**, its curd goes on souring and giving up whey: **Firm Curd** at about **20 hours at 20 C cultured, 30 without** (our estimate), a part dose between, slower in the cold on milk's souring curve (a 15 C cellar half the speed, a fridge a fifth), not at all frozen; the clock is the bundle's own (`firmAge` on its draining record, process `curdSouring` on the cheese keeper's ledger), counted where it lies, on the Draining Board too. The tooltip counts down: *Drained: unwrap it for Fresh Cheese*, *Left on: Firm Curd in about 12 h (cultured)*, then *Firm and sour: unwrap it for Firm Curd*. Firming drives out a sixth of the curd's weight as whey (**about 1.0 kg per 10 L of cow's milk, 1.7 of sheep's**, against the fresh cheese's 1.2 and 2.0), which drips into the board's bucket; the pieces keep all the curd's food (a whole-milk piece 900 kcal). Unwrapped part-way it is Fresh Cheese at the weight it has come down to.

**Firm Curd** pieces (0.25 kg) are for the Brine Barrel: unsalted, they keep only about **2 days at 20 C** (3 / 5 cellar days on the cheese keeper). Module `TraditionalPreservationDairyCulture.lua`; the firming is in `TraditionalPreservationDairyCurd.lua`.

### 20. The brined cheese

Modelled on the white brined cheeses: Greek feta, Bulgarian sirene, Romanian telemea, the Russian and Moldovan *brynza*. It ripens in TP Core's **Brine Barrel** (Build menu, Furniture, Carpentry 3), one kind to a barrel.

1. **Pack Firm Curd**: 8 pieces at least (one 20 L vat's), 60 at most. Fresh Cheese is refused: too soft and sweet.
2. **Pour In Brine**: Brine and clean water in any share, from the barrel's menu or dragged onto its tank, **0.25 L a piece** (2 L for 8, 15 L for 60); tainted water is refused. Core's Stir In Salt makes Brine from salt and water (a litre of Brine takes 5 uses). The tank shows the litres still needed and the strength: **under 2 L of Brine in 10 too weak** (about 5% salt: the cheese goes soft and slimy and the batch spoils halfway through ripening), **2 to 4 in 10 right** (feta's 6-8% is about 3 in 10), **5 in 10 and up too strong** (it keeps, but comes out hard and over-salty: each piece +5 unhappiness). Pour in water to weaken it, Brine to strengthen it. Unpack gives the curd and the brine back.
3. **Salt the Curd**: a use of salt for every **4 pieces** rubbed in (about 5% of their weight, sirene's dry salting). Nothing else: no cloth, lid or stone, the cheese stays open under its brine.
4. **Ripening**, each piece on its own clock from its salting, by the place the barrel stands in: **about 60 days at 12 C**, 50 at 15 C, 30 at 20 C, about 8 months at 4 C, stopped frozen. **72 hours above 25 C while anything ripens spoil the barrel**. The window shows the time to the last piece ripe, the speed and the hours too warm.
5. **Ready**: take the ripe cheese out a piece at a time (**Take Brined Cheese**, One or All); pieces still ripening stay. Under its brine it keeps **about a year in an 8 C cellar**, half that at 15 C, two months in a warm room.
6. **Brined Cheese**: 10% lighter than the curd that went in (0.225 kg a piece) with all its food (900 kcal a whole-milk piece, hunger -20). It is used as vanilla's Cheese is: sandwiches, burgers, pizza and the rest (a piece adds to about four sandwiches), a fishing lure, and **Make Pizza** takes it as its cheese. Out of the brine it keeps by place: **about 2 weeks at 20 C, 5 weeks in the cold** (21 / 30 days at 15 C, its own keeper `tpdBrinedKeep`), coming out as far into those days as the barrel was into its year.
7. **Old brine goes back in.** Good Brine (Cheese) pours over the next batch's curd as Brine and water do, and mixes with them by shares. It carries the strength it had in its barrel (noted on the container it was drained into; with no note, about 6.5% salt: right). A tenth of the brine or more from an old batch ripens the new one **25% faster** (back-slopping, as the kraut's starter; our number), less in proportion; the band and Working bar say so. While it ripens the cheese and its brine trade salt and water (a strong brine salts the cheese, a weak one draws salt out), so once ready the brine's strength has gone **halfway to about 6.5%** (2.5 in 10), and that is the strength it drains at. Unpack gives old brine back as Brine and water.
8. **More curd any time.** A barrel already holding cheese takes more Firm Curd in among it (60 pieces in all), the same three steps: pack, pour brine to cover every piece (0.25 L each, the old ones too), Salt the Curd (a salt per 4 new pieces). Each new piece ripens on its own clock, on the barrel's own old brine (25% faster); the band reads *30 ready, 30 ripening, ready in about ...*, and only ripe pieces come out. Brined Cheese taken out goes back as it is, already salted. It is one brine: too warm (72 h above 25 C) or too weak while the new curd ripens spoils the whole barrel, ripe cheese included. Unpack takes back only the new curd, the brine stays.
9. **When brine becomes Brine (Cheese).** Only once ripe cheese has sat in it **3 days** (counted from a piece ripening, or going back in), or old brine went into it (poured in as it is, or a tenth or more mixed in). Until then it is Brine and water: no head start for curd added, and Drain Brine gives it back as Brine and water at its strength.
10. **Brine (Cheese)** stays once the last piece is out: it ages on its own (mouldy in about 3 weeks at 20 C, as kraut brine), drains into containers, or takes fresh Brined Cheese back under it (0.25 L a piece), each piece keeping on from its own age.

The barrel's record (`tpBrineBarrel`, Core's) holds the curd as `curds` while packing, then `pieces` (food, weight, days kept), `band` (Weak, Right or Strong), `ripen` (hours at 12 C), `hotHours`, and `spoiledBy`. Processes `cheeseRipen`, `cheeseHot`, `cheeseKeep`, `cheeseBrine` on this mod's ledger; tiles 202-205 (the curd at the rim, then under its brine, S and E). Modules `TraditionalPreservationDairyBrinedCheese.lua` and `client/TraditionalPreservationDairyBarrelUI.lua` (its words and window pieces).

### 21. The pressed hard cheese

A pressed, ripened wheel, cut into pieces: a farmhouse hard cheese of the Cheddar and tomme kind (user, session 91). The vat sets the milk as for the fresh cheese (sections 14 and 15); what makes it hard is cooking the cut curd, the press and months of ripening.

1. **Cook the Curd.** Once the curd is cut, stoke the fire: from **37 C** the curd cooks (the scald, which firms it and drives out whey), **30 minutes in all**, counted while the vat is 37 C or warmer. Bank the fire to hold it: banked embers bring the vat back toward 35 C. A curd that goes past **45 C** while it is in the vat is **tough** (cooked too hot, a skin forms that holds the moisture in): it still presses and ripens, but each of its pieces is +5 unhappiness. The tank says *Cooking the curd: 18 / 30 min*, then *Cooked curd, 2.2 kg: press it*; before that, *fresh, or cook it: 37-45 C*. No new button: a curd taken before it has cooked is the fresh cheese's, as always.
2. **Take the Curd** ladles the cooked curd into a carried cloth as **Cheese (Pressing)**. Past **4 kg** of pressed curd it fills **two equal bundles** and needs two cloths (a hoop holds 6 kg at most: 60 L of sheep's milk is 2 x 5.7 kg). Per 10 L of milk:

| Milk | Pressed | Ripe | Food (all kept) |
|---|---|---|---|
| Cow's (or animal milk) | 1.1 kg | 1.0 kg | about 1,000 kcal a piece |
| Sheep's | 1.9 kg | 1.7 kg | about 930 kcal a piece |
| Skim, either | half | half | the fresh skim cheese's food |

Sources: Teagasc's farmhouse figures (about 0.11 kg a litre), Guelph's Cheddar (10 kg per 100 kg of milk), Manchega sheep's milk (about 20%). The food is the milk's less what its whey carries off.

3. **The Cheese Press** (Build menu, Furniture, Carpentry 1: 3 Planks, 4 Nails, 2 Stone Blocks, an empty Bucket, hammer and saw kept): a low bench with two wooden hoops and a bucket under its spout. **Put In** a Cheese (Pressing) from its right-click or drag it onto the hoops in Cheese Press Info: a follower board and a Stone Block go on it, and it presses **12 hours**, by time alone. **Take Done** gives each pressed one as an unsalted **Green Cheese Wheel** and its cloth back (dirty where the game has one); **Take All** takes every bundle out: a pressed one as its wheel and cloth, the same as Take Done, one still pressing as the bundle it is, which presses on when put back. The piece list's rows have their tooltip on hover and Take Out and Take the Wheel on a right click. **Its whey**: the curd carries the whey it took out of the vat, a litre per 10 L of milk (the Draining Board's figure, our estimate: no measured press figure was found), and gives it up as it presses, most in the first hours (1 - (1 - t)^2 of it by the share of its 12 hours), off the spout into the **10 L bucket** as Whey (Fresh), ageing there as the board's (past full it runs to the floor). The bucket takes only that whey; **Drain Whey** (menu and window) or an empty container dragged onto its tank fills from it, as do vanilla's fluid rows. A bundle carried weighs its whey too; it drips only in the press. A press with wheels in it or whey in its bucket can't be picked up.
4. **Unsalted curd keeps only about 2 days at 20 C** (Firm Curd's days), from the moment it goes into its cloth: one clock, carried, in the press and on the wheel, until it is salted.
5. **Salt the Wheel** (its right-click): a use of salt a kg, from anything in reach. Its ripening starts.
6. **Ripening**, by the place it is kept, on the wheel item itself (no station): rate 1 at 12 C (the optimum of the Cheddar study), doubling every 10 C (x0.57 at 4 C, x1.74 at 20 C), stopped frozen. Past 18 C cheese ripens with off-flavours, so warm is faster but not better. **72 hours above 25 C spoil it**, as the brined cheese.

| Kept at | Young (a Cheese Wheel) | Mature |
|---|---|---|
| 4 C | about 105 days | about 315 days |
| 12 C | 60 days | 180 days |
| 20 C | about 35 days | about 105 days |

It reads **Green Cheese Wheel** until young, then **Cheese Wheel**, losing a tenth of its weight on the way (the food stays). A Green Cheese Wheel **can't be cut**.
7. **Keeping**: salted and uncut, about **a year at 12 C**, about 4 months at 20 C. **Cut a Piece** or **Cut All** (right-click, a sharp knife) gives **Hard Cheese** pieces of 0.25 kg, the last at its share; a wheel cut part-way becomes a **Cheese Wheel (Cut)**, which keeps as its pieces: **about 3 weeks at 20 C, 6 or so cold** (32 / 45 days are a 15 C cellar's). Pieces from a **mature** wheel are -10 unhappiness; a tough curd's +5.
8. **Hard Cheese** is used as vanilla's Cheese is (its EvolvedRecipe line, a fishing lure), and **Make Pizza** takes it.

The vat's keys: `tpdCook` (hours cooked), `tpdTough`, `tpdHardKg`, `tpdHardFood`, `tpdHardMilk`. A bundle's record `tpdPressing` (kg, food per kg, milk, tough, cloth, hours pressed, its `unsalted` clock); the press's `tpdPress` in its movableData; a wheel's `tpdWheel` (its `unsalted`, `ripen`, `hot` and `keep` clocks on the `TraditionalPreservationDairyHardCheese` ledger); a piece's `tpdHard` and its keeper clock `tpdHardKeep`. A bundle's `dripMl` and `collected` (the board's whey keys). Tiles 206-215 (the press with its bucket, its stones by the count of wheels, then the whey in its bucket; S and E). Modules `TraditionalPreservationDairyHardCheese.lua` and `client/TraditionalPreservationDairyPressUI.lua`.

### 22. Eggs in limewater

Eggs put down in spring under limewater kept through the winter lull (USDA Farmers' Bulletin 1109, 1920: about 9 eggs a litre, good 6-10 months; Child, 1832: winter-laid eggs kept 18-20 weeks, summer-laid 10-11). They go into TP Core's **Brine Barrel**, one kind to a barrel. Limewater is TP Core's: Stir In Slaked Lime turns clean water into Milk of Lime, which settles to Limewater in 24 hours.

1. **Pour In Limewater** into an empty barrel (menu, or dragged onto its tank): **9 L at most**, a litre covers **9 eggs** (80 in all).
2. **Put In Egg** (Egg, Wild Egg, Turkey Egg; One or All, or dragged onto the cells): **3 days old at most**, never fertilised, cooked or part-eaten. No salt, no seal: each egg keeps from the moment it goes in. Eggs go in all season while the limewater covers them; **Pour In Limewater** on a barrel of eggs covers more.
3. **Keeping**, each egg on its own clock, by the place the barrel stands in: **about 6 months at 0-8 C** (a cellar), 3 months at 15 C, about 6 weeks at 22 C. Eggs put in **from June to August keep two thirds as long** (by the month they go in). An egg's clock starts where its own fresh days were: one 3 days old has used 3/14 of its keeping already, so the fresher the better.
4. **Take Egg**: the oldest comes out first, as the vanilla egg it was, named **Egg (Limed)** (+5 unhappiness: lime taste, a thin white), as far into vanilla's 14 fresh days as it was into its keeping, so time in the barrel is never given back. Every vanilla egg recipe takes it. A limed egg goes back in as it is, until it is stale.
5. **Past its keeping** an egg is counted in the band (*2 eggs past their keeping*); taken out it is stale, then rotten, one egg at a time. The barrel itself keeps.
6. **Cover it with a Plank** (TP Core's Cover with a Plank; Uncover gives it back, any time). Uncovered, the limewater takes up the air and goes **flat in 30 days**; the band warns a week ahead and the Station block's *Air* row says how long. Flat, no egg goes in, and the eggs in it **age as any egg** (vanilla's pace by place, Food Spoilage in) from where their keeping had got to: take them out, drain the flat limewater, pour fresh. Covered, nothing goes in or out.
7. **Frost cracks them all**: six hours frozen in all (TP Core's Frost at 0 C, the *Frost harms* sandbox on) and the barrel spoils, every egg lost. A basement never freezes.
8. **Limewater** stays once the last egg is out: put fresh eggs back under it, or drain it into containers.

The barrel's record (`tpBrineBarrel`, Core's) holds `eggs` (`fullType`, `keep` in days at a cellar's pace, `speed` 1 or 1.5), `keepMarks`, `eggHour`, `frost`, and Core's `cover`, `air`, `airAt`, `flatAt`. A limed egg carries its speed in `tpdLimed`. Process `limedKeep` on this mod's ledger. The window's cells are eggs on their sides (`TPCell_Eggs`); the open barrel shows the eggs under their limewater, grey once it is flat, or the limewater alone (tiles 216-223, `tools/egg_art.py`, the sheet grown to 28 rows; 220-221 are the salted eggs'). Modules `TraditionalPreservationDairyLimedEggs.lua` and `client/TraditionalPreservationDairyLimedEggsUI.lua` (its words and window).

### 23. Salted eggs

Eggs cured about a month in strong brine: the yolk firms, the white turns salty (Xu et al. 2017: 10-25% brine, 20% best, 28-35 days at 25 C; duck eggs are traditional, hen eggs work). Always cooked before eating. They go into TP Core's **Brine Barrel**, one kind to a barrel (a barrel of limed eggs takes none).

1. **Pour In Brine** into an empty barrel (menu): TP Core's Brine, or Brine and water **7 in 10 Brine at least** (about 18% salt); weaker is refused. **9 L at most**, a litre covers **9 eggs** (80 in all). Brine dragged onto an empty barrel's tank starts salted eggs when it is 7 in 10 or stronger; a weaker mix starts the brined cheese.
2. **Put In Egg** (Egg, Wild Egg, Turkey Egg; One or All, or dragged onto the cells): any good egg, not stale, fertilised, cooked or part-eaten. No salt, no seal. The eggs of a kind put in on one day are one **batch**.
3. **The eggs draw salt**: each fresh egg takes the same salt (`SALT_PER_EGG`, a full barrel of 80 about 1 in 10, the salt a cured egg holds; a smaller batch weakens its smaller brine by the same share). Under **7 in 10** no fresh egg goes in. **Stir In Salt** (TP Core, menu and window) stirs carried salt into the brine, 5 uses a litre of its water, up to saturated; pouring stronger brine in works too.
4. **Curing**, each batch on its own clock, by the place the barrel stands in: **28 days at 20 C**, half as fast at 10 C, a quarter at 5 C, none at 0 C or below, 1.4 times at 30 C.
5. **Stages**: Curing, then **Ready** for half a cure more (days 28-42 at 20 C), **Overcured** (saltier: thirst +5, unhappiness +5) to three cures, **Deteriorating** (the yolk's oil goes rancid: unhappiness +15) to four, then **Rotten** (about 16 weeks at 20 C). Not kept for ever in brine.
6. **Take Ready** gives the ready eggs, furthest along first; **Take All** any egg, furthest along first; right-click a batch's row in the window for its own Take. An egg comes out as a **Salted Egg** (*Salted Turkey Egg* and so on) with its egg's food and weight, its stage in its name (*Salted Egg (Overcured)*; a ready one plain), thirst 15 (less while curing). It is raw and dangerous uncooked; boiled 15 minutes. It keeps **40 days** out of the brine (vanilla's clock). One taken out before Ready keeps only what its cure earned: it comes out as old as the share of its fresh days the batch's oldest egg had used going in (of the 40), less by its cure. Evolved recipes: rice, soup, stir fry, salad and sandwich (cooked).
7. **Put back**, a Salted Egg cures on from its stage, a batch of its own, its days out kept; it doesn't weaken the brine.
8. **Frost**: strong brine freezes only far below zero: six hours at **-15 C** or colder (TP Core's Frost, the *Frost harms* sandbox on) cracks every egg and spoils the barrel.
9. **Brine** stays once the last egg is out, at its strength: put eggs back under it, or drain it (Brine and water at its strength). Cover with a Plank works as for the limed eggs (no air clock: brine keeps).

The barrel's record (`tpBrineBarrel`, Core's) holds `batches` (`id`, `fullType`, `count`, `cure` in cures of 28 days at 20 C, `day`, `month`, `date`, `used` (the share of its fresh days its oldest egg had used), `back` and `out` for eggs put back), `nextBatch`, `cureMarks`, `frost`, and Core's `brine` and `brineSalt` (its strength). A Salted Egg carries `tpdSalted` (`cure`, `from`). Process `saltedCure` on this mod's ledger; frost point `frostAt-15`. The window lists the batches under its buttons (Core's piece list); the open barrel shows the eggs under brine (tiles 220-221). Icon `Item_SaltedEgg` (`tools/egg_art.py`, mock C). Modules `TraditionalPreservationDairySaltedEggs.lua` and `client/TraditionalPreservationDairySaltedEggsUI.lua`.

### 24. Acid curd: tvorog and paneer

Cheese with no rennet and no copper vat needed (`TraditionalPreservationDairyAcidCurd.lua`).

**Tvorog** (cultured). Soured milk, whole or skim, cow's or sheep's or a blend, held warm separates into curd and **Soured Whey**: an hour at 40 C or more, which the Stone Hearth's cauldron gives over banked embers (50 C); the copper vat's banked 35 C takes about 3 hours; nothing under 30 C. Raw milk left in a warm vat sours and goes on to tvorog by itself. Steamed (85 C) while it forms or after, it comes out **Tvorog (Dry)**: the same food, a little unhappiness. The tank says *Tvorog forming: curd in ...*, *too cool to curdle*, then *Separated: take the curd*.

**Paneer** (direct). Fresh or scalded milk steaming in the cauldron: **Add Vinegar** (menu row and window button) takes a use for each 3 L and curdles it at once; short of vinegar, it curdles that share. Not in the copper vat.

**In a pot.** A carried pot of milk at 85 C or more: **Strain the Curd** for soured milk (dry tvorog), **Curdle with Vinegar** for fresh or scalded milk (paneer), straight into a carried cloth. The sour whey stays in the pot.

| Per 10 L of milk | Whole | Skim |
|---|---|---|
| Tvorog | 1.8 kg | 1.6 kg |
| Paneer | 2.0 kg | 1.2 kg |

The rest is Soured Whey, about 1 L of it dripping from the curd. The curd's food is what the milk had less what its whey keeps, so they never hold more than the milk: about 230 kcal per 100 g of whole cow's tvorog, 66 of skim, 210 of whole paneer.

Once formed the cauldron or vat holds the curd as a cut rennet curd (locked until taken): **Take the Curd** into a cloth gives **Tvorog (Draining)**, 8 hours, or **Paneer (Draining)**, 1 hour, on the Draining Board too; **Unwrap** gives 0.25 kg pieces: **Tvorog (Fresh)**, **Tvorog (Dry, Fresh)**, **Paneer (Fresh)**. They keep by place as Firm Curd, about 2 days at 20 C and 3.5 at 5 C, and count as cheese in dishes. The cooked-curd steps of the hard cheese leave an acid curd alone.

## Sandbox options

Under Traditional Preservation (Dairy):

| Option | Default | What it does |
|---|---|---|
| Yogurt setting time (hours) | 6 | Hours wrapped milk takes to set at its best (40 to 45 C) |
| Starter culture time (hours) | 24 | The crock's first stage at its best; the second takes half as long |
| Temperature sensitivity | Normal | Off, Forgiving, Normal or Harsh. Off runs at full speed in any weather; the milk still has to cool before the wrap goes on |
| Milk goes off | On | Raw milk sours, then spoils; scalded milk spoils without souring |
| Milk spoiling speed | 1 | 2 goes off twice as fast, 0.5 keeps twice as long; multiplies vanilla's Food Spoilage (`FluidAgeing.foodRotSpeed`) |
| Butter keeps by place | On | Butter and Salted Butter go rancid by place; off, they never spoil, as vanilla's. Clarified Butter never does |
| Yogurt keeps by place | On | Yogurt, a Jar of Yogurt and an Active Yogurt Starter keep by place (see Yogurt that keeps); off, vanilla's 10 days anywhere |
| Frost harms | On | Six hours at 0 C or below turn wet kefir grains Hungry, separate kefir and thaw yogurt; each frozen hour wears an Active Yogurt Starter down (see Frost). Off, the cold does no harm |

## Tuning

Volumes, temperatures, cooling times, the setting and culture curves, the crock's amounts and XP are at the top of `42/media/lua/shared/TraditionalPreservationDairy.lua`; carried milk's heat record is in `TraditionalPreservationDairyCarry.lua` beside it, wrapping in `TraditionalPreservationDairyWrap.lua`. The pottery and wrapping recipes are in `42/media/scripts/TraditionalPreservationDairy.txt`, the items in `..._items.txt`, the stations' build recipes in `42/media/scripts/entities/`. The Stone Hearth's cauldron and fire rules are TP Core's (`CauldronFluid.lua`, `Fire.lua`).

`python3 tools/build_tileset.py` (needs Pillow) paints the Culturing Pot, the crock and their stage overlays and writes `42/media/traditionalpreservationdairy.tiles`, `42/media/texturepacks/traditionalpreservationdairy.pack`, the icons and the generated `42/media/lua/shared/TraditionalPreservationDairy/Tiles.lua` (don't edit it by hand). `luajit tests/test_tiles.lua` checks the entity scripts against it. The wrapped containers' icons are painted there too, from vanilla's own icons (`towel_wrap`). `python3 tools/build_model.py` (needs Pillow and numpy) writes the towel bundle, `42/media/Models_X/TowelBundle.glb`, a narrow copy for the tall ceramic jar (`TowelBundleTall.glb`) and its texture; each container's size is the scale of its `TowelBundle_*` model in the items script, worked out there from vanilla's meshes.

`luajit tests/test_incubator.lua` checks the rules (cooling, setting, mixing, refusals, the crock, catching up), `tests/test_menu.lua` the right-click menus on stand-ins for the engine, `tests/test_jar.lua` the Jar of Yogurt (portions, food, weight, the empty jar back), `tests/test_baking.lua` the milks added to vanilla's recipes, `tests/test_console.lua` the debug console, `tests/test_frost.lua` frost, `tests/test_ricotta.lua` ricotta, and `luajit tools/season_report.lua` prints the season tables (golden-checked by `tp test Dairy`).

## Realism notes for review

**Claims taken as real practice**
1. Milk for yogurt is heated to about 85 C first: it kills competing bacteria and changes the whey proteins, so the yogurt sets thicker.
2. The starter goes in at about 40 to 45 C; much hotter kills it, much cooler and it sets slowly or not at all.
3. A wrapped pot, or one set by the embers, holds that warmth long enough to set overnight, in roughly 4 to 8 hours.
4. A spoonful of the last batch starts the next. Lost starters were regrown from grain or bread in warm milk.
5. Cow's and sheep's milk were freely mixed in the same pot.
6. A cellar takes the edge off the seasons and runs a month or two behind them, cool in summer and above frost in winter.

**Simplifications made for play**
- One yogurt or starter sets a whole pot, whatever its size (real practice is 3 to 5% of the milk).
- The cauldron's heating and the pot's cooling are simple exponential curves. The hold at the scald is 20 minutes at 85 C or more in all (real practice: 20 to 30 minutes at 85 C, or a few at 90 to 95), counted whether or not the minutes run together.
- Temperature during setting slows it but never spoils a batch.
- An open roof is the hour's air, a shut room the 3-day mean, an aired room the day's (both 22 C while the grid is on); a basement follows the ground (the 10-day mean's own 30-day mean) two fifths as far from 10 C; room heating isn't modelled beyond a fire within 2 tiles.
- Milk goes off (TP Core's `FluidAgeing`): raw milk turns to its Soured twin at 36 hours' worth of 20 C and to its Rotten one at
  72; scalded milk (held 20 minutes at 85 C or more) skips souring and goes by its Scalded twin (`SCALDED_MILKS`, "Cow's Milk (Scalded, Fresh)") until raw milk
  is mixed in; it spoils to its milk's Rotten one. The curve (`MILK_CURVE`) and the hours are at the top of the main Lua file. Its age
  lives in the container's ModData (`tpFluidAge`, TP Core's key) and on Dairy's weather ledger (`milkOpen` and so on).
- Any milk bakes, fresh, scalded or soured: vanilla Make Cake Batter, Prepare Muffins and Make Bowl of Cereal take all
  three milks and their scalded and soured twins (`SOUR_BAKING`, `bakingMilks`; TP Core's `Recipes.addFluids` widens
  their fluid line at `OnInitWorld`). Vanilla took cow's only (cereal sheep's too). Make Mildew Cure takes its milks
  scalded too, never soured (`SCALDED_ONLY`, `scaldedMilks`): store milk poured out is scalded.
- Cream rising (`TraditionalPreservationDairyCream.lua`): 24 rising hours, always the full share; a pan counts every
  unfrozen hour (ledger process `creamRise`, record `hours`), a deep vessel each hour at `DEEP_RISE_CURVE` (1 at 10 C,
  2/3 at 15 C, 1/2 at 20 C; ledger process `creamDeep`, record `work`). Real gravity creaming took 12 to 36 hours (shallow pans 24 to 36 in a cool dairy, deep cans in
  cold water about 24); old trials measured about 0.44% fat left in shallow-pan skim and 0.17% in cold deep setting.
  Heat over about 62 C kills the antibody, and milk held at 63 C for 30 minutes already creamed slowly and
  incompletely: here scalded milk throws none.
- Churning (`TraditionalPreservationDairyChurn.lua`, `TPChurnButter`, `TraditionalPreservationDairyButterUI.lua`):
  entity `Churn`, a 6 L vanilla fluid container; its whitelist (creams and buttermilks, each gone off too, as the milk
  clock turns them in place) is set from Lua on each look, since a script whitelist resolves fluid names as scripts
  load; input-locked while it holds buttermilk (TP Core's FluidAgeing unlocks for its swap). One timed action a
  Butter, the plan from `M.churnPlan`. Vanilla's `Base.ChurnBucket` build and `Base.churn_butter` are hidden at
  `OnInitWorld`: `needToBeLearn = true` and the `CannotBeResearched` tag (the build list leaves out recipes not
  learned). Pour Off and the tank's drag use TP Core's `Pour.queue` (vanilla's pour).

## Engineering notes

- The pot's milk, temperature, starter, stage and set hours live in the station's ModData (`tpdIncubator`), the crock's in `tpdCrock`, and hot milk carried in a container in `tpdCarry` (`ml`, `c`, `hour`, `scalded`). Never rename them once the mod is out.
- Cream rising: a container's or a Setting Pan's record is `tpdCream` in its ModData (`litres`, `hours`, `work`, `pan`, the ledger marks); a pour that changes the amount starts it again. The Setting Pan is the item `SettingPan`, `ItemType = base:moveable` with `WorldObjectSprite` tile 34 (34 and 35, overlays Milk 36, Cream 38, which name it as their `CustomItem`), and a 5 L `FluidContainer` component in its item script that vanilla's placing moves onto the station and its pick-up back; its milk's age is TP Core's `tpFluidAge` on the object. The fluids `Cream`, `SourCream`, `RottenCream`, `SkimCowMilk`, `SkimSheepMilk`, their `Scalded` and `Sour` twins, `Buttermilk`, `SourButtermilk`, `RottenButtermilk`, `SkimCowKefir`, `SkimSheepKefir` and their `Separated` twins keep their names once the mod is out.
- The stomach (`TraditionalPreservationDairyStomach.lua`): the age at slaughter on the carcass's ModData (`tpdAgeDays`, by the wrap of vanilla's global `setAnimalBodyData`, TP Core's `Wrap.method("_G", ...)`) and whether its stomach is taken (`tpdStomachTaken`); a stomach's strength in its ModData (`tpdStrength`). The wrap of `ButcheringUtil.butcherAnimalFromGround` gives it, and the wrap of `ISRemoveMeatFromAnimal.complete` when the meat comes off the hook (`M.stomachFromHook`: the hook's animal carries the carcass's ModData). On TP Core's Salting Tub it is the kind `stomach` with the start row `saltStomach` (the tub's fields `cureHours`, `cureDone`, `warmHours`, `cureMarks`, `warmMarks`; ledger processes `stomachCure` and `stomachWarm`), and with Fish & Meat a join of its `meat` kind (`M.joinMeat`, on `OnGameBoot`). Its words are the kind's own (`SaltingTubUI.kindWords`). The tub's overlay of stomachs is tile 60-61 (`tools/stomach_art.py`, as `WIP/TPCore/art/stomach_mock.png`). Drying on TP Core's Drying Frame (`TraditionalPreservationDairyStomachDrying.lua`) is the rack kind `stomach`: a piece's `dried`, `spoiled`, `wet`, `strength` and its marks on the ledger processes `stomachDry`, `stomachMuggy`, `stomachWet`, `stomachFlies`, `stomachHeat` (per-place totals the World's reading adds, `M.recordStomachWeather`, with humidity and rain); a salted stomach taken down early keeps `tpdDried`, `tpdDrySpoiled`, `tpdDryWet`. Its spots are tiles 62-189 (`Tiles.STOMACH_SPOTS`: by calf or lamb, look, spot and facing; `tools/stomach_art.py`, as `WIP/TPCore/art/stomach_drying_mock.png`); its window part is `client/...StomachUI.lua` (`RackUI.kind`).
- Liquid rennet (`TraditionalPreservationDairyRennet.lua`): a dried stomach's slices left in its ModData (`tpdSlices`, none: all of them; its weight custom), carried through a hanging by the rack piece's `slices`. A container steeping has a record (`tpdSteep`: `slices`, `strength` (the slices' strengths added), `work`, `marks`, `place`, `hour`) on the ledger process `rennetSteep`; its fluid `SteepingRennet` stays in (Core's `ItemFluid.staysIn`). Done, it is `LiquidRennet` on the FluidAgeing kind `rennet` (ledger process `rennet`), its strength kept as the age (`M.rennetAgeFor`), spoiling to `SpentRennet`. A pour of rennet onto rennet sets the target's age from the strength mixed by volume (`M.beforeRennetPour` before Core's start, `M.afterRennetPour` after its stop or complete; the World hooks them on TP Core's `Pour`). Looked at as carried (the World), in loot windows and on a move. The action is `TPSoakRennet`, the menu and tooltip `client/...RennetUI.lua`.
- Weather is TP Core's shared ledger; a pot catches up hour by hour over the two weeks of kept weather, and the hours before that as one spell.
- A Jar of Yogurt keeps its jar type in its ModData (`tpdJar`); its portions are its own food values (hunger, calories and so on, which the engine saves), and `tpdFood` marks a jar that has them. `tpdPortion` holds one portion's food, a quarter litre of the batch's milk by its shares (C23). Vanilla Yogurt's script food is set to a cow's milk portion at load, beside its `ReplaceOnUse`. A jar never filled at a pot (a debug spawn) gets a glass jar's four portions of vanilla Yogurt's food (30 kcal each) the first time it is touched. Its weight is a custom weight the engine saves. Vanilla's eat action is wrapped (`complete`, `serverStop`) to relabel the jar and give the empty jar back.
- Every vanilla Yogurt gets `ReplaceOnUse` = Empty Yogurt Container at load, so eating or oatmeal leaves the cup.
- Frost (`M.FROST`, TP Core's `Frost.point(0)`, process `frostAt0` on the ledger `TraditionalPreservationCoreFrost`): a grain, a yogurt or a starter keeps its frost record in its ModData (`tpdFrost`), a container of kefir in `tpdKefirFrost` (forgotten once it holds no kefir), a thawed yogurt `tpdThawed`; a kefir pot keeps `grainFrost` and `kefirFrost` in `tpdIncubator`, a lot of grains on a Drying Cloth `frost` and `hungry` in its data. Yogurts and starters are looked at through TP Core's `PlaceKeepingUI.watch`, kefir containers as TP Core looks at fluids (`M.keepKefirFrost`).
- The shared core (Weather, Station, UI, Stone Hearth) is the required TP Core mod (`TraditionalPreservationCore`), loaded as `require "TraditionalPreservationCore/Weather"`. Edit it there. Dairy names cow's and sheep's milk as a blend with `CauldronFluid.blend`.

## Debug commands

In debug mode, `TPD.help()` in the Lua console lists commands for testing this mod, and `TPC.help()` the Stone Hearth's. See `DEVHELP.md`.

## Known prototype caveats

- **Empty Yogurt Containers can't be made yet**: they come only from eating looted or home-made Yogurt.
- Vanilla is changed in six places: Yogurt (leaves its cup, has a cow's milk portion's food, and keeps by place), the milk fluids' names ("Cow's Milk (Fresh)"), milk going off, Butter going rancid, the milk line of four vanilla recipes (Make Cake Batter, Prepare Muffins, Make Bowl of Cereal, Make Mildew Cure), and vanilla's churn bucket and Churn Butter hidden for the churn. Another mod that changes the same things may conflict.
- Several vanilla UI functions are wrapped (the station's right-click entry and the click on a station), so compare them with vanilla after a game update.
- The tiledef number 5172 must be unique among your active mods.
- Multiplayer is not supported. This mod is singleplayer only for now.

## Test plan

Already passed in the game: building the Stone Hearth, Culturing Pot and crock; the cauldron heating and cooling, the Stone Hearth window; pouring from the cauldron, the starter, cooling, wrapping, setting and collecting into jars and cups; the Culturing Pot window and the Starter Culture Crock window; the crock's load, feed and starters; banked and lit fire.

Still to check in the game:

1. The crock on a kitchen counter and a table: built, put down, saved and reloaded, refused on a fridge or stove (test C).
2. Cow's and sheep's milk mixing in the cauldron, a container and the pot; the Stone Hearth's menu and the Stone Hearth window naming both.
3. Milk that would leave a started pot under 40 C refused, in red.
4. A part-empty Jar of Yogurt keeps its weight and portions after a reload.
5. Jars at their real size: a glass jar 4 portions, a ceramic jar 10; Eat a Portion, vanilla Eat Quarter, a cup from a part-portion, and the empty jar back.
6. A pot left for weeks catches up and reads right on return.
7. The Culturing Pot's and crock's menus with a controller.
8. The hold at the scald: steaming cauldron milk refused for 20 minutes with the minutes to go, then poured; a pot on a stove reads Scalded only after 20 minutes at the steam (TESTING_GUIDE step 111).
9. Butter: going rancid by place, Salt Butter, clarifying one and two, the burnt pot (TESTING_GUIDE, butter).
10. Kefir: the fluids, the cure, the packet and loot; grains in the Culturing Pot, the speed by grains and place, hot milk, growth, straining (TESTING_GUIDE, kefir).
11. Frost: grains, kefir and yogurt left out on a frosty night, the same in a basement and by a fire; a starter left out; `TPD.frost()`.
12. `console.txt` shows no repeating Lua errors after an hour of play, with the other Traditional Preservation mods on.
