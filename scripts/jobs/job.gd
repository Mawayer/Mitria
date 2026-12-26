class_name Job
extends RefCounted
## What belongs to one class alone: its combo, its skills and what they leave behind in the world.
## The hero (scripts/actors/hero.gd) asks; the class answers.

var h: Hero
var waits := {"e": 8.0, "r": 9.0, "c": 20.0, "shift": 1.4, "rmb": 8.0}   ## seconds until a skill is ready again
var gives := 1.0              ## how far a blow throws him
var floats := false           ## a dash hangs a hand above the ground
var rolls := 0.0              ## seconds: his dash is a roll, head over heels
var guards := false           ## the right button is a guard. Only who stands in front can block; the others have a skill there
var lands_wide := 1.0         ## how wide his dive lands, times everybody's
var covers_all := false       ## the guard holds behind him too
var stands := false           ## a blow does not stop his own
var _due: Array = []          ## [when, what]: things that come a moment later


func begin() -> void:
	pass


## A skill that something else has to open first (the Guardian's Rampart Strike), and whether it is shut now.
func has_lock(_k: String) -> bool:
	return false


func locked(_k: String) -> bool:
	return false


## Seconds until this skill is ready again, at the level it has now.
func wait(k: String) -> float:
	return waits[k]


## Nothing of before is left.
func clean() -> void:
	_due.clear()


func strike() -> void:
	pass


func use(_k: String) -> void:
	pass


## False: this skill has nothing to do just now, and says so itself. It costs him nothing.
func may(_k: String) -> bool:
	return true


## True: this blow would beat it, but it holds on a little, so that he can do with it what his class is about.
func spares(_m: Actor, _opts: Dictionary) -> bool:
	return false


## The key once more while its skill lasts. True: that was all.
func again(_k: String) -> bool:
	return false


func step(_delta: float) -> void:
	var i := 0
	while i < _due.size():
		if h.age >= _due[i][0]:
			var what: Callable = _due[i][1]
			_due.remove_at(i)
			what.call()
		else:
			i += 1


func later(seconds: float, what: Callable) -> void:
	_due.append([h.age + seconds, what])


func busy() -> bool:
	return not _due.is_empty()


## How brightly this blade shines by itself (swords only: paper shines when it opens).
func shines(_u: Umbrella) -> float:
	return 0.0


func most_dashes() -> int:
	return 1


func dash(_d: Vector3) -> void:
	pass


## A blow came while he was out of reach (Shift). It does nothing, and he gets nothing for it: there is no perfect moment.
func shrugs(_from: Vector3) -> void:
	pass


## The guard has held a blow off.
func blocked(_blow: Dictionary, _spot: Vector3) -> void:
	pass


## How much of a blow still reaches him while he does what he is doing.
func softens() -> float:
	return 1.0


## True: something else takes this blow.
func saves(_blow: Dictionary) -> bool:
	return false


func struck(_m: Actor, _done: float, _opts: Dictionary) -> void:
	pass


## Down from the air: how wide, and how far he fell.
func dived(_r: float, _fell: float) -> void:
	pass


func fell() -> void:
	clean()


## The little row over the buttons: [how many are lit, out of how many, colour].
func pips() -> Array:
	return [0, 0, Color.WHITE]


## Seconds left of what a skill left standing, 0 to 1, for its button.
func lasts(_k: String) -> float:
	return 0.0


# ---------------------------------------------------------------- what the skills share
## Everyone alive within `r` of a place.
func near(at: Vector3, r: float) -> Array:
	var out := []
	for m: Actor in G.game.foes:
		if m.alive and Vector2(m.global_position.x - at.x, m.global_position.z - at.z).length() < r + m.radius and absf(m.global_position.y - at.y) < 7.0:
			out.append(m)
	out.sort_custom(func(a: Actor, b: Actor) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return out


## The foe he means, further off than his blades reach: the one he aims at already, or whoever is nearest to where he looks.
func sighted(far: float) -> Actor:
	if is_instance_valid(h.target) and h.target.alive and G.game.foes.has(h.target) and h.flat_to(h.target.global_position).length() < far + h.target.radius:
		return h.target
	var look: Vector3 = h.auto.get("aim", Vector3.ZERO) if not h.auto.is_empty() else G.cam.ahead()
	if look == Vector3.ZERO:
		look = h.dir()
	var best: Actor = null
	var most := 0.86
	for m: Actor in near(h.global_position, far):
		var k := h.flat_to(m.global_position).normalized().dot(look)
		if k > most:
			most = k
			best = m
	return best


## Drawn toward a place, never past it.
func pull(at: Vector3, r: float, strength: float, stops := 1.5) -> void:
	for m: Actor in near(at, r):
		var d := at - m.global_position
		d.y = 0.0
		if d.length() > stops + m.radius and m.pullable():
			m.shove = m.shove.lerp(d.normalized() * strength * (0.45 if m.heavy else 1.0), 0.5)


func say(what: String, col: Color, size := 1.3) -> void:
	G.hud.number(h.middle() + Vector3(0, 0.9, 0), what, col, size, true)


func snd(what: String, db := 0.0, pitch := 1.0, at := Vector3.INF) -> void:
	Snd.play(what, h.global_position if at == Vector3.INF else at, db, pitch)
