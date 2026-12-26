# 9. Look and sound

## The look

**A paper world after rain.** Chibi people with large heads and simple hands, hand-painted, soft bands of light, a thin ink line. Wet grass, big flowers, sun shafts, a rainbow when you earned it.

| | |
| --- | --- |
| Shapes | Everything built is an umbrella first: roofs, stalls, lamps, boats, trees |
| Colours | Red, blue, gold, rose and teal cloth on green, under a wide blue sky |
| Darker | Allowed, slowly: clouds, dim woods, storms. Never grey, never cruel |
| Not | Photo-real, gore, neon, brown medieval towns, anything that looks like every other MMORPG |

## Umbrellas

One shape that folds by a number; a new weapon is one more line of ribs, cloth and tip. **Every umbrella needs an edge of its own**: a blade in the ribs, a silver rim, a lantern at the tip. If it could stand in a hallway, it isn't a weapon yet. The Duelist's two swords are the exception: real steel, with a small paper canopy for a hand guard and a folded umbrella on his back.

## Moving

- No attack is a recorded clip. A move is a few key poses; the hips lead, the back follows, the arm comes last.
- **Load, strike, hold.** When a blow feels weak, lengthen the load or the hold before touching the strike.
- Feet that carry weight stay planted.
- The paint in the air is the path the steel really took. An umbrella leaves a ribbed slice of paper, a sword a bare, sharp crescent.
- An answer to the player's key always beats a beautiful end of a move.

## Sound

| | |
| --- | --- |
| Umbrellas | Paper drumming, ribs clicking, one short flutter |
| Duelist | Razor air |
| Guardian | A great silver bowl, thunder |
| Shrine Maiden | Glass, small voices |
| Gorogoro | Hide and wood: drums, sticks on the rim |

The hit is the loudest part of an attack. A warning must be heard in a crowd. Repeated sounds have variations.

## Music

**Built**, synthesized in code out of notes (`tools/make_music.py`, packed as OGG). **Open:** awaiting a full listening review by the user, and whether the Umbrella Stand keeps sharing `city`.

| Piece | Where | Like |
| --- | --- | --- |
| `city` | Title screen, the Umbrella Stand, Parasol and the Practice ground | A market street: squeeze box, music box, plucked strings |
| `meadow` | Puddle Meadow and waves 1–3 of a storm | Running through wet grass: whistle and marimba |
| `grove` | The Grove | A low pipe, a music box far off, drops |
| `drummer` | Gorogoro | Great drums, running strings, horns |

## The name

![Mitria's name and icon.](img/logo.jpg)

Set in the game's letters (Bitter), with an umbrella for each dot: red and blue, the two colours that make a rainbow. The icon is the red one alone. Both are drawn by `tools/make_logo.py`.

## Cost

**Built** targets and measured counts (Godot 4.8, GL Compatibility, 30 physics ticks a second, VSync on):

| | Limit / current |
| --- | --- |
| Target for new figures | About 5,000 triangles |
| Built characters | Hero body: 11,715 triangles (one in play; all three stand together on the title screen). Gorogoro: 12,212 triangles (only one at a time). Townspeople: 1,349 to 1,673 visible triangles each (+ 172 to 596 for their props). Spirits and umbrellas are procedural |
| Frame rate | Smooth at 1600 × 900 on Intel UHD graphics, about 60 FPS (auto-sharpness scales 3D resolution down to 60% if FPS drops below 43) |
| Start | A few seconds to the title |
