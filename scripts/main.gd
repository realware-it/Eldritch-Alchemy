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
var refining_label: Label
var refining_buttons: Dictionary = {}
var ui_elapsed := 0.0
var machines := [
    {"id":"Reactor", "name":"Primordial Reactor", "cell":Vector2i(0,0), "color":Color("398f6f"), "desc":"The heart of forbidden synthesis.\nM001-A: visual and selection only."},
    {"id":"Extractor", "name":"Essence Refinery", "cell":Vector2i(-3,0), "color":Color("7c9b83"), "desc":"Extracts primordial essence.\nIdle production arrives in M001-B."},
    {"id":"Tank", "name":"Synthesis Chamber", "cell":Vector2i(3,-1), "color":Color("8556a3"), "desc":"Combines refined reagents into eldritch specimens."}
]

func _ready() -> void:
    get_window().min_size = Vector2i(360, 640)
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
    header.custom_minimum_size.y = 54
    _style(header, PANEL)
    root.add_child(header)
    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 8)
    header.add_child(header_row)
    _add_text(header_row,"ELDRITCH ALCHEMY",18,GOLD,true)
    var space := Control.new()
    space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header_row.add_child(space)

    essence_label = _add_text(header_row,"ESSENCE  0",16,GREEN,true)
    var content := VBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 0)
    root.add_child(content)
    var nav := PanelContainer.new()
    nav.custom_minimum_size.y = 65
    _style(nav,PANEL)
    content.add_child(nav)
    var nav_box := HBoxContainer.new()
    nav_box.add_theme_constant_override("separation", 4)
    nav.add_child(nav_box)

    for id in ["Reactor","Extractor","Tank"]:
        var button := Button.new()
        button.text = {"Reactor":"REACTOR","Extractor":"REFINE","Tank":"SYNTH"}[id]
        button.custom_minimum_size.y = 42
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(_choose.bind(id))
        nav_box.add_child(button)

    var center := PanelContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    center.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
    vp.size = Vector2i(720,850)
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.gui_disable_input = true
    sub.add_child(vp)
    world = Node2D.new()
    world.set_script(load("res://scripts/laboratory.gd"))
    vp.add_child(world)
    cam = Camera2D.new()
    cam.position = Vector2(0,-34)
    cam.zoom = Vector2(1.0,1.0)
    cam.enabled = true
    vp.add_child(cam)
    world.call("set_machines",machines)
    var caption := Label.new()
    caption.text = "DRAG: PAN   •   SCROLL: ZOOM   •   TAP: SELECT"
    caption.add_theme_font_size_override("font_size",12)
    caption.add_theme_color_override("font_color",GOLD)
    caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    viewport_area.add_child(caption)
    var sidebar := PanelContainer.new()
    sidebar.custom_minimum_size.y = 260
    _style(sidebar,PANEL)
    content.add_child(sidebar)
    detail = VBoxContainer.new()
    detail.add_theme_constant_override("separation",6)
    sidebar.add_child(detail)
    title_label = _add_text(detail,"",17,GOLD,true)
    info_label = _add_text(detail,"",12,Color("c8bdcb"))
    var divider := HSeparator.new()
    detail.add_child(divider)
    level_label = _add_text(detail,"EXTRACTOR LV. 1",15,GOLD,true)
    rate_label = _add_text(detail,"PRODUCTION  5.0 / SEC",15,GREEN,true)
    upgrade_button = Button.new()
    upgrade_button.custom_minimum_size.y = 50
    upgrade_button.pressed.connect(_buy_upgrade)
    detail.add_child(upgrade_button)
    offline_label = _add_text(detail,"",13,Color("b6a4c6"))
    if economy.offline_earned > 0.0:
        offline_label.text = "OFFLINE BONUS: +%s essence" % _format_number(economy.offline_earned)
    refining_label = _add_text(detail,"REFINERY READY",13,GREEN,true)
    for id in ["void_ichor","sepulchral_salts","astral_residue"]:
        var recipe: Dictionary = economy.REAGENTS[id]
        var button := Button.new()
        button.text = "%s  |  %d ESS  |  %ds" % [recipe["name"],int(recipe["cost"]),int(recipe["seconds"])]
        button.custom_minimum_size.y = 34
        button.pressed.connect(_start_refining.bind(id))
        detail.add_child(button)
        refining_buttons[id] = button
    var action := Button.new()
    action.text="SYNTHESIZE  [M001-C]"
    action.disabled = true
    action.custom_minimum_size.y=50
    detail.add_child(action)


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
                    var vp: Viewport = cam.get_viewport()
                    var local: Vector2 = event.position * Vector2(vp.size) / viewport_area.size
                    var world_pos: Vector2 = cam.get_screen_center_position() + (local - Vector2(vp.size)*0.5)/cam.zoom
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
    if economy.refining_id != "":
        refining_label.text = "REFINING: %s  %.0fs" % [economy.REAGENTS[economy.refining_id]["name"],ceil(economy.refining_remaining)]
    else:
        refining_label.text = "REFINERY READY"
    for id in refining_buttons:
        var button: Button = refining_buttons[id]
        button.disabled = economy.refining_id != "" or economy.essence < float(economy.REAGENTS[id]["cost"])
        button.tooltip_text = "Owned: %d" % int(economy.inventory[id])
        button.text = "%s  x%d  |  %d ESS" % [economy.REAGENTS[id]["name"],int(economy.inventory[id]),int(economy.REAGENTS[id]["cost"])]

func _start_refining(id:String) -> void:
    if economy.start_refining(id):
        _refresh_economy()

func _buy_upgrade() -> void:
    if economy.buy_upgrade():
        _refresh_economy()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and economy != null:
        economy.save_game()
