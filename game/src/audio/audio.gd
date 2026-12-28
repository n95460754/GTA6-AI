extends Node
## Audio buses, UI/one-shot sounds, layered ambience and the music player.
const DIR := "res://assets/audio/"
const TRACKS := [["music_neon_tide", "Neon Tide"], ["music_salt_air", "Salt Air"], ["music_causeway", "Causeway"]]
var _cache := {}
var _amb := {}
var _level := {}
var music := AudioStreamPlayer.new()
var track := -1
var _pool: Array[AudioStreamPlayer3D] = []
var _ui: Array[AudioStreamPlayer] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "SFX", "Ambient", "UI"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	# muffles the world while the player sits in a vehicle
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Ambient"), lp)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), AudioEffectReverb.new())
	room(0.0)
	music.bus = "Music"
	add_child(music)
	for n in ["ocean", "wind", "rain", "city", "crowd", "room"]:
		var p := AudioStreamPlayer.new()
		p.stream = stream(n, true)
		p.bus = "Ambient"
		p.volume_db = -80
		add_child(p)
		_amb[n] = p
		_level[n] = 0.0
	for i in 4:
		var u := AudioStreamPlayer.new()
		u.bus = "UI"
		add_child(u)
		_ui.append(u)
	# many engines, horns and thunder at once would otherwise go past full scale and crackle
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	lim.release = 0.15
	AudioServer.add_bus_effect(0, lim)
	Settings.apply_window()

func stream(n: String, loop := false) -> AudioStream:
	var key := n + ("#" if loop else "")
	if _cache.has(key): return _cache[key]
	var path := DIR + n + (".ogg" if n.begins_with("music") else ".wav")
	var s: AudioStream = load(path)
	if loop:
		s = s.duplicate()
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			# the engine plays this sample too: one more would be read from behind the end of the file, which stops the app on Android
			s.loop_end = roundi(s.get_length() * s.mix_rate) - 1
		elif s is AudioStreamOggVorbis:
			s.loop = true
	_cache[key] = s
	return s

func ui(n: String, db := -6.0) -> void:
	for p in _ui:
		if not p.playing:
			p.stream = stream(n)
			p.volume_db = db
			p.play()
			return

func at(n: String, where: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not is_instance_valid(Game.world): return
	var p: AudioStreamPlayer3D = null
	for q in _pool:
		if is_instance_valid(q) and not q.playing: p = q
	if p == null:
		if _pool.size() > 20: return
		p = AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 6.0
		p.max_distance = 90.0
		add_child(p)
		_pool.append(p)
	p.stream = stream(n)
	p.global_position = where
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()

func ambience(levels: Dictionary, muffled: bool) -> void:
	for n in levels: _level[n] = levels[n]
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index("Ambient"), 0)
	lp.cutoff_hz = lerpf(lp.cutoff_hz, 900.0 if muffled else 18000.0, 0.15)

func silence() -> void:
	for n in _level: _level[n] = 0.0

func _process(dt: float) -> void:
	if _cache.is_empty(): return
	for n in _amb:
		var p: AudioStreamPlayer = _amb[n]
		var cur := lerpf(db_to_linear(p.volume_db), _level[n], 1.0 - exp(-dt * 1.6))
		p.volume_db = linear_to_db(maxf(cur, 0.0001))
		if cur > 0.004 and not p.playing: p.play(randf() * 5.0)
		elif cur <= 0.002 and p.playing: p.stop()

func play_track(i: int) -> void:
	if i < 0:
		track = -1
		music.stop()
		return
	track = posmod(i, TRACKS.size())
	music.stream = stream(TRACKS[track][0], true)
	music.volume_db = 0
	music.play()

func release() -> void:
	for p in find_children("*", "", true, false):
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D:
			p.stop()
			p.stream = null
	_cache.clear()

## The mixer lets go of stopped sounds on its own thread, a few buffers after the scene did.
## Waits for a number of finished mixes instead of a fixed time, so that a slow or busy computer gets as long as it needs.
func settled(mixes := 6, limit_ms := 1500) -> int:
	var t0 := Time.get_ticks_msec()
	var n := 0
	var last := AudioServer.get_time_since_last_mix()
	while Time.get_ticks_msec() - t0 < limit_ms and (n < mixes or Time.get_ticks_msec() - t0 < 150):
		await get_tree().process_frame
		var now := AudioServer.get_time_since_last_mix()
		if now < last: n += 1
		last = now
	return n

## Echo of a room: longer and stronger the larger and barer it is. 0 cubic metres is the open air.
func room(volume: float, soft := false) -> void:
	var bus := AudioServer.get_bus_index("SFX")
	var on := volume > 1.0
	AudioServer.set_bus_effect_enabled(bus, 0, on)
	if not on: return
	var r: AudioEffectReverb = AudioServer.get_bus_effect(bus, 0)
	var big := clampf(log(volume / 60.0) / log(150.0), 0.0, 1.0)
	r.room_size = lerpf(0.25, 0.92, big)
	r.damping = 0.85 if soft else 0.35
	r.wet = lerpf(0.10, 0.30, big) * (0.6 if soft else 1.0)
	r.dry = 1.0
	r.hipass = 0.15
