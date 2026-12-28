extends Node
## Global game state: clock, weather, wallet, progression and scene flow.
signal toast(text: String)
signal money_changed(amount: int)
signal message(from: String, text: String)
signal state_loaded

const WEATHER := {
	#            clouds rain  fog    wind  thunder
	"Clear":    [0.28, 0.0, 0.0006, 0.25, 0.0],
	"Cloudy":   [0.62, 0.0, 0.0010, 0.40, 0.0],
	"Overcast": [0.92, 0.0, 0.0022, 0.50, 0.0],
	"Light rain": [0.90, 0.35, 0.0035, 0.55, 0.0],
	"Heavy rain": [0.98, 0.85, 0.0060, 0.75, 0.15],
	"Tropical storm": [1.0, 1.0, 0.0085, 1.0, 1.0],
	"Fog":      [0.75, 0.0, 0.0220, 0.15, 0.0],
}
const NEXT := {"Clear": ["Clear", "Cloudy", "Cloudy"], "Cloudy": ["Clear", "Overcast", "Clear"], "Overcast": ["Cloudy", "Light rain", "Fog"],
	"Light rain": ["Cloudy", "Heavy rain", "Clear"], "Heavy rain": ["Light rain", "Tropical storm", "Light rain"], "Tropical storm": ["Heavy rain"], "Fog": ["Cloudy", "Clear"]}
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

var world: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var testing := false
var main: Node

var clock := 17.2            ## hours
var day := 0
var clock_rate := 1.0 / 60.0 ## game hours per real second (one game day = 24 real minutes)
var money := 120
var inventory := {}
var owned := ["solano"]
var done := {}               ## mission id -> times completed
var choices := {}            ## mission id -> how the player decided
var postcards := {}
var outfit := "kai"
var outfits := ["kai"]
var photos := 0
var energy := 100.0
const TIRED := 20.0           ## energy never drops below this
var car_health := {}         ## owned car id -> condition in percent
var stats := {"walked": 0.0, "driven": 0.0}
var car_colors := {}
var car_mods := {}           ## owned car id -> [rim, window tint]
var inbox: Array = []
var pending := {}            ## save data to restore once the world is ready

var weather := "Clear"
var wx := [0.28, 0.0, 0.0006, 0.25, 0.0]  ## blended weather values
var wet := 0.0
var _wx_timer := 240.0
var lock_weather := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	message.connect(func(from: String, text: String) -> void:
		inbox.push_front([from, text])
		if inbox.size() > 30: inbox.pop_back())

func night_amount() -> float:
	# 0 by day, 1 by night with soft dawn / dusk
	return clampf(smoothstep(18.9, 20.2, clock) + 1.0 - smoothstep(5.4, 6.7, clock), 0.0, 1.0)

func _process(dt: float) -> void:
	clock += dt * clock_rate
	if clock >= 24.0:
		clock -= 24.0
		day += 1
	var target: Array = WEATHER[weather]
	for i in 5: wx[i] = move_toward(wx[i], target[i], dt * absf(target[i] - wx[i]) * 0.12 + dt * 0.0002)
	wet = move_toward(wet, 1.0 if wx[1] > 0.05 else 0.0, dt * (0.04 * (0.4 + wx[1]) if wx[1] > 0.05 else 0.008))
	_wx_timer -= dt
	if _wx_timer <= 0.0 and not lock_weather:
		_wx_timer = randf_range(150, 330)
		weather = forecast()[0]
		_next = ""
	RenderingServer.global_shader_parameter_set("wetness", wet)
	RenderingServer.global_shader_parameter_set("night", night_amount())
	RenderingServer.global_shader_parameter_set("rain", wx[1])
	RenderingServer.global_shader_parameter_set("wind", wx[3])
	energy = maxf(TIRED, energy - dt * (0.015 if fit() else 0.03))

## Hours since the first midnight.
func hours() -> float: return day * 24.0 + clock
func fit() -> bool: return hours() < float(stats.get("fit_until", 0.0))

var _next := ""
## What the weather turns to next and in how many hours. It does come true, unless a mission changes it.
func forecast() -> Array:
	if lock_weather: return [weather, 0]
	if _next == "": _next = NEXT[weather].pick_random()
	return [_next, maxi(1, roundi(_wx_timer * clock_rate))]

func set_weather(w: String, instant := false) -> void:
	weather = w
	_wx_timer = 300.0
	_next = ""
	if instant:
		wx = WEATHER[w].duplicate()
		wet = 1.0 if wx[1] > 0.05 else 0.0

func clock_text() -> String: return "%02d:%02d" % [int(clock), int(fmod(clock, 1.0) * 60.0)]
func day_name() -> String: return DAYS[day % 7]

func pay(amount: int) -> bool:
	if money + amount < 0:
		toast.emit("Not enough money")
		return false
	money += amount
	money_changed.emit(amount)
	Audio.ui("cash", -12)
	return true

func give(item: String, n := 1) -> void:
	inventory[item] = int(inventory.get(item, 0)) + n
	if inventory[item] <= 0: inventory.erase(item)

func level() -> int:
	var n := 0
	for k in done: n += int(done[k])
	return 1 + n / 2 + postcards.size() / 4

func to_dict() -> Dictionary:
	var p: Vector3 = player.beside(player.ride, 1.0) if is_instance_valid(player.ride) else player.global_position
	var ms: Dictionary = world.missions.to_dict() if world and world.missions else {}
	var car := {}
	if world:
		world.traffic.note_wear()
		var o: Vehicle = world.traffic.owned_car if is_instance_valid(world.traffic.owned_car) else null
		if o and not o.in_water and o.global_position.y > -2.0:
			var q := o.global_position
			car = {"id": o.id, "pos": [q.x, q.y, q.z], "yaw": o.global_rotation.y, "inside": player.vehicle == o}
	return {"boat": world.harbour.to_dict() if world else {}, "car": car, "car_health": car_health, "clock": clock, "day": day, "money": money, "inventory": inventory, "owned": owned, "done": done, "choices": choices, "postcards": postcards, "outfit": outfit, "outfits": outfits,
		"photos": photos, "energy": energy, "stats": stats, "car_colors": car_colors, "car_mods": car_mods, "inbox": inbox, "weather": weather, "pos": [p.x, p.y, p.z], "yaw": player.rotation.y, "mission": ms}

func from_dict(d: Dictionary) -> void:
	reset()
	for k in ["clock", "day", "money", "inventory", "owned", "done", "choices", "postcards", "outfit", "outfits", "photos", "energy", "stats", "car_colors", "car_health", "car_mods", "inbox", "weather"]:
		if d.has(k): set(k, type_convert(d[k], typeof(get(k))))
	if not WEATHER.has(weather): weather = "Clear"
	wx = WEATHER[weather].duplicate()
	wet = 1.0 if wx[1] > 0.05 else 0.0       # it has been raining: the streets are not dry
	pending = d

func reset() -> void:
	clock = 17.2; day = 0; money = 120; inventory = {}; owned = ["solano"]; done = {}; choices = {}; postcards = {}; outfit = "kai"; outfits = ["kai"]
	photos = 0; energy = 100.0; stats = {"walked": 0.0, "driven": 0.0}; car_colors = {}; car_health = {}; car_mods = {}; inbox = []; pending = {}; weather = "Clear"
	wx = WEATHER["Clear"].duplicate(); wet = 0.0; lock_weather = false

func start(data := {}) -> void:
	if data.is_empty(): reset()
	else: from_dict(data)
	get_tree().paused = false
	await main.enter_game(data)

func to_menu() -> void:
	if is_instance_valid(player) and not testing: Saves.save_game("autosave")
	get_tree().paused = false
	main.enter_menu()

## Leaves the program in order: save, free the world, drop the shared caches, then stop the engine.
## Resources held by static variables would otherwise outlive the renderer and crash it on the way out.
var _quitting := false
func shut_down(code := 0) -> void:
	if _quitting: return
	_quitting = true
	if is_instance_valid(player) and not testing: Saves.save_game("autosave")
	get_tree().paused = false
	Audio.release()
	if is_instance_valid(main): main.queue_free()
	for i in 2: await get_tree().process_frame
	Human.drop_cache()
	Vehicle._tpl.clear()
	Vehicle._lamp_mesh.clear()
	Boat._tex = null
	Rescue.drop_cache()
	CarDoor.drop_cache()
	ShadowKit.drop_cache()
	Peds.drop_cache()
	Mats.m.clear()
	Mats.props.clear()
	Mats.noise = null
	City._astar = null
	UI._theme = null
	await Audio.settled()
	get_tree().quit(code)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: shut_down()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: go_back()

## Android back button or gesture: closes what is open, otherwise pauses. Only the main menu leaves the game.
func go_back() -> void:
	if not is_instance_valid(main) or main.busy: return
	if is_instance_valid(main.menu):
		if main.menu.right.visible: main.menu.home()
		else: shut_down()
	elif is_instance_valid(hud):
		if main.intro: main.skip_intro()
		elif hud.overlay: hud.close()
		elif player.photo_mode: player.set_photo(false)
		else: hud.open_pause()
