# 4. Combat

**Built** unless marked.

## Colours mean one thing each

| Colour | Means |
| --- | --- |
| Blue `#58B2FF` | Soaks. Whoever is soaked bursts when red hits them |
| Red `#FF6A4A` | Bursts what is soaked into a rainbow |
| Yellow `#FFD43A` | Thunder |
| Green `#7FE08A` | A friend, and mending |
| Pale `#F2F7FF` | A plain hit |
| Gold `#FFD25A` | Where your mission wants you (beacons, quest umbrellas, edge arrows) |
| **Pink** `#FF2F9A` | **On the ground: it is about to hurt there.** Nothing else is ever pink on the ground |

## Not getting hit

| | |
| --- | --- |
| **Shift** | Everyone's way out: roll, ram or drift. Nothing can hit you from its first moment to its last. From the ground only |
| **Guard** | The Guardian (and the Novice) hold the right button. The dome takes blows from every side (the Novice's umbrella from the front), pushes you back slightly and fills Q a little. It works whenever it is up, and it does not break |
| **Jump** | Over rings that roll along the ground. Jump again in the air, then hold `Space` to glide. A jump ends a roll, and there is no dash in the air |
| **Bounce** | Any umbrella roof throws you up and refreshes your air jump. Hold `Space` or dive onto it to bounce higher |

Hearts, not HP numbers, for the player: a small blow costs half a heart, a heavy one a full heart. Defeated spirits sometimes drop a heart (always from heavy spirits, or a 16% chance from others below 70% hearts) that restores one heart and gives Shrine Maiden friends five seconds of light. At 1.5 hearts or less the screen edges pulse red, and off-screen attacks show a pink arrow on the edge of the screen.

At no hearts:

- In a **storm**, the "Soaked to the bone" page gives a tip for what hit you and lets you try the wave or boss again at once (after two falls on Usual or Fierce, it also offers switching to Gentle).
- In the **fields**, the packs calm down and after two seconds you return to that field's gate with full hearts.
- On the **Umbrella Stand**, the drills cost no hearts; after a fall in a live fight or a trial you stand back up in the ring after 1.8 s at no cost.

**There is no perfect timing in Mitria** (**Built**, the user's decision): no late block, no late dodge, nothing that pays only in a fraction of a second.

## Hitting

- A row of blows is held, not clicked. Each class's last blow is the one that matters. Attacks automatically aim toward the nearest foe in front, or hold onto one target with `Tab` / middle button.
- Whoever is hit shows it: they squash and tip, and **damage numbers** fly off each hit (white normally, larger gold on crits and rainbows), alongside a hit counter (`in a row` from 5 hits up) and floating words (`RAINBOW!`, `THUNDERCLAP!`, `FRIEND!`). The numbers stay; a switch to turn them off is **Planned** for later.
- Light blows give a quick blade-bite pause on the hero and a slight camera nudge; heavy blows and crits freeze the target as well, shake the view and push the camera harder.
- Wherever an umbrella opens, the meadow comes into flower. It does not change damage or defense, though blooming at least half of Puddle Meadow counts as one of the five storm goals ([chapter 7](07-missions-and-growth.md)).

## Keys

| Key | What it does |
| --- | --- |
| `W A S D` or arrow keys, mouse | Move and look |
| Left button | Strike (hold); in the air a dive |
| Right button | Guardian: guard (hold; `Ctrl` too). Duelist: Twin Mark. Shrine Maiden: Mending Touch |
| `Shift` | Roll, ram or drift |
| `Q` `E` `R` `C` | The skills. The Duelist has no `C` |
| `Space` | Jump, jump again, hold to glide; also advances talk |
| `Tab` or wheel button | Lock the view onto one foe |
| `F` or `Enter` | Talk, open chest, strike Drum Stone, inspect shrine umbrella, confirm menu. Left click also advances talk; `Enter` skips the field lesson (or replayed Stand lessons) |
| `G` | Open or close the glyph page while roaming, once you have found one |
| `1` `2` `3` `4` | Switch class on the title, Skills or shrine card screens (`1`–`3`, or `A`/`D`); sew glyphs on the glyph page; set all skill levels I–IV in the Practice ground |
| `Esc` | Pause, skills, glyphs, keys, settings, back to Parasol |

## Three ways to have a storm

The **Storms are** setting changes how forgiving fights are, without changing what any skill does. Fierce foes are faster and tougher, but their hits don't hurt more:

| Mode | Blow cost (hearts) | Spirit speed | Spirit HP |
| --- | --- | --- | --- |
| **Gentle** | 0.5× | 0.86× | 0.85× |
| **Usual** (default) | 1.0× | 1.0× | 1.0× |
| **Fierce** | 1.0× | 1.14× | 1.20× |

## Settings

**Built.** Saved in `user://settings.json` and changed from the title or pause menu:

| Setting | Range / values | Default |
| --- | --- | --- |
| Mouse speed | 0.3 to 2.5 | 1.0 |
| Sounds | 0% to 100% | 90% |
| Music | 0% to 100% | 70% |
| Shaking | 0% to 100% | 100% |
| Width of view (FOV) | 50° to 80° | 60° |
| Sharpness (3D render scale) | 50% to 100% | 100% |
| Full screen | yes / no | no |
| Lower sharpness if slow | yes / no (scales down to 60% below 43 FPS) | yes |
| Invert the mouse | yes / no | no |
| Storms are | Gentle / Usual / Fierce | Usual |
