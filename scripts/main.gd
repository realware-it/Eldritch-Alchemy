extends Control

# M001-A — Modular isometric 2D laboratory, no external sprites.
const GOLD = Color("#d9b77a")
const GREEN = Color("#73e9a0")
const PURPLE = Color("#b68aef")
const PALE = Color("#eee2d3")
const MUTED = Color("#ada5b9")
const BG = Color("#11131e")
const MACHINES = [
	{"id":"reactor","name":"PRIMORDIAL REACTOR","tile":Vector2i(0,0),"color":Color("#63dba0"),"info":"Reactor online. Synthesis will arrive in M001-C."},
	{"id":"extractor","name":"ESSENCE EXTRACTOR","tile":Vector2i(-2,1),"color":Color("#d5a964"),"info":"Condenser ready. Automatic essence production arrives in M001-B."},
	{"id":"containment","name":"CONTAINMENT VAT","tile":Vector2i(2,0),"color":Color("#ac83e4"),"info":"Containment empty. First specimen arrives in M001-C."},
	{"id":"research","name":"RESEARCH DESK","tile":Vector2i(1,-2),"color":Color("#bca58c"),"info":"Research archives currently sealed."}
]
const TILE = Vector2(108,54)
var selected: String = "reactor"
var pan: Vector2 = Vector2.ZERO
var zoom: float = 1.0
var dragging: bool = false
var clock: float = 0.0
var viewport_world: Control
var inspector_title: Label
var inspector_info: Label
var action_button: Button

func _ready() -> void:
	_build_ui()
	_select("reactor")

func _process(delta: float) -> void:
	clock += delta
	if is_instance_valid(viewport_world):
		viewport_world.queue_redraw()

func _style(bg: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	return style

func _text(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _build_ui() -> void:
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation",0)
	add_child(root)
	var nav_panel := PanelContainer.new()
	nav_panel.custom_minimum_size.x = 195
	nav_panel.add_theme_stylebox_override("panel", _style(Color("#211c2b"),Color("#624b69")))
	root.add_child(nav_panel)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation",12)
	nav_panel.add_child(nav)
	nav.add_child(_text("ELDRITCH\nALCHEMY",22,GOLD))
	nav.add_child(_text("SECTOR I · FORGOTTEN LAB",10,MUTED))
	nav.add_child(HSeparator.new())
	for item in ["REACTOR","RESEARCH","BESTIARY","STORE","RELICS"]:
		var button := Button.new()
		button.text = "◆  " + item
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 40
		button.add_theme_stylebox_override("normal", _style(Color("#34303d"),Color("#605369")))
		button.pressed.connect(_nav.bind(item))
		nav.add_child(button)
	var nav_spacer := Control.new()
	nav_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(nav_spacer)
	nav.add_child(_text("M001-A · LAB FOUNDATION",10,GREEN))
	nav.add_child(_text("Right drag: pan\nWheel: zoom",11,MUTED))

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation",0)
	root.add_child(center)
	var header := PanelContainer.new()
	header.custom_minimum_size.y = 61
	header.add_theme_stylebox_override("panel", _style(Color("#27222e"),Color("#624b69")))
	center.add_child(header)
	var counters := HBoxContainer.new()
	counters.alignment = BoxContainer.ALIGNMENT_CENTER
	counters.add_theme_constant_override("separation",22)
	header.add_child(counters)
	counters.add_child(_text("THE FORGOTTEN LAB",13,GOLD))
	counters.add_child(_text("✦ ESSENCE: 0",12,GREEN))
	counters.add_child(_text("◈ ICHOR: 0",12,PURPLE))
	counters.add_child(_text("LVL 01",12,PALE))
	viewport_world = Control.new()
	viewport_world.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_world.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_world.draw.connect(_draw_world)
	viewport_world.gui_input.connect(_world_input)
	center.add_child(viewport_world)

	var inspector := PanelContainer.new()
	inspector.custom_minimum_size.x = 272
	inspector.add_theme_stylebox_override("panel", _style(Color("#211d2a"),Color("#66516f")))
	root.add_child(inspector)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation",17)
	inspector.add_child(details)
	details.add_child(_text("MACHINE INSPECTOR",12,GOLD))
	details.add_child(HSeparator.new())
	inspector_title = _text("",18,PALE)
	inspector_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(inspector_title)
	inspector_info = _text("",13,MUTED)
	inspector_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(inspector_info)
	action_button = Button.new()
	action_button.text = "INSPECT MACHINE"
	action_button.custom_minimum_size.y = 45
	action_button.add_theme_stylebox_override("normal",_style(Color("#286448"),GREEN))
	action_button.pressed.connect(_inspect)
	details.add_child(action_button)
	var details_spacer := Control.new()
	details_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(details_spacer)
	details.add_child(_text("INTERACTIVE PROTOTYPE\nModular machines / no sprites\nIdle economy: next milestone",11,MUTED))

func _nav(tab: String) -> void:
	var targets := {"REACTOR":"reactor","RESEARCH":"research","BESTIARY":"containment","STORE":"extractor","RELICS":"research"}
	_select(str(targets.get(tab,"reactor")))

func _select(machine_id: String) -> void:
	selected = machine_id
	for machine in MACHINES:
		if machine["id"] == selected:
			inspector_title.text = str(machine["name"])
			inspector_info.text = str(machine["info"])
			break
	viewport_world.queue_redraw()

func _inspect() -> void:
	inspector_info.text = "Selected: " + selected.to_upper() + "\nMachine interaction working.\nFurther mechanics unlock in M001-B/C."

func _iso(tile: Vector2) -> Vector2:
	return Vector2((tile.x-tile.y)*TILE.x*0.5,(tile.x+tile.y)*TILE.y*0.5)

func _origin() -> Vector2:
	return viewport_world.size*Vector2(0.5,0.57)+pan

func _machine_pos(machine: Dictionary) -> Vector2:
	return _origin()+_iso(Vector2(machine["tile"]))*zoom

func _world_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = clampf(zoom*1.10,0.55,2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = clampf(zoom/1.10,0.55,2.0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var nearest: String = ""
			var nearest_dist: float = 100000.0
			for machine in MACHINES:
				var distance: float = event.position.distance_to(_machine_pos(machine)+Vector2(0,-40*zoom))
				if distance < 65*zoom and distance < nearest_dist:
					nearest = str(machine["id"])
					nearest_dist = distance
			if nearest != "":
				_select(nearest)
	if event is InputEventMouseMotion and dragging:
		pan += event.relative

func _draw_world() -> void:
	viewport_world.draw_rect(Rect2(Vector2.ZERO,viewport_world.size),BG)
	for x in range(-5,6):
		for y in range(-5,6):
			var p: Vector2 = _origin()+_iso(Vector2(x,y))*zoom
			var half_w: float = TILE.x*zoom*0.5
			var half_h: float = TILE.y*zoom*0.5
			var diamond := PackedVector2Array([p+Vector2(0,-half_h),p+Vector2(half_w,0),p+Vector2(0,half_h),p+Vector2(-half_w,0)])
			var tile_color: Color = Color("#343747") if (x+y)%2 == 0 else Color("#413b4d")
			viewport_world.draw_colored_polygon(diamond,tile_color)
			for j in range(4):
				viewport_world.draw_line(diamond[j],diamond[(j+1)%4],Color("#181b26"),1.0)
	var ordered: Array = MACHINES.duplicate()
	ordered.sort_custom(func(a,b): return a["tile"].x+a["tile"].y < b["tile"].x+b["tile"].y)
	for machine in ordered:
		_draw_machine(machine)

func _draw_machine(machine: Dictionary) -> void:
	var p: Vector2 = _machine_pos(machine)
	var s: float = zoom
	var color: Color = machine["color"]
	var diamond := PackedVector2Array([p+Vector2(0,-25*s),p+Vector2(43*s,0),p+Vector2(0,25*s),p+Vector2(-43*s,0)])
	viewport_world.draw_colored_polygon(diamond,Color("#222a31"))
	for j in range(4):
		viewport_world.draw_line(diamond[j],diamond[(j+1)%4],color,2*s)
	if machine["id"] == "reactor" or machine["id"] == "containment":
		var is_reactor: bool = machine["id"] == "reactor"
		var w: float = (50.0 if is_reactor else 34.0)*s
		var h: float = (105.0 if is_reactor else 77.0)*s
		var top: Vector2 = p-Vector2(w*0.5,h+12*s)
		viewport_world.draw_rect(Rect2(top,Vector2(w,h)),Color("#17262a"))
		var fluid: Color = color
		fluid.a = 0.54+0.10*sin(clock*1.8)
		viewport_world.draw_rect(Rect2(top+Vector2(4,28)*s,Vector2(w-8*s,h-32*s)),fluid)
		viewport_world.draw_rect(Rect2(top,Vector2(w,h)),Color("#b0afa4"),false,4*s)
		var eye: Vector2 = p+Vector2(0,(-53 if is_reactor else -39)*s)
		viewport_world.draw_circle(eye,12*s,Color("#1d2e2a"))
		viewport_world.draw_circle(eye,7*s,Color("#eff5d4"))
		viewport_world.draw_circle(eye,3*s,Color("#15262a"))
		for j in range(5):
			var bubble: Vector2 = top+Vector2((9+j*7)*s,(h-9*s)-fposmod(clock*(8+j*2)+j*12,h*0.52))
			viewport_world.draw_circle(bubble,2*s,Color("#c4fff0"))
	elif machine["id"] == "extractor":
		_draw_box(p+Vector2(0,-20*s),Vector2(39,36)*s,Color("#66625e"))
		_draw_box(p+Vector2(-13*s,-49*s),Vector2(13,25)*s,Color("#b19a70"))
		viewport_world.draw_circle(p+Vector2(0,-24*s),10*s,GREEN)
	elif machine["id"] == "research":
		_draw_box(p+Vector2(0,-15*s),Vector2(53,27)*s,Color("#765842"))
		_draw_box(p+Vector2(0,-36*s),Vector2(27,18)*s,Color("#d7c99e"))
	if machine["id"] == selected:
		viewport_world.draw_arc(p+Vector2(0,5*s),48*s,0,TAU,36,GREEN,2*s)

func _draw_box(center: Vector2, size: Vector2, color: Color) -> void:
	viewport_world.draw_rect(Rect2(center-size*0.5,size),color)
	viewport_world.draw_rect(Rect2(center-size*0.5,size),GOLD,false,maxf(1.0,2*zoom))
