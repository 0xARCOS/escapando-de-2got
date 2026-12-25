extends Control
## Menús, controles, escenas y partida guardada.

const SAVE := "user://escapando.cfg"
const TITLE := "Escapando de 2got"
const NOTES := [
	"Turno 1\n\nEl de la planta de abajo se hace llamar 2got. Lleva años en este hospital y no figura en ningún archivo. No corras por los pasillos: tiene un oído finísimo.",
	"Turno 9\n\nHoy me he metido en una taquilla y ha pasado de largo. Si te ve entrar no sirve de nada. Primero dobla una esquina, luego escóndete.",
	"Turno 14\n\nHan puesto alarmas en los pasillos. Tienen un piloto rojo en el techo. Cuando suenan, viene él antes que los guardias.",
	"Turno 20\n\nLos cuerpos de los pasillos son mudas suyas. Les ponemos una etiqueta para no confundirlos. La que no se deja etiquetar es él.",
	"Turno 23\n\nYa sé por qué nadie llega arriba. 2got viaja en el techo del ascensor. Hay que bajarse en la primera planta y seguir a pie.",
]
const INTRO := ["Recoge dos fusibles y vuelve al ascensor.", "Hay una fuga: cierra las tres válvulas.", "Devuelve la luz al ascensor. Cuidado con las alarmas.", "Etiqueta tres cuerpos y coge la llave.", "La última noche. Haz que todo funcione."]
const WHY := {
	"hunt": ["2got te ha cogido", "Corre, dobla una esquina y escóndete en una taquilla. Si no te ve entrar, pasa de largo."],
	"locker": ["Te ha visto entrar", "La taquilla solo sirve si antes le has perdido de vista."],
}
const DO := { "valve": "Girar", "panel": "Conectar", "tag": "Etiquetar" }
const CREAM := Color("efe6d0")
const RED := Color("c8281e")

var mode := "home"
var back := "home"
var r: Rules
var world: World
var view: SubViewport
var post: ShaderMaterial
var snd := Sound.new()
var night := 0
var endless := 0
var save := { "unlocked": 0, "notes": [], "best": 0, "ending": 0, "sens": 1.0, "bright": 1.0, "caps": true, "calm": false, "volume": 1.0 }

var yaw := 0.0
var pitch := 0.0
var kick := 0.0
var lamp_on := true
var lean := 0.0
var danger := 0.0
var press := {} ## dedos que han empezado sobre un botón
var slip := Vector2.ZERO ## lo que tapan la cámara y las esquinas: izquierda y derecha
var level := 0 ## 0 todo, 1 sin sombras, 2 lo mínimo
var slow_t := 0.0
var slow_n := 0
var no_drag := false
var cut := 0.0
var stage := 0
var beat := -1
var yaw0 := 0.0
var door := 0.0
var lift := 0.0
var face := 0.0
var said := {}
var tips: Array = []
var say_t := 0.0
var cap_t := 0.0
var ding_t := 0.0
var bump_t := 0.0
var wail_t := 30.0
var crawl := -1
var clock := 0.0
var touches := {} ## dedo -> "stick" | "look" | "lamp"
var origin := Vector2.ZERO
var stick := Vector2.ZERO
var mouse_look := false
var is_touch := false

var ui := {}
var bold: Font
var body: Font

func _ready() -> void:
	is_touch = DisplayServer.is_touchscreen_available()
	_load()
	var holder := SubViewportContainer.new()
	holder.set_anchors_preset(PRESET_FULL_RECT)
	holder.stretch = true
	holder.stretch_shrink = 2
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = load("res://post.gdshader")
	holder.material = post
	add_child(holder)
	view = SubViewport.new()
	view.audio_listener_enable_3d = true
	view.positional_shadow_atlas_size = 1024
	view.handle_input_locally = false
	holder.add_child(view)
	world = World.new()
	view.add_child(world)
	add_child(snd)
	snd.setup(world)
	_build_ui()
	_apply()
	title()
	resized.connect(_fit)
	_fit()

# --- Partida guardada ---
func _load() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return
	for k in save: save[k] = c.get_value("s", k, save[k])

func _store() -> void:
	var c := ConfigFile.new()
	for k in save: c.set_value("s", k, save[k])
	c.save(SAVE)

func _apply() -> void:
	world.calm = save.calm
	world.bright = save.bright
	post.set_shader_parameter("bright", save.bright)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, save.volume)))

# --- Interfaz ---
func _label(text: String, size: int, font: Font, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(text: String, act: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_theme_font_override("font", body)
	b.add_theme_font_size_override("font_size", 16)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Color.WHITE if main else CREAM)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.4))
	for k in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		var red: bool = main and k != "disabled"
		s.bg_color = (RED if red else Color(0.07, 0.07, 0.07, 0.9)).lightened(0.08 if k == "hover" else 0.0)
		s.set_corner_radius_all(3)
		s.set_content_margin_all(8)
		if not red:
			s.border_color = Color(CREAM, 0.12 if k == "disabled" else 0.35)
			s.set_border_width_all(1)
		b.add_theme_stylebox_override(k, s)
	b.pressed.connect(act)
	return b

func _panel(id: String, width := 440.0) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.0 if id == "home" else 0.86)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.visible = false
	add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_preset(PRESET_FULL_RECT)
	bg.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = width
	v.add_theme_constant_override("separation", 9)
	c.add_child(v)
	ui[id] = bg
	return v

func _row(parent: Node, items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	for q in items: h.add_child(q)
	parent.add_child(h)
	return h

func _build_ui() -> void:
	bold = load("res://assets/SairaStencilOne-Regular.ttf")
	var v := FontVariation.new()
	v.base_font = load("res://assets/Saira-Variable.ttf")
	v.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 520 }
	body = v
	# Marcador y mandos
	var hud := Control.new()
	hud.set_anchors_preset(PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	ui.hud = hud
	var pads := Control.new()
	pads.set_anchors_preset(PRESET_FULL_RECT)
	pads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pads.draw.connect(_draw_pads.bind(pads))
	hud.add_child(pads)
	ui.pads = pads
	var p := _button("Pausa", pause)
	p.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	p.offset_left = -98
	p.offset_right = -14
	p.offset_top = 12
	p.offset_bottom = 60
	hud.add_child(p)
	var say := _label("", 19, body)
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	say.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	say.offset_top = 78
	say.offset_left = 150
	say.offset_right = -150
	say.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud.add_child(say)
	ui.say = say
	var cap := _label("", 15, body, Color(CREAM, 0.8))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	cap.offset_top = -56
	cap.offset_bottom = -20
	cap.offset_left = 160
	cap.offset_right = -160
	hud.add_child(cap)
	ui.cap = cap
	var job := _label("", 17, body)
	job.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	job.offset_left = 18
	job.offset_top = 12
	job.offset_right = 300
	job.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	job.add_theme_constant_override("outline_size", 5)
	hud.add_child(job)
	ui.job = job
	var mb := _button("Mapa", _map_open)
	mb.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	mb.offset_left = -190
	mb.offset_right = -106
	mb.offset_top = 12
	mb.offset_bottom = 60
	hud.add_child(mb)
	ui.tops = [p, mb]
	# Mapa: el juego se detiene. Se cierra con el botón, tocando en cualquier sitio o con Atrás.
	var plan := Control.new()
	plan.set_anchors_preset(PRESET_FULL_RECT)
	plan.visible = false
	plan.draw.connect(func(): _draw_map(plan))
	plan.gui_input.connect(func(q): if q is InputEventMouseButton and q.pressed: _map_close())
	add_child(plan)
	ui.map = plan
	var shut := _button("Cerrar", _map_close, true)
	shut.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	shut.add_theme_font_size_override("font_size", 19)
	plan.add_child(shut)
	ui.shut = shut
	ui.plan_job = _label("", 18, body)
	plan.add_child(ui.plan_job)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.visible = false
	add_child(black)
	ui.black = black
	# Portada
	var h := _panel("home")
	ui.home.get_child(0).queue_free()
	var g := Gradient.new()
	g.colors = [Color(0, 0, 0, 0.93), Color(0, 0, 0, 0.8), Color(0, 0, 0, 0)]
	g.offsets = [0.0, 0.42, 0.66]
	var gt := GradientTexture2D.new()
	gt.gradient = g
	var shade := TextureRect.new()
	shade.texture = gt
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.home.add_child(shade)
	h.reparent(ui.home)
	h.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	h.offset_left = 36
	h.offset_right = 386
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_label := _label("Escapando\nde 2got", 46, bold, RED)
	name_label.add_theme_constant_override("line_spacing", -18)
	h.add_child(name_label)
	h.add_child(_label("Haz tu turno, no hagas ruido y sal en el ascensor.", 16, body))
	ui.go = _button("Entrar", func(): begin(mini(save.unlocked, 4)), true)
	h.add_child(ui.go)
	ui.more = _button("Noches", _show_nights)
	_row(h, [ui.more, _button("Ajustes", pause)])
	h.add_child(_label("Mejor con auriculares. Contiene sustos y destellos.", 13, body, Color(CREAM, 0.65)))
	# Noches
	var n := _panel("nights", 560)
	n.add_child(_label("Noches", 34, bold))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	n.add_child(grid)
	ui.grid = grid
	ui.stats = _label("", 14, body, Color(CREAM, 0.75))
	n.add_child(ui.stats)
	n.add_child(_button("Volver", title))
	# Notas
	var o := _panel("note", 480)
	ui.note_text = _label("", 20, body, Color("e8dcb8"))
	o.add_child(ui.note_text)
	ui.note_ok = _button("Seguir", _note_close, true)
	o.add_child(ui.note_ok)
	# Final de partida
	var e := _panel("end")
	ui.end_title = _label("", 40, bold)
	ui.end_text = _label("", 17, body)
	e.add_child(ui.end_title)
	e.add_child(ui.end_text)
	ui.end_go = _button("", _end_go, true)
	e.add_child(ui.end_go)
	e.add_child(_button("Inicio", title))
	# Ajustes y pausa
	var s := _panel("pause", 520)
	ui.pause_title = _label("Pausa", 34, bold)
	s.add_child(ui.pause_title)
	for q in [["Brillo", "bright", 0.6, 2.2], ["Giro", "sens", 0.4, 2.5], ["Volumen", "volume", 0.0, 1.0]]:
		var l := _label(q[0], 16, body)
		l.custom_minimum_size.x = 96
		var sl := HSlider.new()
		sl.min_value = q[2]
		sl.max_value = q[3]
		sl.step = 0.05
		sl.value = save[q[1]]
		sl.size_flags_horizontal = SIZE_EXPAND_FILL
		sl.custom_minimum_size.y = 34
		sl.focus_mode = Control.FOCUS_NONE
		sl.value_changed.connect(func(x): save[q[1]] = x; _apply(); _store())
		_row(s, [l, sl])
	var checks := []
	for q in [["Subtítulos de sonidos", "caps"], ["Menos destellos", "calm"]]:
		var c := CheckBox.new()
		c.text = q[0]
		c.button_pressed = save[q[1]]
		c.add_theme_font_override("font", body)
		c.add_theme_font_size_override("font_size", 16)
		c.custom_minimum_size.y = 40
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.focus_mode = Control.FOCUS_NONE
		c.toggled.connect(func(x): save[q[1]] = x; _apply(); _store())
		checks.append(c)
	_row(s, checks)
	ui.quit = _button("Salir al inicio", title)
	_row(s, [_button("Seguir", resume, true), ui.quit])

func _show(id: String) -> void:
	for k in ["home", "nights", "note", "end", "pause", "map"]: ui[k].visible = k == id
	ui.hud.visible = id == ""

func _use_at() -> Vector2: return Vector2(size.x - 84 - slip.y, size.y - 84)
func _lamp_at() -> Vector2: return Vector2(size.x - 186 - slip.y, size.y - 56)
func _stick_at() -> Vector2: return origin if touches.values().has("stick") else Vector2(104 + slip.x, size.y - 100)

## Aparta los mandos de la cámara y de las esquinas redondeadas del móvil.
func _fit() -> void:
	slip = Vector2.ZERO
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.x > 0 and safe.size.x > 0:
			var k := size.x / win.x
			slip = Vector2(maxf(0.0, safe.position.x), maxf(0.0, win.x - safe.end.x)).min(Vector2.ONE * win.x * 0.1) * k
	for i in 2:
		ui.tops[i].offset_right = -14 - i * 98 - slip.y
		ui.tops[i].offset_left = ui.tops[i].offset_right - 90
	ui.job.offset_left = 18 + slip.x
	ui.job.offset_right = 300 + slip.x
	var side: float = (size.x - _plan_size()) / 2 - 22
	ui.shut.offset_right = -14 - slip.y
	ui.shut.offset_left = -14 - slip.y - clampf(side - 14 - slip.y, 90.0, 160.0)
	ui.shut.offset_top = -40
	ui.shut.offset_bottom = 40
	ui.plan_job.position = Vector2(18 + slip.x, 16)
	ui.plan_job.size = Vector2(side - slip.x - 12, 200)

func _plan_size() -> float: return minf(size.y - 32.0, size.x - 270.0 - slip.x - slip.y)

func _map_open() -> void:
	if mode != "play": return
	mode = "map"
	_drop()
	_free_mouse()
	snd.stop()
	ui.plan_job.text = _job_text() + "\n\nLa flecha azul eres tú"
	_show("map")
	ui.map.queue_redraw()

func _map_close() -> void:
	if mode != "map": return
	mode = "play"
	_drop()
	snd.start()
	_grab_mouse()
	_show("")

## Botón que hay bajo el dedo, si se ve y se puede pulsar.
func _button_at(p: Vector2, n: Node = self) -> Button:
	for c in n.get_children():
		if c is SubViewportContainer or (c is CanvasItem and not c.visible): continue
		if c is Button and not c.disabled and c.get_global_rect().grow(8).has_point(p): return c
		var q := _button_at(p, c)
		if q: return q
	return null


## Qué hace ahora mismo el botón de acción.
func _verb() -> String:
	if r.hidden >= 0: return "Salir"
	if r.target >= 0: return DO[r.jobs[r.target].kind] if r.can(r.jobs[r.target]) else ""
	return "Esconder" if r.by >= 0 else ""

func _draw_pads(c: Control) -> void:
	if r.hidden >= 0 and mode == "play":
		var h := size.y / 11.0
		for i in 12: c.draw_rect(Rect2(0, i * h - 6, size.x, h * 0.42), Color(0.01, 0.015, 0.02))
		c.draw_rect(Rect2(0, 0, size.x * 0.13, size.y), Color(0.01, 0.015, 0.02))
		c.draw_rect(Rect2(size.x * 0.87, 0, size.x * 0.13, size.y), Color(0.01, 0.015, 0.02))
	var a := _use_at()
	var verb := _verb()
	if is_touch and r.hidden < 0:
		var s := _stick_at()
		var fast := stick.length() > 1.05
		c.draw_arc(s, 54, 0, TAU, 48, Color(CREAM, 0.5 if fast else 0.22), 3.0 if fast else 1.5, true)
		c.draw_circle(s + stick.limit_length(1.0) * 40, 25, Color(CREAM, 0.4 if fast else 0.22), true, -1.0, true)
	if verb != "":
		c.draw_circle(a, 46, RED if verb != "Salir" else Color(0.1, 0.1, 0.1, 0.9), true, -1.0, true)
		c.draw_string(body, a + Vector2(-44, 6), verb, HORIZONTAL_ALIGNMENT_CENTER, 88, 16, Color.WHITE)
		if not is_touch: c.draw_string(body, a + Vector2(-44, 66), "E", HORIZONTAL_ALIGNMENT_CENTER, 88, 15, CREAM)
		if r.target >= 0 and r.jobs[r.target].prog > 0.0: c.draw_arc(a, 54, -PI / 2, -PI / 2 + TAU * r.jobs[r.target].prog, 64, CREAM, 7.0, true)
	if is_touch:
		var l := _lamp_at()
		c.draw_circle(l, 32, Color("f4e8c4") if lamp_on else Color(0, 0, 0, 0.6), true, -1.0, true)
		c.draw_arc(l, 32, 0, TAU, 40, Color(CREAM, 0.5), 1.5, true)
		c.draw_string(body, l + Vector2(-32, 6), "Luz", HORIZONTAL_ALIGNMENT_CENTER, 64, 15, Color.BLACK if lamp_on else CREAM)
	if r.breath < 0.98 and r.hidden < 0:
		var w := 190.0
		var at := Vector2(size.x / 2 - w / 2, size.y - 18)
		c.draw_rect(Rect2(at, Vector2(w, 5)), Color(0, 0, 0, 0.6))
		c.draw_rect(Rect2(at, Vector2(w * r.breath, 5)), RED if r.tired else CREAM)

func _draw_map(c: Control) -> void:
	var n: int = 6 * r.cfg.size + 3
	c.draw_rect(Rect2(Vector2.ZERO, size), Color("0b0b0a"))
	var k := _plan_size() / n
	var o := (size - Vector2.ONE * n * k) / 2
	c.draw_rect(Rect2(o - Vector2(10, 10), Vector2(n * k + 20, n * k + 20)), Color("d8cba6"))
	for y in n:
		for x in n:
			var q := Vector2i(x, y)
			if r.wall(q) and q != r.lock and q != Vector2i(1, 0): c.draw_rect(Rect2(o + Vector2(q) * k, Vector2(k, k)).grow(0.3), Color("5b5443"))
	var g := r.goal()
	for i in r.rooms.size():
		var q: Dictionary = r.rooms[i]
		var a := o + (Vector2(q.at) + Vector2(0.5, 0.5)) * k
		var hot: bool = g.rooms.has(q.name)
		if hot: c.draw_rect(Rect2(a - Vector2(1.5, 1.5) * k, Vector2(3, 3) * k), Color(RED, 0.4))
		c.draw_string(body, a + Vector2(-2.6 * k, 5), q.name, HORIZONTAL_ALIGNMENT_CENTER, 5.2 * k, 13 if n > 16 else 16, Color("7a120c") if hot else Color("2b261b"))
	if r.lock_room >= 0 and not r.opened: c.draw_rect(Rect2(o + Vector2(r.lock) * k, Vector2(k, k)), RED)
	var up := o + Vector2(1.5, 0.5) * k
	c.draw_rect(Rect2(o + Vector2(k, 0), Vector2(k, k)), RED if g.kind == "lift" else Color("8d8468"))
	c.draw_string(body, up + Vector2(k * 0.8, 5), "Ascensor", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("efe6d0"))
	var p := o + r.p / Rules.T * k
	var f := Vector2(sin(yaw), cos(yaw))
	var e := Vector2(f.y, -f.x)
	c.draw_colored_polygon([p + f * 11, p - f * 7 + e * 7, p - f * 7 - e * 7], Color("0f5fae"))

func _job_text() -> String:
	var g := r.goal()
	var where := ", ".join(g.rooms)
	match g.kind:
		"key": return ("Encuentra la llave de calderas" if r.lock_room >= 0 else "Coge la llave del ascensor") + "\n" + where
		"fuse": return "Recoge los fusibles  %d/%d\n%s" % [g.done, g.all, where]
		"tag": return "Etiqueta los cuerpos  %d/%d\n%s" % [g.done, g.all, where]
		"valve": return "Cierra las válvulas  %d/%d\n%s" % [g.done, g.all, where]
		"panel": return "Conecta el cuadro eléctrico\n" + where
	return "Vuelve al ascensor"

func say(text: String, d := 3.8) -> void:
	ui.say.text = text
	say_t = d

func caption(text: String) -> void:
	if not save.caps: return
	ui.cap.text = "[" + text + "]"
	cap_t = 1.7

func buzz(ms: int) -> void: Input.vibrate_handheld(ms)

# --- Flujo ---
func title() -> void:
	mode = "home"
	_free_mouse()
	r = Rules.new(Rules.NIGHTS[1], 4)
	world.load_level(r)
	r.c_on = true
	r.c = Vector2(Rules.mid(1), Rules.mid(3) + 0.4)
	r.c_dir = PI
	r.p = Vector2(Rules.mid(1), Rules.mid(1) - 0.2)
	yaw = 0.0
	_reset()
	snd.stop()
	ui.black.visible = false
	var u: int = save.unlocked
	ui.go.text = "Entrar" if u == 0 else "Seguir: noche %d" % (u + 1) if u < 5 else "Volver a la noche 5"
	ui.more.disabled = u == 0
	_show("home")

func _show_nights() -> void:
	mode = "nights"
	for c in ui.grid.get_children(): c.queue_free()
	for i in 5:
		var b := _button("Noche %d%s" % [i + 1, "  · nota" if save.notes.has(i) else ""], begin.bind(i))
		b.disabled = i > save.unlocked
		b.custom_minimum_size.x = 180
		ui.grid.add_child(b)
	var e := _button("Sin fin", begin.bind(5), true)
	e.disabled = save.unlocked < 5
	ui.grid.add_child(e)
	var t := "Notas: %d de 5." % save.notes.size()
	if save.unlocked < 5: t += " El modo sin fin se abre al terminar la noche 5."
	elif save.best > 0: t += " Sin fin: has bajado hasta la planta −%d." % save.best
	if save.ending == 1: t += " Queda otro final."
	ui.stats.text = t
	_show("nights")

func begin(n: int, keep := false) -> void:
	night = n
	if n == 5 and not keep: endless = 1
	var cfg: Dictionary = Rules.NIGHTS[n] if n < 5 else Rules.endless(endless)
	r = Rules.new(cfg, randi())
	world.load_level(r)
	mode = "play"
	yaw = 0.0
	_reset()
	snd.start()
	ui.black.visible = false
	_show("")
	say(("%s. " % cfg.name) + (INTRO[n] if n < 5 else "Haz el turno y baja otra planta."), 5.0)
	if n == 0:
		tips = (["Pulgar izquierdo para andar, derecho para mirar", "Tira más de la palanca para correr. 2got te oirá", "El mapa marca las salas a las que tienes que ir", "Si te persigue, dobla una esquina y métete en una taquilla azul"] if is_touch
			else ["W A S D para andar, ratón para mirar", "Mayúsculas para correr. 2got te oirá", "M abre el mapa y marca las salas a las que tienes que ir", "Si te persigue, dobla una esquina y métete en una taquilla azul"])
	_grab_mouse()

func _reset() -> void:
	pitch = -0.05
	kick = 0.0
	cut = 0.0
	stage = 0
	beat = -1
	door = 0.0
	lift = 0.0
	face = 0.0
	danger = 0.0
	lean = 0.0
	lamp_on = true
	said = {}
	tips = []
	crawl = -1
	wail_t = 25.0
	world.glow = 0.0
	world.glare = 1.0
	ui.say.text = ""
	ui.cap.text = ""
	_drop()

func _drop() -> void:
	touches.clear()
	stick = Vector2.ZERO
	mouse_look = false

func pause() -> void:
	if mode in ["pause", "dead", "won"]: return
	back = mode
	mode = "pause"
	_drop()
	_free_mouse()
	ui.pause_title.text = "Pausa" if back == "play" else "Ajustes"
	ui.quit.visible = back == "play"
	if back == "play": snd.stop()
	_show("pause")

func resume() -> void:
	mode = back
	if mode == "play":
		snd.start()
		_grab_mouse()
	_show("" if mode == "play" else mode)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and mode == "play": pause()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == "play": pause()
		elif mode == "map": _map_close()
		elif mode == "note": _note_close()
		elif mode == "pause": resume()
		elif mode == "home": get_tree().quit()
		elif mode in ["nights", "end"]: title()

func _note_close() -> void:
	mode = "play"
	_grab_mouse()
	snd.start()
	_show("")

func finish(head: String, text: String, go: String) -> void:
	mode = "end"
	_free_mouse()
	snd.stop()
	ui.end_title.text = head
	ui.end_text.text = text
	ui.end_go.text = go
	ui.black.visible = false
	_show("end")

func _end_go() -> void:
	if r.over == "won":
		if night == 5:
			endless += 1
			begin(5, true)
		elif night < 4: begin(night + 1)
		else: _show_nights()
	else: begin(night)

# --- Controles ---
func _grab_mouse() -> void:
	if not is_touch and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _free_mouse() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _turn(d: Vector2, k: float) -> void:
	# Los giros rápidos llegan más lejos: se da media vuelta de un gesto.
	var v: Vector2 = d * k * save.sens * (1.0 + minf(0.7, d.length() * 0.018))
	yaw -= v.x
	pitch = clampf(pitch - v.y * 0.8, -1.1, 1.1)
	if r.hidden >= 0:
		var u: Vector2i = -r.lockers[r.hidden].dir
		var b := atan2(u.x, u.y)
		yaw = b + clampf(wrapf(yaw - b, -PI, PI), -0.6, 0.6)
		pitch = clampf(pitch, -0.35, 0.35)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		is_touch = true
		# Un dedo que empieza sobre un botón no mueve la cámara ni la palanca.
		if e.pressed and _button_at(e.position):
			press[e.index] = true
			return
		if not e.pressed and press.erase(e.index): return
		if e.pressed and mode == "map":
			_map_close()
			return
	if e.is_action_pressed("ui_cancel"):
		if mode == "play": pause()
		elif mode == "map": _map_close()
		elif mode == "pause": resume()
		return
	if mode == "map" and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_M, KEY_TAB]:
		_map_close()
		return
	if mode != "play": return
	if e is InputEventScreenTouch:
		if not e.pressed:
			if touches.get(e.index) == "stick": stick = Vector2.ZERO
			touches.erase(e.index)
		elif e.position.distance_to(_lamp_at()) < 42:
			lamp_on = not lamp_on
			touches[e.index] = "look"
		elif e.position.distance_to(_use_at()) < 66 and _verb() != "": touches[e.index] = "use"
		elif e.position.x < size.x * 0.42 and not touches.values().has("stick"):
			touches[e.index] = "stick"
			origin = e.position
		else: touches[e.index] = "look"
	elif e is InputEventScreenDrag:
		match touches.get(e.index, ""):
			"stick":
				var d: Vector2 = e.position - origin
				# Si el pulgar se va lejos, la palanca lo sigue.
				if d.length() > 84.0: origin = e.position - d.limit_length(84.0)
				d = e.position - origin
				var l := d.length()
				stick = Vector2.ZERO if l < 7.0 else d / l * (1.3 if l > 66.0 else clampf((l - 7.0) / 36.0, 0.25, 1.0))
			"look", "use": _turn(e.relative, 0.0062)
	elif is_touch: return
	elif e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _turn(e.screen_relative, 0.0024)
		elif mouse_look: _turn(e.relative, 0.0050)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			mouse_look = e.pressed
			if e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: _grab_mouse()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: lamp_on = not lamp_on
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: lamp_on = not lamp_on
			KEY_M, KEY_TAB: _map_open()

func _side(at: Vector2) -> String:
	var d := (at - r.p).normalized()
	var s := -cos(yaw) * d.x + sin(yaw) * d.y
	return "a tu derecha" if s > 0.45 else "a tu izquierda" if s < -0.45 else "cerca"

# --- Bucle ---
func _process(dt: float) -> void:
	if mode == "play": _watch(dt)
	dt = minf(dt, 0.05)
	if mode in ["pause", "note", "end", "map"]: return
	clock += dt
	say_t -= dt
	cap_t -= dt
	ui.say.modulate.a = clampf(say_t * 2.0, 0.0, 1.0)
	ui.cap.modulate.a = clampf(cap_t * 2.0, 0.0, 1.0)
	kick *= exp(-dt * 6.0)
	match mode:
		"home", "nights": _home(dt)
		"play": _play(dt)
		"dead": _dead(dt)
		"won": _won(dt)
	if mode == "end": return
	world.draw(dt, { "pitch": pitch, "yaw": yaw, "cut": mode in ["dead", "won"], "door": door, "lift": lift, "face": face, "kick": kick, "lean": lean })
	post.set_shader_parameter("seed", 0.0 if save.calm else randf())
	post.set_shader_parameter("danger", danger)
	ui.pads.queue_redraw()

## Si el móvil no llega a unos 40 fotogramas por segundo, quita lo que más cuesta.
func _watch(dt: float) -> void:
	if dt > 0.25: return
	slow_t += dt
	slow_n += 1
	if slow_t < 2.5: return
	if slow_n / slow_t < 40.0 and level < 2:
		level += 1
		_quality()
	slow_t = 0.0
	slow_n = 0

func _quality() -> void:
	world.quality(level)
	view.get_parent().stretch_shrink = 3 if level == 2 else 2

func _home(_dt: float) -> void:
	var u := fmod(clock, 7.0)
	r.light = true
	if u > 3.3 and u < 3.6 and stage != int(clock / 7.0) + 1:
		stage = int(clock / 7.0) + 1
		r.c_walked += 0.42
	yaw = 0.24 + sin(clock * 0.3) * 0.03
	pitch = -0.06

func _play(dt: float) -> void:
	var k := func(a: Key, b: Key) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))
	var m := Vector2(stick.x, -stick.y)
	var keys := Vector2(k.call(KEY_D, KEY_D) - k.call(KEY_A, KEY_A), k.call(KEY_W, KEY_UP) - k.call(KEY_S, KEY_DOWN))
	if keys != Vector2.ZERO: m = keys.normalized() * (1.3 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	yaw += (k.call(KEY_LEFT, KEY_LEFT) - k.call(KEY_RIGHT, KEY_RIGHT)) * 2.6 * dt
	var use: bool = touches.values().has("use") or k.call(KEY_E, KEY_SPACE) > 0.0 or (not is_touch and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and mouse_look)
	r.step(dt, m, yaw, lamp_on, use)
	world.bob += dt * r.vel.length() * 0.95
	lean = lerpf(lean, -m.x * 0.018, minf(1.0, dt * 8.0))
	var hunted := r.c_on and r.mood == "hunt"
	var fear := clampf(1.0 - r.dist / 10.0, 0.0, 1.0)
	danger = lerpf(danger, maxf(fear * 0.6, 0.45 + fear * 0.55 if hunted else 0.0), minf(1.0, dt * 3.0))
	var mon := World.at(r.c, 1.6)
	if r.c_on and r.c_moving:
		var c := floori(r.c_walked / 1.5)
		if c != crawl:
			crawl = c
			snd.play_at("bones", mon, 3.0, randf_range(0.85, 1.15))
			if hunted and r.dist < 4.0 and not save.calm: kick += randf_range(-0.012, 0.012)
			if r.dist < 7.0: buzz(14)
			if r.dist < 9.0: caption("pasos de 2got " + _side(r.c))
	elif r.c_on and r.dist < 4.0 and cap_t < 0.0: caption("2got respira " + _side(r.c))
	if say_t < 0.0 and not tips.is_empty() and not hunted: say(tips.pop_front(), 4.5)
	if r.lock_room >= 0 and not r.opened and not r.has_key() and r.p.distance_to(Rules.center(r.lock)) < 2.2: _tell("lock", "Cerrado. Busca la llave: el mapa marca dónde está")
	if r.target >= 0 and not r.can(r.jobs[r.target]): _tell("panel", "Primero recoge los fusibles que faltan")
	ui.job.text = _job_text()
	var f := {}
	for q in r.jobs:
		if not q.got and (f.is_empty() or r.p.distance_to(q.p) < r.p.distance_to(f.p)): f = q
	if r.count == r.need:
		ding_t -= dt
		if ding_t < 0.0:
			ding_t = 3.4
			snd.play_at("ding", World.at(Vector2(Rules.mid(1), Rules.mid(0)), 2.0), 2.0)
	wail_t -= dt
	if wail_t < 0.0 and r.c_on:
		wail_t = randf_range(28.0, 55.0)
		snd.play("wail", -14.0, randf_range(0.8, 1.05))
	if world.spark: snd.play_at("warn", world.sparks.position, -8.0, randf_range(0.9, 1.3))
	var open: bool = r.count == r.need and r.p.y < 2.6 * Rules.T and Rules.tile(r.p).x == 1
	door = lerpf(door, 1.0 if open else 0.0, minf(1.0, dt * 3.5))
	lift = 0.9 * door
	snd.tick(dt, danger, mon, r.c_on, World.at(f.p, 1.0) if not f.is_empty() else Vector3.ZERO, not f.is_empty(), hunted)
	for e in r.events: _event(e)
	r.events.clear()

func _event(e: String) -> void:
	match e:
		"step": snd.play("step%d" % (randi() % 3), -8.0 if r.vel.length() < 3.2 else -2.0, randf_range(0.92, 1.08))
		"bump": snd.play("bump", -10.0)
		"on", "off": snd.play(e, -4.0)
		"tired": caption("te falta el aire")
		"hide":
			snd.play("locker")
			buzz(30)
			var u: Vector2i = -r.lockers[r.hidden].dir
			yaw = atan2(u.x, u.y)
			pitch = 0.0
			_tell("hide", "Espera a que se aleje. Pulsa Salir cuando no lo oigas")
		"leave": snd.play("locker", 0.0, 1.15)
		"use": snd.play("valve", -4.0)
		"unlock":
			snd.play("unlock")
			say("Calderas abierta", 2.5)
		"alarm":
			snd.play("alarm")
			buzz(80)
			say("Alarma: 2got viene hacia aquí", 3.0)
		"heard":
			snd.play_at("wake", World.at(r.c, 1.6), 0.0, 1.3)
			caption("2got ha oído algo")
		"spot":
			snd.play("wail", 0.0, 1.1)
			snd.play("wake", -4.0)
			buzz(250)
			kick = 0.05
			say("¡Corre!", 1.6)
		"lost": say("Te ha perdido de vista. Sigue buscándote", 2.5)
		"fuse", "key", "valve", "panel", "tag":
			snd.play({ "fuse": "fuse", "key": "key", "valve": "steam", "panel": "panel", "tag": "note" }[e])
			buzz(35)
		"ready":
			say("Todo listo. Vuelve al ascensor", 4.0)
			ding_t = 1.0
		"wake":
			snd.play(e)
			buzz(200)
			kick = 0.04
			say("Ya no estás solo", 2.5)
		"note":
			snd.play(e)
			if night < 5:
				if not save.notes.has(night): save.notes.append(night)
				_store()
				ui.note_text.text = NOTES[night]
				mode = "note"
				_drop()
				_free_mouse()
				snd.stop()
				_show("note")
			else: say("Una nota en blanco. Alguien borró el texto", 2.5)
		"dead":
			snd.stop()
			snd.play("scream", 3.0)
			buzz(500)
			mode = "dead"
			cut = 0.0
			ui.hud.visible = false
			_drop()
		"won":
			mode = "won"
			cut = 0.0
			stage = 0
			yaw0 = yaw
			ui.hud.visible = false
			_drop()
			snd.play("door")

func _tell(id: String, text: String) -> void:
	if said.has(id): return
	said[id] = true
	say(text, 4.5)

## La criatura delante de la cara.
func _lunge(u: float) -> void:
	var c := world.creature
	var f := Vector2(sin(yaw), cos(yaw))
	var z := 1.3 - minf(0.72, u * 5.0)
	pitch *= exp(-0.3)
	c.visible = true
	c.rotation.y = yaw + PI
	var k := floori(u * (6.0 if save.calm else 18.0))
	if k != beat:
		beat = k
		c.pose(k * 3 + 1, 1.0)
		c.bone("head", -0.1, randf_range(-0.1, 0.1), randf_range(-0.35, 0.35))
		kick = 0.0 if save.calm else randf_range(-0.07, 0.07)
	# La cara siempre delante de los ojos, sea cual sea la postura.
	c.position = Vector3.ZERO
	c.position = world.cam.position + Vector3(f.x, 0.0, f.y) * z - c.basis * c.face_at()
	world.glare = 0.12
	face = 0.35 if r.light else 0.8

func _dead(dt: float) -> void:
	cut += dt
	_lunge(cut)
	if cut > 0.95:
		ui.black.visible = true
		face = 0.0
	if cut > 1.8: finish(WHY[r.why][0], WHY[r.why][1], "Otra vez")

func _won(dt: float) -> void:
	cut += dt
	var u := cut
	var last := night == 4
	var good: bool = last and save.notes.size() == 5
	var e := minf(1.0, u / 0.7)
	var c := world.creature
	if u < 3.1:
		yaw = yaw0 + wrapf(-yaw0, -PI, PI) * e * e * (3.0 - 2.0 * e)
		pitch *= 0.9
		r.p = r.p.lerp(Vector2(Rules.mid(1), Rules.mid(0) - 0.35), minf(1.0, dt * 5.0))
		r.light = true
		lift = 1.3
		world.glare = 0.15 if u > 0.7 else 1.0
		door = 1.0 - pow(clampf((u - 1.1) / 2.0, 0.0, 1.0), 1.6)
		var q := clampf((u - 0.9) / 2.15, 0.0, 1.0)
		c.visible = u > 0.5
		c.position = Vector3(Rules.mid(1), 0, lerpf(Rules.mid(5), Rules.T + 0.75, q * q))
		c.rotation.y = PI
		var k := floori(q * q * 22.0)
		if k != stage:
			stage = k
			c.pose(k, q * 0.8)
			if k % 4 == 1: snd.play("bones", lerpf(-14.0, 0.0, q))
		return
	if stage < 1000:
		stage = 1000
		snd.play("slam")
		kick = 0.06
		buzz(200)
		door = 0.0
		world.glare = 1.0
		if last:
			c.visible = false
			r.light = false
			lift = 1.3
			snd.start()
		else: ui.black.visible = true
	if stage == 1000 and u > 3.9:
		stage = 1001
		snd.play("slam", -3.0)
	if not last:
		if u > 5.0:
			if night < 4: save.unlocked = maxi(save.unlocked, night + 1)
			else: save.best = maxi(save.best, endless)
			_store()
			var s := roundi(r.t)
			var t := "%d min %d s." % [s / 60, s % 60]
			if night < 4: finish("Has salido", t + ("" if save.notes.has(night) else " En esta noche quedaba una nota por encontrar."), "Noche %d" % (night + 2))
			else: finish("Planta −%d superada" % endless, t, "Bajar otra planta")
		return
	# Última noche: 2got viaja en el techo de la cabina.
	lift = 1.3 * (0.2 if randf() < 0.1 and not save.calm else 1.0)
	if not good and u > 6.0:
		if u < 7.1: yaw = lerpf(0.0, PI, smoothstep(6.0, 7.0, u))
		elif stage < 2000:
			stage = 2000
			cut = 100.0
			snd.stop()
			snd.play("scream", 3.0)
			buzz(500)
	if cut >= 100.0:
		_lunge(cut - 100.0)
		if cut > 100.95: ui.black.visible = true
		if cut > 101.8: _ending(1)
	elif good:
		if u > 4.6: ui.black.visible = true
		if u > 8.5: _ending(2)

func _ending(n: int) -> void:
	save.unlocked = 5
	save.ending = maxi(save.ending, n)
	_store()
	if n == 1: finish("Final 1: subió contigo", "2got iba en el techo de la cabina. Alguien lo dejó escrito: busca las notas que te faltan (%d)." % (5 - save.notes.size()), "Noches")
	else: finish("Final 2: a pie", "Te bajaste en la primera planta y subiste andando. El ascensor llegó arriba sin ti. Lo oíste abrirse. Y oíste a 2got buscar dentro.", "Noches")
