extends Node
## The game looks at itself: pictures of set scenes, a fight played by a simple pilot, a film, the frame rate.
##   --shots=a,b   pictures into --out     --check   plays the whole storm     --bench   frame rate     --film   the film
##   --job=duelist|guardian|maiden  who plays     --level=1..4  how far his skills have come

var out := "user://"
var main: Node
var bad := 0
var reached := false          ## a check that broke off half way must not look like one that passed


## Hears every script that goes wrong, so that no check can call that "no problem".
class Ears extends Logger:
	var errors := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _why: String, _notify: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == Logger.ERROR_TYPE_SCRIPT:
			errors += 1

var _ears := Ears.new()


func run(m: Node) -> void:
	main = m
	OS.add_logger(_ears)
	process_priority = -10
	out = G.args.get("out", OS.get_user_data_dir())
	seed(int(G.args.get("seed", "5")))
	G.world.wilt()
	await wait(0.3)
	if G.args.has("shots"):
		for id: String in String(G.args.shots).split(","):
			await call("_shot_" + id)
	if G.args.has("film"):
		if G.args.get("only", "") == "tour":
			await _tour()
		elif G.args.get("only", "") == "school":
			await CheckSchool.new(self, 0.9).film()
		else:
			await _film()
	if G.args.get("check", "") == "rules":
		await _rules()
	elif G.args.get("check", "") == "people":
		await _people()
	elif G.args.get("check", "") == "stalls":
		await _stalls()
	elif G.args.get("check", "") == "tale":
		await _tale()
	elif G.args.get("check", "") == "taught":
		await _taught()
	elif G.args.get("check", "") == "school":
		await CheckSchool.new(self).rules()
		reached = true
	elif G.args.get("check", "") == "paced":  # how long it is for somebody who reads everything: --reads=3
		await CheckSchool.new(self, float(G.args.get("reads", "3"))).paced()
		reached = true
	elif G.args.get("check", "") == "keys":
		await _keys()
	elif G.args.has("check"):
		await _whole()
	if G.args.has("check") and not reached:
		ok("the check ran to its end", false)
	if G.args.has("bench"):
		await _bench()
	if _ears.errors > 0:
		ok("no script went wrong", false, "%d times" % _ears.errors)
	OS.remove_logger(_ears)
	print("CHECK DONE, %d problem(s)" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)


func snap(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # nothing is drawn, so there is nothing to wait for
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, id])
	print("shot ", id)


func ok(what: String, yes: bool, more := "") -> void:
	print(("ok    " if yes else "WRONG ") + what + ("  " + more if more != "" else ""))
	bad += 0 if yes else 1


func fresh(bloom := 0.0, who := "", level := 0) -> Hero:
	var g: Game = G.game
	if who == "novice":
		g._nobody.taught = true
		g.play_as(g.novice)
	elif who != "":
		g.choose(who)
	if level > 0:
		for k: String in Skills.KEYS:
			g.book().levels[k] = level
	g.begin(1)
	g.go("idle")
	G.hud._banner = {}
	G.hud.open = ""
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	h.untouchable = 0.0
	h.luck = 0.12
	if bloom > 0.0:
		G.world.bloom(Vector3.ZERO, bloom)
	return h


func look(eye: Vector3, at: Vector3, fov := 50.0) -> void:
	G.cam.fixed = {"eye": eye, "at": at, "fov": fov}


func _shot_debug() -> void:
	var h := fresh(5.0)
	h.fight_until = 99.0
	h.auto.guard = true
	await wait(1.0)
	print("up ", h.sun._up, " basis ", h.sun.body.global_basis.orthonormalized(), " sent ", h.sun._sent)
	var c := h.rig.geoms[-1] as MeshInstance3D
	var a := c.mesh.surface_get_arrays(0)
	print(c, " skel ", c.skeleton, " node ", c.get_node_or_null(c.skeleton), " verts ", a[0].size(), " box ", c.mesh.get_aabb(), " body box ", h.rig.body.mesh.get_aabb(), " vis ", c.is_visible_in_tree())
	print("bones ", a[Mesh.ARRAY_BONES].slice(0, 8), " w ", a[Mesh.ARRAY_WEIGHTS].slice(400, 408))
	for g: GeometryInstance3D in h.rig.geoms:
		print("  ", g.name, " ", g.visible, " ", (g as MeshInstance3D).mesh.get_aabb())
	for b in h.rig.body.skin.get_bind_count():
		print(b, " ", h.rig.body.skin.get_bind_name(b), " ", h.rig.body.skin.get_bind_bone(b), " ", h.rig.body.skin.get_bind_pose(b).affine_inverse().origin)


func _shot_title() -> void:
	main.title()
	await wait(2.0)
	await snap("title")
	for id: String in ["guardian", "maiden"]:
		G.hud.press("job:" + id)
		await wait(0.9)
		await snap("title_" + id)
	G.hud.press("skills")
	await wait(0.2)
	await snap("title_skills")
	G.hud.press("back")
	G.hud.press("keys")
	await wait(0.2)
	await snap("title_keys")
	G.hud.press("back")
	G.hud.press("settings")
	await wait(0.2)
	await snap("title_settings")
	G.hud.open = ""


func _shot_umbrella() -> void:
	var h := fresh(20.0)
	h.global_position = G.world.on_land(0, 14)
	var list := []
	for k in 8:
		var id: String = ["sun", "rain", "dome", "lantern", "pike", "fork", "wand", "pal"][k]
		var u := Umbrella.make(id)
		add_child(u)
		u.global_position = Vector3((k - 3.5) * 1.5, 1.2, 4.0)
		u.rotation.y = PI
		list.append(u)
	look(Vector3(0, 2.2, 13.5), Vector3(0, 1.9, 4), 52)
	for v: float in [0.0, 0.42, 1.0]:
		for u: Umbrella in list:
			u.want = v
			u.wakes_at = 0.0
		for i in 40:
			for u: Umbrella in list:
				u.tick(0.016)
			await get_tree().process_frame
		await snap("umbrella_%d" % int(v * 100))
	for u: Umbrella in list:
		u.rotation.x = 1.25
	await wait(0.2)
	await snap("umbrella_front")
	for u: Umbrella in list:
		u.queue_free()


func _shot_hero() -> void:
	for id: String in Skills.ORDER:
		var h := fresh(16.0, id)
		var at := h.global_position
		h.face(Vector3(0.3, 0, 1), true)
		look(at + Vector3(1.2, 1.3, 3.4), at + Vector3(0, 0.95, 0), 42)
		await wait(0.8)
		await snap("hero_%s_calm" % id)
		h.face(Vector3(0.2, 0, -1), true)
		h.fight_until = h.age + 30.0
		await wait(0.6)
		await snap("hero_%s_back" % id)
		h.face(Vector3(0.3, 0, 1), true)
		await wait(0.6)
		await snap("hero_%s_ready" % id)
		h.auto.guard = true
		h.auto.aim = Vector3(0.3, 0, 1)
		await wait(0.5)
		await snap("hero_%s_guard" % id)
		h.auto.guard = false
		h.show_off = true
		h.fight_until = 0.0
		await wait(1.0)
		await snap("hero_%s_show" % id)
		h.show_off = false


## The three side by side, from all round.
func _shot_trio() -> void:
	main.title()
	G.hud.visible = false
	main.set_process(false)
	var at := G.world.on_land(0.0, 16.6)
	for k in 4:
		var a := TAU * k / 4.0 + 0.25
		for id: String in G.game.trio:
			G.game.trio[id].show_off = k != 1
		look(at + Vector3(sin(a) * 4.6, 1.3, cos(a) * 4.6), at + Vector3(0, 1.0, 0), 46)
		await wait(0.8)
		await snap("trio_%d" % k)
	main.set_process(true)
	G.hud.visible = true


## Starts a move by its name, and says how long it is worth watching.
func _begin_move(id: String) -> float:
	var h: Hero = G.hero
	var lasts := 0.6
	if id.trim_prefix("cut").is_valid_int():
		var n := int(id.trim_prefix("cut"))
		h.chain = n - 1
		h.chain_until = h.age + 9.0
		h.target = null
		h.strike()
		lasts = h.act.len + 0.25
	elif id in ["q", "e", "r"]:
		h.ring = 100.0
		if h.job is Guardian:
			(h.job as Guardian).opened = 2.5
		h.press(id)
		lasts = h.act.len + 0.3
	elif id == "strike":
		h.auto.press = ["strike"]
		await get_tree().process_frame
		await get_tree().process_frame
		lasts = float(h.act.get("len", 0.5)) + 0.5
	elif id in ["c", "rmb"]:
		h.press(id)
		lasts = float(h.act.get("len", 0.3)) + 0.3
	elif id == "shift":
		h.press("shift")
	elif id == "combo":
		h.auto.both = true
		lasts = 2.5
	elif id == "run":
		h.auto.want = Vector3(0, 0, -1)
		lasts = 0.9
	elif id == "guard":
		h.auto.guard = true
	elif id == "plunge":
		h.press("jump")
		await wait(0.35)
		h.press("jump")
		await wait(0.30)
		h.press("strike")
		lasts = 1.0
	return lasts


## Every move, moment by moment, on one sheet each: --moves=cut1,cut2 --eye=play|near|side|front|high --round=<degrees> --every=0.033 --foe
func _shot_moves() -> void:
	var every: float = float(G.args.get("every", "0.033"))
	G.hud.visible = false
	for how: String in String(G.args.get("eye", "play")).split(","):
		for id: String in String(G.args.get("moves", "cut1,cut2,cut3,cut4,cut5")).split(","):
			var h := fresh(16.0, G.args.get("who", ""))
			h.global_position = G.world.on_land(0.0, 12.0)
			h.face(Vector3(0, 0, -1), true)
			h.auto.aim = Vector3(0, 0, -1)
			h.fight_until = h.age + 90.0
			if G.args.has("foe"):
				var f := Foe.call_down("hopper", h.global_position + Vector3(0, 0, -2.0), 1.0)
				if not G.game.foes.has(f):
					G.game.foes.append(f)
				f.global_position = h.global_position + Vector3(0, 0, -2.0)
				f.go("roam")
				f.tame = 3
			var at := h.global_position
			var eyes := {"play": [Vector3(0.62, 3.1, 5.9), Vector3(0.62, 1.55, -4.0), 55.0], "near": [Vector3(0.5, 2.3, 3.6), Vector3(0.1, 0.9, -0.6), 50.0], "side": [Vector3(4.2, 1.2, 0), Vector3(0, 0.85, -0.2), 44.0], "front": [Vector3(0.6, 1.3, -4.2), Vector3(0, 0.85, 0), 44.0], "high": [Vector3(0, 5.5, 0.1), Vector3(0, 0, -0.3), 44.0]}
			var round_ := Basis(Vector3.UP, deg_to_rad(float(G.args.get("round", "0"))))
			var from: Vector3 = round_ * eyes[how][0]
			var to: Vector3 = round_ * eyes[how][1]
			look(at + from, at + to, eyes[how][2])
			await wait(0.6)
			var tiles: Array[Image] = []
			var lasts := await _begin_move(id)
			var t := 0.0
			var next := 0.0
			while t < lasts:
				await get_tree().process_frame
				t += get_process_delta_time()
				if how != "far":
					look(h.global_position + from, h.global_position + to, eyes[how][2])
				if t >= next:
					next += every
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					var w := img.get_height()
					tiles.append(img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, w)))
			var side := tiles[0].get_width()
			var cols := int(G.args.get("cols", "6"))
			var sheet := Image.create(side * cols, side * ceili(float(tiles.size()) / cols), false, tiles[0].get_format())
			for i in tiles.size():
				sheet.blit_rect(tiles[i], Rect2i(0, 0, side, side), Vector2i(i % cols, i / cols) * side)
			sheet.save_png("%s/move_%s_%s.png" % [out, id, how])
			print("sheet ", id, " ", how, " ", tiles.size())
			h.auto = {"want": Vector3.ZERO}
			h.guard(false)
			await wait(0.2)


func _shot_world() -> void:
	fresh(30.0)
	look(Vector3(2, 4.2, 27), Vector3(-3, 4.5, -10), 62)
	await wait(1.3)
	await snap("world_a")
	look(Vector3(-20, 9, 22), Vector3(10, 2, -10), 62)
	await wait(0.3)
	await snap("world_b")
	look(Vector3(0, 60, 70), Vector3(0, 0, -5), 60)
	await wait(0.3)
	await snap("world_c")
	G.world.storm = 1.0
	G.world.storm_want = 1.0
	look(Vector3(2, 4.2, 27), Vector3(-3, 4.5, -10), 62)
	await wait(0.6)
	await snap("world_storm")
	G.world.storm = 0.0
	G.world.storm_want = 0.0
	G.world.rainbow = 1.0
	G.world.rainbow_want = 1.0
	await wait(0.5)
	await snap("world_sun")


## The city from the street, from the quay, from above, and what stands in its corners.
func _shot_city() -> void:
	fresh()
	G.game.to_place("city")
	G.hero.global_position = Vector3(0, -30, 0)
	G.world.storm = 0.06
	for v: Array in [["street", Vector3(1.5, 3.2, 30), Vector3(0, 6.5, 0), 62], ["quay", Vector3(-7, 5.0, 57), Vector3(1, 6.0, 20), 62], ["above", Vector3(26, 44, 62), Vector3(0, 0, -4), 58], ["square", Vector3(11, 2.4, 11), Vector3(-6, 5.5, -10), 66],
			["shrine", Vector3(6, 9.0, -20), Vector3(-1, 8.0, -40), 62], ["green", Vector3(-19, 4.5, -14), Vector3(-31, 1.6, -23), 60], ["yard", Vector3(17, 5.0, 16), Vector3(28, 2.6, 25), 60], ["gate", Vector3(-25, 3.2, 5), Vector3(-38, 3.0, 0), 60], ["roofs", Vector3(-20, 13.0, 20), Vector3(12, 4.0, -8), 64]]:
		look(v[1], v[2], v[3])
		await wait(0.35)
		await snap("city_" + v[0])


## The wood, dark and then with every lamp burning.
func _shot_grove() -> void:
	fresh()
	G.game.to_place("grove")
	G.hero.global_position = G.world.on_land(-33, 1)
	G.world.storm = G.world.calm
	var g: Grove = G.world
	print("great tree ", World.pieces.GreatT.get_aabb(), World.pieces.GreatL.get_aabb())
	for turn in 2:
		for v: Array in [["in", Vector3(-35, 2.8, 1.5), Vector3(-20, 3.0, 4), 62], ["lamp", Vector3(-1, 3.0, 13), Vector3(-5, 2.8, 22), 60], ["lair", Vector3(8, 4.2, -14), Vector3(20, 3.6, -26), 64], ["above", Vector3(-10, 46, 60), Vector3(0, 0, -4), 58]]:
			look(v[1], v[2], v[3])
			await wait(0.5)
			await snap("grove_%s%d" % [v[0], turn])
		for k in 5:
			g.light(k)
		await wait(2.0)


## The townspeople, each from close by.
func _shot_folk() -> void:
	fresh()
	G.game.to_place("city")
	G.world.storm = 0.06
	for f: Folk in G.world.folk:
		var at := f.global_position
		G.hero.global_position = at + f.dir() * 2.6 + f.dir().cross(Vector3.UP) * 1.3
		look(at + f.dir() * 3.6 + Vector3(0, 1.5, 0) - f.dir().cross(Vector3.UP) * 0.9, at + Vector3(0, 0.85, 0), 46)
		for k in 20:
			f.tick(0.033, G.hero.global_position)
			await get_tree().process_frame
		await snap("folk_" + f.id)


## A fight with each new one, close enough to see it.
func _shot_new_foes() -> void:
	var g: Game = G.game
	var h := fresh(4.0)
	g.go("idle")
	var f := g.add_foe("sower", Vector3(-1.5, 0, 9))
	await wait(1.7)
	f.face(h.flat_to(f.global_position) * -1.0, true)
	look(f.global_position + Vector3(1.2, 1.3, 3.0), f.global_position + Vector3(0, 0.8, 0), 42)
	await wait(0.2)
	await snap("new_sower")
	G.cam.fixed = {}
	f.wait = 0.0
	await _until(f, "sow")
	await wait(0.75)
	await snap("new_sow")
	await wait(0.75)
	await snap("new_burst")
	f.queue_free()
	g.foes.clear()
	f = g.add_foe("tatters", Vector3(0, 0, 6))
	await wait(1.6)
	look(f.global_position + Vector3(2.6, 2.2, 6.4), f.global_position + Vector3(0, 1.7, 0), 46)
	await wait(0.3)
	await snap("new_tatters")
	G.cam.fixed = {}
	await _until(f, "wind")
	await wait(0.7)
	await snap("new_tatters_wind")
	await _until(f, "spin")
	await wait(0.25)
	await snap("new_tatters_spin")
	f.hurt({"amount": f.max_hp * 0.35, "heavy": true})
	await wait(0.5)
	await snap("new_tatters_shed")


func _until(f: Foe, state: String) -> void:
	var t := 0.0
	while f.state != state and t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if f.state != state:
		print("never came to ", state, ": ", f.state, " wait ", f.wait, " far ", f.flat_to(G.hero.global_position).length(), " at ", f.global_position)


## The Umbrella Stand: the place, and what happens at each spot of it.
func _shot_stand() -> void:
	var g: Game = G.game
	g.school.begin()
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	G.hud.visible = false
	for a: Array in [["from_above", Vector3(26, 30, 34), Vector3(0, 0, -4), 62.0], ["jetty", Vector3(-7, 4.2, 60), Vector3(1.5, 1.0, 40), 60.0], ["doors", Vector3(1.6, 2.6, 24), Vector3(0, 1.6, 6), 60.0], ["ring", Vector3(3, 4.5, 6), Vector3(0, 1.4, -18), 62.0], ["court", Vector3(1.2, 5.4, -26), Vector3(0, 3.4, -46), 64.0], ["steps", Vector3(-5, 2.6, -16), Vector3(0, 3.4, -36), 60.0]]:
		look(a[1], a[2], a[3])
		await wait(1.2)
		await snap("stand_" + a[0])
	G.hud.visible = true
	G.cam.fixed = {}


## Daikichi's chest, the page, and what Rain does for each class.
func _shot_glyph() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	for id: String in Skills.ORDER:
		if G.args.has("who") and G.args.who != id:
			continue
		g.choose(id)
		g.book().taught = true
		g.book().tale = Tale.fresh()
		g.book().tale.m = Tale.index("chest")
		g.book().tale.s = 1
		var h: Hero = G.hero
		h.auto = {"want": Vector3.ZERO}
		r.arrive("meadow", Vector3(2.5, 0, 9.0), Vector3(0, 0, -1))
		if id == "duelist":
			await wait(1.5)
			await snap("glyph_guards")
		await wait(0.3)
		for p: Dictionary in r.packs.duplicate():
			if p.k == 8:
				for f: Foe in p.foes:
					g.foes.erase(f)
					f.queue_free()
				r.packs.erase(p)
		h.global_position = G.world.on_land(Roam.CHEST.x + 0.9, Roam.CHEST.y + 2.3)
		h.face(Vector3(-0.35, 0, -1), true)
		G.cam.behind(h)
		await wait(0.6)
		if id == "duelist":
			look(h.global_position + Vector3(1.2, 1.7, 1.9), Vector3(Roam.CHEST.x, 0.7, Roam.CHEST.y), 50)
			await wait(0.2)
			await snap("glyph_chest")
			G.cam.fixed = {}
		r.use()
		await wait(1.25)
		if id == "duelist":
			await snap("glyph_open")
			await wait(1.6)
			await snap("glyph_told")
		else:
			await wait(1.6)
		G.hud.press("glyphs")
		await wait(0.2)
		if id == "duelist":
			await snap("glyph_page_empty")
		G.hud.press("sew:rain")
		await wait(0.2)
		await snap("glyph_page_" + id)
		G.hud.press("back")
		h.global_position = G.world.on_land(-6, 6)
		h.face(Vector3(-0.8, 0, -0.5), true)
		G.cam.behind(h)
		var t := 0.0
		var n := 0
		while t < 12.0 and n < 2:
			await get_tree().process_frame
			t += get_process_delta_time()
			h.hp = maxf(h.hp, 3.0)
			_as_taught(get_process_delta_time())
			var now: bool = not h.glyph.puddles.is_empty() and h.glyph.puddles[-1].t < 6.6 or not h.glyph.drops.is_empty() and h.glyph.drops[-1].t < 8.7 or h.age - h.glyph._wave_at < 0.25 and h.age - h.glyph._wave_at > 0.10
			if now:
				await snap("glyph_%s_%d" % [id, n])
				var spot: Vector3 = h.glyph.puddles[-1].at if id == "duelist" else (h.glyph.drops[-1].at if id == "maiden" else h.global_position)
				look(spot + Vector3(1.6, 2.6, 4.6), spot + Vector3(0, 0.4, 0), 50)
				await snap("glyph_%s_%d_near" % [id, n])
				G.cam.fixed = {}
				n += 1
				await wait(0.5)


func _shot_school() -> void:
	await CheckSchool.new(self).pictures()


## The card of each umbrella, and taking one.
func _shot_card() -> void:
	var g: Game = G.game
	g.school.begin(true)
	G.hero.auto = {"want": Vector3.ZERO}
	await wait(1.6)
	await snap("card_court")
	for id: String in Skills.ORDER:
		g.school._no_out()
		g.school.look_at(id)
		await wait(1.1)
		await snap("card_" + id)
	G.hud.press("take")
	for k in 3:
		await wait(0.8)
		await snap("card_vow_%d" % k)


func _shot_foes() -> void:
	var h := fresh(20.0)
	var list := []
	for k in 3:
		var f: Foe = G.game.add_foe(["hopper", "whirler", "spitter"][k], Vector3((k - 1) * 3.0, 0, 6))
		f.global_position.y = 3.0
		list.append(f)
	h.global_position = Vector3(0, 0, 13)
	look(Vector3(0, 1.8, 12.5), Vector3(0, 1.1, 6), 50)
	h.untouchable = 99.0
	await wait(0.2)
	await snap("foes_down")
	await wait(1.0)
	await snap("foes_stand")
	look(Vector3(-1.6, 1.0, 9.0), Vector3(-3, 0.8, 6), 40)
	await wait(0.05)
	await snap("foes_near")


func _shot_boss() -> void:
	var h := fresh(20.0)
	h.untouchable = 999.0
	h.global_position = Vector3(0, 0, 9)
	var g: Game = G.game
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 1.0, -2)
	G.world.storm = 0.6
	G.world.storm_want = 0.6
	look(Vector3(3.5, 2.4, 11), Vector3(0, 3.0, -2), 52)
	await wait(1.2)
	await snap("boss_up")
	for pair: Array in [["roam", 0.8], ["drum", 0.88], ["swipe", 0.5], ["swipe", 0.95], ["storm", 1.6], ["sulk", 2.0]]:
		g.boss.beats = 3
		g.boss.beat = 0
		g.boss.temper = 50.0
		g.boss.go(pair[0])
		await wait(pair[1])
		await snap("boss_%s_%d" % [pair[0], int(pair[1] * 100)])


## Five moments of real play, as he sees them.
func _crowd(n := 4, tired := false) -> void:
	for k in n:
		var f := G.game.add_foe(["hopper", "spitter", "hopper", "whirler", "hopper", "spitter"][k % 6], Vector3(sin((k - (n - 1) * 0.5) * 0.55) * 4.4, 0, 14.6 - cos((k - (n - 1) * 0.5) * 0.55) * 4.4))
		f.global_position.y = 0.4
		f.tame = 3
		f.max_hp = 900.0
		f.hp = 900.0 * (0.3 if tired else 1.0)


## Each skill as he sees it, moment by moment, at --level.   --skills=q,e --every=0.12
func _shot_skills() -> void:
	var every := float(G.args.get("every", "0.14"))
	for id: String in String(G.args.get("who", G.saved.job)).split(","):
		for k: String in String(G.args.get("skills", "strike,rmb,shift,q,e,r,c")).split(","):
			var h := fresh(14.0, id)
			if not (h.about.has(k) or k == "strike"):
				continue
			G.cam.fixed = {}
			G.cam.yaw = 0.0
			G.cam.pitch = -0.24
			_crowd(5, G.args.has("tired"))
			h.untouchable = 9.0
			await wait(0.9)
			h.auto.aim = Vector3(0, 0, -1)
			h.ring = 100.0
			if h.job is Guardian and k == "strike":
				(h.job as Guardian).thunder = 3
			if h.job is Guardian and k == "r":
				(h.job as Guardian).opened = 2.5
			if h.job is ShrineMaiden and k in ["strike", "q", "e", "c"] and h.lv("q") > 1:
				(h.job as ShrineMaiden).befriend("hopper", h.global_position + Vector3(1.5, 0, -1))
			h.auto.press = [k]
			if k == "strike":
				h.auto.press = []
				h.auto.both = true
			var tiles: Array[Image] = []
			var t := 0.0
			var next := 0.0
			var long := float(G.args.get("long", "2.2"))
			while t < long:
				await get_tree().process_frame
				t += minf(get_process_delta_time(), 0.05)
				if k == "shift" and t > 0.55 and h.dashes > 0 and h.dash_t <= 0.0 and h.act.is_empty():
					h.press("shift")
				if t >= next:
					next += every
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
					tiles.append(img)
			var cols := int(G.args.get("cols", "4"))
			var w := tiles[0].get_width()
			var tall := tiles[0].get_height()
			var sheet := Image.create(w * cols, tall * ceili(float(tiles.size()) / cols), false, tiles[0].get_format())
			for i in tiles.size():
				sheet.blit_rect(tiles[i], Rect2i(0, 0, w, tall), Vector2i(i % cols * w, i / cols * tall))
			sheet.save_png("%s/skill_%s_%s_%d.png" % [out, id, k, h.lv("q")])
			print("skill sheet ", id, " ", k)
			h.auto = {"want": Vector3.ZERO}


## What he meets besides fighting: the lesson, warnings, danger from behind, upgrades, practice, the results.
func _shot_new() -> void:
	var g: Game = G.game
	G.hud.open = ""
	var id: String = G.saved.job
	G.saved.jobs[id].taught = false
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	g.begin(1)
	await wait(2.6)
	await snap("new_lesson1")
	g.step_ = 1
	await wait(5.0)
	await snap("new_lesson2")
	G.saved.jobs[id].taught = true
	h = fresh(16.0)
	h.untouchable = 0.0
	G.cam.fixed = {}
	G.cam.yaw = 0.0
	var f := g.add_foe("whirler", Vector3(5, 0, 8))
	var b := g.add_foe("hopper", Vector3(-3, 0, 22))
	f.global_position.y = 0.3
	b.global_position.y = 0.3
	await wait(0.4)
	f.turn = true
	b.turn = true
	f._wind(f.flat_to(h.global_position), 7.0)
	b._wind(b.flat_to(h.global_position), 7.0)
	await wait(0.45)
	await snap("new_behind")
	for x: Actor in g.foes:
		x.queue_free()
	g.foes.clear()
	g.wave = 1
	h.ring = 100.0
	g._offer()
	g.go("choose")
	await wait(2.2)
	await snap("new_dolls")
	g._take("e", g.dolls[1][1])
	await wait(0.9)
	await snap("new_taken")
	g.go("idle")
	G.hud._banner = {}
	G.hud.menu()
	await wait(0.2)
	await snap("new_menu")
	G.hud.press("skills")
	await wait(0.2)
	await snap("new_skills")
	G.hud.press("back")
	G.hud._close()
	g.yard()
	await wait(6.0)
	await snap("new_yard")
	h = fresh(10.0)
	G.cam.fixed = {}
	G.cam.yaw = 0.0
	g.wave = 3
	g.go("thunder")
	g.t = 2.3
	await wait(4.1)
	g.boss.go("drum")
	g.boss.beats = 3
	g.boss.beat = 0
	await wait(1.35)
	await snap("new_ring")
	h.untouchable = 0.0
	h.job.clean()
	h.hurt({"what": "ring", "amount": 99.0, "at": h.global_position + Vector3(0, 0, -3)})
	await wait(3.2)
	await snap("new_lost")
	G.hud.press("rise")
	h.tally = {h.about.goal[0]: 12, "best": 61}
	g.clock = 131.0
	g.falls = 0
	g.blows = [["hop", 1.0, true]]
	G.world.bloom(Vector3.ZERO, 30.0)
	await wait(2.0)
	g._judge()
	g.go("idle")
	G.world.storm_want = 0.0
	G.hud.open = "won"
	await wait(1.0)
	await snap("new_won")


# ---------------------------------------------------------------- the pilot
var _again := 0.0
var _stick := 0.0
var _hold := 0.0


## Fights as someone who has played for ten minutes would: sees most things coming, uses everything.
func pilot(delta: float) -> void:
	var h: Hero = G.hero
	var g: Game = G.game
	var a := h.auto
	a.want = Vector3.ZERO
	a.guard = false
	_again -= delta
	_hold -= delta
	var p := h.global_position
	var near: Actor
	var best := INF
	for f: Actor in g.foes:
		if f.alive:
			var l := h.flat_to(f.global_position).length() - f.radius
			if l < best:
				best = l
				near = f
	var press := []
	# what is coming
	var soon := INF
	var ring := false
	for f: Actor in g.foes:
		if f.has_method("danger") and f.alive:
			var s: float = f.danger(p)
			if s < soon:
				soon = s
				ring = f is Boss
	for d: Array in g.drops:
		if not d[4] and d[0].distance_to(h.middle()) < 7.0:
			var s: float = d[0].distance_to(h.middle()) / 9.5
			if s < soon:
				soon = s
				ring = false
	var b := g.boss
	if is_instance_valid(b):
		if b.state == "swipe" and best < 6.4 and b.t < 0.80 / b.pace():
			soon = minf(soon, 0.80 / b.pace() - b.t)
			ring = false
		for s: Array in b.bad_ground():
			var d: Vector3 = p - s[0]
			d.y = 0.0
			if d.length() < s[1]:
				a.want = (d.normalized() if d.length() > 0.2 else Vector3.RIGHT)
				if s[2] < 0.35 and h.dash_t <= 0.0:
					press.append("shift")
				a.press = press
				return
	if near:
		a.aim = h.flat_to(near.global_position).normalized()
		if G.cam.fixed.is_empty():
			G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-a.aim.x, -a.aim.z) + 0.30 * sin(h.age * 0.35), 1.0 - exp(-2.6 * delta))
	if ring and soon < 0.26 and h.grounded and _again < 0.0:
		_again = 0.5
		press.append("jump")
	elif not ring and soon < 0.20 and h.job.guards:
		_hold = 0.35
	elif not ring and soon < 0.22 and h.grounded and h.dashes > 0 and h.dash_t <= 0.0 and h.untouchable <= 0.0:
		a.want = a.aim.cross(Vector3.UP) * (1.0 if fmod(h.age, 6.0) < 3.0 else -1.0)  # who cannot block is gone
		a.press = ["shift"]
		return
	if _hold > 0.0:
		a.guard = true
		a.press = press
		return
	if near == null:
		if g.gifts.size() > 0:
			a.want = h.flat_to(g.gifts[0][1]).normalized()
		elif g.dolls.size() > 0:
			a.want = h.flat_to(g.dolls[0][1]).normalized() if g.dolls[-1][3] > 1.5 else Vector3.ZERO
		elif p.length() > 14.0:
			a.want = -Vector3(p.x, 0, p.z).normalized()
		a.press = press
		return
	var k := _best_skill(best)
	if k != "":
		press.append(k)
	elif best < _reach():
		press.append("strike")
	if best > (2.0 if h.id != "maiden" else 8.5):
		a.want = a.aim
	elif h.id == "maiden" and best < 4.0:
		a.want = -a.aim * 0.8
	a.press = press


## How far his plain blows go.
func _reach() -> float:
	return {"duelist": 3.4, "guardian": 4.0, "maiden": 10.5}[G.hero.id]


## Which skill someone who knows his class would use now, or none.
func _best_skill(best: float) -> String:
	var h: Hero = G.hero
	if h.busy() or not h.grounded:
		return ""
	var around: int = h.job.near(h.global_position, 7.0).size()
	if h.ring >= 100.0 and best < {"duelist": 7.0, "guardian": 6.5, "maiden": 6.0}[h.id] and (around > 1 or is_instance_valid(G.game.boss) or G.game.foes.size() < 2):
		return "q"
	match h.id:
		"duelist":
			if best < 3.6 and h.cool.r <= 0.0:
				return "r"
			if best < 8.5 and (h.cool.e <= 0.0 or h.age < (h.job as Duelist)._twice - 2.0 and h.age < (h.job as Duelist)._twice):
				return "e"
			if best < 9.0 and h.cool.rmb <= 0.0 and h.job.may("rmb") and (is_instance_valid(G.game.boss) or around > 1):
				return "rmb"
		"guardian":
			if not h.job.locked("r") and best < 3.4 and h.cool.r <= 0.0:
				return "r"
			if h.cool.c <= 0.0 and best < 4.0 and (h.hp < h.max_hp - 1.5 or around > 3):
				return "c"
			if h.cool.e <= 0.0 and best < 5.0 and around > 1:
				return "e"
			if h.dashes > 0 and best > 4.0 and best < 9.0 and randf() < 0.04:
				return "shift"
		"maiden":
			if h.cool.r <= 0.0 and best < 11.0:
				return "r"
			if h.cool.rmb <= 0.0 and (h.hp < h.max_hp - 0.9 or is_instance_valid((h.job as ShrineMaiden)._ally) and (h.job as ShrineMaiden)._ally is Ward and (h.job as ShrineMaiden)._ally.hp < 3.0):
				return "rmb"
			if h.cool.e <= 0.0 and (h.hp < h.max_hp or best < 3.5):
				return "e"
			if h.cool.c <= 0.0 and best < 9.0 and (around > 1 or is_instance_valid(G.game.boss)):
				return "c"
	return ""


## What the hero can do, one thing at a time, each against its own promise.
## --part=body: walking, blocking, the drummer, dolls. --part=duelist|guardian|maiden: what that class can do.
## --part=glyph: what is sewn into the umbrella, and old files. Without it: all.
func _rules() -> void:
	var part: String = G.args.get("part", "")
	if part in ["", "body"]:
		await _body_rules()
	for id: String in Skills.ORDER:
		if part in ["", id]:
			await _class_rules(id)
	if part in ["", "body"]:
		await _yard_rules()
	if part in ["", "glyph"]:
		await _glyph_rules()
	reached = true


func _body_rules() -> void:
	var g: Game = G.game
	# a save from the days of the lonely Duelist, and one that is half broken
	var now: Dictionary = G.saved  # the hero holds on to this very one
	G.saved = now.duplicate(true)
	G.saved.awake = ["dome", "pike"]
	G.mend_save({"storm": 3.0, "taught": true, "best": {"1": 4.0}, "awake": ["dome", "pike"]})
	var d: Dictionary = G.saved.jobs.duelist
	ok("an old save goes to the Duelist", d.storm == 3 and d.taught and d.best.get("1") == 4.0 and G.saved.jobs.maiden.storm == 1 and G.saved.awake == ["fork", "pike"], str(G.saved.awake))
	G.saved.jobs = {"healer": {"storm": 2.0, "taught": true, "levels": {"r": 3.0}}, "maiden": Skills.fresh()}
	G.saved.job = "healer"
	G.mend_save({"jobs": {}})
	ok("the Healer's save goes to the Shrine Maiden", G.saved.job == "maiden" and G.saved.jobs.maiden.storm == 2 and G.saved.jobs.maiden.levels.r == 3 and not G.saved.jobs.has("healer"))
	G.saved.jobs = {"maiden": {"levels": {"q": 9.0, "e": 2.0}, "best": 3}, "wizard": 1}
	G.mend_save({"jobs": {}})
	ok("a broken one is mended", G.saved.jobs.size() == 3 and G.saved.jobs.maiden.levels == {"q": 4, "e": 2, "r": 1, "c": 1, "shift": 1} and G.saved.jobs.maiden.best == {}, str(G.saved.jobs.maiden))
	# before December 26, 2026 the step was on C and the Guardian's Shelter on R: what he raised goes along
	G.saved.jobs = {"guardian": {"levels": {"q": 2.0, "e": 1.0, "r": 4.0, "c": 3.0}}, "duelist": {"levels": {"q": 2.0, "e": 3.0, "r": 4.0, "c": 3.0}}}
	G.mend_save({"jobs": {}})
	ok("levels follow their skills to the new keys", G.saved.jobs.guardian.levels == {"q": 2, "e": 1, "r": 1, "c": 4, "shift": 3} and G.saved.jobs.duelist.levels == {"q": 2, "e": 3, "r": 4, "c": 1, "shift": 3}, "%s %s" % [G.saved.jobs.guardian.levels, G.saved.jobs.duelist.levels])
	var again_: Dictionary = G.saved.jobs.guardian.levels.duplicate()
	G.saved.jobs = JSON.parse_string(JSON.stringify(G.saved.jobs))
	G.mend_save({"jobs": {}})
	ok("and only once", G.saved.jobs.guardian.levels == again_, str(G.saved.jobs.guardian.levels))
	G.saved = now
	var h := fresh(0.0, "guardian", 1)
	var south := Vector3(0, 0, 1)
	# a hopper's leap, met by an umbrella that opens at the last moment: it holds like any other, and that is all
	var f := g.add_foe("hopper", Vector3(0, 0, 11))
	f.global_position.y = 0.4
	f.wait = 0.1
	var t := 0.0
	var held := false
	var stunned := false
	while t < 8.0 and not held:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		h.auto.aim = h.flat_to(f.global_position).normalized() if is_instance_valid(f) else south
		var soon: float = f.danger(h.global_position) if is_instance_valid(f) and f.alive else INF
		h.auto.guard = soon < 0.18 or h.guarding
		held = int(h.tally.get("block", 0)) > 0
	for i in 20:
		await get_tree().process_frame
		stunned = stunned or not is_instance_valid(f) or f.state in ["dazed", "gone"]
	ok("opened at the last moment it holds the blow off, and there is nothing more to win", held and not stunned and h.hp == h.max_hp and not h.tally.has("pop"), "hearts %.1f, %s" % [h.hp, h.tally])
	h = fresh(0.0, "guardian", 1)
	h.auto.guard = true
	h.auto.aim = -south
	h.ring = 0.0
	await wait(0.8)
	var before := h.ring
	var got := h.hurt({"amount": 1.0, "at": h.global_position - south * 2.0})
	ok("held open, nothing gets through, and his ring fills", got == 0.0 and h.hp == h.max_hp and h.ring > before + 2.0, "ring %.0f" % h.ring)
	h.untouchable = 0.0
	got = h.hurt({"amount": 1.0, "at": h.global_position + south * 2.0})
	ok("the dome covers his back too", got == 0.0 and h.hp == h.max_hp)
	h = fresh(0.0, "novice", 1)
	h.auto.guard = true
	h.auto.aim = -south
	await wait(0.6)
	h.untouchable = 0.0
	got = h.hurt({"amount": 1.0, "at": h.global_position + south * 2.0})
	ok("the plain umbrella does not: from behind it gets through", got > 0.0 and h.hp < h.max_hp)
	for id: String in ["duelist", "maiden"]:
		h = fresh(0.0, id, 1)
		h.auto.guard = true
		await wait(0.4)
		h.untouchable = 0.0
		got = h.hurt({"amount": 1.0, "at": h.global_position - south * 2.0})
		ok("%s: no guard, whatever is held" % id, not h.guarding and got > 0.0)
	# Shadowstep cuts and soaks
	h = fresh(0.0, "duelist", 1)
	f = g.add_foe("whirler", Vector3(0, 0, 8))
	f.global_position.y = 0.3
	await wait(0.4)
	f.go("rest")
	f.t = -30.0
	h.untouchable = 99.0
	h.auto.aim = -south
	before = f.hp
	h.auto.press = ["e"]
	await wait(0.6)
	ok("Shadowstep puts him behind it", h.global_position.z < f.global_position.z and h.flat_to(f.global_position).length() < 3.5, "he at %s, it at %s" % [h.global_position.snapped(Vector3.ONE * 0.1), f.global_position.snapped(Vector3.ONE * 0.1)])
	ok("and cuts", f.hp < before - 10.0, "took %.0f" % (before - f.hp))
	ok("and soaks", f.soaked > 0.0)
	# sun on the soaked
	before = f.hp
	h.strike_one(f, 1.0, {"sun": true, "heavy": true})
	await wait(0.3)  # it follows the cut a tenth of a second later
	ok("sun on the soaked: a rainbow", f.soaked <= 0.0 and before - f.hp > 30.0, "took %.0f" % (before - f.hp))
	# a drop on an open umbrella is gone; it does not fly back
	h = fresh(0.0, "guardian", 1)
	f = g.add_foe("spitter", Vector3(0, 0, 6))
	f.global_position.y = 0.3
	await wait(0.4)
	f.go("rest")
	f.t = -9.0
	g.drop(f.middle(), south * 9.5, 0.34, f)
	before = f.hp
	h.auto.aim = -south
	t = 0.0
	while t < 2.5:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if g.drops.size() > 0:
			h.auto.guard = g.drops[0][0].distance_to(h.middle()) < 2.0
	ok("a drop on the dome is gone, and flies back at nobody", g.drops.is_empty() and f.hp == before and h.hp == h.max_hp, "hearts %.1f" % h.hp)
	await _shift_rules()
	# a roof, a glide, an isle, an umbrella asleep
	h = fresh()
	var isle: Vector3 = G.world.sleepers[0][0]
	var hearts := h.max_hp
	var pad: Array = G.world.pads[0]
	for p: Array in G.world.pads:  # the great roof nearest to it
		if p[1] > 3.0 and (p[0] - isle).length() < (pad[0] - isle).length():
			pad = p
	h.global_position = pad[0] + Vector3(0, 1.2, 0)
	h.grounded = false
	h.air_time = 0.0
	h.auto.hold = true
	var bounced := 0
	var was := 0.0
	t = 0.0
	while t < 22.0 and h.max_hp == hearts:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if h.vel.y > 15.0 and was < 5.0:
			bounced += 1
		was = h.vel.y
		var to := h.flat_to(isle)
		h.auto.want = to.normalized() if to.length() > 0.5 else Vector3.ZERO
		if h.vel.y < 0.0 and h.jumps < 2 and not h.gliding and h.global_position.distance_to(pad[0]) > 6.0:
			h.auto.press = ["jump"]
	ok("a roof throws him up", bounced > 0)
	ok("gliding he reaches an isle and wakes who sleeps there", h.max_hp == hearts + 1.0, "after %.1f s, %.0f m from it" % [t, h.global_position.distance_to(isle)])
	# over the edge
	h = fresh()
	h.global_position = Vector3(0, -4, 58)
	h.grounded = false
	await wait(3.0)
	ok("off the island, the wind brings him back", h.grounded and h.hp == h.max_hp and h.global_position.y > -2.0, str(h.global_position.snapped(Vector3.ONE * 0.1)))
	await _edge_rules()
	# somebody right on top of him
	h = fresh()
	f = g.add_foe("hopper", h.global_position)
	f.global_position = h.global_position
	f.grounded = true
	f.go("roam")
	await wait(0.6)
	ok("a spirit on his head stays a spirit", f.global_position.is_finite() and h.global_position.is_finite(), str(f.global_position.snapped(Vector3.ONE * 0.1)))
	# the warning is as long as the blow takes
	h = fresh()
	f = g.add_foe("hopper", Vector3(0, 0, 10))
	f.global_position.y = 0.3
	await wait(0.4)
	h.untouchable = 99.0
	f.go("roam")
	f._wind(f.flat_to(h.global_position), 5.0)
	var mark: MeshInstance3D = f._mark
	t = 0.0
	var gone := -1.0
	while t < 3.0 and f.state != "rest":
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
		if gone < 0.0 and not mark.visible:
			gone = t
	ok("the circle fills until he lands", gone < 0.0 or absf(gone - t) < 0.15, "lands after %.2f s, circle gone after %.2f s" % [t, gone])
	h = fresh()
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 0, 3)
	g.boss.grounded = true
	g.boss.go("sulk")
	g.boss._shock(g.boss.global_position, 13.5, 27.0, 0.5)
	var ripple: Array = G.fx._live[-1]
	t = 0.0
	while h.hp == h.max_hp and t < 3.0:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
	var how: Vector4 = ripple[0].get_instance_shader_parameter("how")
	var seen: float = clampf((G.fx.clock - how.x) / how.y, 0.0, 1.0) * 27.0
	ok("the ring one sees is the ring that hurts", absf(seen - 12.0) < 1.3, "drawn at %.1f m, he stands at 12 m" % seen)
	# a heart that went up with his jump comes back down to him
	h = fresh()
	h.hp = 2.0
	g.gift(h.global_position + Vector3(1.0, 6.5, 0))
	await wait(3.0)
	ok("a heart overhead comes down to him", h.hp > 2.5 and g.gifts.is_empty(), "hearts %.1f" % h.hp)
	# dolls: on open ground wherever he stands, and each makes its skill a level better, up to the storm's share
	var blocked := 0
	for i in 60:
		h = fresh(0.0, "", 1)
		h.global_position = G.world.on_land(cos(i * 2.4) * (4.0 + i * 0.38), sin(i * 2.4) * (4.0 + i * 0.38))
		G.cam.yaw = i * 1.7
		g._offer()
		for c: Array in g.dolls:
			var free: Vector3 = G.world.push_out(c[1], h.radius)
			if free.distance_to(c[1]) > 0.8 or c[1].y < -5.0:
				blocked += 1
		g._no_dolls()
	ok("dolls come down where he can walk", blocked == 0, "%d of 240 blocked" % blocked)
	for id: String in Skills.ORDER:
		h = fresh(0.0, id, 1)
		var got_ := 0
		for n in 5:
			g.wave = 1
			g.go("choose")
			var left_ := g.dolls_left()
			if left_.is_empty():
				break
			g._offer()
			g._take(left_[n % left_.size()], h.global_position)
			got_ += 1
		ok("%s: the first storm gives four upgrades and no more" % id, got_ == 4 and g.state in ["calm", "choose"], str(h.level))
		var all_ := Skills.grows(id)  # the Duelist has four skills to raise, the others five
		g.number = ceili(all_.size() * 3 / 4.0)
		while not g.dolls_left().is_empty():
			g._take(g.dolls_left()[0], h.global_position)
			got_ += 1
		ok("%s: by storm %d everything is at its best" % [id, g.number], got_ == all_.size() * 3 and all_.all(func(k: String) -> bool: return h.lv(k) == 4), str(h.level))
		h = fresh(0.0, id)
		ok("%s: the next storm begins with what he has" % id, all_.all(func(k: String) -> bool: return h.lv(k) == 4))
	fresh(0.0, "duelist", 1)
	# three soaked ones: one rainbow after the other, and none is lost
	h = fresh()
	h.untouchable = 99.0
	for i in 3:
		f = g.add_foe("whirler", Vector3(i * 3.0 - 3.0, 0, 11))
		f.global_position.y = 0.3
		f.max_hp = 9000.0
		f.hp = 9000.0
	await wait(0.4)
	for x: Actor in g.foes.duplicate():
		x.soaked = 5.0
		h.strike_one(x, 0.5, {"sun": true})
	ok("rainbows go off one by one", h._arcs.size() == 3, "%d waiting" % h._arcs.size())
	await wait(0.35)
	ok("and all of them do", h._arcs.is_empty() and int(h.tally.get("rainbow", 0)) == 3)
	# the drummer's ring, jumped and not jumped
	for jumps: bool in [true, false]:
		h = fresh()
		g.boss = Boss.new()
		g.add_child(g.boss)
		g.boss.begin()
		g.foes.append(g.boss)
		g.boss.global_position = Vector3(0, 0, 3)
		g.boss.grounded = true
		g.boss.go("sulk")
		g.boss._shock(g.boss.global_position, 13.5, 27.0, 0.5)
		t = 0.0
		while t < 1.5:
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 0.05)
			if jumps and g.boss.danger(h.global_position) < 0.22 and h.grounded:
				h.auto.press = ["jump"]
		ok("the ring passes under a jump" if jumps else "and hurts whoever stands", (h.hp == h.max_hp) == jumps, "hearts %.1f" % h.hp)
	# his temper
	h = fresh()
	g.boss = Boss.new()
	g.add_child(g.boss)
	g.boss.begin()
	g.foes.append(g.boss)
	g.boss.global_position = Vector3(0, 0, 3)
	g.boss.grounded = true
	g.boss.go("rest")
	for i in 60:
		if g.boss.state == "sulk":
			break
		g.boss.hurt({"amount": 10.0, "heavy": true, "daze": 1.0})
	ok("his temper breaks and he sulks", g.boss.state == "sulk")
	# falling, and getting up again
	h.untouchable = 0.0
	h.hurt({"amount": 99.0, "at": h.global_position + south})
	ok("hearts run out", not h.alive and g.state == "lost")
	await wait(3.0)
	ok("the page for it opens", G.hud.open == "lost")
	G.hud.press("rise")
	await wait(0.3)
	ok("and he gets up", h.alive and h.hp == h.max_hp and g.state == "calm" and G.hud.open == "")


## Shift, for everybody: nothing touches him in it, nobody has one in the air, and no moment for it is better than another.
func _shift_rules() -> void:
	var south := Vector3(0, 0, 1)
	for id: String in ["novice"] + Skills.ORDER:
		var h := fresh(0.0, id, 1)
		h.auto.want = Vector3.LEFT
		await wait(0.2)
		h.ring = 0.0
		h.untouchable = 0.0
		var had := h.dashes
		h.auto.press = ["shift"]
		var through := 0
		var tried := 0
		await get_tree().process_frame
		await get_tree().process_frame
		while h.dash_t > 0.0:
			tried += 1
			through += 1 if h.hurt({"what": "hop", "amount": 1.0, "at": h.global_position + south}) != 0.0 else 0
			await get_tree().process_frame
		ok("%s: nothing touches him while he is on his way out" % id, tried > 4 and through == 0 and h.hp == h.max_hp and h.dashes == had - 1, "%d blows, %d landed" % [tried, through])
		ok("%s: and he wins nothing by it: no ring, no thunder, no opening" % id, h.ring < 1.0 and int(h.tally.get("block", 0)) == 0 and (not h.job is Guardian or (h.job as Guardian).thunder == 0 and h.job.locked("r")), "ring %.1f, %s" % [h.ring, h.tally])
		h = fresh(0.0, id, 1)
		await wait(0.2)
		had = h.dashes
		h.auto.press = ["jump"]
		await wait(0.2)
		h.auto.press = ["shift"]
		await wait(0.1)
		ok("%s: nobody dashes in the air" % id, not h.grounded and h.dash_t <= 0.0 and h.dashes == had)
	# he rolls out of a cut that has begun
	var h := fresh(0.0, "duelist", 1)
	h.auto.aim = -south
	h.auto.both = true
	await wait(0.10)
	var cut: String = h.act.get("name", "")
	h.auto.want = Vector3.LEFT
	h.auto.press = ["shift"]
	await wait(0.08)
	ok("the Duelist rolls out of his own cut", cut == "strike" and h.dash_t > 0.0 and h.act.is_empty(), "%s, then %s" % [cut, h.act.get("name", "a roll")])
	h.auto = {"want": Vector3.LEFT}
	await wait(0.40)
	h.auto.press = ["shift"]
	await wait(0.08)
	ok("and once more after that", h.dash_t > 0.0 and h.dashes == 0)


## Walking, not falling, over every edge, and jumping on the way: he must come back to firm ground each time.
func _edge_rules() -> void:
	var g: Game = G.game
	var place: World = G.world
	for id: String in g.places:
		var lost := []
		var starts := []
		g.to_place(id)
		for k in 9:
			var a := TAU * k / 9.0 + 0.2
			var r := 50.0
			while G.world._out(cos(a) * r, sin(a) * r, r, a) > -1.6 and r > 6.0:
				r -= 0.4
			starts.append([Vector3(cos(a) * r, 0, sin(a) * r), Vector3(cos(a), 0, sin(a))])
		if id == "city":  # the quay: both sides and its end
			starts.append_array([[Vector3(3.2, 0, 48), Vector3.RIGHT], [Vector3(-3.2, 0, 44), Vector3.LEFT], [Vector3(0, 0, 54), Vector3.BACK]])
		for n in starts.size():
			var s: Array = starts[n]
			var h := G.hero
			g.go("idle")
			h.rise(G.world.push_out(G.world.on_land(s[0].x, s[0].z), h.radius))
			h.auto = {"want": s[1], "hold": n % 3 == 2}
			var deep := 0.0
			var t := 0.0
			var back := 0.0
			while t < 9.0 and back < 0.8:
				await get_tree().process_frame
				var d := minf(get_process_delta_time(), 0.05)
				t += d
				deep = minf(deep, h.global_position.y)
				if t > 1.0 and h.global_position.y < -1.2:
					h.auto.press = ["jump"]  # what everybody does when the ground goes
				if t > 2.6:
					h.auto.want = Vector3.ZERO
					h.auto.hold = false
				back = back + d if t > 2.6 and h.grounded and not G.world.off_edge(h.global_position.x, h.global_position.z) else 0.0
			var on_roof: bool = G.world.floor_at(h.global_position.x, 90.0, h.global_position.z).y >= 2.0  # it throws him up for ever
			if back < 0.8 and not on_roof:
				lost.append("%s from %s at %s" % [id, s[0].round(), h.global_position.round()])
		ok("%s: whoever walks over the edge stands on it again" % id, lost.is_empty(), "%d ways, lost: %s" % [starts.size(), lost])
	g.to_place(place.id)
	G.hero.auto = {"want": Vector3.ZERO}


## Five that stand still, all round him or in front.
func _targets(h: Hero, far := 3.0, health := 4000.0) -> Array:
	var out_ := []
	for k in 5:
		var a := -0.8 + 0.4 * k
		var f := G.game.add_foe("hopper", h.global_position + Vector3(sin(a), 0, -cos(a)) * far)
		f.tame = 3
		f.max_hp = health
		f.hp = health
		f.global_position.y = h.global_position.y + 0.2
		out_.append(f)
	return out_


func _took(list: Array) -> float:
	var sum := 0.0
	for f: Variant in list:
		if is_instance_valid(f):
			sum += f.max_hp - f.hp
	return sum


## Every class, every skill, every level: it does what its line says, and each level more than the one before.
func _class_rules(id: String) -> void:
	var g: Game = G.game
	var before := {}
	const NO_HARM := ["guardian c", "duelist shift", "guardian shift", "maiden shift", "maiden c"]
	for level in [1, 2, 3, 4]:
		var line := []
		for k: String in ["strike"] + Skills.grows(id):
			var h := fresh(0.0, id, level)
			h.auto = {"want": Vector3.ZERO, "aim": Vector3(0, 0, -1)}
			h.luck = 0.0
			h.global_position = G.world.on_land(0, 12)
			var list := _targets(h, 2.8 if k != "shift" else 3.4)
			await wait(0.35)
			h.ring = 100.0
			h.hp = 1.0
			h.untouchable = 9.0
			if h.job is Guardian and k == "r":
				(h.job as Guardian).opened = 2.5
			if k == "strike":
				h.auto.both = true
			else:
				h.press(k)
			var stun := 0.0
			var t := 0.0
			var once := true
			while t < (3.0 if k in ["strike", "q", "shift"] else 6.6):
				await get_tree().process_frame
				t += minf(get_process_delta_time(), 0.05)
				if once and id + k == "dueliste" and t > 0.9:  # the fourth level goes twice
					once = false
					h.press("e")
				for f: Variant in list:
					if is_instance_valid(f) and f.state == "dazed":
						stun += get_process_delta_time()
			var took := _took(list)
			var what: String = id + " " + k
			line.append("%s %.0f" % [k, took])
			if k == "strike":
				if level == 1:
					ok("%s: his plain blows bite" % id, took > 60.0, "%.0f in 3 s on five" % took)
				continue
			if not what in NO_HARM:
				ok("%s at %d hits" % [h.about[k].name, level], took > 30.0, "took %.0f" % took)
			match what:
				"duelist shift": ok("Roll at %d: %s" % [level, "a roll" if level == 1 else "and a cut"], (took > 5.0) == (level >= 2) and h.job.most_dashes() == (2 if level < 3 else 3), "took %.0f" % took)
				"duelist q": ok("Downpour at %d: rainbows, and hearts %s" % [level, level >= 3], int(h.tally.get("rainbow", 0)) > 0 and (h.hp > 2.5) == (level >= 3), "%d rainbows, hearts %.1f" % [int(h.tally.get("rainbow", 0)), h.hp])
				"duelist e": ok("Shadowstep at %d: %s" % [level, "once" if level < 4 else "twice"], int(h.tally.get("e", 0)) == (1 if level < 4 else 2), str(h.tally))
				"guardian c": ok("%s at %d" % [h.about[k].name, level], (took > 20.0) == (level >= 3), "took %.0f" % took)
				"guardian shift": ok("Ram at %d leaves them dizzy: %s" % [level, level >= 2], h.job.most_dashes() == (1 if level < 3 else 2))
				"guardian r": ok("Rampart Strike at %d: dizzy %s" % [level, level >= 2], (stun > 4.0) == (level >= 2), "dazed %.1f" % stun)
				"maiden q": ok("Sunrise at %d mends two hearts" % level, h.hp >= 3.0, "hearts %.1f" % h.hp)
				"maiden e": ok("Warm Rain at %d mends" % level, h.hp >= 2.0, "hearts %.1f" % h.hp)
				"maiden r": ok("Sunfall Pillar at %d mends nobody" % level, h.hp == 1.0, "hearts %.1f" % h.hp)
				"maiden c": ok("Sacred Edge at %d: %d seconds" % [level, [8, 10, 10, 12][level - 1]], took == 0.0 and absf(h.edge - ([8.0, 10.0, 10.0, 12.0][level - 1] - 6.3)) < 0.35, "%.1f s left after 6.6" % h.edge)
				"maiden shift":
					ok("Drift at %d: sleep %s, half a heart %s" % [level, level >= 3, level >= 4], (stun > 1.0) == (level >= 3) and (h.hp > 1.2) == (level >= 4), "dazed %.1f, hearts %.1f" % [stun, h.hp])
			if before.has(k) and not what in NO_HARM:
				ok("%s: level %d is worth it" % [h.about[k].name, level], took > float(before[k]) * 0.82, "%.0f after %.0f" % [took, before[k]])
			before[k] = took
		print("      ", id, " level ", level, ": ", "  ".join(line))
	await _dive_rules(id)
	match id:
		"duelist": await _duelist_rules()
		"guardian": await _guardian_rules()
		"maiden": await _maiden_rules()


## A dive hits, and mends nobody.
func _dive_rules(id: String) -> void:
	var g: Game = G.game
	var h := fresh(0.0, id, 1)
	h.luck = 0.0
	h.ring = 0.0
	var list := _targets(h, 1.6)
	var pal: Friend
	if h.job is ShrineMaiden:
		pal = (h.job as ShrineMaiden).befriend("hopper", h.global_position + Vector3(0.8, 0, 0.8))
		pal.light = 5.0
	await wait(0.35)
	h.hp = 1.0
	h.untouchable = 9.0
	h.auto.press = ["jump"]
	await wait(0.4)
	h.auto.press = ["strike"]
	var light := pal.light if pal else 0.0
	await wait(1.0)
	ok("%s: a dive hits, and mends nobody" % id, _took(list) > 20.0 and h.hp == 1.0 and (pal == null or not is_instance_valid(pal) or pal.light < light), "took %.0f, hearts %.1f, %s" % [_took(list), h.hp, h.tally])
	g.sweep_up()


func _duelist_rules() -> void:
	var g: Game = G.game
	var h := fresh(0.0, "duelist", 1)
	h.luck = 0.0
	ok("nobody there: Twin Mark is not spent", not h.skill("rmb") and h.cool.rmb == 0.0)
	var f: Foe = _targets(h, 6.0)[2]
	await wait(0.3)
	h.untouchable = 9.0
	h.press("rmb")
	await wait(0.6)
	ok("Twin Mark: one of them bears it", f.marked > 4.0 and g.foes.filter(func(m: Actor) -> bool: return m.marked > 0.0).size() == 1 and h.cool.rmb > 9.0, "%.1f s" % f.marked)
	var hit := func(m: Foe) -> float:
		var was: float = m.hp
		h.strike_one(m, 1.0, {})
		return was - m.hp
	var plain := 0.0
	var deep := 0.0
	for i in 40:  # no two blows are quite the same
		plain += hit.call(g.foes[0])
		deep += hit.call(f)
	ok("and his blades cut it 35% deeper", absf(deep / plain - Hero.MARKED) < 0.02, "%.1f and %.1f" % [plain, deep])
	await wait(4.9)
	ok("for five seconds", f.marked <= 0.0)
	# a wall behind him: Shadowstep still ends on ground he can stand on
	h = fresh(0.0, "duelist", 1)
	var bad := 0
	for i in 12:
		var a := TAU * i / 12.0
		var at := G.world.on_land(cos(a) * 30.0, sin(a) * 30.0)
		if G.world.off_edge(at.x, at.z) or not G.world.safe(at, 0):
			continue
		h.global_position = G.world.push_out(at, h.radius)
		h.vel = Vector3.ZERO
		h.cool.e = 0.0
		h.auto.aim = Vector3(cos(a), 0, sin(a))
		h.auto.want = h.auto.aim
		h.act = {}
		await get_tree().process_frame
		h.auto.want = Vector3.ZERO
		h.press("e")
		await wait(0.7)
		if h.global_position.y < G.world.ground(h.global_position.x, h.global_position.z) - 0.6 or G.world.push_out(h.global_position, h.radius * 0.8).distance_to(h.global_position) > 0.05:
			bad += 1
	ok("Shadowstep never ends in a wall or over the edge", bad == 0, "%d of 12" % bad)


func _guardian_rules() -> void:
	var h := fresh(0.0, "guardian", 1)
	h.auto.guard = true
	h.auto.aim = Vector3(0, 0, -1)
	await wait(0.8)
	var job: Guardian = h.job
	h.untouchable = 0.0
	for side: float in [-1.0, 1.0]:
		h.untouchable = 0.0
		h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, 2.0 * side)})
	ok("the dome keeps blows off on every side, and stores them", h.hp == h.max_hp and job.thunder == 2, "thunder %d" % job.thunder)
	h.auto.guard = false
	var list := _targets(h, 2.8)
	await wait(0.4)
	h.untouchable = 9.0
	h.auto.both = true
	await wait(2.4)
	ok("his third blow lets the thunder out", int(h.tally.get("thunder", 0)) == 1 and job.thunder == 0)
	# R opens for a moment after a block, and only then
	h = fresh(0.0, "guardian", 1)
	job = h.job
	ok("Rampart Strike is locked", job.locked("r") and not h.skill("r") and h.cool.r == 0.0)
	h.press("shift")
	await wait(0.1)
	h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, -2)})
	ok("a blow on the Ram does not open it", job.locked("r") and job.thunder == 0)
	await wait(1.2)
	h.auto.guard = true
	await wait(0.7)
	h.untouchable = 0.0
	h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, -2)})
	ok("a blow on his guard does, for two and a half seconds", not job.locked("r") and absf(job.opened - 2.5) < 0.05)
	await wait(2.3)
	ok("it is still open", not job.locked("r"))
	await wait(0.4)
	ok("and shut again", job.locked("r"))
	h.untouchable = 0.0
	h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, -2)})
	list = _targets(h, 2.6)
	h.auto.guard = false
	await wait(0.1)
	ok("one block, one strike", h.skill("r") and job.locked("r"))
	await wait(0.6)
	ok("it lands right ahead", _took(list) > 60.0, "took %.0f" % _took(list))
	# Low Pressure turns them on him, and he takes far less in it
	h = fresh(0.0, "guardian", 1)
	list = _targets(h, 3.0)
	await wait(0.35)
	h.press("e")
	await wait(0.4)
	h.untouchable = 0.0
	var got_ := h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, -2)})
	ok("in it he takes 60% less", absf(got_ - 0.4) < 0.01, "%.2f of 1.0" % got_)
	h.untouchable = 9.0
	await wait(1.0)
	ok("and they mean him, and nobody else", list.all(func(m: Foe) -> bool: return m.taunted > 2.5 and m.whom() == h), str(list.map(func(m: Foe) -> float: return m.taunted)))
	# kept for a Thunder element: no key leads to it, but it still works
	h = fresh(0.0, "guardian", 2)
	list = _targets(h, 2.8)
	await wait(0.35)
	h.untouchable = 9.0
	(h.job as Guardian)._thunderhead()
	await wait(2.0)
	ok("the old Thunderhead still works, for later", _took(list) > 60.0, "took %.0f" % _took(list))
	h = fresh(0.0, "guardian", 1)
	h.press("c")
	await wait(0.9)
	h.untouchable = 0.0
	h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, 3)})
	ok("nothing lands under his Shelter", h.hp == h.max_hp)
	h.global_position += Vector3(0, 0, 6.0)
	h.untouchable = 0.0
	h.hurt({"amount": 1.0, "at": h.global_position + Vector3(0, 0, 3)})
	ok("outside it, it does", h.hp == h.max_hp - 1.0)
	await wait(4.6)
	ok("and it folds up again", h.job.lasts("c") == 0.0)
	h = fresh(0.0, "guardian", 1)
	list = _targets(h, 5.4)
	await wait(0.4)
	h.untouchable = 9.0
	h.press("e")
	await wait(0.95)
	var close := 0.0
	for f: Foe in list:
		close = maxf(close, h.flat_to(f.global_position).length())
	ok("Low Pressure pulls them in", close < 3.6, "the furthest from 5.4 m to %.1f m" % close)


func _maiden_rules() -> void:
	var g: Game = G.game
	var h := fresh(0.0, "maiden", 2)
	h.luck = 0.0
	var fell := func(n: int) -> void:
		for i in n:
			var m := g.add_foe("hopper", h.global_position + Vector3(0, 0, -5))
			m.global_position.y = h.global_position.y + 0.2
			m.hp = 1.0
			await wait(0.15)
			h.strike_one(m, 3.0, {})
	await fell.call(2)
	ok("two are gone, and nobody has come along yet", g.pals.is_empty() and h.job.pips()[0] == 2)
	await fell.call(1)
	ok("the third one she brings down comes along", g.pals.size() == 1 and h.job.pips()[0] == 0)
	await fell.call(6)
	ok("two friends, and never three", g.pals.size() == 2, "%d" % g.pals.size())
	# Mending Touch: whoever she looks at, or herself
	var pal: Friend = g.pals[0]
	h.auto.aim = (pal.middle() - h.middle()).normalized()
	pal.light = 3.0
	h.hp = 2.0
	await wait(0.15)
	h.press("rmb")
	await wait(0.4)
	ok("Mending Touch gives the friend she looks at light", pal.light > 8.0 and h.hp == 2.0, "%.1f s, hearts %.1f" % [pal.light, h.hp])
	for p: Friend in g.pals.duplicate():
		p._off()
	await wait(0.4)
	h.cool.rmb = 0.0
	h.press("rmb")
	await wait(0.4)
	ok("and nobody there: a heart for herself", h.hp == 3.0, "hearts %.1f" % h.hp)
	g.ward = Ward.put(h.global_position + Vector3(4, 0, 0), 2.0)
	h.auto.aim = Vector3(1, 0, 0)
	h.cool.rmb = 0.0
	await wait(0.2)
	var little: float = g.ward.hp
	h.press("rmb")
	await wait(0.4)
	ok("the little one too", g.ward.hp > little + 1.0, "%.1f after %.1f" % [g.ward.hp, little])
	g.sweep_up()
	# Sacred Edge
	h = fresh(0.0, "maiden", 1)
	h.luck = 0.0
	pal = (h.job as ShrineMaiden).befriend("hopper", h.global_position + Vector3(2, 0, 0))
	var far: Friend = (h.job as ShrineMaiden).befriend("hopper", h.global_position + Vector3(0, 0, -20))
	var one: Foe = _targets(h, 8.0)[2]
	await wait(0.3)
	var hit := func() -> float:
		var was: float = one.hp
		h.strike_one(one, 1.0, {})
		return was - one.hp
	var plain := 0.0
	for i in 40:
		plain += hit.call()
	far.global_position = h.global_position + Vector3(0, 0, -20)
	h.press("c")
	await wait(0.5)
	ok("Sacred Edge: she and her friend near her have it, one far off has not", h.edge > 7.0 and pal.edge > 7.0 and far.edge <= 0.0, "%.1f %.1f %.1f" % [h.edge, pal.edge, far.edge])
	var keen := 0.0
	for i in 40:
		keen += hit.call()
	ok("and it is 15%", absf(keen / plain - Hero.EDGE) < 0.02, "%.1f and %.1f" % [plain, keen])
	g.sweep_up()
	h = fresh(0.0, "maiden", 4)
	var list := _targets(h, 4.0, 40.0)
	await wait(0.4)
	h.untouchable = 9.0
	h.ring = 100.0
	for f: Foe in list:
		f.tame = 0
	h.press("q")
	await wait(1.2)
	ok("who falls to the Sunrise changes sides, three at most", g.pals.size() == 3 and g.foes.is_empty(), "%d friends, %d foes" % [g.pals.size(), g.foes.size()])
	g.sweep_up()
	ok("and nobody is left behind afterwards", g.pals.is_empty() and g.foes.is_empty() and g.leaving.is_empty())


## Choosing, and the practice ground.
func _yard_rules() -> void:
	var g: Game = G.game
	for id: String in Skills.ORDER:
		g.choose(id)
		g.yard()
		await wait(1.0)
		var seen := 0
		for x: String in g.trio:
			seen += 1 if g.trio[x].visible else 0
		ok("practice: %s is there alone, with five to try on" % id, seen == 1 and G.hero.id == id and g.foes.size() == 5)
		g.yard_level(4)
		ok("practice: every level can be tried, none is kept", G.hero.lv("q") == 4 and int(g.book().levels.q) < 4 or int(g.book().levels.q) == 4)
	g.sweep_up()
	ok("and afterwards he has his own again", G.hero.level == g.book().levels)


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _tap(k: Key) -> void:
	_key(k, true)
	await wait(0.10)
	_key(k, false)
	await wait(0.05)


func _click(b: MouseButton, down: bool, at := Vector2(800, 450)) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	e.position = at
	Input.parse_input_event(e)


## A lesson done with the keys and the mouse, whoever he is.
func _do_lesson() -> void:
	var g: Game = G.game
	var tt := 0.0
	var step_was := -1
	while g.state == "lesson" and tt < 90.0:
		var what: String = g.lesson[mini(g.step_, g.lesson.size() - 1)][0]
		if G.args.has("tell") and Engine.get_process_frames() % 30 == 0:
			print("%.1f %s act %s chain %d tally %s pupil %s %s far %.1f hero %s stop %s" % [tt, what, G.hero.act.get("name", "-"), G.hero.chain, G.hero.tally, g.pupil.state if is_instance_valid(g.pupil) else "none", g.pupil.grounded if is_instance_valid(g.pupil) else "", G.hero.flat_to(g.pupil.global_position).length() if is_instance_valid(g.pupil) else 0.0, G.hero.global_position, g.paused])
		if g.step_ != step_was:
			step_was = g.step_
			_let_go()
			await wait(1.0)
			tt += 1.0
		match what:
			"walk": _key(KEY_W, true)
			"jump":
				await _tap(KEY_SPACE)
				await wait(0.2)
				_key(KEY_SPACE, true)
				await wait(0.05)
				_key(KEY_SPACE, false)
				await wait(0.05)
				_key(KEY_SPACE, true)
				await wait(1.2)
				_key(KEY_SPACE, false)
				await wait(0.8)
				tt += 2.0
			"block": _click(MOUSE_BUTTON_RIGHT, true)
			"marked", "touched":
				if g.step_done < 0.0:
					_click(MOUSE_BUTTON_RIGHT, true)
					await wait(0.12)
					_click(MOUSE_BUTTON_RIGHT, false)
					await wait(0.5)
					tt += 0.6
			"r" when G.hero.id == "guardian":  # his dome open, and R as soon as a blow has opened it
				_click(MOUSE_BUTTON_RIGHT, true)
				if not G.hero.job.locked("r") and g.step_done < 0.0:
					_click(MOUSE_BUTTON_RIGHT, false)
					await _tap(KEY_R)
			"combo", "rainbow", "thunder":
				if is_instance_valid(g.pupil) and g.pupil.grounded:
					_click(MOUSE_BUTTON_LEFT, true)
			_:
				if g.step_done < 0.0:
					await _tap({"q": KEY_Q, "e": KEY_E, "r": KEY_R, "c": KEY_C, "shift": KEY_SHIFT}[what])
					await wait(0.5)
					tt += 0.6
		await get_tree().process_frame
		tt += minf(get_process_delta_time(), 0.05)
	_let_go()
	ok("%s: the lesson can be done with these hands" % G.hero.id, g.state == "calm" and g.book().taught, "after %.0f s, step %d of %d" % [tt, g.step_, g.lesson.size()])


func _let_go() -> void:
	for x: Key in [KEY_W, KEY_SPACE]:
		_key(x, false)
	_click(MOUSE_BUTTON_LEFT, false)
	_click(MOUSE_BUTTON_RIGHT, false)


## With a hand on real keys and a real mouse, from the title on. Needs a window.
## --part=lesson: the title and the three lessons. --part=duelist|guardian|maiden: that one's keys. --part=menu. Without it: all.
func _keys() -> void:
	var part: String = G.args.get("part", "")
	if part in ["", "lesson"]:
		await _lesson_keys()
	for id: String in Skills.ORDER:
		G.saved.jobs[id].taught = true
	for id: String in Skills.ORDER:
		if part in ["", id]:
			await _class_keys(id)
	if part in ["", "menu"]:
		await _menu_keys()
	if part in ["", "roam"]:
		await _roam_keys()
	if part in ["", "school"]:
		await _school_keys()
	reached = true


func _spot(id: String) -> Vector2:
	for b: Array in G.hud._buttons:
		if b[1] == id:
			return (b[0] as Rect2).get_center() / G.hud.size * Vector2(get_window().size)
	return Vector2.ZERO


func _lesson_keys() -> void:
	var g: Game = G.game
	for id: String in Skills.ORDER:
		G.saved.jobs[id].taught = false
	main.title()
	await wait(0.6)
	ok("the title is up, with three to choose from", G.hud.open == "title" and G.hud._buttons.size() == 11)
	_click(MOUSE_BUTTON_LEFT, true, _spot("job:maiden"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	ok("a click on her chooses the Shrine Maiden", G.hero.id == "maiden" and G.hud.open == "title")
	await _tap(KEY_2)
	ok("2 chooses the Guardian", G.hero.id == "guardian")
	await _tap(KEY_LEFT)
	ok("and the arrow the Duelist", G.hero.id == "duelist")
	await wait(0.6)
	await snap("keys_title")
	_click(MOUSE_BUTTON_LEFT, true, _spot("rain"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	await wait(0.3)
	ok("a click starts the lesson", g.state == "lesson" and G.hud.open == "" and G.cam.caught)
	G.hero.auto = {}
	await _do_lesson()
	for id: String in ["guardian", "maiden"]:
		g.choose(id)
		G.hero.auto = {}
		g.begin(1)
		ok("%s: only what is new is taught" % id, g.state == "lesson" and g.lesson.size() == 6, "%d steps" % g.lesson.size())
		await _do_lesson()
	g.choose("duelist")
	g.begin(1)
	await wait(0.4)
	ok("and does not come back", g.state == "calm")


func _menu_keys() -> void:
	var g: Game = G.game
	g.choose("duelist")
	var h: Hero = G.hero
	h.auto = {}
	g.begin(1)
	G.cam.grab(true)
	await wait(0.6)
	var from := h.global_position
	_key(KEY_W, true)
	await wait(1.0)
	_key(KEY_W, false)
	ok("W goes ahead", (from - h.global_position).z > 3.0, "%.1f m" % (from - h.global_position).z)
	var y := G.cam.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await wait(0.1)
	ok("the mouse turns the view", absf(G.cam.yaw - y) > 0.2)
	await _tap(KEY_SPACE)
	await wait(0.1)
	ok("Space jumps", not h.grounded)
	await _tap(KEY_SPACE)
	_key(KEY_SPACE, true)
	await wait(0.9)
	ok("again, then held: he glides", h.jumps == 2 and h.gliding)
	_key(KEY_SPACE, false)
	await wait(1.6)
	g.go("idle")
	g.sweep_up()
	g.add_foe("whirler", h.global_position + G.cam.ahead() * 5.0).tame = 3
	await wait(1.6)
	await _tap(KEY_TAB)
	ok("Tab holds a foe", is_instance_valid(h.locked))
	await _tap(KEY_ESCAPE)
	ok("Esc stops the game", g.paused and G.hud.open == "menu" and not G.cam.caught)
	await snap("keys_menu")
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, true, _spot("skills"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	ok("his skills can be read there", G.hud.open == "skills")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_ESCAPE)
	ok("and goes on", not g.paused and G.hud.open == "")


## A new player with a real hand: Begin, the first lesson, the card of an umbrella, and later the way past it all.
func _school_keys() -> void:
	var g: Game = G.game
	var sc: School = g.school
	var was := G.saved.duplicate(true)
	CheckSchool.new(self).newborn()
	main.title()
	await wait(0.6)
	ok("a new player's title: begin, and no classes yet", _spot("play") != Vector2.ZERO and _spot("job:maiden") == Vector2.ZERO)
	_click(MOUSE_BUTTON_LEFT, true, _spot("play"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	await wait(0.6)
	G.hero.auto = {}
	ok("Begin: the Novice on the Umbrella Stand", sc.here() and G.hero == g.novice and sc.step_ == 0 and G.cam.caught)
	await _tap(KEY_ENTER)
	await wait(0.3)
	ok("the first time there is nothing to skip", sc.step_ == 0 and not sc.may_skip())
	_key(KEY_W, true)
	await wait(1.6)
	_key(KEY_W, false)
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(260, 0)
	Input.parse_input_event(m)
	await wait(2.0)
	ok("W and the mouse: the first lesson is done", sc.step_ >= 1, "step %d" % sc.step_)
	sc.begin(true)
	await wait(0.5)
	G.hero.auto = {}
	var at: Vector3 = sc.place().shown.guardian[1]
	G.hero.global_position = G.world.on_land(at.x, at.z) + (Vector3(0, 0, -36) - at).normalized() * Vector3(1, 0, 1) * 1.6 + Vector3(0, 0.3, 0)
	await wait(0.5)
	await _tap(KEY_F)
	await wait(0.5)
	ok("F before an umbrella shows its card", G.hud.open == "card" and sc.card == "guardian", str(sc.near))
	await _tap(KEY_1)
	var one := sc.card
	await _tap(KEY_RIGHT)
	await _tap(KEY_RIGHT)
	ok("1, 2, 3 and the arrows turn to the others", one == "duelist" and sc.card == "maiden")
	await _tap(KEY_ESCAPE)
	ok("Esc steps back from it", G.hud.open == "" and sc.card == "")
	sc.look_at("duelist")
	await wait(0.4)
	_click(MOUSE_BUTTON_LEFT, true, _spot("try"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	await wait(1.2)
	ok("a click tries a fight with it", sc.trial == "duelist" and G.hero.id == "duelist" and G.cam.caught)
	G.saved.stand = true
	G.saved.lessons = true
	sc.begin()
	await wait(0.4)
	await _tap(KEY_ENTER)
	await wait(1.4)
	ok("a later character: Enter skips the lessons", sc.here() and sc.step_ == School.number_of("choose"))
	main.title()
	G.saved.merge(was, true)
	g.choose("duelist")
	await wait(0.2)


## Into Parasol with a real hand: a word with Haru, a page, a gate.
func _roam_keys() -> void:
	var g: Game = G.game
	g.choose("duelist")
	g.book().tale = Tale.fresh()
	G.hero.auto = {}
	main.title()
	await wait(0.5)
	_click(MOUSE_BUTTON_LEFT, true, _spot("play"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	await wait(0.3)
	ok("Into Parasol: he stands on the quay, and may go", G.world.id == "city" and g.state == "roam" and G.cam.caught and G.hero.global_position.z > 40.0)
	var haru := _folk("haru")
	G.hero.global_position = haru.global_position + haru.dir() * 2.0
	await wait(0.4)
	ok("near somebody the F key is offered", g.roam.near.get("do", "") == "talk")
	await _tap(KEY_F)
	ok("F talks", g.roam.talking == haru)
	await wait(0.8)
	await snap("keys_talk")
	var n := 0
	while g.roam.talking and n < 20:
		n += 1
		if n % 3 == 0:
			_click(MOUSE_BUTTON_LEFT, true)
			await wait(0.05)
			_click(MOUSE_BUTTON_LEFT, false)
		else:
			await _tap(KEY_F if n % 3 == 1 else KEY_SPACE)
		await wait(0.1)
	ok("F, Space or a click go on, to the end", g.roam.talking == null and g.roam.tale.who() == "ren" and G.hero.steer)
	await wait(0.4)
	ok("and the last click is not a cut", G.hero.act.get("name", "") != "strike")
	await _tap(KEY_ESCAPE)
	ok("Esc rests here too, with no storm to start again", G.hud.open == "menu" and _spot("again") == Vector2.ZERO)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_G)
	ok("G with no glyph only says so", G.hud.open == "" and not g.paused)
	Glyphs.find("rain")
	await _tap(KEY_G)
	await wait(0.1)
	ok("G with one opens their page", G.hud.open == "glyphs" and g.paused and not G.cam.caught)
	await _tap(KEY_2)
	await _tap(KEY_1)
	ok("1 sews it in, 2 has nothing to sew", g.book().glyph == "rain")
	_click(MOUSE_BUTTON_LEFT, true, _spot("sew:rain"))
	await wait(0.1)
	_click(MOUSE_BUTTON_LEFT, false)
	ok("a click takes it out", g.book().glyph == "")
	await _tap(KEY_G)
	ok("and G goes on", G.hud.open == "" and not g.paused and G.cam.caught)
	g.book().glyphs = []
	var gate: Array = G.world.gates[0]
	G.hero.global_position = gate[0] - gate[1] * 2.5
	G.hero.face(gate[1], true)
	G.cam.behind(G.hero)
	_key(KEY_W, true)
	await wait(1.6)
	_key(KEY_W, false)
	await wait(0.8)
	ok("he walks through a gate and is there", G.world.id == "meadow" and G.hero.steer)
	G.saved.jobs.duelist.taught = true


func _folk(id: String) -> Folk:
	for f: Folk in G.world.folk:
		if f.id == id:
			return f
	return null


## Every mission from the quay to the last word, for the class given with --job. He is set down near where he has to be
## and does the rest himself.
func _tale() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	var id: String = G.args.get("job", "duelist")
	g.choose(id)
	G.saved.jobs[id] = Skills.fresh()
	var h: Hero = G.hero
	h.level = g.book().levels
	h.auto = {"want": Vector3.ZERO}
	main.title()
	G.hud.press("play")
	ok("a later character is asked about the lessons", G.hud.open == "new")
	G.hud.press("straight")
	ok("a new hero comes ashore on the quay", G.world.id == "city" and h.global_position.z > 40.0)
	await wait(0.5)
	ok("and the city is his", g.state == "roam" and r.tale.who() == "haru" and r.aim != Vector3.INF)
	await _speak("haru")
	ok("Haru sends him to his teacher", r.tale.who() == Tale.TEACHER[id])
	await _speak("daikichi")
	ok("the others have a word for him too, and nothing moves on", r.tale.who() == Tale.TEACHER[id])
	await _speak(Tale.TEACHER[id])
	ok("the teacher wants something of his own class", r.tale.is_at("count") and r.tale.goal() != "")
	await _through("meadow")
	ok("the first time in the meadow his class is taught", g.state == "lesson" and g.lesson_for == "field")
	g.skip()
	await wait(0.3)
	ok("and then packs live here", g.state == "roam" and r.packs.size() == 5)
	await _fight(func() -> bool: return not r.tale.is_at("count"), 200.0)
	ok("fighting them is enough for the first mission", int(r.tale.book.m) == 2, "%d s, tally %s" % [_lasted, h.tally])
	await _grow("the first doll")
	await _glyph_tale(id)
	await _through("city")
	await _speak("yuzu")
	await _through("meadow")
	ok("five sheets lie about", r.things.size() == 5)
	for k in 5:
		if r.things.is_empty():
			break
		var at: Vector3 = r.things[0][1]
		await _to(at, 0.6)
	ok("he gathers them by walking up", r.tale.who() == "yuzu", str(r.tale.book))
	h.hurt({"amount": 99.0, "what": "leap", "knock": Vector3.ZERO, "at": h.global_position})
	await wait(4.2)
	ok("whoever falls stands at the gate again, whole", G.world.id == "meadow" and g.state == "roam" and h.alive and h.hp == h.max_hp and r.going.is_empty() and h.steer)
	await _through("city")
	await _speak("yuzu")
	await _grow("the second doll")
	await _speak("issei")
	await _through("meadow")
	h.global_position = G.world.on_land(Meadow.DRUM.x + 2.0, Meadow.DRUM.z + 1.0)
	await wait(0.4)
	ok("F at the Drum Stone", r.near.get("do", "") == "drum")
	r.use()
	ok("calls the storm", g.state == "calm" and g.number == 1 and r.packs.is_empty())
	g.wave = 9
	g.go("thunder")
	h.untouchable = 99.0
	while g.state != "boss" or g.boss.state == "arrive":
		await get_tree().process_frame
	if is_instance_valid(g.boss):
		g.boss.hurt({"amount": 99999.0, "heavy": true})
	var t := 0.0
	while G.hud.open != "won" and t < 20.0:
		await wait(0.5)
		t += 0.5
		if not g.dolls.is_empty() and g.dolls[0][3] > 1.2:
			await _to(g.dolls[0][1], 0.3)
	G.hud.press("stroll")
	await wait(0.3)
	ok("afterwards he stays in the meadow, and it counted", g.state == "roam" and G.world.id == "meadow" and r.tale.who() == "sachi", str(r.tale.book))
	await _through("city")
	await _speak("sachi")
	await _through("grove")
	ok("five dark lamps, five packs", r.packs.size() == 5 and (G.world as Grove).lit() == 0)
	for k in 5:
		var at: Vector3 = (G.world as Grove).lamps[k][0]
		await _to(at, 2.4)
		ok("lamp %d does not burn while they sit there" % (k + 1), not (G.world as Grove).lamps[k][3])
		await _fight(func() -> bool: return not r.packs.any(func(p: Dictionary) -> bool: return p.k == k and (p.there or p.new)), 90.0, at)
		await _to(at, 2.0)
		await wait(0.3)
		ok("lamp %d burns" % (k + 1), (G.world as Grove).lamps[k][3], "%d s" % _lasted)
		if k == 1:
			g.go("roam")
			var kept: Dictionary = Tale.mend(JSON.parse_string(JSON.stringify(g.book().tale)))
			ok("what is lit is kept in the file", kept.did == [0, 1] and int(kept.m) == Tale.index("lamps"), str(kept))
	ok("all five", int(r.tale.book.m) == Tale.index("tatters"))
	await _grow("the third doll")
	await _through("city")
	await _speak("shiori")
	await _through("grove")
	ok("the lamps still burn, and somebody sits in the lair", (G.world as Grove).lit() == 5 and r.packs.size() == 4 and r.packs[0].k == 9)
	var fell := [0]
	await _fight(func() -> bool:
		fell[0] = maxi(fell[0], g.foes.size())
		return not r.tale.is_at("beat"), 240.0, Vector3(Grove.LAIR.x, 0, Grove.LAIR.y))
	ok("Old Tatters is beaten, and others fell out of it", r.tale.who() == "shiori" and fell[0] >= 4, "%d s, %d at once" % [_lasted, fell[0]])
	await _through("city")
	await _speak("shiori")
	ok("that was the last mission", r.tale.over())
	await _grow("the fourth doll")
	await wait(1.0)
	ok("nothing points anywhere any more", r.aim == Vector3.INF and r._sign == null)
	main.title()
	await wait(0.3)
	G.hud.press("play")
	await wait(0.3)
	ok("the next time he starts in the square", G.world.id == "city" and h.global_position.z < 30.0 and g.state == "roam")
	reached = true
var _lasted := 0.0


## Daikichi's chest: its guards, the lid, the page, and three times what the word in it does.
func _glyph_tale(id: String) -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	var h: Hero = G.hero
	await _through("city")
	ok("before he has a glyph there is no page for it", (g.book().glyphs as Array).is_empty() and h.glyph.on() == "")
	await _speak("daikichi")
	await _through("meadow")
	var chest := Vector3(Roam.CHEST.x, 0, Roam.CHEST.y)
	ok("a chest lies in the meadow, with somebody on it", r.chest != null and r.chest.shut and r.packs[0].k == 8)
	await _to(chest, 2.2)
	await wait(0.3)
	ok("it stays shut while they sit there", not r.chest_free() and r.near.get("do", "") != "chest")
	await _fight(func() -> bool: return r.chest_free(), 90.0, chest)
	await _to(chest, 2.2)
	await wait(0.4)
	ok("then F opens it", r.near.get("do", "") == "chest", "%d s" % _lasted)
	r.use()
	await wait(0.3)
	ok("and there is a glyph in it", g.book().glyphs == ["rain"] and r.tale.is_at("sew") and not r.chest.shut)
	await wait(3.0)
	while g.awake() > 0:
		h.untouchable = 9.0
		await _fight(func() -> bool: return g.awake() == 0, 60.0)
	G.hud.press("glyphs")
	await wait(0.1)
	ok("the page for it stops the game", G.hud.open == "glyphs" and g.paused)
	G.hud.press("sew:thunder")
	ok("a word he has not found cannot be sewn in", g.book().glyph == "")
	G.hud.press("sew:rain")
	G.hud.press("back")
	await wait(0.2)
	ok("Rain is in his umbrella", h.glyph.on() == "rain" and not g.paused and G.hud.open == "" and r.tale.is_at("use"))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(g.book()))
	ok("and in the file", kept.glyph == "rain" and kept.glyphs == ["rain"])
	await _fight(func() -> bool: return not r.tale.is_at("use"), 200.0)
	ok("%s: fighting on shows what it does" % id, r.tale.who() == "yuzu", "%d s, %d times, %s" % [_lasted, int(h.tally.get("glyph", 0)), h.tally])


## The first mission of each class, played by somebody who knows only what the teacher and the goal line say, and Old
## Tatters against the clock. Nothing is refilled and nobody is set down beside anybody.
func _taught() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	for id: String in Skills.ORDER:
		if G.args.has("job") and G.args.job != id:
			continue
		g.choose(id)
		G.saved.jobs[id] = Skills.fresh()
		g.book().taught = true
		g.book().tale.m = 1
		var h: Hero = G.hero
		h.level = g.book().levels
		r.arrive("meadow", Vector3(1.5, 0, 25.0), Vector3.FORWARD)
		ok("%s: he stands clear of the gate" % id, h.flat_to(G.world.gates[0][0]).length() > 6.5)
		var t := 0.0
		var empty := 0.0
		var longest := 0.0
		while r.tale.is_at("count") and t < 150.0:
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			empty = 0.0 if r.packs.any(func(p: Dictionary) -> bool: return p.there or p.new) else empty + d
			longest = maxf(longest, empty)
			_as_taught(d)
			if not h.alive:
				h.auto = {"want": Vector3.ZERO}
		h.auto = {"want": Vector3.ZERO}
		ok("%s: his first mission works the way it is taught" % id, int(r.tale.book.m) == 2 and t < 110.0, "%.0f s, meadow empty for %.0f s at most" % [t, longest])
		ok("%s: there is always somebody to practise on" % id, longest < 9.0)
		# the chest, and the word in it: he does what the lesson says, and nothing else
		g.book().tale.m = Tale.index("chest")
		g.book().tale.s = 2
		g.book().tale.did = []
		Glyphs.find("rain")
		r.arrive("meadow", Vector3(1.5, 0, 25.0), Vector3.FORWARD)
		await wait(0.3)
		G.hud.press("glyphs")
		G.hud.press("sew:rain")
		G.hud.press("back")
		await wait(0.2)
		t = 0.0
		var falls := 0
		while r.tale.is_at("use") and t < 150.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			_as_taught(get_process_delta_time())
			if h.hp <= 0.6:
				falls += 1
				h.hp = h.max_hp
		h.auto = {"want": Vector3.ZERO}
		ok("%s: what the glyph does is seen by doing what the lesson says" % id, r.tale.who() == "yuzu" and t < 110.0, "%.0f s, %d falls" % [t, falls])
		# Old Tatters, with the skills of somebody who has done all that comes before
		for k: String in Skills.KEYS:
			h.level[k] = 3 if k in ["q", "e"] else 2
		g.book().tale.m = Tale.index("tatters")
		g.book().tale.s = 1
		g.book().tale.did = []
		r.arrive("grove", Vector3(8, 0, -19), Vector3.RIGHT)
		ok("%s: the wood is not empty once the lamps burn" % id, r.packs.size() == 4 and r.pets.size() == 5)
		var did := {}
		t = 0.0
		var down := 0
		while r.tale.is_at("beat") and t < 160.0:
			await get_tree().process_frame
			for f: Actor in g.foes:
				if f is Foe and f.kind == "tatters":
					did[f.state] = true
			if not r.packs.any(func(p: Dictionary) -> bool: return p.k == 9 and p.awake):
				h.auto = {"want": h.flat_to(Vector3(Grove.LAIR.x, 0, Grove.LAIR.y)).normalized()}
				continue
			t += get_process_delta_time()
			if h.hp <= 0.6:
				down += 1
				h.hp = h.max_hp
			pilot(get_process_delta_time())
		h.auto = {"want": Vector3.ZERO}
		ok("%s: Old Tatters takes a while" % id, r.tale.who() == "shiori" and t > 25.0 and t < 90.0, "%.0f s, %d times down to the last half heart" % [t, down])
		ok("%s: and knows more than one thing" % id, int(did.has("spin")) + int(did.has("leap")) + int(did.has("sow")) >= 2 and did.has("shut"), str(did.keys()))
	if not G.args.has("job"):
		await _won_rules()
	# the setting for storms keeps what the place says
	r.arrive("meadow", Vector3(1.5, 0, 25.0), Vector3.FORWARD)
	var was := g.strength
	for k in 3:
		G.hud.press("storm")
	ok("once round the storm setting changes nothing", is_equal_approx(g.strength, was) and is_equal_approx(was, G.world.tough), "%.2f, %.2f" % [was, g.strength])
	reached = true


## The word in his umbrella: what it does for each class, that a trial fight knows nothing of it, and what an old file
## makes of the mission that came in between.
func _glyph_rules() -> void:
	var g: Game = G.game
	for id: String in Skills.ORDER:
		var h := fresh(0.0, id)
		g.book().glyphs = ["rain"]
		g.book().glyph = ""
		await wait(0.2)
		var f := g.add_foe("hopper", h.global_position + Vector3(0, 0, -2.0))
		f.tame = 9
		await wait(1.6)
		var try_ := func() -> void:
			h.hp = h.max_hp - 2.0
			f.soaked = 0.0
			match id:
				"duelist": h._burst(f.middle(), f.global_position + Vector3(1.0, 0, 0))
				"guardian": h.job.blocked({}, h.middle())
				"maiden":
					for k in 3:
						h.job.light_from(h.middle(), Vector3.FORWARD, f, 0.01)
		var works := func() -> bool:
			match id:
				"duelist": return f.soaked > 1.0
				"guardian": return f.shove.length() > 2.0
			return h.glyph.drops.size() == 1
		f.hp = 9999.0
		f.max_hp = 9999.0
		try_.call()
		await wait(0.12 if id == "guardian" else 0.5)
		ok("%s: without the glyph nothing of it happens" % id, not works.call() and h.glyph.puddles.is_empty() and h.glyph.drops.is_empty())
		await wait(1.6)
		f.global_position = h.global_position + Vector3(0, 0, -2.0 if id != "maiden" else -4.5)
		f.shove = Vector3.ZERO
		g.book().glyph = "rain"
		for i in 60:  # a wave does not push what is in the middle of a hop
			if f.pullable():
				break
			await get_tree().process_frame
		try_.call()
		await wait(0.12 if id == "guardian" else 0.5)
		ok("%s: Rain does what the page says" % id, works.call(), "soaked %.1f, pushed %.1f, %d drops" % [f.soaked, f.shove.length(), h.glyph.drops.size()])
		if id == "maiden":
			var had := h.hp
			h.global_position = h.glyph.drops[0].at
			await wait(0.2)
			ok("and walking through a drop mends", h.hp > had and h.glyph.drops.is_empty(), "%.2f to %.2f hearts" % [had, h.hp])
		var state := g.state
		g.state = "school"
		ok("%s: a trial fight is the same for everybody" % id, h.glyph.on() == "")
		g.state = state
		g.sweep_up()
		ok("%s: and nothing of it is left behind" % id, h.glyph.puddles.is_empty() and h.glyph.drops.is_empty())
		g.book().glyph = ""
		g.book().glyphs = []
	var now := func(old: Dictionary) -> Dictionary: return Tale.mend(JSON.parse_string(JSON.stringify(old)))
	var a: Dictionary = now.call({"m": 4, "s": 1, "did": [0, 2], "owed": 1, "won": 1})
	ok("an old file: the chest comes first", int(a.m) == Tale.index("chest") and int(a.s) == 0 and a.then == [Tale.index("lamps"), 1, [0, 2]], str(a))
	var t := Tale.new()
	t.book = now.call(a)
	ok("and is read the same the next day", t.book.then == a.then and int(t.book.m) == int(a.m), str(t.book))
	ok("what he has done stays done", t.past("drummer") and not t.past("lamps"))
	for k in 4:
		t.on()
	ok("then he goes on where he was", t.mission().id == "lamps" and t.is_at("light") and t.book.did == [0, 2], str(t.book))
	t.book = now.call({"m": 6, "s": 0, "did": [], "owed": 0, "won": 0})
	ok("who had done everything has the chest left", t.mission().id == "chest" and t.past("tatters"))
	for k in 4:
		t.on()
	ok("and then is done again", t.over())
	ok("a beginner's file is as it was", int(now.call({"m": 1, "s": 0, "did": [0, 1]}).m) == 1 and now.call({"m": 1, "s": 0, "did": [0, 1]}).did == [0, 1])
	ok("every sound has a file", Snd.missing().is_empty(), str(Snd.missing()))


## After a won storm: he can leave by the gate at once, and keeps his doll. And washing on a roof is got from the roof.
func _won_rules() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	g.choose("duelist")
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	G.saved.jobs.duelist = Skills.fresh()
	h.level = g.book().levels
	g.book().taught = true
	g.book().tale = Tale.fresh()
	g.book().tale.m = Tale.index("drummer")
	g.book().tale.s = 1
	g.begin()
	await wait(0.3)
	g.boss_fell()
	await wait(4.6)
	var had := g.dolls.size()
	h.global_position = G.world.gates[0][0] - G.world.gates[0][1] * 0.2
	await wait(0.2)
	var left := not r.going.is_empty()
	await wait(2.5)
	ok("a storm is won: the gate lets him out at once", left and G.world is City and g.state == "roam", "%s, %s" % [G.world.title, g.state])
	ok("and the doll he did not take comes along", had > 0 and int(r.tale.book.owed) >= 1, "%d dolls lay there, %d owed" % [had, r.tale.book.owed])
	var file: Variant = JSON.parse_string(G.written)
	var again := Tale.mend(file.jobs.duelist.tale if file is Dictionary else null)
	ok("even if he leaves the game right then", int(again.owed) == int(r.tale.book.owed) and int(again.won) == int(r.tale.book.won), "the file: %d owed, %d won; he: %d, %d" % [again.owed, again.won, r.tale.book.owed, r.tale.book.won])
	g._no_dolls()
	g.book().tale = Tale.fresh()
	g.book().tale.m = Tale.index("washing")
	g.book().tale.s = 1
	r.arrive("meadow", Vector3(1.5, 0, 25.0), Vector3.FORWARD)
	await wait(0.3)
	var high := r.things.filter(func(t: Array) -> bool: return t[1].y > G.world.ground(t[1].x, t[1].z) + 0.8)
	var many := r.things.size()
	var below := 0
	for t: Array in high.duplicate():
		h.global_position = G.world.on_land(t[1].x, t[1].z)
		r._touch_things(0.1)
		below += many - r.things.size()
		many = r.things.size()
	ok("washing on a roof is not picked up from under it", high.size() == 2 and below == 0, "%d on roofs, %d taken from below" % [high.size(), below])
	for t: Array in high:
		h.global_position = t[1] + Vector3(0, 0.1, 0)
		r._touch_things(0.1)
	ok("but from on top of it", r.things.size() == many - high.size())
	# and the row of dolls stands on free ground wherever he is given one
	g._no_dolls()
	var tight := []
	r.arrive("city", Roam.SQUARE, Vector3.FORWARD)
	for who: String in Folk.ALL:
		var f := _folk(who)
		h.global_position = G.world.push_out(f.global_position + f.dir() * 2.3, h.radius)
		h.face(f.dir(), true)
		g._offer()
		for d: Array in g.dolls:
			if g._room(d[1]) < 0.7:
				tight.append(who)
		g._no_dolls()
	ok("dolls stand clear of people, houses and washing", tight.is_empty(), str(tight))


## Walks to whoever is nearest and does what the goal line says, no more.
func _as_taught(_delta: float) -> void:
	var h: Hero = G.hero
	var r: Roam = G.game.roam
	h.auto = {"want": Vector3.ZERO}
	var near: Actor
	for f: Actor in G.game.foes:
		if f.alive and (near == null or h.flat_to(f.global_position).length() < h.flat_to(near.global_position).length()):
			near = f
	var to := h.flat_to(near.global_position if near else (r.aim if r.aim != Vector3.INF else Vector3.ZERO))
	var far := to.length() - (near.radius if near else 0.0)
	h.auto.aim = to.normalized()
	G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-to.x, -to.z), 0.08)
	if r.tale.is_at("use") and not h.glyph.drops.is_empty():  # "then walk through the drops they leave"
		h.auto.want = h.flat_to(h.glyph.drops[0].at).normalized()
		return
	if near == null or far > {"duelist": 7.5, "guardian": 2.8, "maiden": 9.0}[h.id]:
		h.auto.want = to.normalized() if far > 1.0 else Vector3.ZERO
		return
	match h.id:
		"duelist":
			if h.cool.e <= 0.0 and near.soaked <= 0.0:
				h.auto.press = ["e"]
			else:
				h.auto.both = true
				h.auto.want = to.normalized() if far > 2.4 else Vector3.ZERO
		"guardian":
			var full: bool = (h.job as Guardian).thunder > 0
			h.auto.both = full
			h.auto.guard = not full
		"maiden":
			if h.cool.r <= 0.0:
				h.auto.press = ["r"]
			else:
				h.auto.both = true


## He is set down three metres off and walks the rest.
func _to(at: Vector3, near: float) -> void:
	var h: Hero = G.hero
	var way := (-at * Vector3(1, 0, 1)).normalized() if Vector2(at.x, at.z).length() > 1.0 else Vector3.BACK
	h.global_position = Vector3(at.x, at.y + 0.4, at.z) + way * (near + 1.4)
	h.vel = Vector3.ZERO
	var t := 0.0
	while h.flat_to(at).length() > near and t < 3.0:
		h.auto.want = h.flat_to(at).normalized()
		await get_tree().process_frame
		t += get_process_delta_time()
	h.auto.want = Vector3.ZERO
	await wait(0.2)


func _speak(id: String) -> void:
	var r: Roam = G.game.roam
	var f := _folk(id)
	G.hero.global_position = f.global_position + f.dir() * 2.2
	await wait(0.4)
	ok("%s can be talked to" % id, r.near.get("who") == f, str(r.near.get("line")))
	r.use()
	var n := 0
	while r.talking and n < 40:
		n += 1
		await wait(0.25)
		r.use()
	await wait(0.3)
	ok("and lets him go again", r.talking == null and G.hero.steer and n > 0)


func _through(to: String) -> void:
	for a: Array in G.world.gates:
		if a[2] == to:
			G.hero.global_position = a[0] - a[1] * 2.6
			G.hero.auto = {"want": a[1]}
			var t := 0.0
			while G.world.id != to and t < 4.0:
				await get_tree().process_frame
				t += get_process_delta_time()
			G.hero.auto = {"want": Vector3.ZERO}
			await wait(0.9)
	ok("through the gate to %s" % to, G.world.id == to and G.hero.steer and G.game.roam.going.is_empty())


## The pilot fights until `done`, pack after pack.
func _fight(done: Callable, most: float, only := Vector3.INF) -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	_lasted = 0.0
	var alone := 0.0
	while not done.call() and _lasted < most:
		await get_tree().process_frame
		var d := get_process_delta_time()
		_lasted += d
		h.hp = h.max_hp
		if g.awake() == 0:
			alone += d
			if alone > 1.2:
				alone = 0.0
				var at := only
				if at == Vector3.INF:
					for p: Dictionary in g.roam.packs:
						if (p.there or p.new) and (at == Vector3.INF or h.flat_to(p.at).length() < h.flat_to(at).length()):
							at = p.at
				if at != Vector3.INF:
					h.global_position = G.world.on_land(at.x, at.z) + (-at * Vector3(1, 0, 1)).normalized() * 5.0 + Vector3(0, 0.5, 0)
			h.auto = {"want": Vector3.ZERO}
		else:
			alone = 0.0
			pilot(d)
	h.auto = {"want": Vector3.ZERO}
	await wait(0.6)


## A mission's doll: it comes, he takes it, and a skill is better.
func _grow(what: String) -> void:
	var g: Game = G.game
	var sum := func() -> int: return G.saved.jobs[G.hero.id].levels.values().reduce(func(a: int, b: int) -> int: return a + int(b), 0)
	var had: int = sum.call()
	var t := 0.0
	await _fight(func() -> bool: return g.awake() == 0, 40.0)  # they come when nobody is cross with him
	while g.dolls.is_empty() and t < 12.0:
		if g.awake() > 0:  # another pack has come close, or a friend of hers has found one
			await _fight(func() -> bool: return g.awake() == 0, 30.0)
		await wait(0.25)
		t += 0.25
	await wait(2.0)
	if not g.dolls.is_empty():
		await _to(g.dolls[0][1], 0.3)
	await wait(0.4)
	ok("%s makes a skill better" % what, sum.call() == had + 1 and int(g.book().tale.owed) == 0, "after %.1f s, %d after %d, owed %d, %d dolls, he at %s, awake %s" % [t, sum.call(), had, int(g.book().tale.owed), g.dolls.size(), G.hero.global_position.round(), g.foes.filter(func(f: Actor) -> bool: return f is Foe and not f.idle).map(func(f: Foe) -> String: return "%s %s %.0f/%.0f %s prey %s" % [f.kind, f.state, f.hp, f.max_hp, f.global_position.round(), f.prey])])


## Walking about: the quay, talk, a gate, a pack, the lamps, Old Tatters.
func _shot_roam() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	g.choose(G.args.get("job", "duelist"))
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	main.title()
	await wait(1.2)
	await snap("roam_title")
	g.book().tale = Tale.fresh()
	g.book().taught = true
	G.hud.press("play")
	await wait(1.6)
	await snap("roam_quay")
	h.global_position = _folk("haru").global_position + _folk("haru").dir() * 2.3
	await wait(3.0)
	await snap("roam_near")
	r.use()
	await wait(2.2)
	await snap("roam_talk")
	r.pack_up()
	r.going = {"to": "meadow", "t": 0.0, "there": false, "back": false}
	g.book().tale.m = 1
	await wait(0.3)
	await snap("roam_gate")
	await wait(3.4)
	h.global_position = G.world.on_land(-6, 24)
	h.face(Vector3(-0.5, 0, -1), true)
	G.cam.behind(h)
	await wait(2.0)
	await snap("roam_pack")
	g.book().tale.m = Tale.index("lamps")
	g.book().tale.s = 1
	r.arrive("grove", Vector3(-31, 0, 2), Vector3.RIGHT)
	await wait(4.6)
	await snap("roam_grove")
	g.book().tale.m = Tale.index("tatters")
	r.arrive("grove", Vector3(9, 0, -17), Vector3(1, 0, -0.35))
	await wait(3.0)
	await snap("roam_lair")
	h.global_position = G.world.on_land(12, -18)
	await wait(1.2)
	for k in 3:
		await wait(1.1)
		await snap("roam_tatters%d" % k)


## What a playtest found in the way: gates on arriving, talk, roofs and trees before the camera, the tired one's bar.
func _shot_ways() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	for id: String in ["guardian", "duelist"]:
		g.choose(id)
		g.book().taught = true
		g.book().tale = Tale.fresh()
		var h: Hero = G.hero
		h.auto = {"want": Vector3.ZERO}
		G.hud.open = ""
		r.arrive("city", Roam.SQUARE, Vector3.FORWARD)
		for who: String in Folk.ALL:
			var f := _folk(who)
			h.global_position = f.global_position + f.dir() * 2.3
			await wait(0.4)
			r.use()
			await wait(1.5)
			await snap("ways_%s_%s" % [id, who])
			while r.talking:
				r.use()
			await wait(0.2)
	var h: Hero = G.hero
	g.book().tale.m = 1
	for to: Array in [["meadow", "city"], ["grove", "city"], ["city", "meadow"], ["city", "grove"]]:
		G.world.visible = false
		G.world = g.places[to[1]]
		r.going = {"to": to[0], "t": 0.45, "there": false, "back": false}
		await wait(1.6)
		await snap("ways_gate_%s_%s" % to)
	r.arrive("meadow", Vector3(6, 0, -10), Vector3(-0.1, 0, 1))
	await wait(0.6)
	for spot: Array in [[6, -10, 3.0], [27, -29, 0.4], [32, -22, 2.6], [-30, 20, 1.0], [36, 5, -1.6], [-22, -30, 2.0], [-29, 23, 4.0]]:
		h.global_position = G.world.push_out(G.world.on_land(spot[0], spot[1]), 0.5)
		G.cam.yaw = spot[2]
		G.cam.pitch = -0.12
		h.face(G.cam.ahead(), true)
		await wait(0.9)
		await snap("ways_cam_%d_%d" % [spot[0], spot[1]])
	g.choose("maiden")
	g.book().tale.m = 1
	g.book().taught = true
	h = G.hero
	h.auto = {"want": Vector3.ZERO}
	r.arrive("meadow", Vector3(-10, 0, 9), Vector3(-0.3, 0, -1))
	await wait(1.2)
	for f: Actor in g.foes:
		f.hp = f.max_hp * 0.3
	h.untouchable = 9.0
	await wait(0.8)
	await snap("ways_tired")
	h.auto.press = ["r"]
	await wait(0.6)
	h.auto.press = ["r"]
	await wait(0.3)
	await snap("ways_friend")
	g.choose("duelist")
	g.book().tale.m = Tale.index("tatters")
	g.book().tale.s = 1
	h = G.hero
	h.auto = {"want": Vector3.ZERO}
	r.arrive("grove", Vector3(8, 0, -19), Vector3.RIGHT)
	await wait(1.0)
	var old: Foe = r.packs[0].foes[0]
	r._wake(r.packs[0])
	for n: Array in [["sow", 1.2], ["leap", 0.9], ["leap", 1.45]]:
		h.untouchable = 9.0
		old._stop()
		old.go("roam")
		old._wind(old.flat_to(h.global_position), 6.0)
		old._stop()
		old.plan = n[0]
		old._wind(old.flat_to(h.global_position), 6.0)
		while old.plan != n[0]:
			old._stop()
			old._wind(old.flat_to(h.global_position), 6.0)
		old.go("wind")
		await wait(n[1])
		await snap("ways_old_%s_%d" % [n[0], int(n[1] * 10)])
	old.hurt({"amount": old.max_hp * 0.4})
	await wait(1.0)
	h.strike_one(old, 1.0)
	await wait(0.3)
	await snap("ways_old_shut")
	await wait(0.3)
	r.arrive("grove", Vector3(-12, 0, 8), Vector3(0.6, 0, 0.8))
	await wait(1.6)
	await snap("ways_grove_after")


func _class_keys(id: String) -> void:
	var g: Game = G.game
	for k: String in Skills.KEYS:
		G.saved.jobs[id].levels[k] = 1
	g.choose(id)
	var h: Hero = G.hero
	g.begin(1)
	h.auto = {}
	g.go("idle")
	await wait(0.2)
	var f := g.add_foe("whirler", h.global_position + G.cam.ahead() * 4.5)
	f.global_position.y = 0.3
	f.tame = 3
	await wait(0.3)
	_click(MOUSE_BUTTON_LEFT, true)
	await wait(0.15)
	ok("%s: the left button strikes" % id, h.act.get("name", "") == "strike")
	await wait(2.6)
	_click(MOUSE_BUTTON_LEFT, false)
	ok("%s: held, it goes on to the end of the row" % id, int(h.tally.get("combo", 0)) >= 1 and f.hp < f.max_hp, "%d blows" % h.chain)
	await wait(0.9)
	_click(MOUSE_BUTTON_RIGHT, true)
	await wait(0.4)
	if h.job.guards:
		ok("%s: the right button opens his umbrella" % id, h.guarding and h.cover.open > 0.8)
	else:
		ok("%s: the right button is %s" % [id, h.about.rmb.name], not h.guarding and int(h.tally.get("rmb", 0)) == 1)
		await wait(0.6)
		ok("%s: held down, it is still only once" % id, int(h.tally.get("rmb", 0)) == 1)
	await snap("keys_guard_" + id)
	_click(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	ok("%s: let go, it folds" % id, not h.guarding and h.act.is_empty())
	ok("%s: every skill has its sign" % id, G.hud.unsigned.is_empty(), str(G.hud.unsigned.keys()))
	h.ring = 100.0
	for k: String in ["e", "r", "c", "q"]:
		if not h.about.has(k):
			await _tap(KEY_C)
			ok("%s: C does nothing" % id, h.act.is_empty() and not h.tally.has("c"))
			continue
		if h.job.has_lock(k):
			(h.job as Guardian).opened = 2.5
		await _tap({"q": KEY_Q, "e": KEY_E, "r": KEY_R, "c": KEY_C}[k])
		await wait(0.1)
		ok("%s: %s is %s" % [id, k.to_upper(), h.about[k].name], int(h.tally.get(k, 0)) == 1)
		await wait(2.2)
	var had := h.dashes
	await _tap(KEY_SHIFT)
	await wait(0.05)
	ok("%s: Shift is %s" % [id, h.about.shift.name], h.dashes == had - 1 and h.dash_t > 0.0)
	await wait(1.6)
	if id == "duelist":
		h.cool.e = 5.0
		var was: int = h.tally.e
		await _tap(KEY_E)
		ok("a skill that is not ready says no", h.tally.e == was and h.refused.has("e"))


## The three: who they are, then what each can do at its best, then each in a fight.   --film   (--only=guardian for one)
func _film() -> void:
	var g: Game = G.game
	var page := CanvasLayer.new()
	page.layer = 90
	add_child(page)
	var line := Label.new()
	line.position = Vector2(48, 800)
	line.add_theme_font_override("font", G.hud.font)
	line.add_theme_font_size_override("font_size", 42)
	line.add_theme_color_override("font_color", Color.WHITE)
	line.add_theme_color_override("font_outline_color", Color("2a2350"))
	line.add_theme_constant_override("outline_size", 14)
	page.add_child(line)
	var who: PackedStringArray = String(G.args.get("only", "duelist,guardian,maiden")).split(",")
	main.title()
	Snd.music("meadow")
	for id: String in who:
		G.hud.press("job:" + id)
		await wait(1.9)
	for id: String in who:
		G.hud.open = ""
		for k: String in ["combo", "rmb1", "q1", "q4", "e4", "r4", "c4", "shift4"]:
			var key := k.trim_suffix("1").trim_suffix("4")
			if k != "combo" and not Skills.JOBS[id].has(key):
				continue
			var level := 1 if k.ends_with("1") else 4
			var h := fresh(18.0, id, level)
			g.go("idle")
			G.hud.visible = false
			G.cam.fixed = {}
			G.cam.yaw = 0.0
			G.cam.pitch = -0.26
			_crowd(5, false)
			for f: Actor in g.foes:
				f.hp = 260.0
				f.max_hp = 260.0
			h.untouchable = 99.0
			h.auto = {"want": Vector3.ZERO, "aim": Vector3(0, 0, -1)}
			line.text = "%s:  %s" % [h.about.name, h.about.cut[0]] if k == "combo" else ("%s:  %s" % [Skills.SAYS[key], h.about[key].name] if key == "rmb" else "%s:  %s, level %s" % [Skills.SAYS[key], h.about[key].name, Skills.ROMAN[level]])
			if h.job is Guardian and key == "r":
				(h.job as Guardian).opened = 2.5
			if h.job is ShrineMaiden and k in ["q4", "e4", "combo"]:
				(h.job as ShrineMaiden).befriend("hopper", h.global_position + Vector3(1.8, 0, -0.5))
			if h.job is Guardian and k == "combo":
				(h.job as Guardian).thunder = 3
			await wait(0.8)
			h.ring = 100.0
			var long := 2.6
			if k == "combo":
				h.auto.both = true
			else:
				h.press(key)
				long = {"q": 3.0, "e": 3.4, "r": 3.4, "c": 3.0, "shift": 1.6, "rmb": 2.6}[key]
				if id == "guardian" and key == "c":
					long = 7.6
				if id == "guardian" and key == "r":
					h.press("r")
			var t := 0.0
			var more := 0.45
			while t < long:
				await get_tree().process_frame
				t += get_process_delta_time()
				more -= get_process_delta_time()
				if key == "shift" and more < 0.0 and h.dashes > 0:
					more = 0.45
					h.auto.want = Vector3([1, -1, 0][h.dashes % 3], 0, -0.4).normalized()
					h.press("shift")
				elif key in ["e", "r", "rmb"] and h.act.is_empty() and not h.busy() and id != "guardian":
					h.auto.both = t > 1.2
			h.auto = {"want": Vector3.ZERO}
		# and in a fight
		var h := fresh(8.0, id, 3)
		G.hud.visible = true
		G.cam.fixed = {}
		line.text = ""
		g.wave = 2
		g.go("calm")
		g.t = 1.5
		h.ring = 60.0
		h.auto = {"want": Vector3.ZERO}
		var t := 0.0
		while t < 13.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			pilot(get_process_delta_time())
		g.sweep_up()
	page.queue_free()


## Ashore, a word with Haru, through the gate, a pack, the wood, a lamp, Old Tatters.   --film --only=tour
func _tour() -> void:
	var g: Game = G.game
	var r: Roam = g.roam
	for id: String in Skills.ORDER:
		g.choose(id)
		g.book().taught = true
		for k: String in Skills.KEYS:
			g.book().levels[k] = 3
	g.choose("duelist")
	g.book().tale = Tale.fresh()
	main.title()
	await wait(3.0)
	G.hud.press("play")
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	await wait(1.6)
	await _stroll_to(_folk("haru").global_position + _folk("haru").dir() * 2.0, 6.0)
	await wait(0.4)
	r.use()
	await wait(2.3)
	r.use()
	await wait(2.6)
	r.pack_up()
	h.global_position = G.world.on_land(3, 21)
	h.auto = {"want": Vector3.ZERO}
	h.face(Vector3(-0.3, 0, -1), true)
	G.cam.behind(h)
	await _stroll_to(Vector3(-3.5, 0, 9), 4.0)
	g.book().tale = {"m": 1, "s": 0, "did": [], "owed": 0, "won": 0}
	var gate: Array = G.world.gates[0]
	h.global_position = gate[0] - gate[1] * 7.0
	h.face(gate[1], true)
	G.cam.behind(h)
	await _stroll_to(gate[0] + gate[1] * 2.0, 3.0)
	await wait(0.8)
	h.auto = {"want": Vector3.ZERO}
	await wait(1.0)
	await _brawl("duelist", "meadow", Vector3(-7, 0, 8), 8.0)
	await _brawl("guardian", "meadow", Vector3(6, 0, 2), 7.0)
	g.book().tale = {"m": 4, "s": 1, "did": [], "owed": 0, "won": 1}
	g.choose("maiden")
	g._alone()
	g.book().tale = {"m": 4, "s": 1, "did": [], "owed": 0, "won": 1}
	h = G.hero
	r.arrive("grove", Vector3(-34, 0, 1), Vector3.RIGHT)
	h.auto = {"want": Vector3.ZERO}
	await _stroll_to(Vector3(-28.5, 0, 2.6), 3.2)
	await _brawl("maiden", "", Vector3.INF, 8.0)
	for p: Dictionary in r.packs:
		if p.k == 0:
			for f: Foe in p.foes:
				if f.alive:
					f.hurt({"amount": 9999.0, "heavy": true})
	h.auto = {"want": Vector3.ZERO}
	await wait(0.5)
	h.global_position = G.world.on_land(-25.5, 4.2)
	h.face(Vector3.RIGHT, true)
	G.cam.behind(h)
	await _stroll_to(Vector3(-22.4, 0, 4.8), 3.0)
	await wait(3.4)
	g.choose("duelist")
	g._alone()
	g.book().tale = {"m": 5, "s": 1, "did": [], "owed": 0, "won": 1}
	h = G.hero
	await _brawl("duelist", "grove", Vector3(6.5, 0, -17), 15.0)
	h.auto = {"want": Vector3.ZERO}


func _stroll_to(at: Vector3, most: float) -> void:
	var h: Hero = G.hero
	var place: String = G.world.id
	var t := 0.0
	while t < most and G.world.id == place and h.flat_to(at).length() > 0.5:
		h.auto.want = h.flat_to(at).normalized()
		G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-h.auto.want.x, -h.auto.want.z), 1.0 - exp(-1.6 * get_process_delta_time()))
		await get_tree().process_frame
		t += get_process_delta_time()
	h.auto.want = Vector3.ZERO


func _brawl(id: String, place: String, at: Vector3, long: float) -> void:
	var g: Game = G.game
	if place != "":
		var tale: Dictionary = g.book().tale
		g.choose(id)
		g._alone()
		g.book().tale = tale
		g.roam.arrive(place, at, (-at * Vector3(1, 0, 1)).normalized() if place == "meadow" else Vector3(1, 0, -0.3).normalized())
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	h.ring = 70.0
	await wait(0.4)
	var t := 0.0
	while t < long:
		await get_tree().process_frame
		t += get_process_delta_time()
		h.hp = maxf(h.hp, 2.5)
		pilot(get_process_delta_time())


## A storm from the first drop to the rainbow.
func _whole() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	print("%s, levels %s" % [h.about.name, h.level])
	g.begin(int(G.args.get("storm", "1")))
	var limit := float(G.args.get("limit", "420"))
	var t := 0.0
	var lost := 0
	var hurts := 0.0
	var was := h.hp
	var last := ""
	var every := float(G.args.get("watch", "0"))
	var next_shot := every
	var idle: bool = G.args.get("check") == "idle"
	while t < limit and g.state != "won":
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), 0.05)
		t += d
		if not idle:
			pilot(d)
		if every > 0.0 and t > next_shot:
			next_shot += every
			await snap("watch_%03d" % int(t))
		if h.hp < was:
			hurts += was - h.hp
		was = h.hp
		var now := g.state + str(g.wave)
		if now != last:
			print("%6.1f s  %-10s hearts %.1f  foes %d" % [t, now, h.hp, g.foes.size()])
			last = now
		if g.state == "lost" and g.t > 1.0:
			lost += 1
			if lost > 6:
				break
			g.again()
			G.hud.open = ""
	print("time %.0f s, hearts lost %.1f, fell %d, in bloom %.0f%%, %d in a row, %s" % [t, hurts, lost, 100.0 * G.world.in_bloom(), int(h.tally.get("best", 0)), h.tally])
	if not idle:
		if g.state != "won":
			print("  he is at %s, act %s, gifts %s, dolls %s" % [h.global_position.snapped(Vector3.ONE * 0.1), h.act.get("name", "-"), g.gifts.map(func(c: Array) -> Vector3: return (c[1] as Vector3).snapped(Vector3.ONE * 0.1)), g.dolls.map(func(c: Array) -> Vector3: return (c[1] as Vector3).snapped(Vector3.ONE * 0.1))])
		ok("the storm can be weathered", g.state == "won", "state %s, wave %d" % [g.state, g.wave])
		await wait(4.0)
		ok("the small cloud follows", is_instance_valid(g.friend) and g.friend.global_position.distance_to(h.global_position) < 6.0)
		ok("the sky is clear", G.world.storm < 0.05)
	ok("every sound has a file", Snd.missing().is_empty(), str(Snd.missing()))
	reached = true


## Players with a human's limits: they turn slowly, answer late, and only to what is in view.
## masher: the left button and nothing else. turtle: the red umbrella stays open. both: both buttons held down.
## new: cuts, blocks about half of what they see coming, uses a skill now and then. good: most of it.
func person(kind: String, delta: float) -> void:
	var h: Hero = G.hero
	var g: Game = G.game
	var a := h.auto
	a.want = Vector3.ZERO
	a.guard = false
	a.press = []
	_again -= delta
	_hold -= delta
	var near: Actor
	var best := INF
	for f: Actor in g.foes:
		if f.alive:
			var l := h.flat_to(f.global_position).length() - f.radius + (0.0 if G.cam.sees(f.middle()) else 6.0)
			if l < best:
				best = l
				near = f
	var to := Vector3.ZERO
	if near:
		to = h.flat_to(near.global_position).normalized()
	elif g.gifts.size() > 0:
		to = h.flat_to(g.gifts[0][1]).normalized()
	elif g.dolls.size() > 0 and g.dolls[-1][3] > 4.0:
		to = h.flat_to(g.dolls[0][1]).normalized()
	if to != Vector3.ZERO:
		var turn := angle_difference(G.cam.yaw, atan2(-to.x, -to.z))
		G.cam.yaw = wrapf(G.cam.yaw + clampf(turn * 3.0, -2.6, 2.6) * delta, -PI, PI)
	a.aim = G.cam.ahead()
	if near == null:
		a.want = to
		return
	if kind == "both":
		a.guard = true
		a.both = true
		a.want = to * (1.0 if best > 2.2 else 0.0)
		return
	if kind == "turtle":
		a.guard = fposmod(h.age, 6.0) > 0.5
		return
	if kind != "masher":
		var soon := INF
		for f: Actor in g.foes:
			if f.alive and f.has_method("danger") and G.cam.sees(f.middle()):
				soon = minf(soon, f.danger(h.global_position))
		for d: Array in g.drops:
			if not d[4] and G.cam.sees(d[0]):
				soon = minf(soon, d[0].distance_to(h.middle()) / 9.5)
		if g.boss and g.boss.state == "swipe" and best < 6.4:
			soon = minf(soon, 0.8 - g.boss.t)
		if soon < 0.42 and _again < 0.0:
			_again = 0.9
			if randf() < (0.5 if kind == "new" else 0.85):
				_hold = 0.75
				_stick = randf_range(0.0, 0.25)
		if g.boss:
			for s: Array in g.boss.bad_ground():
				var d: Vector3 = h.global_position - s[0]
				d.y = 0.0
				if d.length() < s[1] and s[2] < (0.7 if kind == "new" else 0.95):
					a.want = d.normalized() if d.length() > 0.2 else Vector3.RIGHT
					return
		if _hold > 0.0:
			a.guard = _hold < 0.75 - _stick
			return
		if h.ring >= 100.0 and best < 7.0:
			a.press.append("q")
		elif randf() < delta * (0.12 if kind == "new" else 0.5):
			a.press.append(["r", "e"].pick_random())
	if best < _reach():
		a.press.append("strike")
	if best > (2.0 if h.id != "maiden" else 7.0):
		a.want = to
	elif h.id == "maiden" and best < 3.5 and kind != "masher":
		a.want = -to * 0.7


func _people() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	print("%s, levels %s" % [h.about.name, h.level])
	var first: int = h.lv("q")
	G.settings.storm = G.args.get("ease", "usual")  # not saved: automated
	for kind: String in G.args.get("who", "masher,both,turtle,new,good").split(","):
		seed(int(G.args.get("seed", "7")))
		for k: String in Skills.KEYS:
			h.level[k] = first
		h.auto = {"want": Vector3.ZERO}
		G.saved.awake = []
		g.blows.clear()
		g.begin(int(G.args.get("storm", "1")))
		G.hud.open = ""
		var t := 0.0
		var lost := 0
		var at := {}
		var limit := float(G.args.get("limit", "240"))
		while t < limit and g.state != "won" and lost < 8:
			await get_tree().process_frame
			var d := minf(get_process_delta_time(), 0.05)
			t += d
			person(kind, d)
			if G.args.has("tell") and Engine.get_process_frames() % 90 == 0:
				var f: Actor = g.foes[0] if not g.foes.is_empty() else null
				print("%.0f %s guard %s act %s chain %d best %s at %s foe %s %s hp %s" % [t, g.state, h.guarding, h.act.get("name", "-"), h.chain, h.tally, h.global_position, f.global_position if f else "", f.state if f else "", f.hp if f else 0.0])
			if not at.has(g.state + str(g.wave)):
				at[g.state + str(g.wave)] = snappedf(t, 0.1)
			if g.state == "lost" and g.t > 1.0:
				lost += 1
				g.again()
				G.hud.open = ""
		var sum := {}
		var unseen := 0
		for b: Array in g.blows:
			sum[b[0]] = sum.get(b[0], 0.0) + b[1]
			unseen += 0 if b[2] else 1
		print("%-7s %-5s after %3.0f s, fell %d times, %d blows (%d from out of view) %s" % [kind, g.state, t, lost, g.blows.size(), unseen, sum])
		print("        ", at)
	reached = true


## A machine that chokes: the drummer and spirits, with pauses of up to two seconds thrown in. It must not fall over.
func _stalls() -> void:
	var h := fresh(10.0)
	G.cam.fixed = {}
	var count := 0
	for turn in int(G.args.get("turns", "4")):
		h.untouchable = 9999.0
		G.game.boss = Boss.new()
		G.game.add_child(G.game.boss)
		G.game.boss.begin(20.0)
		G.game.foes.append(G.game.boss)
		var t := 0.0
		var next := 0.5
		while t < 7.0:
			pilot(get_process_delta_time())
			h.hp = h.max_hp
			h.ring = 100.0
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 0.05)
			if t > next:
				next = t + randf_range(0.1, 0.8)
				OS.delay_msec([60, 250, 900, 2000].pick_random())
				count += 1
			if G.game.foes.size() < 5:
				G.game.add_foe(["hopper", "spitter", "whirler"].pick_random(), Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
		for f: Actor in G.game.foes:
			f.queue_free()
		G.game.foes.clear()
		G.game.boss = null
	ok("it survives a choking machine", true, "%d stalls" % count)
	reached = true


func _bench() -> void:
	var h := fresh(10.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	G.cam.fixed = {}
	for id: String in String(G.args.get("only", "meadow,wave,boss")).split(","):
		h.untouchable = 9999.0
		if id in ["city", "grove", "pack"]:  # walking about; "pack": in a fight in the wood
			G.game.book().taught = true
			G.game.roam.arrive("city" if id == "city" else "grove", Vector3(0, 0, 20) if id == "city" else (Vector3(-33, 0, 1) if id == "grove" else Vector3(-20, 0, -1)), Vector3.FORWARD)
			h.untouchable = 9999.0
		if id in ["stand", "trial"]:  # the lessons' island, looked over from the ring; a trial fight on it
			G.hud.open = ""
			G.game.school.begin(true)
			await wait(0.5)
			G.game.school._begin_fight("guardian") if id == "trial" else G.game.school._set_down(Stand.RING_AT + Vector3(0, 0, 6))
			h = G.hero
			h.untouchable = 9999.0
		if id == "wave":
			for k in 6:
				G.game.add_foe(["hopper", "spitter", "whirler"][k % 3], Vector3(cos(k), 0, sin(k)) * 7.0)
		elif id == "boss":
			for f: Actor in G.game.foes:
				f.queue_free()
			G.game.foes.clear()
			G.game.boss = Boss.new()
			G.game.add_child(G.game.boss)
			G.game.boss.begin(50.0)
			G.game.foes.append(G.game.boss)
			G.world.storm_want = 1.0
		var came := 0.0
		var before := Time.get_ticks_usec()
		for k in 90:
			await get_tree().process_frame
			came = maxf(came, (Time.get_ticks_usec() - before) / 1000.0)
			before = Time.get_ticks_usec()
		var c := 0
		var draws := 0.0
		var from := Time.get_ticks_usec()
		var worst := 0.0
		var prev := from
		while Time.get_ticks_usec() - from < 8000000:
			if id not in ["meadow", "city", "grove", "stand"]:
				pilot(get_process_delta_time())
			else:
				G.cam.yaw += 0.8 * get_process_delta_time()
			h.hp = h.max_hp
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - prev) / 1000.0)
			if now - prev > 34000:
				print("  %.0f ms at %.1f s while %s, chain %d, foes %s" % [(now - prev) / 1000.0, (now - from) / 1000000.0, h.act.get("name", "nothing"), h.chain, G.game.foes.size()])
			prev = now
			c += 1
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("%-8s %.0f fps, slowest frame %.0f ms (as they appear: %.0f ms), glass %.1f ms, his body %.1f ms, draws %d" % [id, c / 8.0, worst, came, G.hud.cost / 1000.0, h.cost / 1000.0, draws / c])
