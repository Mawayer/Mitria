class_name Ward
extends Foe
## The little one of the trial fights: a small pink spirit that cannot fight. The others go for it. The Guardian stands in
## front of it, the Shrine Maiden mends it. It is never lost: when its hearts are gone it pulls itself shut for a while.

const MOST := 4.0

var lost := 0.0               ## hearts it lost in this fight
var kept := 0                 ## blows somebody else took for it
var _shut := 0.0


static func put(at: Vector3, hearts: float) -> Ward:
	var w := Ward.new()
	w.kind = "hopper"
	w.about = Foe.KINDS.hopper.duplicate()
	w.about.look = "little"
	w.about.size = 0.92
	w.about.iris = Color("8a4a6a")
	w.about.foot = Color("8a5a5a")
	w.prey = G.hero
	w.tame = 1
	G.game.add_child(w)
	w._build()
	w.max_hp = MOST
	w.hp = hearts
	w.global_position = at
	w.grounded = true
	w.go("roam")
	return w


func whom() -> Actor:
	return G.hero


func whole() -> bool:
	return hp >= max_hp


func step(delta: float) -> void:
	super(delta)
	untouchable = maxf(untouchable - delta, 0.0)
	if _shut > 0.0:
		_shut -= delta
		u.want = 0.02
		pivot.rotation.z = sin(age * 15.0) * 0.06
		if _shut <= 0.0:
			hp = 2.0
			pivot.rotation.z = 0.0
			squash = 0.6
			G.fx.petals(middle(), Color("ffb8d0"), 14, 5.0)
	elif state == "roam":
		# it trembles while somebody is after it
		var scared := G.game.foes.any(func(f: Actor) -> bool: return f.alive and flat_to(f.global_position).length() < 6.0)
		u.want = 0.30 if scared else 0.62
		pivot.position.x = sin(age * 38.0) * 0.022 if scared else 0.0


## Under the dome, or close behind it: then it is the Guardian who takes the blow.
func _covered() -> bool:
	var h: Hero = G.hero
	if not h.alive or not h.job is Guardian:
		return false
	return h.guarding and flat_to(h.global_position).length() < 3.6 or (h.job as Guardian)._under(global_position)


func hurt(blow: Dictionary) -> float:
	if untouchable > 0.0 or _shut > 0.0:
		return 0.0
	untouchable = 0.5
	var h: Hero = G.hero
	if _covered():
		kept += 1
		var at: Vector3 = blow.get("at", global_position)
		var spot := middle() + flat_to(at).normalized() * 0.9
		h.cover.open = 1.15
		h.count("block")
		h.charge(3.0)
		h.job.blocked(blow, spot)
		G.fx.star(spot, Hero.WARM, 1.2)
		G.fx.splash(spot, 12, 5.0)
		Snd.play("block_0%d" % randi_range(1, 3), global_position, -2.0)
		G.hud.number(middle() + Vector3(0, 2.2, 0), "NOT THIS ONE!", Hero.STEEL, 0.8, true)
		return 0.0
	var by := 1.0 if float(blow.get("amount", 0.5)) >= 1.0 else 0.5
	hp = maxf(hp - by, 0.0)
	lost += by
	squash = 0.6
	_flash = 0.8
	touched = age
	shove += (blow.get("knock", Vector3.ZERO) as Vector3) * 0.35
	G.fx.petals(middle(), Color("ffb8d0"), 10, 5.0)
	Snd.play("friend_yes", global_position, -6.0, 1.7)
	if hp <= 0.0:
		_shut = 4.0
	return by


## Whatever gives her friends light gives this one its hearts back.
func give_light(seconds: float) -> void:
	if _shut > 0.0 or hp >= max_hp:
		return
	var was := hp
	hp = minf(hp + seconds * 0.22, max_hp)
	if floorf(hp * 2.0) > floorf(was * 2.0):
		G.hud.number(middle() + Vector3(randfn(0, 0.2), 0.8, 0), "+", Color("9ff0a8"), 1.2)
		G.fx.petals(middle(), Color("bff5c8"), 8, 4.0)
		Snd.play("mend", global_position, -9.0, 1.3)
	if hp >= max_hp:
		G.hud.number(middle() + Vector3(0, 1.1, 0), "WELL AGAIN", Color("9ff0a8"), 1.2, true)
		G.fx.flower(global_position, 2.0, Hero.LEAF, 0.9)


func died(_blow: Dictionary) -> void:
	pass


func go_home() -> void:
	alive = false
	_stop()
	go("gone")
	vel = Vector3(0, 4.0, 0)
	G.fx.petals(middle(), Color("ffb8d0"), 26, 5.0, 0.5, 1.4)
	G.game.leaving.append(self)
