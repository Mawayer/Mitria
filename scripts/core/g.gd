extends Node
## The game's shared state (autoload "G"): who is where, the settings, what is remembered between days.

signal banner(title: String, line: String, colour: Color)

const SAVE := "user://mitria.json"
const SETTINGS := "user://settings.json"
const BEFORE := "/Sunshower/"    ## where the game kept its things when that was its name

var world: World
var fx: Fx
var hero: Hero
var cam: Cam
var hud: Hud
var game: Game
var args := {}
var automated := false
var sharp_now := 1.0
var settings := {"mouse": 1.0, "flip_y": false, "fov": 60.0, "shake": 1.0, "sound": 0.9, "music": 0.7, "full": false, "sharp": 1.0, "auto": true, "storm": "usual"}
## what each class has kept, and for all three: the umbrellas he woke, whether he has done the first lessons, whether he
## has left the Umbrella Stand with a class, which of the trial fights he has tried
var saved := {"job": "duelist", "awake": [], "lessons": false, "stand": false, "tried": [], "jobs": {"duelist": Skills.fresh(), "guardian": Skills.fresh(), "maiden": Skills.fresh()}}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	for k: String in ["shots", "check", "film", "bench"]:
		automated = automated or args.has(k)
	if not automated:
		_bring_over()
		for pair: Array in [[SETTINGS, settings], [SAVE, saved]]:
			var s: Variant = read(pair[0])
			if s is Dictionary:
				for k: String in s:
					if pair[1].has(k) and (typeof(s[k]) == typeof(pair[1][k]) or s[k] is float):
						pair[1][k] = s[k]
		var old: Variant = read(SAVE)
		mend_save(old if old is Dictionary else {})
	else:
		for id: String in saved.jobs:
			saved.jobs[id].taught = true
			saved.jobs[id].begun = true
			for k: String in Skills.KEYS:
				saved.jobs[id].levels[k] = clampi(int(args.get("level", "1")), 1, Skills.MOST)
		saved.stand = true
		saved.lessons = true
		saved.job = args.get("job", "duelist")
		settings.sound = 0.8 if args.has("film") else 0.0
		settings.music = 0.5 if args.has("film") else 0.0
	var map := {"ahead": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "c": [KEY_C], "shift": [KEY_SHIFT], "q": [KEY_Q], "e": [KEY_E], "r": [KEY_R], "lock": [KEY_TAB], "menu": [KEY_ESCAPE], "go": [KEY_ENTER, KEY_F], "guard": [KEY_CTRL], "skip": [KEY_ENTER], "glyph": [KEY_G]}
	for id: String in map:
		InputMap.add_action(id)
		for k: Key in map[id]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(id, e)
	for pair: Array in [["strike", MOUSE_BUTTON_LEFT], ["guard", MOUSE_BUTTON_RIGHT], ["lock", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		var e := InputEventMouseButton.new()
		e.button_index = pair[1]
		InputMap.action_add_event(pair[0], e)


## The first start under the new name: what was kept under the old one comes along. The old files stay where they are.
func _bring_over() -> void:
	var old := OS.get_user_data_dir().get_base_dir() + BEFORE
	for pair: Array in [["sunshower.json", SAVE], ["settings.json", SETTINGS]]:
		if not FileAccess.file_exists(pair[1]) and FileAccess.file_exists(old + pair[0]):
			DirAccess.copy_absolute(old + pair[0], ProjectSettings.globalize_path(pair[1]))


## What was read may be from an older day, or half there: every class has all of its lines, and numbers are whole.
func mend_save(old_save: Dictionary) -> void:
	var was: Dictionary = saved.jobs
	if old_save.has("storm") and not old_save.has("jobs"):  # from before there were classes: it was all the Duelist's
		was = {"duelist": old_save}
	if was.has("healer") and not was.get("maiden", {}).get("taught", false):  # her name before
		was.maiden = was.healer
	if saved.job == "healer":
		saved.job = "maiden"
	saved.jobs = {}
	for id: String in Skills.ORDER:
		var b := Skills.fresh()
		var old: Variant = was.get(id)
		if old is Dictionary:
			b.storm = maxi(int(old.get("storm", 1)), 1)
			b.taught = old.get("taught", false) == true
			b.tale = Tale.mend(old.get("tale"))
			b.begun = old.get("begun", false) == true or b.taught or b.storm > 1 or int(b.tale.m) + int(b.tale.s) > 0
			for w: String in Glyphs.ORDER:
				if old.get("glyphs") is Array and old.glyphs.has(w):
					b.glyphs.append(w)
			if b.glyphs.has(old.get("glyph", "")):
				b.glyph = old.glyph
			if old.get("best") is Dictionary:
				b.best = old.best
			if old.get("levels") is Dictionary:
				var had := Skills.moved(id, old.levels)
				for k: String in Skills.KEYS:
					b.levels[k] = clampi(int(had.get(k, 1)), 1, Skills.MOST) if Skills.grows(id).has(k) else 1
		saved.jobs[id] = b
	if not saved.job in Skills.ORDER:
		saved.job = "duelist"
	# whoever played before there were first lessons has long learned all that
	saved.stand = saved.stand == true or old_save.get("walked", false) == true or Skills.ORDER.any(func(id: String) -> bool: return saved.jobs[id].begun)
	saved.lessons = saved.lessons == true or saved.stand
	var tried: Array = saved.tried
	saved.tried = Skills.ORDER.filter(func(id: String) -> bool: return tried.has(id))
	# two of those who slept on the isles have become the Guardian's and the Shrine Maiden's: others sleep there now
	var up := []
	for id: Variant in saved.awake:
		var now: String = {"dome": "fork", "lantern": "wand"}.get(id, str(id))
		if now in ["fork", "pike", "wand"] and not up.has(now):
			up.append(now)
	saved.awake = up


func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


var written := ""             ## a check writes no file: what the kept game would hold now


## Written beside the old file first, so a crash never leaves half a file.
func write(path: String, what: Variant) -> void:
	if automated:
		if path == SAVE:
			written = JSON.stringify(what)
		return
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(what))
	f.close()
	DirAccess.rename_absolute(path + ".new", path)


func keep_settings() -> void:
	write(SETTINGS, settings)
	apply()


func apply() -> void:
	if automated:
		return
	var w := get_window()
	if (w.mode == Window.MODE_FULLSCREEN) != settings.full:
		w.mode = Window.MODE_FULLSCREEN if settings.full else Window.MODE_WINDOWED
	get_viewport().scaling_3d_scale = minf(settings.sharp, sharp_now if settings.auto else 1.0)


## Called now and then with the frame rate: trades sharpness for speed, slowly, and only when asked to.
func watch(fps: float) -> void:
	if automated or not settings.auto:
		return
	var was := sharp_now
	if fps < 43.0:
		sharp_now = maxf(sharp_now - 0.1, 0.6)
	elif fps > 57.0:
		sharp_now = minf(sharp_now + 0.1, 1.0)
	if was != sharp_now:
		get_viewport().scaling_3d_scale = minf(settings.sharp, sharp_now)
