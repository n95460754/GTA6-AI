class_name Poses
extends RefCounted
## Animations computed at run time from joint angles, for movements the character files do not contain.
## The maths is the same as in Scripts/assetgen/make_characters.py: angles describe the body, not single bones,
## so one recipe fits every skeleton whatever its proportions.
const BASE := {"hipL": 0.0, "hipR": 0.0, "kneeL": 2.0, "kneeR": 2.0, "ankL": 0.0, "ankR": 0.0, "abL": 2.0, "abR": 2.0, "swL": 0.0, "swR": 0.0, "elL": 12.0, "elR": 12.0,
	"outL": 7.0, "outR": 7.0, "inL": 0.0, "inR": 0.0, "lean": 0.0, "yawP": 0.0, "yawS": 0.0, "roll": 0.0, "headP": 0.0, "headY": 0.0, "body": 0.0, "curl": 22.0, "dz": 0.0, "ground": true}
## name -> [seconds, loops, [[time 0..1, angles], ...]]
const RECIPES := {
	# both hands reach the edge, the body is pulled up, one knee goes over, then Kai stands
	"climb": [0.8, false, [
		[0.0, {"swL": 158.0, "swR": 150.0, "elL": 18.0, "elR": 26.0, "hipL": 12.0, "hipR": 4.0, "kneeL": 24.0, "kneeR": 12.0, "ankL": -20.0, "ankR": -24.0, "headP": -24.0, "curl": 58.0, "ground": false}],
		[0.35, {"swL": 118.0, "swR": 112.0, "elL": 96.0, "elR": 100.0, "hipL": 74.0, "hipR": 18.0, "kneeL": 104.0, "kneeR": 46.0, "ankL": -8.0, "ankR": -26.0, "lean": 14.0, "headP": -14.0, "curl": 60.0, "ground": false}],
		[0.68, {"swL": 44.0, "swR": 40.0, "elL": 22.0, "elR": 26.0, "hipL": 112.0, "hipR": 34.0, "kneeL": 118.0, "kneeR": 82.0, "ankL": 12.0, "ankR": -14.0, "lean": 44.0, "headP": -22.0, "curl": 34.0, "ground": false}],
		[1.0, {"swL": 10.0, "swR": -6.0, "elL": 26.0, "elR": 24.0, "hipL": 34.0, "hipR": 6.0, "kneeL": 40.0, "kneeR": 16.0, "lean": 14.0, "headP": -6.0, "ground": false}]]],
	# one hand on top, legs swing through to the side
	"vault": [0.62, false, [
		[0.0, {"swL": 66.0, "swR": 34.0, "elL": 24.0, "elR": 48.0, "hipL": 40.0, "hipR": -8.0, "kneeL": 66.0, "kneeR": 34.0, "ankL": -10.0, "ankR": -24.0, "lean": 24.0, "headP": -10.0, "ground": false}],
		[0.42, {"swL": 30.0, "swR": 62.0, "elL": 6.0, "elR": 60.0, "outL": 18.0, "outR": 44.0, "hipL": 96.0, "hipR": 88.0, "kneeL": 64.0, "kneeR": 78.0, "ankL": -16.0, "ankR": -16.0, "lean": 32.0, "roll": 16.0, "headP": -16.0, "curl": 12.0, "ground": false}],
		[0.78, {"swL": -26.0, "swR": 50.0, "elL": 26.0, "elR": 46.0, "outL": 30.0, "outR": 30.0, "hipL": 58.0, "hipR": 22.0, "kneeL": 38.0, "kneeR": 44.0, "ankL": -12.0, "ankR": -20.0, "lean": 18.0, "headP": -8.0, "ground": false}],
		[1.0, {"swL": 12.0, "swR": 14.0, "elL": 34.0, "elR": 34.0, "outL": 16.0, "outR": 16.0, "hipL": 46.0, "hipR": 30.0, "kneeL": 62.0, "kneeR": 48.0, "ankL": 12.0, "ankR": 6.0, "lean": 20.0, "headP": -8.0, "ground": false}]]],
	# rod held in both hands
	"fish": [3.4, true, [
		[0.0, {"swL": 34.0, "swR": 28.0, "elL": 62.0, "elR": 70.0, "inL": 26.0, "inR": 18.0, "hipL": 6.0, "hipR": -4.0, "kneeL": 9.0, "kneeR": 5.0, "abL": 6.0, "abR": 6.0, "lean": 2.0, "headP": 6.0, "curl": 62.0}],
		[0.5, {"swL": 37.0, "swR": 31.0, "elL": 60.0, "elR": 67.0, "inL": 26.0, "inR": 18.0, "hipL": 6.0, "hipR": -4.0, "kneeL": 9.0, "kneeR": 5.0, "abL": 6.0, "abR": 6.0, "lean": 0.0, "headP": 8.0, "headY": 5.0, "curl": 62.0}],
		[1.0, {"swL": 34.0, "swR": 28.0, "elL": 62.0, "elR": 70.0, "inL": 26.0, "inR": 18.0, "hipL": 6.0, "hipR": -4.0, "kneeL": 9.0, "kneeR": 5.0, "abL": 6.0, "abR": 6.0, "lean": 2.0, "headP": 6.0, "curl": 62.0}]]],
	"cast": [0.9, false, [
		[0.0, {"swL": 34.0, "swR": 28.0, "elL": 62.0, "elR": 70.0, "inL": 26.0, "inR": 18.0, "hipL": 6.0, "hipR": -4.0, "kneeL": 9.0, "kneeR": 5.0, "abL": 6.0, "abR": 6.0, "curl": 62.0}],
		[0.45, {"swL": 92.0, "swR": 118.0, "elL": 96.0, "elR": 108.0, "inL": 30.0, "inR": 8.0, "hipL": 14.0, "hipR": -10.0, "kneeL": 12.0, "kneeR": 14.0, "abL": 6.0, "abR": 6.0, "lean": -10.0, "yawS": -14.0, "headP": -4.0, "curl": 62.0}],
		[0.68, {"swL": 66.0, "swR": 64.0, "elL": 22.0, "elR": 18.0, "inL": 20.0, "inR": 12.0, "hipL": 22.0, "hipR": -12.0, "kneeL": 26.0, "kneeR": 8.0, "abL": 6.0, "abR": 6.0, "lean": 12.0, "yawS": 8.0, "headP": -6.0, "curl": 62.0}],
		[1.0, {"swL": 34.0, "swR": 28.0, "elL": 62.0, "elR": 70.0, "inL": 26.0, "inR": 18.0, "hipL": 6.0, "hipR": -4.0, "kneeL": 9.0, "kneeR": 5.0, "abL": 6.0, "abR": 6.0, "curl": 62.0}]]],
	# leaning back against the fish
	"shelter": [1.6, true, [[0.0, {"swR": 26.0, "elR": 112.0, "inR": 8.0, "curl": 60.0, "swL": 2.0}], [0.5, {"swR": 27.0, "elR": 111.0, "inR": 8.0, "curl": 60.0, "swL": 4.0, "lean": 1.0}], [1.0, {"swR": 26.0, "elR": 112.0, "inR": 8.0, "curl": 60.0, "swL": 2.0}]]],
	"reel": [0.7, true, [
		[0.0, {"swL": 40.0, "swR": 34.0, "elL": 74.0, "elR": 82.0, "inL": 26.0, "inR": 20.0, "hipL": 26.0, "hipR": 4.0, "kneeL": 36.0, "kneeR": 20.0, "abL": 9.0, "abR": 9.0, "lean": -9.0, "headP": 8.0, "curl": 66.0}],
		[0.5, {"swL": 44.0, "swR": 34.0, "elL": 88.0, "elR": 80.0, "inL": 34.0, "inR": 20.0, "hipL": 28.0, "hipR": 5.0, "kneeL": 40.0, "kneeR": 23.0, "abL": 9.0, "abR": 9.0, "lean": -12.0, "headP": 10.0, "curl": 66.0}],
		[1.0, {"swL": 40.0, "swR": 34.0, "elL": 74.0, "elR": 82.0, "inL": 26.0, "inR": 20.0, "hipL": 26.0, "hipR": 4.0, "kneeL": 36.0, "kneeR": 20.0, "abL": 9.0, "abR": 9.0, "lean": -9.0, "headP": 8.0, "curl": 66.0}]]],
}
## Clinical gait curves: [percent of the cycle, degrees]. The sprint has a higher knee, a longer push and more lean than the run.
const WALK := {"hip": [[0, 28], [10, 24], [20, 14], [30, 4], [40, -5], [50, -11], [60, -4], [70, 12], [80, 25], [90, 30]],
	"knee": [[0, 5], [12, 17], [20, 15], [30, 8], [40, 5], [50, 11], [60, 36], [72, 60], [82, 42], [93, 8]],
	"ankle": [[0, 0], [7, -6], [20, 4], [30, 7], [45, 10], [55, -2], [62, -17], [72, -6], [82, 1]]}
const SPRINT := {"hip": [[0, 44], [10, 32], [20, 10], [32, -20], [45, -12], [60, 24], [75, 66], [87, 62]],
	"knee": [[0, 22], [12, 38], [25, 22], [34, 14], [45, 52], [58, 112], [68, 124], [80, 92], [92, 36]],
	"ankle": [[0, -4], [12, 16], [25, 0], [34, -30], [50, -14], [70, 0], [90, -2]]}

static func _curve(k: Array, t: float) -> float:
	var n := k.size()
	t = fposmod(t, 1.0) * 100.0
	var P: Array = []
	var V: Array = []
	for q in range(n - 2, n): P.append(k[q][0] - 100.0); V.append(k[q][1])
	for q in n: P.append(k[q][0]); V.append(k[q][1])
	for q in 3: P.append(k[q][0] + 100.0); V.append(k[q][1])
	var i := 1
	while i < P.size() - 3 and P[i + 1] <= t: i += 1
	var h: float = P[i + 1] - P[i]
	var u: float = (t - P[i]) / h
	var m0: float = (V[i + 1] - V[i - 1]) / float(P[i + 1] - P[i - 1]) * h
	var m1: float = (V[i + 2] - V[i]) / float(P[i + 2] - P[i]) * h
	return (2 * u * u * u - 3 * u * u + 1) * V[i] + (u * u * u - 2 * u * u + u) * m0 + (-2 * u * u * u + 3 * u * u) * V[i + 1] + (u * u * u - u * u) * m1

static func gait(K: Dictionary, t: float, arm: float, elb: float, lean: float, yaw: float, roll: float, flight: float) -> Dictionary:
	var p := BASE.duplicate()
	var s := sin(TAU * t)
	var c := cos(TAU * t)
	for q in [["L", 0.0], ["R", 0.5]]:
		p["hip" + q[0]] = _curve(K.hip, t + q[1]) + lean * 0.5
		p["knee" + q[0]] = _curve(K.knee, t + q[1])
		p["ank" + q[0]] = _curve(K.ankle, t + q[1])
	p.swL = -c * arm + arm * 0.15
	p.swR = c * arm + arm * 0.15
	p.elL = elb - c * elb * 0.3
	p.elR = elb + c * elb * 0.3
	p.lean = lean
	p.yawP = -c * yaw
	p.yawS = c * yaw * 1.3
	p.roll = s * roll
	p.headP = -lean * 0.7
	p.dz = flight * pow(maxf(0.0, cos(2.0 * TAU * (t - 0.42))), 2.0)
	if flight > 0.0: p.curl = 48.0
	return p

static func _key(keys: Array, t: float) -> Dictionary:
	var i := 0
	while i < keys.size() - 2 and keys[i + 1][0] <= t: i += 1
	var u: float = smoothstep(0.0, 1.0, (t - keys[i][0]) / maxf(0.001, keys[i + 1][0] - keys[i][0]))
	var p := BASE.duplicate()
	for k in p:
		var a: Variant = keys[i][1].get(k, BASE[k])
		var b: Variant = keys[i + 1][1].get(k, BASE[k])
		p[k] = a if a is bool else lerpf(a, b, u)
	return p

# rotations about the body axes: x to the character's left, y up, z to the front
static func _x(a: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(a))
static func _r(a: float) -> Basis: return Basis(Vector3.FORWARD, deg_to_rad(a))
static func _t(a: float) -> Basis: return Basis(Vector3.UP, deg_to_rad(a))

## Global turn of every bone away from its rest direction.
static func _solve(p: Dictionary, down: Dictionary) -> Dictionary:
	var G := {"Root": Basis.IDENTITY}
	G.pelvis = _x(p.body) * _t(p.yawP) * _r(p.roll)
	var ch: Basis = G.pelvis
	for b in ["spine_01", "spine_02", "spine_03"]:
		ch = ch * _x(p.lean / 3.0) * _t((p.yawS - p.yawP) / 3.0) * _r(-p.roll / 3.0)
		G[b] = ch
	G.neck_01 = ch * _x(p.headP * 0.4) * _t(p.headY * 0.4)
	G.head = G.neck_01 * _x(p.headP * 0.6) * _t(p.headY * 0.6)
	for q in [["l", "L", 1.0], ["r", "R", -1.0]]:
		var s: String = q[0]
		var S: String = q[1]
		var g: float = q[2]
		G["clavicle_" + s] = ch
		var t: Basis = G.pelvis * _r(-g * p["ab" + S]) * _x(-p["hip" + S])
		G["thigh_" + s] = t * down["leg" + s]
		var c: Basis = t * _x(p["knee" + S])
		G["calf_" + s] = c * down["leg" + s]
		var f: Basis = c * _x(-p["ank" + S]) * _r(g * p["ab" + S] * (1.0 if p.ground else 0.0))
		G["foot_" + s] = f
		G["ball_" + s] = f * _x(-maxf(0.0, -p["ank" + S]))
		var A: Basis = ch * _x(-p["sw" + S]) * _r(-g * p["out" + S])
		G["upperarm_" + s] = A * down[s][0]
		var E: Basis = A * _x(-p["el" + S]) * _r(g * p["in" + S])
		G["lowerarm_" + s] = E * down[s][1]
		G["hand_" + s] = E * down[s][2]
		for fi in ["index", "middle", "ring", "pinky", "thumb"]:
			var h: Basis = G["hand_" + s]
			for j in [1, 2, 3]:
				h = h * _r(g * p.curl * (0.35 if fi == "thumb" else 1.0))
				G["%s_0%d_%s" % [fi, j, s]] = h
	return G

static func _between(a: Vector3, b: Vector3) -> Basis: return Basis(Quaternion(a.normalized(), b.normalized()))

static func has(n: String) -> bool: return n in ["sprint", "stroll", "brolly"] or RECIPES.has(n)

## Adds the animation to a character's player. Track paths are copied from one of its own animations.
static func add(ap: AnimationPlayer, sk: Skeleton3D, name: String) -> bool:
	if ap.has_animation(name): return true
	if not has(name) or not ap.has_animation("walk"): return false
	var like := ap.get_animation("walk")
	var base := ""
	var rot_of := {}
	for i in like.get_track_count():
		var path := String(like.track_get_path(i))
		if like.track_get_type(i) == Animation.TYPE_ROTATION_3D: base = path.get_slice(":", 0)
	if base == "": return false
	var n := sk.get_bone_count()
	var rest := {}
	var head := {}
	var ids := {}
	for i in n:
		var g := sk.get_bone_global_rest(i)
		var b := sk.get_bone_name(i)
		rest[b] = g.basis.orthonormalized()
		head[b] = g.origin
		ids[b] = i
	var down := {}
	for s in ["l", "r"]:
		var j: Array = []
		for b in ["upperarm_", "lowerarm_", "hand_", "middle_01_"]: j.append(head[b + s])
		down[s] = [_between(j[1] - j[0], Vector3.DOWN), _between(j[2] - j[1], Vector3.DOWN), _between(j[3] - j[2], Vector3.DOWN)]
		var leg: Vector3 = head["foot_" + s] - head["thigh_" + s]
		down["leg" + s] = _between(Vector3(leg.x, leg.y, 0), Vector3.DOWN)
	var secs := 0.56 if name == "sprint" else (1.04 if name in ["stroll", "brolly"] else float(RECIPES[name][0]))
	var loop := true if not RECIPES.has(name) else bool(RECIPES[name][1])
	var a := Animation.new()
	a.length = secs
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for b in ids:
		rot_of[b] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(rot_of[b], NodePath("%s:%s" % [base, b]))
	var lift := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(lift, NodePath(base + ":pelvis"))
	var frames := maxi(8, roundi(secs * 24.0))
	var ups: Array = []
	var sole: float = minf(head.ball_l.y, head.ball_r.y)
	for f in frames + 1:
		var t := float(f) / frames
		var p: Dictionary
		if name == "sprint": p = gait(SPRINT, t, 58.0, 92.0, 17.0, 10.0, 1.5, 0.0)
		elif name == "brolly":      # walking with an umbrella: one arm stays up
			p = gait(WALK, t, 20.0, 20.0, 2.0, 5.0, 1.6, 0.0)
			p.merge({"swR": 26.0, "elR": 112.0, "inR": 8.0, "curl": 60.0}, true)
		elif name == "stroll": p = gait(WALK, t, 20.0, 20.0, 2.0, 5.0, 1.6, 0.0)
		else: p = _key(RECIPES[name][2], t)
		var G := _solve(p, down)
		var pos := {}
		for i in n:
			var b := sk.get_bone_name(i)
			var up := sk.get_bone_parent(i)
			var u := sk.get_bone_name(up) if up >= 0 else ""
			if not G.has(b): G[b] = G[u] if u != "" else Basis.IDENTITY
			var par: Basis = G[u] * rest[u] if u != "" else Basis.IDENTITY
			a.rotation_track_insert_key(rot_of[b], t * secs, (par.orthonormalized().inverse() * (G[b] as Basis) * (rest[b] as Basis)).get_rotation_quaternion())
			pos[b] = pos[u] + G[u] * (head[b] - head[u]) if u != "" else head[b]
		var off := 0.0
		if p.ground:          # the lower foot stands on the floor
			var lo := INF
			for s in ["l", "r"]:
				var toe: Vector3 = pos["ball_" + s] + G["ball_" + s] * Vector3(0, 0, 0.07)
				var heel: Vector3 = pos["foot_" + s] + G["foot_" + s] * Vector3(0, sole - head["foot_" + s].y, -0.05)
				lo = minf(lo, minf(minf(pos["ball_" + s].y, toe.y), heel.y))
			off = sole - lo + float(p.dz)
		var pr := sk.get_bone_parent(ids.pelvis)
		var local := sk.get_bone_rest(ids.pelvis).origin
		var into := sk.get_bone_global_rest(pr).basis.inverse() if pr >= 0 else Basis.IDENTITY
		ups.append([t * secs, local, into, off])
	# a sprint leaves the ground: the hips never sink more than a few centimetres below their highest point
	var top := -INF
	for q in ups: top = maxf(top, q[3])
	for q in ups:
		var off: float = maxf(q[3], top - 0.07) if name == "sprint" else q[3]
		a.position_track_insert_key(lift, q[0], q[1] + q[2] * Vector3(0, off, 0))
	ap.get_animation_library("").add_animation(name, a)
	return true
