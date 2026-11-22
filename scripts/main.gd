extends Control

const BG := Color("10121b")
const PANEL := Color("22202d")
const BORDER := Color("65536d")
const GOLD := Color("e0bf87")
const GREEN := Color("75df97")

var viewport_area: Control
var world: Node2D
var cam: Camera2D
var detail: VBoxContainer
var title_label: Label
var info_label: Label
var chosen := "Reactor"
var economy = preload("res://scripts/idle_economy.gd").new()
var essence_label: Label
var rate_label: Label
var level_label: Label
var upgrade_button: Button
var offline_label: Label
var ui_elapsed := 0.0
var machines := [
    {"id":"Reactor", "name":"Primordial Reactor", "cell":Vector2i(0,0), "color":Color("398f6f"), "desc":"The heart of forbidden synthesis.\nM001-A: visual and selection only."},
    {"id":"Extractor", "name":"Essence Extractor", "cell":Vector2i(-3,0), "color":Color("7c9b83"), "desc":"Extracts primordial essence.\nIdle production arrives in M001-B."},
    {"id":"Tank", "name":"Containment Tank", "cell":Vector2i(3,-1), "color":Color("8556a3"), "desc":"A glass chamber for unstable specimens."},
    {"id":"Research", "name":"Research Desk", "cell":Vector2i(1,3), "color":Color("9c7750"), "desc":"Research forbidden alchemical formulas."}
]

func _ready() -> void:
    get_window().min_size = Vector2i(950, 570)
    economy.load_game()
    _build_ui()
    _choose("Reactor")
    _refresh_economy()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 0)
    add_child(root)
    var header := PanelContainer.new()
    header.custom_minimum_size.y = 65
    _style(header, PANEL)
    root.add_child(header)
    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 22)
    header.add_child(header_row)
    _add_text(header_row,"ELDRITCH  ALCHEMY",26,GOLD,true)
    var space := Control.new()
    space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_row.add_child(space)
    _add_text(header_row,"M001-B  /  IDLE ECONOMY",14,Color("b3a8b9"))
    essence_label = _add_text(header_row,"ESSENCE  0",16,GREEN,true)
    var content := HBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 0)
    root.add_child(content)
    var nav := PanelContainer.new()
    nav.custom_minimum_size.x = 165
    _style(nav,PANEL)
    content.add_child(nav)
    var nav_box := VBoxContainer.new()
    nav_box.add_theme_constant_override("separation", 10)
    nav.add_child(nav_box)
    _add_text(nav_box,"  SECTORS",13,GOLD,true)
    for id in ["Reactor","Extractor","Tank","Research"]:
        var button := Button.new()
        button.text = id.to_upper()
        button.custom_minimum_size.y = 49
        button.pressed.connect(_choose.bind(id))
        nav_box.add_child(button)
    _add_text(nav_box,"",12,GOLD)
    _add_text(nav_box,"  BESTIARY [LOCKED]",12,Color("77707d"))
    _add_text(nav_box,"  STORE [LOCKED]",12,Color("77707d"))
    _add_text(nav_box,"  RELICS [LOCKED]",12,Color("77707d"))
    var center := PanelContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style(center,Color("171b25"))
    content.add_child(center)
    viewport_area = Control.new()
    viewport_area.clip_contents = true
    viewport_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    viewport_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
    viewport_area.mouse_filter = Control.MOUSE_FILTER_STOP
    viewport_area.gui_input.connect(_handle_canvas_input)
    center.add_child(viewport_area)
    var sub := SubViewportContainer.new()
    sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sub.stretch = true
    sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
    viewport_area.add_child(sub)
    var vp := SubViewport.new()
    vp.transparent_bg = false
    vp.size = Vector2i(900,650)
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.gui_disable_input = true
    sub.add_child(vp)
    world = Node2D.new()
    world.set_script(load("res://scripts/laboratory.gd"))
    vp.add_child(world)
    cam = Camera2D.new()
    cam.position = Vector2(0,-34)
    cam.enabled = true
    vp.add_child(cam)
    world.call("set_machines",machines)
    var caption := Label.new()
    caption.text = "DRAG TO PAN  |  MOUSE WHEEL TO ZOOM  |  CLICK A MACHINE"
    caption.add_theme_font_size_override("font_size",12)
    caption.add_theme_color_override("font_color",GOLD)
    caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    viewport_area.add_child(caption)
    var sidebar := PanelContainer.new()
    sidebar.custom_minimum_size.x = 265
    _style(sidebar,PANEL)
    content.add_child(sidebar)
    detail = VBoxContainer.new()
    detail.add_theme_constant_override("separation",18)
    sidebar.add_child(detail)
    title_label = _add_text(detail,"",23,GOLD,true)
    info_label = _add_text(detail,"",16,Color("c8bdcb"))
    var divider := HSeparator.new()
    detail.add_child(divider)
    _add_text(detail,"STABILITY       100%",15,GREEN,true)
    _add_text(detail,"LABORATORY      LEVEL 1",15,GOLD,true)
    level_label = _add_text(detail,"EXTRACTOR LV. 1",15,GOLD,true)
    rate_label = _add_text(detail,"PRODUCTION  5.0 / SEC",15,GREEN,true)
    upgrade_button = Button.new()
    upgrade_button.custom_minimum_size.y = 50
    upgrade_button.pressed.connect(_buy_upgrade)
    detail.add_child(upgrade_button)
    offline_label = _add_text(detail,"",13,Color("b6a4c6"))
    if economy.offline_earned > 0.0:
        offline_label.text = "OFFLINE BONUS: +%s essence" % _format_number(economy.offline_earned)
    var action := Button.new()
    action.text="SYNTHESIZE  [M001-C]"
    action.disabled = true
    action.custom_minimum_size.y=50
    detail.add_child(action)
    _add_text(detail,"Extractor generates essence automatically.\nSynthesis arrives in M001-C.",13,Color("9f98a9"))

func _add_text(parent:Node,text_value:String,font_size:int,color:Color,bold:bool=false)->Label:
    var l := Label.new()
    l.text = text_value
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    if bold: l.add_theme_color_override("font_shadow_color",Color("00000088"))
    parent.add_child(l)
    return l

func _style(panel:PanelContainer,color:Color)->void:
    var sb := StyleBoxFlat.new()
    sb.bg_color=color
    sb.border_color=BORDER
    sb.set_border_width_all(2)
    sb.set_content_margin_all(14)
    panel.add_theme_stylebox_override("panel",sb)

func _choose(id:String)->void:
    chosen=id
    for item in machines:
        if item["id"] == id:
            title_label.text = item["name"].to_upper()
            info_label.text = item["desc"]
            world.call("select_machine",id)
            return

var dragging := false
var last_mouse := Vector2.ZERO
func _handle_canvas_input(event:InputEvent)->void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            cam.zoom = (cam.zoom * 1.1).clamp(Vector2(0.65,0.65),Vector2(2.2,2.2))
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            cam.zoom = (cam.zoom / 1.1).clamp(Vector2(0.65,0.65),Vector2(2.2,2.2))
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                dragging=true
                last_mouse=event.position
            else:
                if dragging and event.position.distance_to(last_mouse) < 8:
                    var vp := cam.get_viewport()
                    var local := event.position * Vector2(vp.size) / viewport_area.size
                    var world_pos := cam.get_screen_center_position() + (local - Vector2(vp.size)*0.5)/cam.zoom
                    var found : String = world.call("machine_at",world_pos)
                    if found != "": _choose(found)
                dragging=false
    elif event is InputEventMouseMotion and dragging:
        cam.position -= event.relative * Vector2(cam.get_viewport().size) / viewport_area.size / cam.zoom

func _process(delta: float) -> void:
    economy.tick(delta)
    ui_elapsed += delta
    if ui_elapsed >= 0.15:
        ui_elapsed = 0.0
        _refresh_economy()

func _format_number(value: float) -> String:
    if value >= 1000000000.0:
        return "%.2fB" % (value / 1000000000.0)
    if value >= 1000000.0:
        return "%.2fM" % (value / 1000000.0)
    if value >= 10000.0:
        return "%.1fK" % (value / 1000.0)
    return "%.1f" % value

func _refresh_economy() -> void:
    essence_label.text = "ESSENCE  " + _format_number(economy.essence)
    level_label.text = "EXTRACTOR LV. %d" % economy.extractor_level
    rate_label.text = "PRODUCTION  %s / SEC" % _format_number(economy.production_rate())
    upgrade_button.text = "UPGRADE EXTRACTOR  (%s)" % _format_number(float(economy.upgrade_cost()))
    upgrade_button.disabled = economy.essence < economy.upgrade_cost()

func _buy_upgrade() -> void:
    if economy.buy_upgrade():
        _refresh_economy()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and economy != null:
        economy.save_game()
