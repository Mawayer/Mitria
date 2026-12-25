# 5. Shards and glyphs

**Planned**, except where marked **Built**. What the user decided:

- More classes (for example **Forest Archer**) come **only from dungeons**, through **class shards**.
- A **dungeon's end chest** drops **shards** (each with a % chance toward a class) and **glyphs**. **Each dungeon leans towards its own classes and glyphs.**
- **Quests can give glyph-only chests.**
- **Drops stay simple for now.**
- **Glyphs** have four elements: **Rain**, **Thunder**, **Sun**, and a **forest** element (name **Open**: **Leaf** or **Wood**).
- **Any class can use any element, each class in its own way.**
- Glyphs are taught **later than the first lessons**: from a quest chest in the first field, with a short lesson of its own.

**Built:** that first quest chest in Puddle Meadow (holding **Rain**), the glyph page (`G`), and **Rain** for all three basic classes. The tuning details and unbuilt elements below fill in what the user decided and are a **Proposal**.

## Glyphs

A glyph is a scrap of the First Canopy with one word on it. You sew it into your umbrella. **One at a time** (**Built** today; **Open** whether more slots come later), changed only while roaming when nobody is after you (`G`, or Pause → Glyphs). Selecting a sewn glyph again takes it out. Each class keeps the glyphs it found.

The forest element's name is **Open**: **Leaf** or **Wood** (code currently uses `leaf` as a placeholder in the locked fourth slot).

A glyph doesn't add raw stats. It changes what your class already does:

| Glyph | State | Duelist | Guardian | Shrine Maiden |
| --- | --- | --- | --- | --- |
| **Rain** | **Built** | A rainbow leaves a puddle that soaks whoever steps in it | Each blow the dome takes sends a wave out and pushes them back | Her lights leave drops that mend whoever walks through |
| **Thunder** | **Proposal** | A rainbow leaps on to the next one near | Thunder comes out with every second blow instead of the third | Friends spark: every few blows of theirs one small bolt falls |
| **Sun** | **Proposal** | After a dash through a blow, two cuts are red | A POP dazzles everyone in front of him | Mending also makes the next light burn hotter |
| **Forest (Leaf / Wood)** | **Proposal** | Whoever he dashes through is held by roots for a moment | Standing still grows bark: the next blow costs nothing | Friends stay a third longer, and leave a flower that mends |

![The glyph page with Rain sewn in.](img/glyphs.jpg)

Rain in numbers, as it is **Built**:

| Class | What exactly |
| --- | --- |
| Duelist | The puddle is 5.4 m across (radius 2.7 m) and stays 7 s, three at most. Whoever walks in it on the ground is soaked for 3 s, so the next red blow makes another rainbow |
| Guardian | The wave reaches 5.2 m (0.35 s cooldown) on any block, POP or Shelter block. Heavy spirits move less (40%); bosses and Old Tatters cannot be pushed |
| Shrine Maiden | Every third light (starting with the first) leaves a drop for 9 s, five at most. Walking into it mends a quarter of a heart, or gives a friend 3 s more light |

The weapon shows the sewn glyph: drops run off its cloth (**Built** for Rain); sparks climbing its ribs, a glowing rim, or leaves at the tip are a **Proposal** for the other three. In a trial fight on the Umbrella Stand no glyph works, so every trial is the same for everyone (**Built**).

## Shards

**Planned:** dungeon end chests drop class shards, each with a % chance toward a class, leaning toward that dungeon's own classes.

**Proposal:** each shard belongs to one class, and **five shards** of a class wake its umbrella, unlocking that class at level I like the first three (**Open:** fixed count vs per-shard % unlock chance).

## The chest

**Planned:** one chest stands at the end of a dungeon, once per run, dropping class shards and glyphs (each dungeon leaning towards its own classes and glyphs). Quests can give glyph-only chests (**Built** for Daikichi's chest in Puddle Meadow). Drops stay simple for now: no grey swords, no gear score, no bag to sort.

**Proposal** for dungeon chest tuning:

| In it | How many | Which |
| --- | --- | --- |
| Class shard | Always one | 3 in 4 the dungeon's own class, else another |
| Glyph | Always one | 3 in 4 the dungeon's own element, else another |

- **Proposal:** a glyph you already have makes yours stronger (I, II, III); after that it is worth a paper doll.
- **Built** (for the first quest chest) and **Planned** (for future quests): a **glyph chest** from a mission holds one glyph, and nothing else.
