# Mitria

![Mitria](ui/logo.png)

A bright chibi action RPG in a world made of umbrellas. The umbrellas are the weapons, the roofs, the boats and the
people's oldest friends, and some of them have gone wild. Godot 4.8, GDScript, made to run smoothly on a small laptop.

**Play:** `run_mitria.bat`. The first start prepares the pictures and models, about a minute.

**Read:** the [Mitria bible](docs/bible/README.md) says what the game is and will be. Agents start with
[AGENTS.md](AGENTS.md); the daily commands are in [docs/WORKFLOW.md](docs/WORKFLOW.md).

## The idea

**Folded, an umbrella is a blade. Open, it is a roof.** It is the theme, not the whole game: the Duelist's two swords are
real blades. Wherever an umbrella opens, the meadow comes into flower.

**Parasol** is the first city, under the last great umbrella. Its gates lead to **Puddle Meadow** and **the Grove**,
where packs of umbrella spirits mind their own business until you come close. Seven missions lead from the quay to Old
Tatters, who has been waiting in the Grove for a very long time. They are kept for each class by itself.

The Drum Stone in the meadow calls the storm, and so does the title page. One storm is three waves of umbrella spirits, then Gorogoro, the thundercloud with the drum. There are three storms,
then they come round again darker, quicker and stronger.

## The start

Everybody starts on **the Umbrella Stand** as a Novice with one plain umbrella: about ten minutes of first lessons, then a
short fight with each of the three classes, as often as you like. You take one umbrella and Old Haru rows you to Parasol.
Later characters can skip it, all of it or only the lessons. "Lessons and trial fights" on the title page leads back.

## The three classes

Each has a left-button row, a way out on Shift that nothing can hit, something on the right button, and skills on Q, E, R
and C (the Duelist has no C yet). Q is the strongest hit and its ring fills by fighting; the others come back after some
seconds. Nothing in the game asks for perfect timing.

| | Duelist | Guardian | Shrine Maiden |
|---|---|---|---|
| Holds | Two swords, red Sun and blue Rain | One great silver dome | A lantern staff |
| The rule | RED on BLUE bursts into a RAINBOW | Blows he blocks become THUNDER; the third blow lets it out | Every third one she brings down comes along: a FRIEND |
| Hearts | 5 | 7 | 5 |
| **Shift** | **Roll**: two in a row, even out of a cut | **Ram**: pushes them along behind the dome | **Drift**: floats out of everyone's reach |
| **Right button** | **Twin Mark**: his blades cut the marked one 35% harder for 5 seconds | **Guard**: hold it. The only one who blocks | **Mending Touch**: mends the friend she looks at, or herself |
| **Q** | **Downpour**: ten cuts in one breath, then both blades | **Slam**: leaps and brings the dome down | **Sunrise**: a great flower burns them and gives two hearts |
| **E** | **Shadowstep**: blinks behind his target and cuts | **Low Pressure**: pulls everyone in; they turn on him, and he takes 60% less | **Warm Rain**: a cloud that mends her and hurts them |
| **R** | **Pinwheel**: a whirl that ends in a red burst | **Rampart Strike**: opens for 2.5 seconds after a block | **Sunfall Pillar**: a column of light crashes down |
| **C** | | **Shelter**: a great umbrella no blow lands under | **Sacred Edge**: everyone near strikes 15% harder |

**Every skill starts basic and has four levels.** After each wave, after the drummer and after most missions, paper dolls come
down, one per skill. Walking into one makes that skill better for good, for that class. A storm gives four of them at most,
so the Duelist can be at his best after three storms and the others after four. "Skills" on the title and in the pause
menu shows every level of every skill.

What each level does is written in `scripts/jobs/skills.gd`. **Practice** on the title is a place to try them: every
skill is ready quickly, nothing can be lost, and the keys 1 to 4 set the level.

**Colours mean one thing each.** Blue soaks, red bursts what is soaked, yellow is thunder, green is a friend, pale is a
plain hit, and pink on the ground is where it is about to hurt.

The first time a class comes to the meadow, a short lesson shows what its trial fight has not. Enter skips it. The third mission
is a chest with the first **glyph** in it: Rain, a word to sew into the umbrella (G), that does something else for each class. Progress is kept in `user://mitria.json`; what was kept when the game was called Sunshower comes along by itself.

## Keys

| Key | What it does |
|---|---|
| W A S D, mouse | Move and look. Tab or the wheel button holds the view on one foe |
| Left button | The row of blows (hold it). In the air: dive |
| Right button | Guardian: held, the dome keeps blows off (Ctrl does the same). Duelist: Twin Mark. Shrine Maiden: Mending Touch |
| Shift | The way out: roll, ram or drift. From the ground only |
| Q, E, R, C | The skills |
| Space | Jump, jump again, hold to glide. Every umbrella roof throws you up |
| G | The glyphs, once you have found one |
| F | Talk to somebody, open a chest, strike the Drum Stone. F, Space or a click go on in a talk |
| Esc | Pause, skills, keys, settings, back to Parasol |

Three isles float beyond the edge. On each an umbrella is asleep: the fork, the pike and the wand. Waking one gives a
heart for good. They are ideas for later classes and cannot be fought with yet.

## Where things are

| File | What it is |
|---|---|
| `scripts/actors/umbrella.gd`, `shaders/canopy.gdshaderinc` | Every umbrella: one shape that folds by a number. A new weapon starts as a line in `KINDS` |
| `scripts/jobs/skills.gd` | The three classes as one table: names, words, colours, hearts and the four levels of every skill |
| `scripts/jobs/duelist.gd`, `guardian.gd`, `shrine_maiden.gd` | What each skill does at each level. `job.gd` is what they share |
| `scripts/jobs/novice.gd`, `novice_moves.gd` | The beginner: three blows and the Gust |
| `scripts/jobs/glyphs.gd` | What a glyph does for each class, and which are found and sewn in |
| `scripts/actors/hero.gd` | What all three do alike: walk, jump, glide, guard, hit and be hit |
| `scripts/actors/moves.gd`, `scripts/jobs/*_moves.gd` | The moves as key poses, and the paint the edges leave (below) |
| `scripts/actors/clothes.gd`, `rig.gd` | One body, three heroes: dyed clothes, a hat, plates, buns and a bow |
| `scripts/actors/friend.gd` | A spirit that changed sides |
| `scripts/actors/puppet.gd` | Puts a pose on the skeleton: hips, back, arms that reach the grip, feet that stay planted |
| `shaders/trail.gdshader` | The paint: a ribbed, scalloped slice of umbrella paper, or a bare crescent for a sword |
| `scripts/actors/foe.gd`, `boss.gd` | The spirits and the drummer |
| `scripts/world/world.gd` | What every place shares: the land, flowers, roofs that throw you up, gates. Made in code when the game starts |
| `scripts/world/stand.gd`, `city.gd`, `meadow.gd`, `grove.gd` | The four places: how high they are, what stands on them, who lives there |
| `scripts/world/skies.gd` | The sky, clouds and rain over all of them |
| `scripts/core/roam.gd` | Walking about: gates, talk, packs, what missions leave lying about, where to go next |
| `scripts/core/school.gd` | The first lessons (`STEPS`), the trial fights (`TRIALS`) and taking an umbrella |
| `scripts/core/tale.gd` | The missions as one table, and everything the townspeople say |
| `scripts/actors/folk.gd` | The seven townspeople |
| `scripts/core/game.gd` | The storm: lessons (`LESSONS`), waves (`STORMS`), dolls, boss, practice, winning and losing |
| `scripts/ui/hud.gd` | Everything on the glass and the menus |
| `scripts/core/check.gd` | The game checks itself (below) |

## How a move is made

No attack is a recorded clip. A move is a few key poses, each with its time: how the body turns, tilts and
crouches, and for each hand where the fist is, where the umbrella points and how far it is open. Curves join them.
`Puppet` turns that into bones: the hips lead, the back follows, the arms bend to reach, the feet step and then stay
where they stand. Going from one move to the next never jumps, because the difference dies away.

The paint in the air is made from the same poses: it is the path the steel really took, so it always sits on the edge.
Past the tip it curls over like the roof of an umbrella; a sword's is flat and sharp.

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

The hero's body, how he walks, runs and falls, the trees, the stones, the townspeople and the everyday sounds were made for
the game this one grew out of. Gorogoro's body was made with Meshy; his drum and mallets, the spirits, umbrellas and houses are
made in code.

## Checks

`tools/run_autotest.ps1` runs them all. One at a time: options go after `--`, for example `run_mitria.bat -- --check`.

| Option | What it does |
|---|---|
| `--check=rules` | Each move and every level of every skill against what it promises. `--part=body`, `duelist`, `guardian`, `maiden` or `glyph` runs one part |
| `--check=keys` | The same through real key presses and mouse clicks; needs a window. `--part=lesson`, `menu`, `roam`, `school` or a class |
| `--check=school` | A beginner does every first lesson the way its line says, wins the three trials, takes an umbrella, skips it all the next time. `--check=paced --reads=3` measures how long it is for somebody who reads |
| `--check=tale` | Plays every mission from the quay to the end. `--job=maiden` chooses the class |
| `--check=taught` | Plays each class's first mission and the glyph's lesson knowing only what the line says, times Old Tatters, and leaves by the gate after a won storm |
| `--check=people` | Five kinds of player play a storm: `--who=masher,both,turtle,new,good`, `--ease=gentle`. Shows what hit them |
| `--check` | A simple pilot plays a whole storm (`--storm=3` for a later one). `--check=idle` stands still and must lose. `--job=maiden --level=4` choose the class and its levels, here and above |
| `--check=stalls` | The drummer on a machine that chokes: pauses of up to two seconds thrown in |
| `--bench` | Frame rate in the meadow, in a wave and against the drummer. `--only=city,grove,pack,stand,trial` measures the other places |
| `--shots=title,trio,skills --out=<folder>` | Pictures of set scenes (`stand`, `card`, `school`, `glyph` for the start; `city`, `folk`, `grove`, `roam`, `new_foes`, `ways` for the places); `--shots=moves` puts the moves on sheets (above) |
| `--film` | All three classes, their skills and a fight each (`--only=guardian`). `--only=school` is the tutorial, `--only=tour` the city and the fields |
