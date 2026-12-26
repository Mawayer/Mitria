extends Node3D
## The door: the title in the street of Parasol, then wherever he wants to go.

var game: Game
var _t := 0.0


func _ready() -> void:
	randomize()
	G.apply()
	var wait := _please_wait()
	for i in 3:
		await get_tree().process_frame
	game = Game.new()
	add_child(game)
	game.build()
	var layer := CanvasLayer.new()
	add_child(layer)
	G.hud = Hud.new()
	layer.add_child(G.hud)
	await game.warm_up()
	wait.queue_free()
	if G.automated:
		var c: Node = load("res://scripts/core/check.gd").new()
		c.name = "Check"
		add_child(c)
		c.run(self)
		return
	title()


## The island takes a moment to grow: say so instead of showing an empty window.
func _please_wait() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 10
	add_child(l)
	var back := ColorRect.new()
	back.color = Color(0.36, 0.62, 0.86)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(back)
	var t := Label.new()
	t.text = "Opening the umbrellas..."
	t.add_theme_font_override("font", load("res://ui/Bitter.ttf"))
	t.add_theme_font_size_override("font_size", 38)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(t)
	return l


func title() -> void:
	game.roam.going = {}
	if game.school.here():
		game.school.leave()
	game.sweep_up()
	game.to_place("city")
	game.state = "title"
	game.sunshine = 0.0
	Snd.music("city")
	G.hud.open = "title"
	G.cam.grab(false)
	for id: String in game.trio:
		var h: Hero = game.trio[id]
		h.visible = true
		h.rise(_place(id))
		h.arm(false)
		h.show_off = true
		h.global_position = _place(id)
		h.face(Vector3(-0.25, 0, 1), true)
		h.rig.loco(0.0)


## Where each of the three stands on the title: side by side, the one he chose a step ahead.
func _place(id: String) -> Vector3:
	var i := Skills.ORDER.find(id)
	return G.world.on_land((i - 1) * 1.62, 16.2 + (1.05 if G.hero.id == id else 0.0))


func _process(delta: float) -> void:
	if G.hud == null:
		return
	if game.state == "title":
		_t += delta
		for id: String in game.trio:
			var h: Hero = game.trio[id]
			h.global_position = h.global_position.lerp(_place(id), 1.0 - exp(-7.0 * delta))
		var at: Vector3 = G.world.on_land(0.0, 16.6)
		var a := 0.10 + sin(_t * 0.16) * 0.10
		G.cam.fixed = {"eye": at + Vector3(sin(a) * 6.6, 1.15, cos(a) * 6.6), "at": at + Vector3(-1.15, 1.25, 0), "fov": 50.0}
	elif G.hero.show_off and not G.args.has("film"):
		G.hero.show_off = false


func _unhandled_input(e: InputEvent) -> void:
	if G.hud == null or G.automated and G.args.get("check", "") != "keys":
		return
	var page: bool = G.hud.open != ""
	if G.hud.open == "vow":  # he is taking his umbrella: nothing to press
		return
	if e is InputEventMouseMotion:
		if page:
			G.hud.point(e.position / get_viewport().get_visible_rect().size * G.hud.size, false, e.button_mask & MOUSE_BUTTON_MASK_LEFT != 0)
		elif G.cam.caught:
			G.cam.turn(e.relative)
	elif e is InputEventMouseButton:
		if page and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				G.hud.point(e.position / get_viewport().get_visible_rect().size * G.hud.size, true)
			else:
				G.hud.release()
		elif not page and not G.cam.caught and e.pressed:
			G.cam.grab(true)
		elif not page and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not game.roam.talking:
			G.hero.press("strike")
	if e.is_action_pressed("menu"):
		G.hud.menu()
		return
	var number := (e as InputEventKey).physical_keycode - KEY_1 if e is InputEventKey and e.pressed and not e.is_echo() else -1
	if page:
		if G.hud.open in ["title", "skills"]:
			if number >= 0 and number < 3:
				G.hud.press("job:" + Skills.ORDER[number])
			elif e.is_action_pressed("left") or e.is_action_pressed("right"):
				G.hud.press("job:" + Skills.ORDER[posmod(Skills.ORDER.find(G.hero.id) + (1 if e.is_action_pressed("right") else -1), 3)])
		elif G.hud.open == "card":
			var now := Skills.ORDER.find(game.school.card)
			var to := number if number >= 0 and number < 3 else (posmod(now + 1, 3) if e.is_action_pressed("right") else (posmod(now - 1, 3) if e.is_action_pressed("left") else now))
			if to != now:
				G.hud.press("look:" + Skills.ORDER[to])
		elif G.hud.open == "glyphs":
			if number >= 0 and number < 4:
				G.hud.press("sew:" + Glyphs.ORDER[number])
			elif e.is_action_pressed("glyph") and not e.is_echo():
				G.hud.press("back")
		if e.is_action_pressed("go") and not e.is_echo():
			G.hud.press({"title": "play", "menu": "on", "lost": "rise", "won": "next", "card": "try", "new": "straight", "lessons": "school"}.get(G.hud.open, "back"))
		return
	var roam: Roam = game.roam
	var school := game.school
	if game.state == "roam" and (roam.talking or not roam.going.is_empty()) or school.here() and (roam.talking or not school.veil.is_empty()):
		var click: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
		if click or (e.is_action_pressed("go") or e.is_action_pressed("jump")) and not e.is_echo():
			if school.here():
				school.use()
			else:
				roam.use()
		return
	if game.state == "roam" and e.is_action_pressed("go") and not e.is_echo():
		roam.use()
		return
	if game.state == "roam" and e.is_action_pressed("glyph") and not e.is_echo():
		G.hud.press("glyphs")
		return
	if school.here() and e.is_action_pressed("go") and not e.is_echo():
		if school.near.is_empty() and e.is_action_pressed("skip"):
			school.skip()
		else:
			school.use()
		return
	for k: String in ["jump", "shift", "c", "q", "e", "r"]:
		if e.is_action_pressed(k) and not e.is_echo():
			G.hero.press(k)
	if number >= 0 and number < 4:
		game.yard_level(number + 1)
	if e.is_action_pressed("skip"):
		game.skip()
	if e.is_action_pressed("lock"):
		G.hero.toggle_lock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and G.hud and G.hud.open == "" and not G.automated and game.state != "title":
		G.hud.menu()
