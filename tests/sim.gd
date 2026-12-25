extends SceneTree
## Jugadores con mapa que huyen y se esconden.
## Uso: godot --headless -s tests/sim.gd -- <noche 0-4, 5+ sin fin> <cauto|loco> <partidas>

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var night := int(a[0])
	var games := int(a[2])
	var win := 0
	var time := 0.0
	var hunts := 0
	var why := {}
	for i in games:
		var r := Rules.new(Rules.NIGHTS[night] if night < 5 else Rules.endless(night - 4), 1000 + i)
		hunts += _play(r, a[1] == "cauto")
		if r.over == "won":
			win += 1
			time += r.t
		else:
			var w: String = r.why if r.over != "" else "atasco"
			why[w] = why.get(w, 0) + 1
			if r.over == "": print("  atasco noche %d semilla %d en %s falta %s" % [night + 1, 1000 + i, r.p / Rules.T, r.goal()], " 2got ", r.c / Rules.T, r.mood, r.c_to, r.c_wait, " alarma ", r.dist)
	print("noche %d %s: gana %d%%, %d s de media, %.1f persecuciones, muere por %s" % [night + 1, a[1], 100 * win / games, time / maxi(1, win), float(hunts) / games, why])
	quit()

## Primer paso desde q hacia la baldosa b.
func toward(r: Rules, q: Vector2i, b: Vector2i) -> Vector2:
	if q == b: return Rules.center(b)
	var e := r.field(b)
	var k := 999
	var out := r.p
	for u in Rules.DIRS:
		var a := q + u
		var h := e[a.y * Rules.N + a.x] if Rules.inside(a) else -1
		if h >= 0 and h < k:
			k = h
			out = Rules.center(a)
	return out

func _play(r: Rules, careful: bool) -> int:
	const DT := 0.05
	const N := Rules.N
	var hunts := 0
	var last := -1
	var step := Vector2.ZERO
	var goal := -1
	var hide := -1
	var safe := 0.0
	var tap := false
	while r.over == "" and r.t < 600.0:
		var q := Rules.tile(r.p)
		if r.hidden >= 0:
			# Sale cuando lleva un rato sin oírla cerca.
			safe = safe + DT if r.dist > 6.0 and r.mood != "hunt" else 0.0
			tap = safe > 2.0
			r.step(DT, Vector2.ZERO, r.yaw, false, tap)
			if tap: safe = 0.0
			hunts += r.events.count("spot")
			r.events.clear()
			hide = -1
			last = -1
			continue
		var fear := r.c_on and ((r.mood == "hunt" and r.c_lost < 3.0) or (careful and r.dist < 7.0 and r.sees(r.c, r.p)))
		var k := q.y * N + q.x + (1000 if fear else 0)
		if k != last or fmod(r.t, 0.5) < DT:
			last = k
			goal = -1
			hide = -1
			var end := Rules.START
			var best := 9999
			if fear:
				var d := r.field(q)
				var e := r.field(Rules.tile(r.c))
				var b := -99.0
				for i in r.lockers.size():
					var h := Rules.tile(r.lockers[i].home)
					var x := d[h.y * N + h.x]
					var y := e[h.y * N + h.x]
					if x >= 0 and x < 9 and x < y and not r.sees(r.c, r.lockers[i].home) and 20.0 - x > b:
						b = 20.0 - x
						hide = i
						end = h
				if hide < 0:
					for i in N * N:
						if d[i] < 1 or d[i] > 8 or d[i] >= e[i]: continue
						var w := Vector2i(i % N, i / N)
						var s: float = e[i] - d[i] * 0.4 + (0.0 if r.sees(r.c, Rules.center(w)) else 4.0)
						if s > b:
							b = s
							end = w
			else:
				var real := r.g.duplicate()
				if r.has_key() and r.lock_room >= 0: r._put(r.lock, 0)
				var d := r.field(q)
				for i in r.jobs.size():
					if not r.can(r.jobs[i]): continue
					var h := Rules.tile(r.jobs[i].home)
					var x := d[h.y * N + h.x]
					if x >= 0 and x < best:
						best = x
						goal = i
						end = h
				step = toward(r, q, end)
				r.g = real
				if end == q and goal >= 0 and not Rules.HOLD.has(r.jobs[goal].kind): step = r.jobs[goal].p
				if goal < 0 and r.count == r.need and end == q: step = Rules.center(Vector2i(1, 0))
			if fear: step = toward(r, q, end)
		var to := step - r.p
		var yaw := atan2(to.x, to.y)
		var go := 1.0 if to.length() > 0.12 else 0.0
		var use := false
		if fear or not careful: go *= 1.3
		if hide >= 0 and r.p.distance_to(r.lockers[hide].p) < 1.1 and not (r.mood == "hunt" and r.c_lost < 0.7):
			var f: Vector2 = r.lockers[hide].p - r.p
			yaw = atan2(f.x, f.y)
			tap = not tap
			use = tap
		elif not fear and goal >= 0 and Rules.HOLD.has(r.jobs[goal].kind) and r.p.distance_to(r.jobs[goal].p) < 1.3 and not r.jobs[goal].got:
			var f: Vector2 = r.jobs[goal].p - r.p
			yaw = atan2(f.x, f.y)
			go = 0.0
			use = true
		r.step(DT, Vector2(0, go), yaw, true, use)
		hunts += r.events.count("spot")
		if not r.events.is_empty(): last = -1
		r.events.clear()
	return hunts
