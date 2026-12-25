# Mitria

![Mitria](ui/logo.png)

A bright chibi action RPG in a world made of umbrellas. The umbrellas are the weapons, the roofs, the boats and the
people's oldest friends, and some of them have gone wild. Godot 4.8, GDScript, made to run smoothly on a small laptop.

**Play:** `run_mitria.bat`. The first start prepares the pictures and models, about a minute.

**Read:** the [Mitria bible](docs/bible/README.md) says what the game is and will be. Agents start with
[AGENTS.md](AGENTS.md); the daily commands are in [docs/WORKFLOW.md](docs/WORKFLOW.md).

## The idea

**Folded, an umbrella is a blade. Open, it is a roof.** Every move opens or folds one. Wherever an umbrella opens, the
meadow comes into flower.

One storm is three waves of umbrella spirits, then Gorogoro, the thundercloud with the drum. There are three storms,
then they come round again darker, quicker and stronger.

## The three classes

Each has a left-button row, a guard and **exactly four skills**. Q is the strongest hit and its ring fills by fighting;
E and R come back after some seconds; C is a dash.

| | Duelist | Guardian | Shrine Maiden |
|---|---|---|---|
| Holds | Red Sun and blue Rain | One great silver dome | A lantern staff |
| His rule | RED on BLUE bursts into a RAINBOW | Blows he blocks become THUNDER; the third blow lets it out | FRIENDS fight beside her while their light burns |
| Hearts | 5 | 7 | 5 |
| **Q** | **Sunshower**: the sun falls on everyone round him | **Thunderhead**: leaps, catches the lightning, brings it down | **Sunrise**: a great flower burns them and gives two hearts |
| **E** | **Flying Rain**: Rain hangs in the air and cuts. E again calls it back | **Low Pressure**: breathes in and pulls everyone to him | **Warm Rain**: a cloud that mends her and hurts them |
| **R** | **Pinwheel**: a whirl that ends in a red burst | **Shelter**: a great umbrella no blow lands under | **Come Along**: a tired spirit changes sides |
| **C** | **Puddle Step**: two quick dashes; through a blow, time slows | **Ram**: pushes them along behind the dome | **Drift**: floats out of everyone's reach |

**Every skill starts basic and has four levels.** After each wave, and after the drummer, four paper dolls come down,
one per skill. Walking into one makes that skill better for good, for that class. A storm gives four of them at most,
so after three storms all four skills can be at their best. "Skills" on the title and in the pause menu shows all
levels of all twelve.

What each level does is written in `scripts/jobs/skills.gd`. **Practice** on the title is a place to try them: every
skill is ready quickly, nothing can be lost, and the keys 1 to 4 set the level.

**Colours mean one thing each.** Blue soaks, red bursts what is soaked, yellow is thunder, green is a friend, pale is a
plain hit, and pink on the ground is where it is about to hurt.

The first start with each class begins with a short lesson. Enter skips it. Progress is kept in `user://mitria.json`; what was kept when the game was called Sunshower comes along by itself.

## Keys

| Key | What it does |
|---|---|
| W A S D, mouse | Move and look. Tab or the wheel button holds the view on one foe |
| Left button | The row of blows (hold it). In the air: dive |
| Right button, held | The umbrella opens and keeps blows off. Opened at the last moment: POP, the blow goes back. F or Ctrl do the same |
| Q, E, R | The three skills |
| C or Shift | The dash |
| Space | Jump, jump again, hold to glide. Every umbrella roof throws you up |
| Esc | Pause, skills, keys, settings |

Three isles float beyond the edge. On each an umbrella is asleep: the fork, the pike and the wand. Waking one gives a
heart for good. They are ideas for later classes and cannot be fought with yet.

## Where things are

| File | What it is |
|---|---|
| `scripts/actors/umbrella.gd`, `shaders/canopy.gdshaderinc` | Every umbrella: one shape that folds by a number. A new weapon starts as a line in `KINDS` |
| `scripts/jobs/skills.gd` | The three classes as one table: names, words, colours, hearts and the four levels of every skill |
| `scripts/jobs/duelist.gd`, `guardian.gd`, `shrine_maiden.gd` | What each skill does at each level. `job.gd` is what they share |
| `scripts/actors/hero.gd` | What all three do alike: walk, jump, glide, guard, hit and be hit |
| `scripts/actors/moves.gd`, `scripts/jobs/*_moves.gd` | The moves as key poses, and the paint the edges leave (below) |
| `scripts/actors/clothes.gd`, `rig.gd` | One body, three heroes: dyed clothes, a hat, plates, buns and a bow |
| `scripts/actors/friend.gd` | A spirit that changed sides |
| `scripts/actors/puppet.gd` | Puts a pose on the skeleton: hips, back, arms that reach the grip, feet that stay planted |
| `shaders/trail.gdshader` | The paint: a ribbed, scalloped slice of umbrella paper |
| `scripts/actors/foe.gd`, `boss.gd` | The spirits and the drummer |
| `scripts/world/world.gd` | The island, the isles, flowers and weather, made in code when the game starts |
| `scripts/core/game.gd` | The storm: lessons (`LESSONS`), waves (`STORMS`), dolls, boss, practice, winning and losing |
| `scripts/ui/hud.gd` | Everything on the glass and the menus |
| `scripts/core/check.gd` | The game checks itself (below) |

## How a move is made

No attack is a recorded clip. A move is a few key poses, each with its time: how the body turns, tilts and
crouches, and for each hand where the fist is, where the umbrella points and how far it is open. Curves join them.
`Puppet` turns that into bones: the hips lead, the back follows, the arms bend to reach, the feet step and then stay
where they stand. Going from one move to the next never jumps, because the difference dies away.

The paint in the air is made from the same poses: it is the path the steel really took, so it always sits on the edge.
Past the tip it curls over like the roof of an umbrella.

To change a move, change its rows and look: `--shots=moves --moves=cut1,cut5 --eye=play --every=0.033 --foe` puts every
frame on one sheet (`--eye` also takes `near`, `side`, `front` and `high`, `--round=60` walks round him). `--shots=skills --who=maiden
--skills=q,e --level=4` does the same for a skill in play.

## Pictures, sounds and music

| Tool | What it makes |
|---|---|
| `tools/make_logo.py` | The name, the icon and the first picture (`ui/`) |
| `tools/make_sounds.py` | The sounds of umbrellas, thunder, light and drums (`sfx/`) |
| `tools/make_music.py` | The four pieces of music, played out of notes (`music/`) |
| `tools/dye_clothes.py` | The classes' clothes, dyed from `tools/art/hero_body.png` (`tex/hero_*.png`) |

The hero's body, how he walks, runs and falls, the trees, the stones and the everyday sounds were made for the game
this one grew out of. Gorogoro's body was made with Meshy; his drum and mallets, the spirits, umbrellas and houses are
made in code.

## Checks

`tools/run_autotest.ps1` runs them all. One at a time: options go after `--`, for example `run_mitria.bat -- --check`.

| Option | What it does |
|---|---|
| `--check=rules` | Each move and every level of every skill against what it promises. `--part=body`, `duelist`, `guardian` or `maiden` runs one part |
| `--check=keys` | The same through real key presses and mouse clicks; needs a window. `--part=lesson`, `menu` or a class |
| `--check=people` | Five kinds of player play a storm: `--who=masher,both,turtle,new,good`, `--ease=gentle`. Shows what hit them |
| `--check` | A simple pilot plays a whole storm (`--storm=3` for a later one). `--check=idle` stands still and must lose. `--job=maiden --level=4` choose the class and its levels, here and above |
| `--check=stalls` | The drummer on a machine that chokes: pauses of up to two seconds thrown in |
| `--bench` | Frame rate in the meadow, in a wave and against the drummer |
| `--shots=title,trio,skills --out=<folder>` | Pictures of set scenes; `--shots=moves` puts the moves on sheets (above) |
| `--film` | All three classes, their skills and a fight each (`--only=guardian`) |
