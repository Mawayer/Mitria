class_name Hud
extends Control
## Everything on the glass, drawn by hand: hearts, his skills, the drummer's two bars, words in the air, menus, and the
## card of each umbrella in the shrine court.

const INK := Color("23303f")
const PAPER := Color("fffaf0")
const RED := Color("f0503c")
const BLUE := Color("3f8cf0")

var _logo: Texture2D = load("res://ui/logo.png")
var open := ""                ## which page: "", title, menu, keys, skills, settings, lost, won, new, lessons, card, vow
var hit_glow := 0.0
var pulse := 0.0
var font: Font
var _t := 0.0
var _words: Array = []        ## [at, text, colour, size, age, life, drift, pop]
var _banner := {}
var _line := ""
var _line_t := 99.0
var _hp := 5.0
var _boss_hp := 1.0
var _buttons: Array = []      ## [rect, id]
var _over := ""
var _s := 1.0                 ## the size of everything
var _show := 0.0
var _talk_a := 0.0            ## the talk panel comes and goes by itself: the rest makes room for it
var _said := {}
var _giant_hp := 0.0
var _back := ""
var _drag := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_glass = Glass.new()
	_glass.hud = self
	_glass.show_behind_parent = true
	_glass.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_glass)
	var f := FontVariation.new()
	f.base_font = load("res://ui/Bitter.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	font = f
	G.banner.connect(func(a: String, b: String, c: Color) -> void: _banner = {"a": a, "b": b, "c": c, "t": 0.0})


func say(line: String) -> void:
	_line = line
	_line_t = 0.0


func number(at: Vector3, text_: String, col: Color, size_ := 1.0, pop := false) -> void:
	if _words.size() > 40:
		_words.pop_front()
	_words.append([at, text_, col, size_, 0.0, 1.0 if pop else 1.3, Vector2(randf_range(-20, 20), -60 if pop else -46), pop])


func damage(at: Vector3, v: float, crit: bool, heavy: bool) -> void:
	if _words.size() > 40:
		_words.pop_front()
	_words.append([at, str(maxi(roundi(v), 1)), Color("ffe07a") if crit else Color.WHITE, 0.95 if crit or heavy else 0.62, 0.0, 0.7, Vector2(randf_range(-46, 46), -70), crit])


func _process(delta: float) -> void:
	_t += delta
	_line_t += delta
	hit_glow = maxf(hit_glow - delta * 1.8, 0.0)
	pulse = maxf(pulse - delta * 1.6, 0.0)
	for w: Array in _words:
		w[4] += delta
	_words = _words.filter(func(w: Array) -> bool: return w[4] < w[5])
	if _words.size() > 14:
		_words = _words.slice(-14)
	if not _banner.is_empty():
		_banner.t += delta
		if _banner.t > 4.2:
			_banner = {}
	_show = move_toward(_show, 1.0 if open == "" and G.game.state != "title" and not G.game.roam.talking else 0.0, delta * 3.0)
	var r: Roam = G.game.roam
	if r.talking:
		_said = {"who": r.talking.about, "line": r.lines[r.at_line], "t": r.line_t, "last": r.at_line == r.lines.size() - 1}
	_talk_a = move_toward(_talk_a, 1.0 if r.talking and open == "" else 0.0, delta * 5.0)
	if G.hero:
		_hp = move_toward(_hp, G.hero.hp, delta * 4.0)
	queue_redraw()
	_look_at_glass(delta)


# ---------------------------------------------------------------- drawing
## Hearts and buttons: a sheet of its own behind the rest, drawn again only when something on it changes. Drawn every
## frame they took almost half of the whole frame.
class Glass extends Control:
	var hud: Hud
	func _draw() -> void:
		if hud._show > 0.01 and G.hero != null and hud.font != null:
			hud.sheet = self
			hud._hearts()
			hud._shade()
			hud._skills()
			hud.sheet = hud


var sheet: CanvasItem = self   ## what is being drawn on
var _glass: Glass
var _glass_in := 0.0
var _glass_was := []


func _look_at_glass(delta: float) -> void:
	var h: Hero = G.hero
	if h == null:
		return
	_glass_in -= delta
	var now := [h.id, h.guarding, h.dashes, h.job.pips(), h.job.locked("r"), h.level.values(), h.hp, h.max_hp, h.ring >= 100.0, _s, h.refused.values().max() if not h.refused.is_empty() else 0.0]
	var lively: bool = pulse > 0.0 or _hp != h.hp or h.hp <= 1.5 or _show != clampf(roundf(_show), 0.0, 1.0) or h.age - float(now[-1]) < 0.35 and not h.refused.is_empty() or h.job.has_lock("r") and not h.job.locked("r")
	if now != _glass_was or _glass_in <= 0.0:
		_glass_was = now
		_glass_in = 0.03 if lively else 0.1
		_glass.queue_redraw()


var cost := 0.0               ## what one drawing takes, microseconds, smoothed


func _draw() -> void:
	var from := Time.get_ticks_usec()
	_all()
	cost = lerpf(cost, Time.get_ticks_usec() - from, 0.05)


func _all() -> void:
	if G.hero == null or font == null:
		return
	_s = minf(size.x / 1600.0, size.y / 900.0)
	_buttons.clear()
	_edges()
	if _show > 0.01:
		_doll_names()
		_foe_bars()
		_words_in_the_air()
		_out_of_the_chest()
		_behind()
		_boss()
		_people()
		_goal()
		_hints()
	if _talk_a > 0.01:
		_talk()
	if not _banner.is_empty() and open in ["", "vow"]:
		_big_words()
	match open:
		"title": _title()
		"menu":
			var g: Game = G.game
			var list := [["on", "Go on"], ["skills", "Skills"], ["keys", "How to play"], ["settings", "Settings"], ["title", "Back to the title"], ["quit", "Leave the game"]]
			var about_town: bool = g.state == "roam" or g.state == "lesson" and g.lesson_for != "storm"
			var sc: School = g.school
			if sc.here():
				if sc.trial != "":
					list.insert(1, ["court", "Back to the three umbrellas"])
				else:
					list = list.filter(func(b: Array) -> bool: return b[0] != "skills")
					if sc.may_skip():
						list.insert(1, ["pass", "Skip the lessons"])
			if g.state == "roam" and not (g.book().glyphs as Array).is_empty():
				list.insert(2, ["glyphs", "Glyphs"])
			if G.world.id != "city" and g.state != "yard" and (not sc.here() or G.saved.jobs[G.saved.job].begun):
				list.insert(2 if sc.here() else 1, ["city", "Back to Parasol"])
			if not about_town and not sc.here():
				list.insert(1, ["again", "Practise something else" if g.state == "yard" else ("Start this storm again" if g.state != "won" else "Call the next storm")])
			_menu("Paused", list)
		"lost":
			var list := [["rise", "Shake it off and try again"], ["again", "Start this storm again"], ["city", "Back to Parasol"], ["title", "Back to the title"]]
			if G.game.falls >= 2 and G.settings.storm != "gentle":
				list.insert(1, ["gentle", "Try again with gentler storms"])
			_menu("Soaked to the bone", list)
			var by: String = G.game.blows[-1][0] if not G.game.blows.is_empty() else ""
			text(Vector2(size.x * 0.5, size.y * 0.32 + 34 * _s), Game.TIPS.get(by, ""), 22, Color("ffd9ec"), 1, 6)
		"won": _won()
		"new": _menu("A new %s" % G.hero.about.name, [["straight", "Straight to Parasol"], ["school", "First the lessons"], ["trials", "Only the trial fights"], ["title", "Back"]])
		"lessons": _menu("The Umbrella Stand", [["school", "The first lessons"], ["trials", "The three trial fights"], ["title", "Back"]])
		"card": _card()
		"keys": _keys()
		"skills": _skill_page()
		"glyphs": _glyph_page()
		"settings": _settings()
	var c := maxf(G.game.roam.cover(), G.game.school.cover())
	if c > 0.001:
		_canopy(c)


func text(at: Vector2, s: String, px: float, col: Color, align := 0, outline := 0.0, ink := INK) -> float:
	var n := maxi(int(px * _s), 6)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	var p := at - Vector2(w * (0.0 if align == 0 else (0.5 if align == 1 else 1.0)), 0)
	if outline > 0.0:
		sheet.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, int(outline * _s), Color(ink, ink.a * col.a))
	sheet.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)
	return w


## The same, with the words that are colours in their colour: BLUE, RED, THUNDER.
func rich(at: Vector2, s: String, px: float, col: Color) -> void:
	var x := at.x
	for w: String in s.split(" "):
		var c: Color = TINTS.get(w.trim_suffix(",").trim_suffix(".").trim_suffix(":"), col)
		x += text(Vector2(x, at.y), w + " ", px, Color(c, col.a))
const TINTS := {"BLUE": Color("74bcff"), "RED": Color("ff8070"), "THUNDER": Color("ffd84a"), "THUNDER.": Color("ffd84a"), "RAINBOW": Color("ffd0f0"), "RAINBOWS": Color("ffd0f0"), "FRIEND": Color("8fe08a"), "FRIENDS": Color("8fe08a"), "PINK": Color("ff8ac6"), "GOLD": Color("ffd25a"), "GREEN": Color("8fe08a")}


## A little dark under the names of the skills, whatever lies behind them.
func _shade() -> void:
	var x := size.x - (408 + 104 * _small().size()) * _s
	var y := size.y - 74 * _s
	var n := Color(INK, 0.0)
	var d := Color(INK, 0.62 * _show)
	sheet.draw_polygon([Vector2(x, size.y), Vector2(x + 90 * _s, y), Vector2(size.x, y), Vector2(size.x, size.y), Vector2(x + 90 * _s, size.y)], [n, n, n, d, d])


func _edges() -> void:
	var low := 0.0
	if G.hero.alive and G.game.state != "title" and G.hero.hp <= 1.5:
		low = 0.35 + 0.15 * sin(_t * 5.0)
	var a := maxf(hit_glow * 0.5, low)
	if a > 0.01:
		var c := Color(0.95, 0.18, 0.16, a * _show)
		var n := Color(c, 0.0)
		var w := size.x * 0.085
		var h := size.y * 0.13
		sheet.draw_polygon([Vector2.ZERO, Vector2(w, h), Vector2(w, size.y - h), Vector2(0, size.y)], [c, n, n, c])
		sheet.draw_polygon([Vector2(size.x, 0), Vector2(size.x - w, h), Vector2(size.x - w, size.y - h), size], [c, n, n, c])
		sheet.draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - w, h), Vector2(w, h)], [c, c, n, n])
		sheet.draw_polygon([Vector2(0, size.y), size, Vector2(size.x - w, size.y - h), Vector2(w, size.y - h)], [c, c, n, n])
	if G.world.bolt > 0.5:
		sheet.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 0.92, (G.world.bolt - 0.5) * 0.35))


## An open umbrella as a sign.
func brolly(at: Vector2, r: float, col: Color, ink: Color, shut := false) -> void:
	if shut:
		var d := Vector2(0.55, -0.83)
		var n := Vector2(-d.y, d.x)
		sheet.draw_colored_polygon([at + d * r * 1.05, at + d * r * 0.2 + n * r * 0.20, at - d * r * 0.55 + n * r * 0.13, at - d * r * 0.55 - n * r * 0.13, at + d * r * 0.2 - n * r * 0.20], col)
		sheet.draw_line(at - d * r * 0.5, at - d * r * 1.0, col, r * 0.11, true)
		sheet.draw_arc(at - d * r * 1.0 + n * r * 0.15, r * 0.15, d.angle() + PI * 0.5, d.angle() + PI * 1.5, 8, col, r * 0.11, true)
		sheet.draw_line(at + d * r * 0.95, at + d * r * 1.25, col, r * 0.07, true)
		return
	var p := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		p.append(at + Vector2(cos(a) * r, sin(a) * r * 0.86))
	for k in 4:
		for j in 5:
			var x := 1.0 - (k + j / 5.0) * 0.5
			p.append(at + Vector2(x * r, -sin(PI * j / 5.0) * r * 0.15))
	sheet.draw_colored_polygon(p, col)
	for x: float in [-0.5, 0.0, 0.5]:
		sheet.draw_polyline([at + Vector2(0, -r * 0.86), at + Vector2(x * r * 0.92, -r * 0.45), at + Vector2(x * r, 0)], ink, r * 0.05, true)
	sheet.draw_line(at + Vector2(0, -r * 0.84), at + Vector2(0, -r * 1.05), col, r * 0.09, true)
	sheet.draw_line(at, at + Vector2(0, r * 0.62), col, r * 0.09, true)
	sheet.draw_arc(at + Vector2(r * 0.16, r * 0.62), r * 0.16, 0.0, PI, 8, col, r * 0.09, true)


func _heart(at: Vector2, r: float, col: Color, part := 1.0) -> void:
	var p := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		var q := Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) / 16.0 * r
		if part < 1.0:
			q.x = minf(q.x, lerpf(-r, r, part))
		if k == 24:
			continue
		if p.is_empty() or p[-1].distance_to(at + q) > 0.01:
			p.append(at + q)
	if p.size() > 3 and part > 0.05:
		if part < 1.0:
			# cut down the middle: a fan from the left keeps it whole
			var c := at + Vector2(-r * 0.35, 0)
			for k in p.size():
				sheet.draw_primitive([c, p[k], p[(k + 1) % p.size()]], [col, col, col], [])
		else:
			sheet.draw_colored_polygon(p, col)


func _slab(r: Rect2, col: Color) -> void:
	var c := r.size.y * 0.5
	sheet.draw_colored_polygon([r.position + Vector2(c * 0.5, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(c * 0.5, 0), Vector2(r.position.x, r.end.y)], col)


func _bar(r: Rect2, part: float, col: Color, back := Color(0.10, 0.14, 0.20, 0.62)) -> void:
	_slab(r.grow(2.5 * _s), Color(1, 1, 1, 0.75 * _show))
	_slab(r, Color(back, 0.92 * _show))
	if part > 0.012:
		_slab(Rect2(r.position, Vector2(maxf(r.size.x * part, r.size.y * 0.6), r.size.y)), Color(col, _show))


func _hearts() -> void:
	var h: Hero = G.hero
	var o := Vector2(46, 0) * _s + Vector2(0, size.y - 56 * _s)
	brolly(o + Vector2(20, -8) * _s, 32 * _s, Color(PAPER, _show), Color(INK, 0.7 * _show))
	for k in int(h.max_hp):
		var at := o + Vector2(82 + 38 * k, -12) * _s
		var full := clampf(_hp - k, 0.0, 1.0)
		var r := 15.0 * _s * (1.0 + 0.28 * pulse * sin(_t * 18.0) + (0.10 * sin(_t * 9.0) if h.hp <= 1.5 and k < h.hp else 0.0))
		_heart(at + Vector2(0, 1.0 * _s), r * 1.22, Color(PAPER, 0.95 * _show))
		_heart(at, r, Color(INK, 0.85 * _show))
		if full > 0.02:
			_heart(at, r, Color(RED, _show), full if full < 0.98 else 1.0)
	# the word in his umbrella
	var word: String = h.glyph.on()
	if word != "":
		var at := o + Vector2(20, -72) * _s
		sheet.draw_circle(at, 22 * _s, Color(PAPER, 0.95 * _show), true, -1, true)
		sheet.draw_circle(at, 19 * _s, Color((Glyphs.ALL[word].col as Color).darkened(0.25), _show), true, -1, true)
		glyph_sign(word, at, 14 * _s, Color(PAPER, _show))


## One round button: its key, what it does, how much of its ring is full, how much is still to wait, its level.
func _round(at: Vector2, r: float, col: Color, key: String, what: String, ring: float, wait: float, icon: Callable, on := false, id := "", level := 0) -> void:
	var late: float = G.hero.age - float(G.hero.refused.get(id, -9.0))
	if late < 0.3:
		at.x += sin(late * 60.0) * 5.0 * _s * (1.0 - late / 0.3)
	sheet.draw_circle(at, r * 1.13, Color(PAPER, 0.92 * _show), true, -1, true)
	sheet.draw_circle(at, r, Color(INK.lerp(col, 0.35 if not on else 0.75), _show), true, -1, true)
	if ring > 0.0:
		sheet.draw_arc(at, r * 0.93, -PI * 0.5, -PI * 0.5 + TAU * ring, 40, Color(col.lightened(0.15), _show), r * 0.16, true)
	icon.call(at, r)
	if wait > 0.0:
		var p := PackedVector2Array([at])
		for k in 25:
			var a := -PI * 0.5 - TAU * wait * k / 24.0
			p.append(at + Vector2(cos(a), sin(a)) * r)
		for k in 24:
			sheet.draw_primitive([p[0], p[k + 1], p[k + 2]], [Color(INK, 0.62 * _show), Color(INK, 0.62 * _show), Color(INK, 0.62 * _show)], [])
	if level > 0:
		_levels(at + Vector2(0, -r * 1.13 - 13 * _s), level, G.hero.about[id].col if G.hero.about.has(id) else col)
	key_sign(at + Vector2(0, r * 1.13 + 7 * _s), key, 17)
	var wide := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	text(at + Vector2(0, r * 1.13 + 37 * _s), what, mini(16, floori(16.0 * 97.0 / wide)), Color(PAPER, _show), 1, 6)  # its neighbour's name begins there


## Four dots: how far a skill has come.
func _levels(at: Vector2, level: int, col: Color, big := 1.0) -> void:
	for k in Skills.MOST:
		var c := at + Vector2((k - 1.5) * 12 * _s * big, 0)
		sheet.draw_circle(c, 5.0 * _s * big, Color(PAPER, 0.92 * _show), true, -1, true)
		sheet.draw_circle(c, 3.6 * _s * big, Color(col if k < level else INK, _show), true, -1, true)


## A key as a small white cap; "left" and "right" are the mouse with that button dark. `at` is its middle.
func key_sign(at: Vector2, key: String, px: float) -> float:
	var h := px * 1.45 * _s
	if key in ["left", "right"]:
		var w := h * 0.76
		var side := -1.0 if key == "left" else 1.0
		sheet.draw_style_box(_cap(PAPER, w * 0.5), Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h)))
		var b := Rect2(at + Vector2(-w * 0.5 if side < 0.0 else 0.0, -h * 0.5), Vector2(w * 0.5, h * 0.46)).grow(-h * 0.06)
		var c := _cap(RED if side > 0.0 else INK, 0.0)
		if side < 0.0:
			c.corner_radius_top_left = int(w * 0.42)
		else:
			c.corner_radius_top_right = int(w * 0.42)
		sheet.draw_style_box(c, b)
		sheet.draw_line(at + Vector2(-w * 0.5, -h * 0.02), at + Vector2(w * 0.5, -h * 0.02), Color(INK, 0.45 * _show), maxf(_s * 1.4, 1.0))
		return w
	var n := maxi(int(px * _s), 6)
	var w := maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x + px * 0.8 * _s, h)
	sheet.draw_style_box(_cap(PAPER, 5.0 * _s), Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h)))
	text(at + Vector2(0, px * 0.36 * _s), key, px, Color(INK, _show), 1)
	return w


## The same, from its left end. Returns how wide it is.
func _key_from(at: Vector2, key: String, px: float) -> float:
	var h := px * 1.45 * _s
	var w := h * 0.76 if key in ["left", "right"] else maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(px * _s), 6)).x + px * 0.8 * _s, h)
	return key_sign(at + Vector2(w * 0.5, 0), key, px)


func _cap(col: Color, r: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(col, col.a * _show)
	b.set_corner_radius_all(int(r))
	b.anti_aliasing = true
	return b


## The skills he has beside Q, from the hands outward. The Duelist has no C: his row is one shorter.
func _small() -> Array:
	return ["shift", "c", "r", "e"].filter(func(k: String) -> bool: return G.hero.about.has(k))


## What stands on the key of a skill.
static func key_of(k: String) -> String:
	return {"rmb": "right", "shift": "Shift"}.get(k, k.to_upper())


## His skills, then the two hands.
func _skills() -> void:
	var h: Hero = G.hero
	var y := size.y - 110 * _s
	var x := size.x
	var small := y + 9 * _s
	var a: Dictionary = h.about
	if a.has("rmb"):
		_round(Vector2(x - 74 * _s, y), 42 * _s, a.rmb.col, "right", a.rmb.name, h.job.lasts("rmb"), h.cool.rmb / h.wait_for("rmb"), func(at: Vector2, r: float) -> void: icon("rmb", h.id, at, r), h.job.lasts("rmb") > 0.0, "rmb")
	else:
		_round(Vector2(x - 74 * _s, y), 42 * _s, RED, "right", "Guard", 0.0, 0.0, func(at: Vector2, r: float) -> void: icon("cover", h.id, at, r), h.guarding)
	_round(Vector2(x - 182 * _s, y), 42 * _s, Color("b9c8dc"), "left", a.cut[0], 0.0, 0.0, func(at: Vector2, r: float) -> void: icon("cut", h.id, at, r))
	# what this class gathers: cuts, thunder, friends
	var pips: Array = h.job.pips()
	for k in int(pips[1]):
		var at := Vector2(x - (182 - (k - (pips[1] - 1) * 0.5) * (18 if pips[1] > 3 else 26)) * _s, y - 62 * _s)
		var full: bool = k < pips[0]
		var last: bool = h.id == "duelist" and k == 4
		var r := (7.0 if pips[1] > 3 else 10.0) * _s
		sheet.draw_circle(at, r, Color(PAPER, 0.92 * _show), true, -1, true)
		sheet.draw_circle(at, r * 0.75, Color((RED if last else pips[2]) if full else (Color("7a2a24") if last else INK), _show), true, -1, true)
		if h.id == "guardian" and full:
			_flash(at, r * 0.62, Color(INK, _show))
	var row := _small()
	for i in row.size():
		var k: String = row[i]
		var wait: float = h.cool[k] / h.wait_for(k)
		var ring: float = h.job.lasts(k)
		if k == "shift":
			ring = float(h.dashes) / h.job.most_dashes()
			wait = wait if h.dashes == 0 else 0.0
		var at_ := Vector2(x - (286 + 104 * i) * _s, small)
		var shut: bool = h.job.locked(k)
		var open_: bool = h.job.has_lock(k) and not shut
		var r_ := 33.0 * _s
		if open_:  # now, and not for long: it stands out from the row
			r_ *= 1.16 + 0.05 * sin(_t * 14.0)
			sheet.draw_circle(at_, r_ * 1.42, Color(a[k].col, (0.34 + 0.14 * sin(_t * 14.0)) * _show), true, -1, true)
		_round(at_, r_, a[k].col if not shut else INK.lightened(0.18), key_of(k), a[k].name, ring, wait if not shut else 0.0, func(at: Vector2, r: float) -> void: icon(k, h.id, at, r, 1.0 if not shut else 0.34), h.job.lasts(k) > 0.0, k, h.lv(k))
		if shut:
			_padlock(at_ + Vector2(0, 2) * _s, 15.0 * _s)
	if not a.has("q"):
		return
	var full := h.ring >= 100.0
	_round(Vector2(x - (294 + 104 * row.size()) * _s, y), 42 * _s * (1.0 + (0.05 * sin(_t * 7.0) if full else 0.0)), a.q.col, "Q", a.q.name, h.ring / 100.0, 0.0, func(at: Vector2, r: float) -> void: icon("q", h.id, at, r * 0.92, 1.0 if full else 0.6), full, "q", h.lv("q"))


## Shut: a skill that something else has to open first.
func _padlock(at: Vector2, r: float) -> void:
	var c := Color(PAPER, _show)
	sheet.draw_arc(at + Vector2(0, -0.20) * r, r * 0.52, PI, TAU, 14, c, r * 0.26, true)
	for s: float in [-1.0, 1.0]:
		sheet.draw_line(at + Vector2(0.52 * s, -0.22) * r, at + Vector2(0.52 * s, 0.10) * r, c, r * 0.26)
	sheet.draw_style_box(_cap(PAPER, r * 0.22), Rect2(at + Vector2(-0.88, 0.0) * r, Vector2(1.76, 1.24) * r))
	sheet.draw_circle(at + Vector2(0, 0.50) * r, r * 0.22, Color(INK, _show), true, -1, true)
	sheet.draw_line(at + Vector2(0, 0.52) * r, at + Vector2(0, 0.92) * r, Color(INK, _show), r * 0.18)


## A sword, `way` is where it points, `r` half its length.
func _sword(at: Vector2, way: Vector2, r: float, col: Color, hilt: Color) -> void:
	var side := Vector2(-way.y, way.x)
	var b := at - way * r * 0.42
	sheet.draw_colored_polygon([b + side * r * 0.17, at + way * r * 0.62 + side * r * 0.19, at + way * r, at + way * r * 0.62 - side * r * 0.19, b - side * r * 0.17], col)
	sheet.draw_line(b + way * r * 0.10, at + way * r * 0.66, Color(INK, 0.5 * col.a), r * 0.06, true)
	sheet.draw_line(at - way * r, b, hilt, r * 0.17, true)
	sheet.draw_line(b + side * r * 0.36, b - side * r * 0.36, hilt, r * 0.19, true)


func _flash(at: Vector2, r: float, col: Color) -> void:
	sheet.draw_colored_polygon([at + Vector2(0.35, -1.0) * r, at + Vector2(-0.62, 0.14) * r, at + Vector2(-0.05, 0.14) * r, at + Vector2(-0.35, 1.0) * r, at + Vector2(0.62, -0.20) * r, at + Vector2(0.08, -0.20) * r], col)


var unsigned := {}            ## skills nobody has drawn a sign for: the check wants none
## The sign of a skill.
func icon(k: String, job: String, at: Vector2, r: float, strong := 1.0) -> void:
	var c := Color(PAPER, _show * strong)
	var ink := Color(INK, 0.6 * _show)
	var warm := Color(Color("ff8a70"), _show * strong)
	var cold := Color(Color("8fd0ff"), _show * strong)
	match ("s" if k == "shift" else k) + job.left(1):
		"coverg", "covern": brolly(at + Vector2(0, r * 0.02), r * 0.56, c, ink)
		"cutd":
			for s: float in [-1.0, 1.0]:
				_sword(at + Vector2(0, 0.04) * r, Vector2(0.62 * s, -0.78), r * 0.70, c, warm if s < 0.0 else cold)
		"cutg", "cutn": brolly(at + Vector2(-r * 0.05, r * 0.02), r * 0.55, c, ink, true)
		"cutm":
			sheet.draw_circle(at, r * 0.20, c, true, -1, true)
			for n in 4:
				var d := Vector2.from_angle(PI * 0.5 * n)
				var e := Vector2(-d.y, d.x) * 0.10
				sheet.draw_colored_polygon([at + (d * 0.24 - e) * r, at + d * 0.68 * r, at + (d * 0.24 + e) * r], c)
		"qd":  # rain of blades: many thin cuts, and the great one across them
			for n in 5:
				var o := at + Vector2(-0.50 + 0.25 * n, 0.10 * (1 if n % 2 else -1)) * r
				sheet.draw_line(o + Vector2(0.13, -0.40) * r, o + Vector2(-0.13, 0.40) * r, cold if n % 2 else c, r * 0.10, true)
			var p := PackedVector2Array()
			for j in 11:
				var u := j / 10.0
				p.append(at + Vector2(-0.74 + 1.48 * u, 0.40 - 0.66 * u - 0.24 * sin(PI * u)) * r)
			for j in range(9, 0, -1):
				var u := j / 10.0
				p.append(at + Vector2(-0.74 + 1.48 * u, 0.40 - 0.66 * u + 0.05 * sin(PI * u)) * r)
			sheet.draw_colored_polygon(p, warm)
		"ed":  # here, and there behind him
			for n in 3:
				var o := at + Vector2(-0.46 + 0.20 * n, 0.0) * r
				var a := [0.30, 0.55, 0.0][n] as float
				if a > 0.0:
					sheet.draw_circle(o + Vector2(0, -0.26) * r, r * 0.15, Color(cold, cold.a * a), true, -1, true)
					sheet.draw_line(o + Vector2(0, -0.04) * r, o + Vector2(0, 0.42) * r, Color(cold, cold.a * a), r * 0.24, true)
			sheet.draw_circle(at + Vector2(0.24, -0.30) * r, r * 0.17, c, true, -1, true)
			sheet.draw_line(at + Vector2(0.24, -0.04) * r, at + Vector2(0.24, 0.44) * r, c, r * 0.27, true)
			sheet.draw_line(at + Vector2(0.02, 0.24) * r, at + Vector2(0.72, -0.24) * r, warm, r * 0.12, true)
		"rmbd":
			sheet.draw_arc(at, r * 0.62, 0.0, TAU, 28, c, r * 0.09, true)
			for s: float in [-1.0, 1.0]:
				_sword(at, Vector2(0.70 * s, 0.72), r * 0.60, warm if s < 0.0 else cold, c)
		"sd":  # head over heels
			var turn := _t * 1.6 if strong >= 1.0 else 0.0
			sheet.draw_arc(at, r * 0.46, turn, turn + 4.6, 24, c, r * 0.19, true)
			var e := Vector2.from_angle(turn + 4.6)
			var n_ := Vector2(-e.y, e.x)
			sheet.draw_colored_polygon([at + e * r * 0.16 + n_ * r * 0.02, at + e * r * 0.76 + n_ * r * 0.02, at + e * r * 0.46 + n_ * r * 0.42], c)
		"rd":
			for n in 3:
				var a := _t * 1.2 + TAU * n / 3.0
				sheet.draw_arc(at, r * 0.52, a, a + 1.4, 10, c if n > 0 else Color("ff8a70", _show * strong), r * 0.17, true)
		"en":
			for n in 3:
				var o := at + Vector2(-0.52 + 0.10 * n, -0.36 + 0.34 * n) * r
				var long := [0.74, 0.92, 0.60][n] as float
				sheet.draw_line(o, o + Vector2(long, 0) * r, c, r * 0.13, true)
				sheet.draw_arc(o + Vector2(long, -0.13 if n < 2 else 0.13) * r, r * 0.13, PI * 0.5 if n < 2 else -PI * 0.5, -PI * 0.75 if n < 2 else PI * 0.75, 10, c, r * 0.13, true)
		"sg", "sn":
			for n in 3:
				var o := at + Vector2(-0.38 + 0.32 * n, 0) * r
				if job == "guardian" and n == 2:
					sheet.draw_arc(o + Vector2(-0.30, 0) * r, r * 0.52, -PI * 0.42, PI * 0.42, 12, c, r * 0.20, true)
				else:
					sheet.draw_polyline([o + Vector2(-0.12, -0.30) * r, o + Vector2(0.14, 0) * r, o + Vector2(-0.12, 0.30) * r], c, r * 0.13, true)
		"qg":  # the dome comes down, and the ground gives
			sheet.draw_colored_polygon([at + Vector2(-0.20, -0.72) * r, at + Vector2(0.20, -0.72) * r, at + Vector2(0.20, -0.22) * r, at + Vector2(0.50, -0.22) * r, at + Vector2(0, 0.30) * r, at + Vector2(-0.50, -0.22) * r, at + Vector2(-0.20, -0.22) * r], c)
			for s: float in [-1.0, 1.0]:
				sheet.draw_polyline([at + Vector2(0.12 * s, 0.46) * r, at + Vector2(0.38 * s, 0.38) * r, at + Vector2(0.50 * s, 0.56) * r, at + Vector2(0.76 * s, 0.42) * r], c, r * 0.12, true)
		"eg":
			for n in 3:
				var p := PackedVector2Array()
				for j in 9:
					var a := TAU * n / 3.0 + j * 0.26 + _t * 0.6
					p.append(at + Vector2.from_angle(a) * r * (0.70 - 0.062 * j))
				sheet.draw_polyline(p, c, r * 0.12, true)
			sheet.draw_circle(at, r * 0.10, c, true, -1, true)
		"rg":  # the open dome, seen from the side, and what flies off it
			var p := PackedVector2Array()
			for j in 13:
				p.append(at + Vector2(-0.30, 0) * r + Vector2.from_angle(lerpf(-1.25, 1.25, j / 12.0)) * Vector2(0.62, 0.70) * r)
			p.append(at + Vector2(-0.02, 0.34) * r)
			p.append(at + Vector2(-0.02, -0.34) * r)
			sheet.draw_colored_polygon(p, c)
			sheet.draw_line(at + Vector2(-0.72, 0) * r, at + Vector2(0.0, 0) * r, c, r * 0.13, true)
			for n in 3:
				var d := Vector2.from_angle(-0.62 + 0.62 * n)
				sheet.draw_line(at + Vector2(-0.12, 0) * r + d * r * 0.62, at + Vector2(-0.12, 0) * r + d * r * 0.88, warm, r * 0.13, true)
		"cg":
			brolly(at + Vector2(0, -r * 0.02), r * 0.68, c, ink)
			sheet.draw_circle(at + Vector2(-0.34, 0.28) * r, r * 0.12, c, true, -1, true)
			sheet.draw_line(at + Vector2(-0.34, 0.36) * r, at + Vector2(-0.34, 0.62) * r, c, r * 0.16, true)
		"qm":
			for n in 6:
				sheet.draw_circle(at + Vector2.from_angle(TAU * n / 6.0 + (_t * 0.4 if strong >= 1.0 else 0.0)) * r * 0.40, r * 0.24, c, true, -1, true)
			sheet.draw_circle(at, r * 0.21, Color(Color("ffb648"), _show), true, -1, true)
		"em":
			for p: Vector3 in [Vector3(-0.28, -0.12, 0.22), Vector3(0.04, -0.26, 0.28), Vector3(0.32, -0.12, 0.21), Vector3(0.0, -0.06, 0.22)]:
				sheet.draw_circle(at + Vector2(p.x, p.y) * r, p.z * r, c, true, -1, true)
			for n in 3:
				_drop(at + Vector2(-0.30 + 0.30 * n, 0.42 + 0.08 * (n % 2)) * r, r * 0.09, c)
		"rm":  # a column out of the sky
			sheet.draw_colored_polygon([at + Vector2(-0.24, -0.76) * r, at + Vector2(0.24, -0.76) * r, at + Vector2(0.34, 0.36) * r, at + Vector2(-0.34, 0.36) * r], c)
			sheet.draw_colored_polygon([at + Vector2(-0.10, -0.76) * r, at + Vector2(0.10, -0.76) * r, at + Vector2(0.14, 0.36) * r, at + Vector2(-0.14, 0.36) * r], Color(Color("ffb648"), _show * strong))
			var p := PackedVector2Array()
			for j in 25:
				p.append(at + Vector2(0, 0.40) * r + Vector2.from_angle(TAU * j / 24.0) * Vector2(0.66, 0.24) * r)
			sheet.draw_polyline(p, c, r * 0.11, true)
		"cm":  # an edge with light round it
			_sword(at + Vector2(0, 0.06) * r, Vector2(0, -1), r * 0.62, c, Color(Color("ffb648"), _show * strong))
			for n in 5:
				var d := Vector2.from_angle(-PI * 0.5 + (n - 2) * 0.62)
				if n != 2:
					sheet.draw_line(at + d * r * 0.44, at + d * r * 0.68, Color(Color("ffd98a"), _show * strong), r * 0.11, true)
		"rmbm":  # an open hand's heart
			_heart(at + Vector2(0, 0.02) * r, r * 0.56, c)
			for d: Array in [[Vector2(0, -0.20), Vector2(0, 0.26)], [Vector2(-0.23, 0.03), Vector2(0.23, 0.03)]]:
				sheet.draw_line(at + (d[0] as Vector2) * r, at + (d[1] as Vector2) * r, Color(Color("3f9a55"), _show * strong), r * 0.15)
		"sm":
			for n in 3:
				var p := PackedVector2Array()
				for j in 9:
					p.append(at + Vector2(-0.58 + 0.13 * j + 0.10 * (n % 2), -0.34 + 0.34 * n + 0.09 * sin(j * 0.9 + n + _t * 2.0)) * r)
				sheet.draw_polyline(p, c, r * 0.12, true)
		_: unsigned[k + job] = true


## Who is about to strike from where he is not looking: a pink arrow on the edge, on that side.
func _behind() -> void:
	var cam := G.cam
	var list := []
	for f: Actor in G.game.foes:
		if not f.alive or cam.sees(f.middle()):
			continue
		if f is Foe and f.state in ["wind", "leap", "spit", "spin", "sow"]:
			list.append(f.global_position)
		elif f is Boss and f.state not in ["arrive", "sulk", "gone"]:
			list.append(f.global_position)
	for d: Array in G.game.drops:
		if not d[4] and not cam.sees(d[0]):
			list.append(d[0])
	for at: Vector3 in list:
		_arrow(at, Fx.DANGER, (30.0 + 5.0 * sin(_t * 16.0)) * _s)


## Points at something he cannot see.
func _arrow(at: Vector3, col: Color, r: float) -> Vector2:
	var d := G.hero.flat_to(at)
	var a := angle_difference(G.cam.yaw, atan2(-d.x, -d.z))
	var out := Vector2(-sin(a), -cos(a))
	var p := size * 0.5 + Vector2(out.x * size.x * 0.40, out.y * size.y * 0.36)
	if p.y > size.y - 290 * _s and (p.x > size.x - (428 + 104 * _small().size()) * _s or p.x < 460 * _s):
		p.y = size.y - 290 * _s  # over his skills and his hearts, not on them
	var side := Vector2(-out.y, out.x)
	sheet.draw_colored_polygon([p + out * r * 1.25, p + side * r * 1.15 - out * r * 0.55, p - out * r * 0.15, p - side * r * 1.15 - out * r * 0.55], Color(PAPER, 0.95 * _show))
	sheet.draw_colored_polygon([p + out * r * 0.98, p + side * r * 0.84 - out * r * 0.36, p - out * r * 0.06, p - side * r * 0.84 - out * r * 0.36], Color(col, _show))
	return p


## What each doll makes better, over it: the skill, the level it goes to, and what that adds.
func _doll_names() -> void:
	var last := -INF  # where the label before this one ends: they never lie on each other
	var row: Array = G.game.dolls.duplicate()
	row.sort_custom(func(a: Array, b: Array) -> bool: return _on_glass(a[1]).x < _on_glass(b[1]).x)
	for c: Array in row:
		if c[3] < 0.7:
			continue
		var p := _on_glass(c[1] + Vector3(0, 2.25, 0))
		if p.x < -999.0:
			continue
		var a := smoothstep(0.7, 1.1, c[3]) * _show
		var k: Dictionary = G.hero.about[c[2]]
		var to: int = G.hero.lv(c[2]) + 1
		var lines := _wrap(k.levels[to - 1], 18, 210.0)
		p.y -= (54 + 23 * lines.size()) * _s
		p.x = maxf(p.x, last + 134 * _s)
		last = p.x + 122 * _s
		var box := Rect2(p + Vector2(-122, 6) * _s, Vector2(244, 50 + 23 * lines.size()) * _s)
		_slab(box, Color(INK, 0.82 * a))
		_key_from(p + Vector2(-112, 32) * _s, key_of(c[2]), 17)
		text(p + Vector2(18, 39) * _s, "%s %s" % [k.name, Skills.ROMAN[to]], 21, Color((k.col as Color).lightened(0.2), a), 1)
		for i in lines.size():
			text(p + Vector2(0, 65 + 23 * i) * _s, lines[i], 18, Color(PAPER, a), 1)


func _wrap(line: String, px: float, wide: float) -> Array:
	var out := [""]
	for w: String in line.split(" "):
		var try_: String = (out[-1] + " " + w).strip_edges()
		if out[-1] != "" and font.get_string_size(try_, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x > wide:
			out.append(w)
		else:
			out[-1] = try_
	return out


func _drop(at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array([at + Vector2(0, -r * 1.7)])
	for k in 11:
		var a := -0.35 + (PI + 0.7) * k / 10.0
		p.append(at + Vector2(cos(a), sin(a)) * r)
	sheet.draw_colored_polygon(p, col)


func _boss() -> void:
	var b: Boss = G.game.boss
	if not is_instance_valid(b) or b.state == "arrive":
		_boss_hp = 0.0
		return
	_boss_hp = move_toward(_boss_hp, b.hp / b.max_hp, get_process_delta_time() * 0.8)
	var w := 560.0 * _s
	var o := Vector2(size.x * 0.5 - w * 0.5 + 24 * _s, 44 * _s)
	_bar(Rect2(o, Vector2(w, 15 * _s)), _boss_hp, Color("7f9cc4").lerp(Color("ffcf4a"), 0.75 if b.second else 0.0))
	for k in range(1, 4):
		sheet.draw_line(o + Vector2(w * k / 4.0, 0), o + Vector2(w * k / 4.0 - 4 * _s, 15 * _s), Color(PAPER, 0.7 * _show), 2 * _s)
	_bar(Rect2(o + Vector2(0, 24 * _s), Vector2(w * 0.72, 8 * _s)), b.temper / 100.0, Color("ff8a5a") if b.state != "sulk" else Color("9fe0ff"))
	# his face
	var c := o + Vector2(-38, 14) * _s
	var r := 30.0 * _s
	sheet.draw_colored_polygon([c + Vector2(0, -r * 1.25), c + Vector2(r * 1.25, 0), c + Vector2(0, r * 1.25), c + Vector2(-r * 1.25, 0)], Color(PAPER, _show))
	sheet.draw_colored_polygon([c + Vector2(0, -r * 1.08), c + Vector2(r * 1.08, 0), c + Vector2(0, r * 1.08), c + Vector2(-r * 1.08, 0)], Color(INK, _show))
	for p: Vector3 in [Vector3(0, -0.10, 0.42), Vector3(-0.38, 0.05, 0.28), Vector3(0.38, 0.05, 0.28), Vector3(0, 0.12, 0.34)]:
		sheet.draw_circle(c + Vector2(p.x, p.y) * r, p.z * r, Color(PAPER, _show), true, -1, true)
	for s: float in [-1.0, 1.0]:
		sheet.draw_line(c + Vector2(0.08 * s, -0.04) * r, c + Vector2(0.34 * s, -0.22) * r, Color(INK, _show), r * 0.10, true)
		sheet.draw_circle(c + Vector2(0.20 * s, 0.02) * r, r * 0.075, Color(INK, _show), true, -1, true)
	sheet.draw_arc(c + Vector2(0, 0.32) * r, r * 0.14, PI, TAU, 8, Color(INK, _show), r * 0.08, true)
	text(o + Vector2(w * 0.74, 36 * _s), "Gorogoro" if b.state != "sulk" else "He sulks!", 20, Color(PAPER, _show), 0, 6)


# ---------------------------------------------------------------- in the city and the fields
## Names over those who are near, a gold umbrella over whoever has something to say to him, and which way to go.
func _people() -> void:
	var sc: School = G.game.school
	if G.game.state != "roam" and not sc.here():
		return
	var r: Roam = G.game.roam
	var near: Dictionary = sc.near if sc.here() else r.near
	var aim: Vector3 = sc.aim if sc.here() else r.aim
	var going: bool = not r.going.is_empty() or not sc.veil.is_empty()
	var gold := Color(Roam.GOLD, _show)
	for f: Folk in G.world.folk:
		if not f.visible:
			continue
		var d := G.hero.flat_to(f.global_position).length()
		var wanted: bool = f.id == r.tale.who() if not sc.here() else sc.at_step("haru") or sc.at_step("again")
		if d > (60.0 if wanted else 9.0):
			continue
		var p := _on_glass(f.global_position + Vector3(0, f.tall() + 0.35, 0))
		if p.x < -999.0:
			continue
		var a := (1.0 - smoothstep(7.0, 9.0, d)) * _show
		if near.get("who") == f:
			_key_line(Vector2(clampf(p.x, 190 * _s, size.x - 190 * _s), maxf(p.y - 12 * _s, (150 if not sc.here() else 210) * _s)), near.line)
			p.y -= 42 * _s
		elif a > 0.01:
			text(p, f.about.name, 22, Color(PAPER, a), 1, 7)
			p.y -= 26 * _s
		if wanted:
			var q := p - Vector2(0, (16 + 5 * sin(_t * 3.4)) * _s)
			brolly(q, 25 * _s, Color(PAPER, _show), Color(INK, 0.7 * _show))
			brolly(q, 21 * _s, gold, Color(INK, 0.7 * _show))
	if aim != Vector3.INF and not going and G.game.dolls.is_empty() and G.game.awake() == 0:
		var far := G.hero.flat_to(aim).length()
		var called: String = r.aim_name if not sc.here() else ""
		if not G.cam.sees(aim + Vector3(0, 1.2, 0)):
			var p := _arrow(aim, Roam.GOLD, 24.0 * _s)
			text(p + Vector2(0, 46) * _s, "%s  %d m" % [called, far] if called else "%d m" % far, 18, Color(PAPER, _show), 1, 6)
		elif far > 9.0 and called:
			var p := _on_glass(aim + Vector3(0, 3.6, 0))
			if p.x > -999.0:
				text(p, "%s  %d m" % [called, far], 20, Color(1, 0.95, 0.78, _show), 1, 7)
	if near.has("line") and not near.has("who") and not going:
		_key_line(Vector2(size.x * 0.5, size.y * 0.76), near.line)


## What the F key does here.
func _key_line(at: Vector2, line: String) -> void:
	var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23 * _s)).x
	var o := at - Vector2(w * 0.5 + 26 * _s, 0)
	_slab(Rect2(o + Vector2(-24, -25) * _s, Vector2(w + 100 * _s, 50 * _s)), Color(INK, 0.86 * _show))
	key_sign(o + Vector2(18, 0) * _s, "F", 22)
	text(o + Vector2(50, 9) * _s, line, 23, Color(PAPER, _show))


## One line at the edge of the picture: what is next. There is no book to open.
func _goal() -> void:
	var r: Roam = G.game.roam
	if G.game.state != "roam" or _glyph_taught():
		return
	if r.tale.over() and r.fresh_goal > 9.0:
		return
	var head: String = "Parasol is in good hands" if r.tale.over() else r.tale.mission().name
	var line: String = "The Drum Stone is still there, and the storms get bigger" if r.tale.over() else r.tale.goal()
	if r.tale.need() > 1:
		line += "   %d of %d" % [r.tale.have(), r.tale.need()]
	var place: String = r.tale.step().get("where", "city")
	var via: String = "" if r.tale.over() or place == G.world.id or r.aim_name == "" else "Through the gate to " + r.aim_name.trim_prefix("The ").replace("Grove", "the Grove")
	var new_ := 1.0 - smoothstep(4.0, 6.0, r.fresh_goal)
	var o := Vector2(46, 46) * _s
	var wide := maxf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * _s)).x, 220 * _s)
	_slab(Rect2(o + Vector2(-22, -26) * _s, Vector2(wide + 96 * _s, (84.0 if via else 62.0) * _s)), Color(INK.lerp(Color("7a5410"), new_ * (0.5 + 0.5 * sin(_t * 5.0))), 0.68 * _show))
	brolly(o + Vector2(12, 8) * _s, 19 * _s, Color(Roam.GOLD, _show), Color(INK, 0.7 * _show))
	text(o + Vector2(46, 0) * _s, head, 18, Color(Roam.GOLD, _show))
	rich(o + Vector2(46, 25) * _s, line, 21, Color(PAPER, _show))
	if via:
		text(o + Vector2(46, 48) * _s, via, 18, Color(PAPER, 0.75 * _show))


## Somebody says something: their name, their words as they come, and the key that goes on.
func _talk() -> void:
	var a := _talk_a
	var w := 1060.0 * _s
	var o := Vector2(size.x * 0.5 - w * 0.5, size.y - (226 - 24 * (1.0 - a)) * _s)
	sheet.draw_polygon([o + Vector2(18, 0) * _s, o + Vector2(w, 0), o + Vector2(w - 18 * _s, 178 * _s), o + Vector2(0, 178 * _s)], [Color(INK, 0.90 * a)])
	var who: Dictionary = _said.who
	var nw := font.get_string_size(who.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(27 * _s)).x
	_slab(Rect2(o + Vector2(36, -26) * _s, Vector2(nw + 56 * _s, 50 * _s)), Color((who.col as Color).darkened(0.25), a))
	text(o + Vector2(64, 9) * _s, who.name, 27, Color(PAPER, a))
	text(o + Vector2(64, 9) * _s + Vector2(nw + 46 * _s, 6 * _s), who.what, 19, Color(1.0, 0.91, 0.72, a))
	var left: int = int(_said.t * 42.0)
	var lines := _wrap(_said.line, 28, 930.0)
	for i in lines.size():
		rich(o + Vector2(64, 68 + 38 * i) * _s, String(lines[i]).left(maxi(left, 0)), 28, Color(PAPER, a))
		left -= String(lines[i]).length() + 1
	if left >= 0:
		var c := o + Vector2(w - 150 * _s, 148 * _s)
		_show = a  # the key is drawn with it
		key_sign(c, "F", 20)
		_show = 0.0
		text(c + Vector2(26, 7) * _s, "Bye" if _said.last else "Go on", 20, Color(PAPER, a))


## Between two places: a great canopy opens over the picture and folds away again.
func _canopy(k: float) -> void:
	var o := size * 0.5
	var r := k * size.length() * 0.62
	var turn := _t * 0.35 + k * 0.6
	for g in 10:
		var p := PackedVector2Array([o])
		for i in 9:
			var a := turn + TAU * (g + i / 8.0) / 10.0
			p.append(o + Vector2(cos(a), sin(a)) * r * (1.0 - 0.10 * sin(PI * i / 8.0)))
		sheet.draw_colored_polygon(p, Color("e8432f") if g % 2 else Color("fff2dc"))
	for g in 10:
		var a := turn + TAU * g / 10.0
		sheet.draw_line(o, o + Vector2(cos(a), sin(a)) * r, Color("8a2a20"), 4 * _s, true)
	sheet.draw_circle(o, minf(r * 0.08, 46 * _s), Color("ffcf4a"), true, -1, true)


## Old Tatters has a bar of its own, like Gorogoro.
func _giant() -> void:
	for f: Actor in G.game.foes:
		if f is Foe and f.kind == "tatters" and f.alive and not f.idle:
			_giant_hp = move_toward(_giant_hp, f.hp / f.max_hp, get_process_delta_time() * 0.8)
			var w := 520.0 * _s
			var o := Vector2(size.x * 0.5 - w * 0.5, 44 * _s)
			_bar(Rect2(o, Vector2(w, 15 * _s)), _giant_hp, Color("d8944a"))
			for at: float in f._shed_at:
				sheet.draw_line(o + Vector2(w * at, 0), o + Vector2(w * at - 4 * _s, 15 * _s), Color(PAPER, 0.8 * _show), 3 * _s)
			text(o + Vector2(w * 0.5, 44 * _s), f.about.name, 22, Color(PAPER, _show), 1, 7)
			return
	_giant_hp = 0.0


func _on_glass(at: Vector3) -> Vector2:
	var eye := G.cam.eye
	if eye.is_position_behind(at):
		return Vector2(-9999, 0)
	return eye.unproject_position(at) / get_viewport_rect().size * size


func _words_in_the_air() -> void:
	for w: Array in _words:
		var p := _on_glass(w[0])
		if p.x < -999.0:
			continue
		var k: float = w[4] / w[5]
		var grow := 1.0 + 0.7 * maxf(0.0, 1.0 - w[4] * 9.0)
		p += (w[6] as Vector2) * _s * (1.0 - pow(1.0 - k, 2.0))
		# always the same letters, drawn larger or smaller: a new size would have every letter made anew
		sheet.draw_set_transform(p, 0.0, Vector2.ONE * w[3] * grow * 0.75)
		text(Vector2.ZERO, w[1], 53.0, Color(w[2], (1.0 - smoothstep(0.6, 1.0, k)) * _show), 1, 12.0)
	sheet.draw_set_transform(Vector2.ZERO)


## The scrap that comes up out of the chest: the same patch that is sewn on later.
func _out_of_the_chest() -> void:
	var c: Chest = G.game.roam.chest
	if not is_instance_valid(c) or c.scrap_big <= 0.0:
		return
	var p := _on_glass(c.scrap_at)
	if p.x > -999.0:
		scrap(c.word, p, 62.0 * c.scrap_big * _s, false)


## The little one's hearts, over it, all the time: the fight is about them.
func _ward() -> void:
	var w: Ward = G.game.ward
	if not is_instance_valid(w) or not w.alive:
		return
	var p := _on_glass(w.global_position + Vector3(0, w.tall + 0.75, 0))
	if p.x < -999.0:
		return
	var low: float = 1.0 + (0.12 * sin(_t * 9.0) if w.hp <= 1.5 else 0.0)
	text(p - Vector2(0, 20 * _s), "The little one", 18, Color(PAPER, _show), 1, 6)
	for k in int(Ward.MOST):
		var at := p + Vector2((k - (Ward.MOST - 1.0) * 0.5) * 27, 0) * _s
		var full := clampf(w.hp - k, 0.0, 1.0)
		_heart(at, 14.0 * _s, Color(PAPER, 0.95 * _show))
		_heart(at, 11.0 * _s, Color(INK, 0.85 * _show))
		if full > 0.05:
			_heart(at, 11.0 * _s * low, Color(Color("ff6a9a"), _show), full if full < 0.98 else 1.0)
	if not G.cam.sees(w.middle()):
		_arrow(w.global_position, Color("ff8ab0"), 22.0 * _s)


func _foe_bars() -> void:
	_giant()
	_ward()
	for f: Actor in G.game.foes:
		if f is Boss or f is Foe and f.kind == "tatters" or not f.alive or f.hp >= f.max_hp:
			continue
		var p := _on_glass(f.global_position + Vector3(0, f.tall + 0.45, 0))
		if p.x < -999.0:
			continue
		var w := (54.0 if not f.heavy else 96.0) * _s
		var r := Rect2(p - Vector2(w * 0.5, 0), Vector2(w, 6 * _s))
		sheet.draw_rect(r.grow(2 * _s), Color(PAPER, 0.85 * _show))
		sheet.draw_rect(r, Color(INK, 0.85 * _show))
		sheet.draw_rect(Rect2(r.position, Vector2(w * f.hp / f.max_hp, r.size.y)), Color(BLUE if f.soaked > 0.0 else RED, _show))
	var t_: Actor = G.hero.locked if is_instance_valid(G.hero.locked) else null
	if t_ and t_.alive:
		var p := _on_glass(t_.middle())
		sheet.draw_arc(p, 22 * _s, _t, _t + TAU * 0.8, 24, Color(PAPER, 0.9 * _show), 3 * _s, true)
	# the Shrine Maiden: who Mending Touch would reach
	var maid := G.hero.job as ShrineMaiden
	if maid != null and is_instance_valid(maid._ally) and maid._ally.alive:
		var p := _on_glass(maid._ally.middle())
		if p.x > -999.0:
			var ready_: bool = G.hero.cool.rmb <= 0.0
			var c := Color(Color("7fe08c"), (0.95 if ready_ else 0.4) * _show)
			for n in 4:
				var a := PI * 0.25 + PI * 0.5 * n
				sheet.draw_arc(p, 34 * _s, a - 0.42, a + 0.42, 10, Color(INK, 0.55 * c.a), 7 * _s, true)
				sheet.draw_arc(p, 34 * _s, a - 0.42, a + 0.42, 10, c, 4 * _s, true)


## Words to read only when there is time to read them: in the lesson and between two waves.
func _hints() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	if g.state == "lesson" and g.step_ < g.lesson.size():
		if g.step_t >= 0.0:
			var l: Array = g.lesson[g.step_]
			_lesson(l[1], l[2], g.step_done >= 0.0, g.step_, g.lesson.size())
			text(Vector2(size.x * 0.5, size.y - 30 * _s), "Enter: skip the lesson", 17, Color(PAPER, 0.8 * _show), 1, 5)
	elif g.school.here():
		_school(g.school)
	elif _glyph_taught():
		_glyph_lesson(g.roam.tale)
	elif g.state == "yard":
		if g.t > 4.4:
			_note("1 2 3 4: the level of every skill. Esc: another class, or leave", 46 * _s, 20)
	elif not g.dolls.is_empty():
		_note("Make one of your skills better. Walk into its doll", size.y * 0.20, 27)
		var doll: Vector3 = g.dolls[g.dolls.size() / 2][1]
		if not g.dolls.any(func(c: Array) -> bool: return G.cam.sees(c[1] + Vector3(0, 1, 0))):
			_arrow(doll, Roam.GOLD, 24.0 * _s)
		if g.state == "choose" and g.t > 6.0 and G.world.sleepers.size() > 0 and fposmod(g.t, 14.0) > 7.0:
			_note("An umbrella sleeps in each light beyond the edge. Off a roof, hold Space and glide there", size.y - 196 * _s, 21)
	if _line_t < 3.6:
		var a := smoothstep(0.0, 0.3, _line_t) * (1.0 - smoothstep(3.0, 3.6, _line_t)) * _show
		# below the big words while those are up
		text(Vector2(size.x * 0.5, size.y * 0.26 + (64 * _s if not _banner.is_empty() else 0.0)), _line, 30, Color(PAPER, a), 1, 8)
	if h.combo >= 5:
		var k := clampf(h.combo_until - h.age, 0.0, 1.0)
		text(Vector2(size.x - 46 * _s, size.y * 0.36), str(h.combo), 58, Color(1, 0.96, 0.86, k * _show), 2, 9)
		text(Vector2(size.x - 46 * _s, size.y * 0.36 + 28 * _s), "in a row", 20, Color(1, 0.96, 0.86, k * _show), 2, 6)


func _note(line: String, y: float, px: float) -> void:
	var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * _s)).x
	_slab(Rect2(size.x * 0.5 - w * 0.5 - 26 * _s, y - px * 1.28 * _s, w + 52 * _s, px * 1.9 * _s), Color(INK, 0.62 * _show))
	text(Vector2(size.x * 0.5, y), line, px, Color(PAPER, _show), 1)


func _glyph_taught() -> bool:
	var r: Roam = G.game.roam
	return G.game.state == "roam" and r.going.is_empty() and (r.tale.is_at("sew") and r.fresh_goal > 2.2 or r.tale.is_at("use") and G.world.id != "city")


## The glyph's own short lesson: sew it in, then see three times what it does.
func _glyph_lesson(t: Tale) -> void:
	var sewn: String = G.game.book().glyph
	if sewn == "":
		_lesson("G", "Sew the glyph into your umbrella" if Glyphs.may() else "Get clear of them first. Then sew the glyph in", false, 0, 2)
		return
	var key: String = {"duelist": "left", "guardian": "right", "maiden": "left"}[G.hero.id]
	_lesson(key, Glyphs.ALL[sewn].use[G.hero.id], false, 1, 2, t.have() if t.is_at("use") else 0, t.need() if t.is_at("use") else 3)


## On the Umbrella Stand: the lesson he is at, or what his trial fight is about.
func _school(sc: School) -> void:
	if sc.trial == "":
		var l := sc.lesson()
		_lesson(l[1], l[2], sc.done >= 0.0, sc.step_, School.STEPS.size(), sc.have, sc.need())
		if sc.may_skip():
			text(Vector2(size.x * 0.5, size.y - 30 * _s), "Enter: skip the lessons", 17, Color(PAPER, 0.8 * _show), 1, 5)
		return
	var hints: Array = sc.fight().hints
	if sc.hint < hints.size() and sc.wave > 0:
		var l: Array = hints[sc.hint]
		_lesson(l[1], l[2], sc.hint_done >= 0.0, sc.hint, hints.size())
	var o := Vector2(46, 46) * _s
	var line := "%d of %d down" % [sc.down(), sc.all_of_them()]
	_slab(Rect2(o + Vector2(-22, -26) * _s, Vector2(300, 90) * _s), Color(INK, 0.68 * _show))
	brolly(o + Vector2(12, 8) * _s, 19 * _s, Color(G.hero.about.col, _show), Color(INK, 0.7 * _show))
	text(o + Vector2(46, 0) * _s, sc.fight().name, 18, Color((G.hero.about.col as Color).lightened(0.3), _show))
	rich(o + Vector2(46, 27) * _s, sc.feat(), 25, Color(PAPER, _show))
	text(o + Vector2(46, 51) * _s, line, 18, Color(PAPER, 0.75 * _show))


## A lesson: the key, what to do with it, how often he has done it, and how far he has come.
func _lesson(the_key: String, line: String, done: bool, at_: int, of: int, have := 0, need := 1) -> void:
	var l := [the_key, line]
	var y := 92 * _s
	var px := 28.0
	var w := font.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * _s)).x
	var key := 46.0 * _s if l[0] in ["left", "right"] else font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * _s)).x + 24 * _s
	var count := 0.0 if need < 2 else (30.0 * _s * need + 18 * _s if need < 7 else 120.0 * _s)
	var all := w + key + 24 * _s + count
	var x := size.x * 0.5 - all * 0.5
	_slab(Rect2(x - 40 * _s, y - 44 * _s, all + 80 * _s, 88 * _s), Color(INK if not done else Color("2f7a4a"), 0.80 * _show))
	sheet.draw_set_transform(Vector2(x + key * 0.5, y), 0.0, Vector2.ONE * (1.0 + (0.10 * sin(_t * 5.0) if not done else 0.0)))
	key_sign(Vector2.ZERO, l[0], 26.0)
	sheet.draw_set_transform(Vector2.ZERO)
	rich(Vector2(x + key + 24 * _s, y + 10 * _s), l[1] if not done else "Yes!", px, Color(PAPER, _show))
	if need >= 7:
		text(Vector2(x + all - count + 26 * _s, y + 10 * _s), "%d of %d" % [have, need], 24, Color(Roam.GOLD, _show))
	elif count > 0.0:  # one small umbrella for each time: it opens when he has done it
		for k in need:
			var on := k < have
			brolly(Vector2(x + all - count + (34 + 30 * k) * _s, y + (4 if on else 0) * _s), 12 * _s, Color(Roam.GOLD, _show) if on else Color(PAPER, 0.45 * _show), Color(INK, 0.6 * _show), not on)
	for k in of:
		var at := Vector2(size.x * 0.5 + (k - (of - 1) * 0.5) * 24 * _s, y + 62 * _s)
		sheet.draw_circle(at, 8 * _s, Color(PAPER, 0.9 * _show), true, -1, true)
		sheet.draw_circle(at, 6 * _s, Color(Color("4cc27a") if k < at_ or k == at_ and done else INK, _show), true, -1, true)


## How the storm went: five open umbrellas to win, each for something he can aim at.
func _won() -> void:
	_veil(0.50)
	var r: Dictionary = G.game.result
	var o := Vector2(size.x * 0.5, size.y * 0.15)
	text(o, "The sun is out", 60, PAPER, 1, 14)
	if r.has("met"):
		for k in Game.GOALS.size():
			var on: bool = r.met[Game.GOALS[k][0]]
			var at := o + Vector2((k - 2) * 190, 92) * _s
			brolly(at, 44 * _s, Color("ffc23a") if on else Color(1, 1, 1, 0.38), Color(INK, 0.6), not on)
			var lines := _wrap(Game.GOALS[k][1] if Game.GOALS[k][0] != "own" else G.hero.about.goal[2], 19, 165.0)
			for i in lines.size():
				text(at + Vector2(0, 74 + 23 * i) * _s, lines[i], 19, PAPER if on else Color(PAPER, 0.62), 1, 5)
		var facts := "%d:%02d fighting     hearts lost: %s     %s: %d     %d in a row     %d%% in flower" % [int(r.time) / 60, int(r.time) % 60, str(snappedf(r.lost, 0.5)).trim_suffix(".0"), String(G.hero.about.goal[2]).trim_prefix(str(G.hero.about.goal[1]) + " "), r.own, r.best, int(100 * r.bloom)]
		text(o + Vector2(0, 250) * _s, facts, 21, Color("ffe9b8"), 1, 6)
		if r.before > 0:
			text(o + Vector2(0, 282) * _s, "A new best: %d of 5" % r.goals if r.goals > r.before else "Best so far: %d of 5" % r.before, 20, PAPER, 1, 5)
	var list := [["next", "Call the next storm"], ["same", "This storm once more"], ["stroll", "Stay a while in the flowers"], ["city", "Home to Parasol"], ["title", "Back to the title"]]
	for k in list.size():
		_button(list[k][0], list[k][1], o + Vector2(-190, 312 + 58 * k) * _s)


## Something new begins: what still stands in the middle goes.
func no_more_big_words() -> void:
	if not _banner.is_empty():
		_banner.t = maxf(_banner.t, 3.6)


func _big_words() -> void:
	var k: float = _banner.t
	var a := smoothstep(0.0, 0.35, k) * (1.0 - smoothstep(3.4, 4.2, k))
	var y := size.y * (0.22 if G.game.state not in ["lesson", "school"] else 0.36)
	if G.game.state == "roam" or open == "vow":
		y = size.y * 0.17
	var push := (1.0 - smoothstep(0.0, 0.4, k)) * 40.0 * _s
	text(Vector2(size.x * 0.5 - push, y), _banner.a, 66, Color(_banner.c, a), 1, 14)
	text(Vector2(size.x * 0.5 + push, y + 42 * _s), _banner.b, 25, Color(PAPER, a), 1, 8)


# ---------------------------------------------------------------- pages
func _button(id: String, label: String, at: Vector2, w := 380.0, col := Color(0, 0, 0, 0)) -> void:
	var r := Rect2(at, Vector2(w, 50) * _s)
	var on := _over == id
	if col.a > 0.0:  # one that matters has a colour of its own
		_slab(r.grow(2.5 * _s), Color(PAPER, 0.9 if on else 0.35))
		_slab(r, col.lightened(0.12) if on else col)
	else:
		_slab(r, Color(RED if on else INK, 0.95 if on else 0.72))
	text(r.position + Vector2(28, 33) * _s, label, 24, PAPER)
	_buttons.append([r, id])


func _veil(a := 0.42) -> void:
	sheet.draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.12, 0.20, a))


func _title() -> void:
	var o := Vector2(96, 0) * _s + Vector2(0, size.y * 0.25)
	sheet.draw_polygon([Vector2.ZERO, Vector2(size.x * 0.46, 0), Vector2(size.x * 0.46, size.y), Vector2(0, size.y)], [Color(0.05, 0.12, 0.24, 0.50), Color(0.05, 0.12, 0.24, 0.0), Color(0.05, 0.12, 0.24, 0.0), Color(0.05, 0.12, 0.24, 0.60)])
	var tall := 232.0 * _s
	sheet.draw_texture_rect(_logo, Rect2(o + Vector2(-46 * _s, -tall * 0.86), Vector2(tall * _logo.get_width() / _logo.get_height(), tall)), false)
	text(o + Vector2(6, 40) * _s, "Three heroes, one bad-tempered thunderstorm", 23, Color("ffe9b8"), 0, 7)
	var n := int(G.game.book().storm)
	var list := [["play", "Into Parasol"], ["rain", "Straight into the storm" if n <= 1 else "Straight into storm %d" % n], ["yard", "Practice ground"], ["lessons", "Lessons and trial fights"], ["skills", "Skills"], ["keys", "How to play"], ["settings", "Settings"], ["quit", "Leave"]]
	if n > 1:
		list.insert(2, ["first", "From the first storm"])
	if not G.saved.stand:  # nobody yet: he begins with a plain umbrella, and chooses later
		list = [["play", "Begin"], ["keys", "How to play"], ["settings", "Settings"], ["quit", "Leave"]]
	for k in list.size():
		_button(list[k][0], list[k][1], o + Vector2(0, 76 + 58 * k) * _s, 340)
	if not G.saved.stand:
		var q := Vector2(size.x - 1010 * _s, size.y - 130 * _s)
		_slab(Rect2(q, Vector2(960, 98) * _s), Color(INK, 0.80))
		text(q + Vector2(34, 40) * _s, "Everybody starts with one plain umbrella.", 23, PAPER)
		text(q + Vector2(34, 72) * _s, "Which of these three you become, you find out by trying.", 20, Color("ffe08a"))
		return
	_show = 1.0  # the signs below are drawn with it
	for i in Skills.ORDER.size():
		var id: String = Skills.ORDER[i]
		var h: Hero = G.game.trio[id]
		var on := h == G.hero
		var foot := _on_glass(h.global_position + Vector3(0, -0.10, 0))
		var head := _on_glass(h.global_position + Vector3(0, h.tall * 1.15, 0))
		var w := (foot.y - head.y) * 0.34
		var box := Rect2(foot.x - w, head.y, w * 2.0, foot.y - head.y + 60 * _s)
		var half := 46.0 + font.get_string_size(h.about.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5
		var label := Rect2(Vector2(foot.x - half * _s, minf(foot.y + 10 * _s, size.y - 232 * _s)), Vector2(half * 2.0, 44) * _s)
		_slab(label, Color((h.about.col as Color).darkened(0.35), 0.95) if on else Color(INK, 0.85 if _over == "job:" + id else 0.62))
		key_sign(label.position + Vector2(30, 22) * _s, str(i + 1), 17)
		text(label.position + Vector2(half + 12, 31) * _s, h.about.name, 24, PAPER, 1)
		_buttons.append([box, "job:" + id])
	# who he is
	var a: Dictionary = G.hero.about
	var c := Vector2(size.x - 1160 * _s, size.y - 178 * _s)
	_slab(Rect2(c, Vector2(1110, 146) * _s), Color(INK, 0.80))
	text(c + Vector2(34, 36) * _s, a.line, 23, PAPER)
	text(c + Vector2(34, 66) * _s, a.rule, 20, Color("ffe08a"))
	var keys := Skills.grows(G.hero.id)
	for i in keys.size():
		var k: String = keys[i]
		var at := c + Vector2(62 + 1060.0 / keys.size() * i, 108) * _s
		sheet.draw_circle(at, 24 * _s, PAPER, true, -1, true)
		sheet.draw_circle(at, 21 * _s, INK.lerp(a[k].col, 0.45), true, -1, true)
		icon(k, G.hero.id, at, 21 * _s)
		var kw := _key_from(at + Vector2(32, -13) * _s, key_of(k), 14)
		text(at + Vector2(38, -7) * _s + Vector2(kw, 0), a[k].name, 18, PAPER)
		_levels(at + Vector2(56, 14) * _s, G.hero.lv(k), a[k].col, 0.95)
	_show = 0.0


## The card of the umbrella he stands before: who he would be with it. He sees himself beside it.
func _card() -> void:
	var id: String = G.game.school.card
	if id == "":
		return
	_show = 1.0
	var a: Dictionary = Skills.JOBS[id]
	var col: Color = a.col
	var keys := Skills.grows(id)
	var more := 60.0 * (keys.size() - 4)
	var o := Vector2(size.x - 850 * _s, size.y * 0.5 - (378 + more * 0.5) * _s)
	sheet.draw_polygon([Vector2(size.x * 0.30, 0), Vector2(size.x, 0), size, Vector2(size.x * 0.30, size.y)], [Color(0.05, 0.10, 0.18, 0.0), Color(0.05, 0.10, 0.18, 0.62), Color(0.05, 0.10, 0.18, 0.62), Color(0.05, 0.10, 0.18, 0.0)])
	for i in 3:
		var who: String = Skills.ORDER[i]
		var r := Rect2(o + Vector2(258 * i, 0) * _s, Vector2(246, 46) * _s)
		_slab(r, Color((Skills.JOBS[who].col as Color).darkened(0.35), 0.95) if who == id else Color(PAPER, 0.30 if _over == "look:" + who else 0.16))
		key_sign(r.position + Vector2(30, 23) * _s, str(i + 1), 16)
		text(r.position + Vector2(52, 32) * _s, Skills.JOBS[who].name, 21, PAPER)
		if G.saved.tried.has(who):
			brolly(r.position + Vector2(214, 28) * _s, 13 * _s, Color(Roam.GOLD), Color(INK, 0.6))
		_buttons.append([r, "look:" + who])
	var p := o + Vector2(0, 62) * _s
	sheet.draw_polygon([p + Vector2(16, 0) * _s, p + Vector2(776, 0) * _s, p + Vector2(760, 588 + more) * _s, p + Vector2(0, 588 + more) * _s], [Color(INK, 0.90)])
	text(p + Vector2(44, 70) * _s, a.name, 52, PAPER, 0, 10)
	# what kind of class it is, on a tag of its own
	var tag: String = a.type
	var nw := font.get_string_size(a.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(52 * _s)).x
	var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * _s)).x
	_slab(Rect2(p + Vector2(74, 34) * _s + Vector2(nw, 0), Vector2(tw + 44 * _s, 40 * _s)), col.darkened(0.15))
	text(p + Vector2(96, 63) * _s + Vector2(nw, 0), tag, 24, PAPER, 0, 4)
	text(p + Vector2(44, 108) * _s, String(a.does).left(1).to_upper() + String(a.does).substr(1) + ".", 24, col.lightened(0.35))
	rich(p + Vector2(44, 142) * _s, a.rule, 21, Color("ffe9b8"))
	for i in 2:
		var what: Array = _hand(a, i)
		var y := 190 + 36 * i
		key_sign(p + Vector2(60, y - 7) * _s, ["left", "right"][i], 17)
		var said: String = "%s. %s" % what
		rich(p + Vector2(92, y) * _s, said, minf(19.0, 19.0 * 640 * _s / font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * _s)).x), PAPER)
	for i in keys.size():
		var k: String = keys[i]
		var at := p + Vector2(74, 282 + 60 * i) * _s
		sheet.draw_circle(at, 25 * _s, PAPER, true, -1, true)
		sheet.draw_circle(at, 22 * _s, INK.lerp(a[k].col, 0.45), true, -1, true)
		icon(k, id, at, 22 * _s)
		var kw := _key_from(at + Vector2(38, 0) * _s, key_of(k), 17)
		text(at + Vector2(48, 8) * _s + Vector2(kw, 0), a[k].name, 22, PAPER)
		var lines := _wrap(a[k].levels[0], 18, 400.0)
		for j in lines.size():
			rich(at + Vector2(262, (7 if lines.size() == 1 else -3) + 22 * j) * _s, lines[j], 18, Color(PAPER, 0.86))
	var tried: bool = G.saved.tried.has(id)
	_button("try", "Fight it again" if tried else "Try a fight with it", p + Vector2(36, 518 + more) * _s, 280, Color("2f6fb0") if not tried else Color("41566e"))
	_button("take", "Take these two" if id == "duelist" else "Take this one", p + Vector2(336, 518 + more) * _s, 240, Color("c98a1e") if tried else Color("41566e"))
	_button("step", "Not yet", p + Vector2(596, 518 + more) * _s, 140, Color("41566e"))
	text(p + Vector2(380, 622 + more) * _s, "You can come back here for the others whenever you like. Each keeps its own story" if tried else "A fight takes about a minute, and nothing of it is kept", 18, Color(PAPER, 0.9), 1, 5)
	_show = 0.0


## What the two hands do: [name, words]. The right one guards, or has a skill of its own.
static func _hand(a: Dictionary, i: int) -> Array:
	return a.cut if i == 0 else (a.cover if a.has("cover") else [a.rmb.name, a.rmb.text])


## Everything a class can do, and what each level adds.
func _skill_page() -> void:
	_veil(0.80)
	_show = 1.0
	var a: Dictionary = G.hero.about
	var o := Vector2(size.x * 0.5 - 740 * _s, 74 * _s)
	var may: bool = _back == "title"  # in a storm he is who he is
	if may:
		for i in 3:
			var id: String = Skills.ORDER[i]
			var r := Rect2(o + Vector2(930 + 186 * i, -40) * _s, Vector2(176, 44) * _s)
			_slab(r, Color((Skills.JOBS[id].col as Color).darkened(0.35), 0.95) if id == G.hero.id else Color(PAPER, 0.28 if _over == "job:" + id else 0.14))
			text(r.position + Vector2(88, 31) * _s, Skills.JOBS[id].name, 21, PAPER, 1)
			_buttons.append([r, "job:" + id])
	text(o, a.name, 54, PAPER, 0, 12)
	text(o + Vector2(0, 40) * _s, a.line, 22, Color("ffe9b8"))
	text(o + Vector2(0, 72) * _s, a.rule, 22, Color(a.col).lightened(0.25))
	for i in 2:
		var what: Array = _hand(a, i)
		var y := 108 + 31 * i
		key_sign(o + Vector2(14, y - 7) * _s, ["left", "right"][i], 17)
		text(o + Vector2(40, y) * _s, "%s. %s" % what, 19, PAPER)
	var keys := Skills.grows(G.hero.id)
	var row := 138 if keys.size() < 5 else 118  # five of them have to fit above the button
	for i in keys.size():
		var k: String = keys[i]
		var y := 172 + row * i
		var lv: int = G.hero.lv(k)
		var at := o + Vector2(44, y + row * 0.5 - 13) * _s
		sheet.draw_circle(at, 43 * _s, PAPER, true, -1, true)
		sheet.draw_circle(at, 38 * _s, INK.lerp(a[k].col, 0.45), true, -1, true)
		icon(k, G.hero.id, at, 38 * _s)
		var kw := _key_from(o + Vector2(104, y + row * 0.5 - 31) * _s, key_of(k), 20)
		text(o + Vector2(114, y + row * 0.5 - 23) * _s + Vector2(kw, 0), a[k].name, 25, PAPER)
		text(o + Vector2(104, y + row * 0.5 + 11) * _s, _when(k), 16, Color(PAPER, 0.75))
		for n in 4:
			var has := n < lv
			var box := Rect2(o + Vector2(372 + 278 * n, y) * _s, Vector2(268, row - 16) * _s)
			_slab(box, Color(INK.lerp(a[k].col, 0.42), 0.96) if has else Color(PAPER, 0.09))
			text(box.position + Vector2(30, 31 if row > 130 else 27) * _s, Skills.ROMAN[n + 1], 21, Color("ffe08a") if has else Color(PAPER, 0.5))
			var lines := _wrap(a[k].levels[n], 18, 222.0)
			for j in lines.size():
				text(box.position + Vector2(28 if j == 0 or lines.size() < 3 else 24, (57 if row > 130 else 49) + (23 if row > 130 else 21) * j) * _s, lines[j], 18, PAPER if has else Color(PAPER, 0.60))
	text(o + Vector2(372, 172 + row * keys.size() + 14) * _s, "Missions make one skill better. So does every wave of a storm, and the drummer after it. You choose, and it stays.", 19, Color("ffe9b8"))
	_button("back", "Back", o + Vector2(0, 172 + row * keys.size() - 14) * _s, 220)
	_show = 0.0


## How often he can do it.
func _when(k: String) -> String:
	if k == "q":
		return "Your strongest. Fighting fills it"
	var s := str(snappedf(G.hero.job.wait(k), 0.1)).trim_suffix(".0")
	if k == "shift":
		return "Your way out, every %s seconds" % s
	return "Ready every %s seconds" % s if not G.hero.job.has_lock(k) else "Locked until you block a blow"


## The sign on a glyph: a drop, a bolt, a sun, a leaf.
func glyph_sign(id: String, at: Vector2, r: float, col: Color) -> void:
	match id:
		"rain":
			for k in 3:
				_drop(at + Vector2([-0.52, 0.52, 0.0][k], [-0.10, -0.10, 0.52][k]) * r, r * 0.30, col)
		"thunder":
			_flash(at, r * 0.92, col)
		"sun":
			sheet.draw_circle(at, r * 0.42, col, true, -1, true)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				sheet.draw_line(at + d * r * 0.60, at + d * r * 0.95, col, r * 0.15, true)
		"leaf":
			var p := PackedVector2Array()
			for k in 9:
				p.append(at + Vector2(-0.52 * sin(PI * k / 8.0), -0.95 + 1.7 * k / 8.0) * r)
			for k in range(7, 0, -1):
				p.append(at + Vector2(0.52 * sin(PI * k / 8.0), -0.95 + 1.7 * k / 8.0) * r)
			sheet.draw_colored_polygon(p, col)
			sheet.draw_line(at + Vector2(0, -0.6) * r, at + Vector2(0, 1.0) * r, Color(INK, 0.55 * col.a), r * 0.08, true)


## A scrap of cloth with a word on it, sewn on by its edge or lying loose.
func scrap(id: String, at: Vector2, r: float, sewn: bool, there := true) -> void:
	var col: Color = Glyphs.ALL[id].col
	var turned := -0.06 if sewn else 0.09 * sin(_t * 1.3 + Glyphs.ORDER.find(id) * 1.7)
	sheet.draw_set_transform(at, turned)
	var edge := PackedVector2Array()
	for k in 28:  # torn all round
		var a := TAU * k / 28.0
		var square := 1.0 / maxf(absf(cos(a)), absf(sin(a)))
		edge.append(Vector2(cos(a), sin(a)) * r * minf(square, 1.22) * (1.0 + 0.045 * (1.0 if k % 2 else -1.0)))
	if there:
		sheet.draw_set_transform(at + Vector2(4, 6) * _s, turned)
		sheet.draw_colored_polygon(edge, Color(0, 0, 0, 0.30))
		sheet.draw_set_transform(at, turned)
	sheet.draw_colored_polygon(edge, col.darkened(0.12) if there else Color(PAPER, 0.08))
	if there:
		glyph_sign(id, Vector2.ZERO, r * 0.66, Color("fffdf6"))
	else:
		glyph_sign(id, Vector2.ZERO, r * 0.60, Color(PAPER, 0.16))
	if sewn:  # the stitches
		for k in 28:
			var a: Vector2 = edge[k] * 0.93
			sheet.draw_line(a * 0.95, a * 1.13, Color("ffe08a"), 3.0 * _s, true)
	sheet.draw_set_transform(Vector2.ZERO)


## What is sewn into his umbrella, and what else there is. One at a time.
func _glyph_page() -> void:
	_veil(0.72)
	_show = 1.0
	var b: Dictionary = G.game.book()
	var o := Vector2(size.x * 0.5 - 700 * _s, size.y * 0.5 - 330 * _s)
	var panel := func(r: Rect2, col: Color) -> void:
		var s := 16.0 * _s
		sheet.draw_colored_polygon([r.position + Vector2(s, 0), r.position + Vector2(r.size.x, 0), r.end - Vector2(s, 0), r.position + Vector2(0, r.size.y)], col)
	text(o, "Glyphs", 56, PAPER, 0, 12)
	text(o + Vector2(0, 42) * _s, "Scraps of the First Canopy, each with one word on it. Sewn into your umbrella, the word does something of its own.", 21, Color("ffe9b8"))
	text(o + Vector2(0, 72) * _s, "One at a time. Every class has its own way with it.", 21, Color(PAPER, 0.85))
	for i in Glyphs.ORDER.size():
		var id: String = Glyphs.ORDER[i]
		var a: Dictionary = Glyphs.ALL[id]
		var has: bool = (b.glyphs as Array).has(id)
		var sewn: bool = b.glyph == id
		var box := Rect2(o + Vector2(354 * i, 108) * _s, Vector2(336, 470) * _s)
		var on := _over == "sew:" + id and has
		if sewn or on:
			panel.call(box.grow(4.0 * _s), Color(Roam.GOLD, 0.95) if sewn else Color(PAPER, 0.7))
		panel.call(box, Color(INK.lerp(a.col, 0.26), 0.97) if has else Color(INK, 0.62))
		var c := box.position + Vector2(168, 130) * _s
		if has and not sewn and b.glyph == "":
			sheet.draw_circle(c, (92 + 7 * sin(_t * 4.0)) * _s, Color(a.col, 0.28), true, -1, true)
		scrap(id, c, 66 * _s, sewn, has)
		text(box.position + Vector2(168, 252) * _s, a.name if has else "?", 34, PAPER if has else Color(PAPER, 0.4), 1, 6 if has else 0)
		if has:
			var lines := _wrap(a.does[G.hero.id], 20, 262.0)
			for j in lines.size():
				rich(box.position + Vector2(40, 292 + 27 * j) * _s, lines[j], 20, PAPER)
			var r := Rect2(box.position + Vector2(34, 404) * _s, Vector2(264, 46) * _s)
			_slab(r, (Color("41566e") if sewn else Color("c98a1e")).lightened(0.12 if on else 0.0) if Glyphs.may() else Color(PAPER, 0.12))
			key_sign(r.position + Vector2(30, 23) * _s, str(i + 1), 17)
			text(r.position + Vector2(54, 32) * _s, "Take it out" if sewn else "Sew it in", 22, PAPER)
			_buttons.append([box, "sew:" + id])
		else:
			text(box.position + Vector2(168, 292) * _s, "Not found yet", 20, Color(PAPER, 0.45), 1)
	if not Glyphs.may():
		text(o + Vector2(700, 622) * _s, "Nobody sews in the middle of a fight. Get clear of them first", 22, Color("ffd9ec"), 1, 6)
	_button("back", "Back", o + Vector2(0, 600) * _s, 220)
	_show = 0.0


func _menu(head: String, list: Array) -> void:
	_veil(0.55)
	var o := Vector2(size.x * 0.5 - 190 * _s, size.y * 0.30)
	text(Vector2(size.x * 0.5, o.y), head, 60, PAPER, 1, 14)
	for k in list.size():
		_button(list[k][0], list[k][1], o + Vector2(0, 58 + 62 * k) * _s)


const KEYS := [
	["W A S D, mouse", "Move and look. Tab or the wheel button holds the view on one foe"],
	["Left button, held", "Your own blows, one after the other. In the air: a dive"],
	["Right button", "Guardian: hold it, and the dome keeps blows off. Duelist: Twin Mark. Shrine Maiden: Mending Touch"],
	["Space", "Jump, jump again, hold to glide. Every umbrella roof throws you up"],
	["Q", "Your strongest skill. Fighting fills its ring"],
	["Shift", "Your way out, on the ground: roll, ram or drift. Nothing can hit you in it"],
	["E, R and C", "Your other skills. Each class has its own, and the Duelist has no C"],
	["F", "Talk to somebody. In the meadow: strike the Drum Stone, and the storm comes"],
	["PINK on the ground", "That hurts you, soon. Nothing else does"],
	["GOLD", "Where your mission wants you. Missions and waves make your skills better, for good"],
	["G", "Your glyphs, once you have found one: which word is sewn into your umbrella"],
	["Esc", "Rest. There you can also read what your skills do"],
]


func _keys() -> void:
	_veil(0.66)
	var o := Vector2(size.x * 0.5 - 540 * _s, size.y * 0.15)
	text(o, "How to play", 52, PAPER, 0, 12)
	for k in KEYS.size():
		var y := 62 + 47 * k
		text(o + Vector2(0, y) * _s, KEYS[k][0], 23, Color("ffd27a"))
		text(o + Vector2(270, y) * _s, KEYS[k][1], 21, PAPER)
	_button("back", "Back", o + Vector2(0, 80 + 47 * KEYS.size()) * _s, 220)


const DIALS := [["mouse", "Mouse speed", 0.3, 2.5], ["sound", "Sounds", 0.0, 1.0], ["music", "Music", 0.0, 1.0], ["shake", "Shaking", 0.0, 1.0], ["fov", "Width of view", 50.0, 80.0], ["sharp", "Sharpness", 0.5, 1.0]]


func _settings() -> void:
	_veil(0.66)
	var o := Vector2(size.x * 0.5 - 360 * _s, size.y * 0.17)
	text(o, "Settings", 52, PAPER, 0, 12)
	for k in DIALS.size():
		var d: Array = DIALS[k]
		var y := 70 + 56 * k
		text(o + Vector2(0, y) * _s, d[1], 23, PAPER)
		var r := Rect2(o + Vector2(280, y - 16) * _s, Vector2(400, 16) * _s)
		var part: float = (G.settings[d[0]] - d[2]) / (d[3] - d[2])
		_slab(r, Color(PAPER, 0.25))
		_slab(Rect2(r.position, Vector2(maxf(r.size.x * part, 8 * _s), r.size.y)), RED)
		sheet.draw_circle(r.position + Vector2(r.size.x * part, r.size.y * 0.5), 14 * _s, PAPER, true, -1, true)
		_buttons.append([r.grow(16 * _s), "dial:%d" % k])
	var y := 70.0 + 56 * DIALS.size()
	_button("full", "Full screen: %s" % ("yes" if G.settings.full else "no"), o + Vector2(0, y) * _s, 330)
	_button("auto", "Lower sharpness if slow: %s" % ("yes" if G.settings.auto else "no"), o + Vector2(350, y) * _s, 380)
	_button("flip", "Invert the mouse: %s" % ("yes" if G.settings.flip_y else "no"), o + Vector2(0, y + 62) * _s, 330)
	_button("storm", "Storms are: %s" % G.settings.storm, o + Vector2(350, y + 62) * _s, 380)
	_button("back", "Back", o + Vector2(0, y + 124) * _s, 220)


# ---------------------------------------------------------------- pointing and pressing
func point(at: Vector2, down := false, held := false) -> void:
	_over = ""
	for b: Array in _buttons:
		if b[0].has_point(at):
			_over = b[1]
	if held and _drag != "":
		var d: Array = DIALS[int(_drag.get_slice(":", 1))]
		var x0 := size.x * 0.5 - 80 * _s
		G.settings[d[0]] = lerpf(d[2], d[3], clampf((at.x - x0) / (400 * _s), 0.0, 1.0))
	if down:
		_drag = _over if _over.begins_with("dial:") else ""
		if _over != "" and _drag == "":
			press(_over)


func release() -> void:
	if _drag != "":
		_drag = ""
		G.keep_settings()


func press(id: String) -> void:
	Snd.play("small_bell_01", Vector3.INF, -14.0, 1.4)
	var sc: School = G.game.school
	if id.begins_with("look:"):
		sc._no_out()
		sc.look_at(id.trim_prefix("look:"))
		return
	if id.begins_with("job:"):
		if not G.saved.stand:
			return
		var who := id.trim_prefix("job:")
		if G.hero.id == who and open == "title" and G.game.state == "title":
			return
		if G.game.state == "title":
			G.game.choose(who)
			G.hero.arm(false)
			Snd.play("paper_0%d" % randi_range(1, 2), Vector3.INF, -6.0)
		return
	if id.begins_with("sew:"):
		Glyphs.sew(id.trim_prefix("sew:"))
		return
	match id:
		"play":
			if not G.saved.stand:
				press("trials" if G.saved.lessons else "school")
			elif not G.game.book().begun:
				open = "new"
			else:
				_close()
				G.game.roam.begin()
		"straight":
			G.game.book().begun = true
			G.write(G.SAVE, G.saved)
			_close()
			G.game.roam.begin()
		"lessons": open = "lessons"
		"school", "trials":
			_close()
			sc.begin(id == "trials")
		"court":
			_close()
			sc.behind(sc._back_to.bind(sc.trial))
		"pass":
			_close()
			sc.skip()
		"try":
			_close()
			sc.try_(sc.card)
		"take":
			open = "vow"
			sc.take(sc.card)
		"step":
			_close()
			sc.step_back()
		"rain":
			_close()
			G.game.begin()
		"city":
			_close()
			if sc.here():
				sc.leave()
			G.game.roam.home()
		"on": _close()
		"stroll":
			_close()
			G.game.roam.stay()
		"again":
			var n: int = G.game.number + (1 if G.game.state == "won" else 0)
			if G.game.state == "yard":
				press("title")
				return
			_close()
			G.game.begin(n)
		"next":
			_close()
			G.game.begin(G.game.number + 1)
		"same":
			_close()
			G.game.begin(G.game.number)
		"gentle":
			G.settings.storm = "gentle"
			G.keep_settings()
			G.game.set_ease()
			_close()
			G.game.again()
		"rise":
			_close()
			G.game.again()
		"keys", "settings", "skills":
			_back = open
			open = id
		"yard":
			_close()
			G.game.yard()
		"glyphs":
			if (G.game.book().glyphs as Array).is_empty():
				say("You have no glyphs yet")
				return
			_back = open
			open = id
			G.game.paused = true
			G.cam.grab(false)
		"back":
			if _back == "":
				_close()
			else:
				open = _back
		"full":
			G.settings.full = not G.settings.full
			G.keep_settings()
		"auto":
			G.settings.auto = not G.settings.auto
			G.sharp_now = 1.0
			G.keep_settings()
		"flip":
			G.settings.flip_y = not G.settings.flip_y
			G.keep_settings()
		"storm":
			G.settings.storm = {"usual": "fierce", "fierce": "gentle"}.get(G.settings.storm, "usual")
			G.keep_settings()
			G.game.set_ease()
		"first":
			_close()
			G.game.begin(1)
		"title":
			open = "title"
			G.game.paused = false
			_banner = {}
			get_parent().get_parent().title()
		"quit": get_tree().quit()


func _close() -> void:
	G.hero.clicked = true
	open = ""
	G.game.paused = false
	G.cam.grab(true)


func menu() -> void:
	match open:
		"":
			if G.game.state != "title":
				open = "menu"
				G.game.paused = true
				G.cam.grab(false)
		"menu": _close()
		"won": press("stroll")
		"card": press("step")
		"new", "lessons": press("title")
		"keys", "settings", "skills", "glyphs": press("back")
