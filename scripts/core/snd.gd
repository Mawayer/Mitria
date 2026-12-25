extends Node
## Sounds and music (autoload "Snd").

const VOICES := 18
var _free: Array[AudioStreamPlayer3D] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _song := ""
var _files := {}
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lid := AudioEffectHardLimiter.new()  # ten fighters at once stay clear instead of crackling
	lid.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lid)
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0
		p.max_distance = 75.0
		p.panning_strength = 0.6
		add_child(p)
		_free.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -60.0
		add_child(m)
		_music.append(m)


## Every sound is read before the first one is needed.
func fetch() -> void:
	for f: String in ResourceLoader.list_directory("res://sfx"):
		if f.ends_with(".wav"):
			_files[f.get_basename()] = load("res://sfx/" + f)


func play(id: String, at := Vector3.INF, db := 0.0, pitch := 1.0) -> void:
	var path := "res://sfx/%s.wav" % id
	if not _files.has(id):
		_files[id] = load(path) if ResourceLoader.exists(path) else null
	if _files[id] == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -999)) < 35:
		return
	_last[id] = now
	if G.cam and at != Vector3.INF and at.distance_to(G.cam.eye.global_position) > 70.0:
		return
	var p := _free[_next]
	_next = (_next + 1) % VOICES
	p.stream = _files[id]
	p.pitch_scale = pitch
	p.volume_db = db + linear_to_db(maxf(G.settings.sound, 0.0001))
	p.global_position = at if at != Vector3.INF else (G.cam.eye.global_position if G.cam else Vector3.ZERO)
	p.play()


## Sounds that were asked for but have no file.
func missing() -> Array:
	return _files.keys().filter(func(id: String) -> bool: return _files[id] == null)


func music(id: String) -> void:
	if id == _song:
		return
	_song = id
	_music.reverse()
	var m := _music[0]
	if id != "":
		m.stream = load("res://music/%s.ogg" % id)
		if m.stream is AudioStreamOggVorbis:
			m.stream.loop = true
		m.play()


func _process(delta: float) -> void:
	var top := linear_to_db(maxf(G.settings.music * 0.55, 0.0001))
	_music[0].volume_db = move_toward(_music[0].volume_db, top if _song != "" else -60.0, delta * 40.0)
	_music[1].volume_db = move_toward(_music[1].volume_db, -60.0, delta * 30.0)
	if _music[1].playing and _music[1].volume_db <= -59.0:
		_music[1].stop()
