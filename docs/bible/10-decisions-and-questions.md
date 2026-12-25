# 10. Decisions and questions

## What the user decided

| # | Decision | Date |
| --- | --- | --- |
| M1 | Umbrellas are the weapons. The world is bright and chibi, and not a regular MMORPG; it may get a little darker and cloudier later | Dec 25, 2026 |
| M2 | Every umbrella weapon needs an edge of its own. Later shapes: shield, staff, wand, pike, fork | Dec 25, 2026 |
| M3 | Attacks are made from scratch for umbrellas, not taken from the old game | Dec 25, 2026 |
| M4 | Three classes: Duelist, Guardian and one that heals. Q is the strongest hit, E and R are skills, C is a dash. Few skills; each starts basic and is upgraded | Dec 25, 2026 |
| M5 | This is now the one game. Its name is **Mitria**, in a repo of its own | Dec 25, 2026 |
| M6 | Class types: **DPS, Tank, Healer** | Dec 25, 2026 |
| M7 | Basic classes: Duelist, Guardian, **Shrine Maiden** (the Healer's new name) | Dec 25, 2026 |
| M8 | More classes (for example **Forest Archer**, ranged) come **only from dungeons**, through **class shards** | Dec 25, 2026 |
| M9 | Glyph elements: **Rain**, **Thunder**, **Sun**, and a **forest** element (name not decided: **Leaf** or **Wood**). Any class can use any element, each class in its own way | Dec 25, 2026 |
| M10 | A dungeon's end chest drops **shards** (each with a % chance to a class) and **glyphs**, with each dungeon leaning towards its own classes and glyphs. Quests can give glyph-only chests. Drops stay simple for now | Dec 25, 2026 |
| M11 | First to build: the first city, one or two fields next to it and a few missions, with the three classes | Dec 25, 2026 |
| M12 | The player starts as a **Novice** with one plain umbrella: about ten minutes of basics in a small safe area (move, dash, basic combo, dodging a marked attack, one simple skill) | Dec 25, 2026 |
| M13 | Then a short, replayable **trial fight with each class**, and the player chooses a class at a shrine before arriving in Parasol | Dec 25, 2026 |
| M14 | Glyphs are taught later, from a quest chest in the first field, with a short lesson of their own | Dec 25, 2026 |
| M15 | Later characters can skip the tutorial | Dec 25, 2026 |

## Open questions

| Question | What the bible proposes / current state |
| --- | --- |
| What is the **Shrine Keeper's** new name (the game still says Shiori)? | Nothing yet; placeholder **The Shrine Keeper** in [chapter 1](01-story-and-lore.md) |
| What is the forest glyph element called? | **Leaf** or **Wood** (code currently uses `leaf` as a placeholder, [chapter 5](05-shards-and-glyphs.md)) |
| Do the built names stand (Parasol, Old Haru, Issei, Ren, Sachi, Yuzu, Daikichi, Puddle Meadow, The Grove, The Umbrella Stand, Novice, Sower, Old Tatters)? | They are built in the game under these names ([chapter 2](02-world.md), [chapter 3](03-classes.md), [chapter 8](08-spirits.md)) |
| Is the story of the First Canopy right for Mitria? | [Chapter 1](01-story-and-lore.md) |
| Why is the hero's name already in Old Haru's ledger? | Nothing yet ([chapter 1](01-story-and-lore.md)) |
| Should flying **damage numbers** stay (as built) or be removed / toggled? | Built today ([chapter 4](04-combat.md)) |
| Should **Guard** stay unbreakable (as built) or break after heavy blows? | Unbreakable as built ([chapter 4](04-combat.md)) |
| Should **Fierce** storms also raise blow damage, or keep `1.0×` blow cost as built? | `1.0×` blow cost, faster/tougher foes ([chapter 4](04-combat.md)) |
| Keep **two-legged** spirits (as built), or redesign any spirit to hop on one leg? | Two legs as built ([chapter 8](08-spirits.md)) |
| Keep **Gorogoro's** temper-bar and sulk fight as final, or add thunder reflection? | Temper bar and sulk as built ([chapter 8](08-spirits.md)) |
| Should the three live fights in the first lessons keep real heart damage (with free ring recovery), or cost zero hearts? | Real damage with free recovery as built ([chapter 7](07-missions-and-growth.md)) |
| Are the seven built missions right in this order and wording? | [Chapter 7](07-missions-and-growth.md) |
| How do class shards unlock a class (fixed count like 5 vs per-shard % unlock chance), and what are the exact chest drop weights? | Five shards and 3-in-4 dungeon lean ([chapter 5](05-shards-and-glyphs.md)) |
| How many glyphs can be sewn in at a time? | One (**Built** today, [chapter 5](05-shards-and-glyphs.md)) |
| Which dungeon comes first, and which classes do the later dungeons lean to? | The Hollow Trunk first for Forest Archer; others undecided ([chapter 6](06-dungeons.md)) |
| Does the hero have a level besides skill dolls, hearts, glyphs and unlocked classes? | No ([chapter 7](07-missions-and-growth.md)) |
| Will more than one player play together, and when? | Nothing yet; class types and Shrine Maiden mending for allies depend on this ([chapter 3](03-classes.md)) |
| Are the four generated music pieces approved, and does the Umbrella Stand get its own piece? | Awaiting listening review; Stand currently shares `city` ([chapter 9](09-look-and-sound.md)) |
