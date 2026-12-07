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
var refining_progress: ProgressBar
var reagent_inventory_label: Label
var synthesis_progress: ProgressBar
var refining_buttons: Dictionary = {}
var synthesis_buttons: Dictionary = {}
var synthesis_label: Label
var collection_label: Label
var bestiary_panel: PanelContainer
var reactor_controls: Array[Control] = []
var refinery_controls: Array[Control] = []
var synthesis_controls: Array[Control] = []
var ui_elapsed := 0.0
var toast_label: Label
var toast_remaining := 0.0
var machine_completion_flash: Dictionary = {"Extractor": 0.0, "Tank": 0.0}
var machines := [
    {"id":"Reactor", "name":"Primordial Reactor", "cell":Vector2i(0,0), "color":Color("398f6f"), "desc":"Generates Primordial Essence continuously."},
    {"id":"Extractor", "name":"Essence Refinery", "cell":Vector2i(-3,0), "color":Color("7c9b83"), "desc":"Refines Essence into alchemical reagents."},
    {"id":"Tank", "name":"Synthesis Chamber", "cell":Vector2i(3,-1), "color":Color("8556a3"), "desc":"Combines refined reagents into eldritch specimens."},
    {"id":"Grimoire", "name":"Eldritch Grimoire Abstractor", "cell":Vector2i(5,1), "color":Color("b34d70"), "desc":"A dormant, sentient apparatus that will one day interpret the secrets hidden within your creations."}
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
    header.custom_minimum_size.y = 46
    header.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    _style(header, PANEL, 6)
    root.add_child(header)
    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 8)
    header.add_child(header_row)
    var brand := _add_text(header_row,"ELDRITCH ALCHEMY",15,GOLD,true)
    brand.autowrap_mode = TextServer.AUTOWRAP_OFF
    brand.clip_text = true
    brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    essence_label = _add_text(header_row,"0 ESS",14,GREEN,true)
    essence_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    essence_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    essence_label.custom_minimum_size.x = 105
    var bestiary_button := Button.new()
    bestiary_button.text = "BOOK"
    bestiary_button.tooltip_text = "Open the Forbidden Bestiary"
    bestiary_button.custom_minimum_size = Vector2(55,30)
    bestiary_button.pressed.connect(_open_bestiary)
    header_row.add_child(bestiary_button)
    var content := VBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 0)
    root.add_child(content)
    var center := PanelContainer.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    center.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _style(center,Color("171b25"), 2)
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
    cam.position = Vector2(0,-60)
    cam.zoom = Vector2(1.55,1.55)
    cam.enabled = true
    vp.add_child(cam)
    world.call("set_machines",machines)
    var caption := Label.new()
    caption.text = "PAN • ZOOM • SELECT"
    caption.add_theme_font_size_override("font_size",12)
    caption.add_theme_color_override("font_color",GOLD)
    caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    viewport_area.add_child(caption)
    var shortcuts := HBoxContainer.new()
    shortcuts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    shortcuts.position = Vector2(-148,8)
    shortcuts.add_theme_constant_override("separation",3)
    viewport_area.add_child(shortcuts)
    for id in ["Reactor","Extractor","Tank","Grimoire"]:
        var button := Button.new()
        button.text = {"Reactor":"R","Extractor":"F","Tank":"S","Grimoire":"G"}[id]
        button.tooltip_text = {"Reactor":"Primordial Reactor","Extractor":"Essence Refinery","Tank":"Synthesis Chamber","Grimoire":"Eldritch Grimoire Abstractor"}[id]
        button.custom_minimum_size = Vector2(32,32)
        button.pressed.connect(_choose.bind(id))
        shortcuts.add_child(button)
    var sidebar := PanelContainer.new()
    sidebar.custom_minimum_size.y = 0
    _style(sidebar,PANEL, 6)
    content.add_child(sidebar)
    var scroller := ScrollContainer.new()
    scroller.custom_minimum_size.y = 220
    scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sidebar.add_child(scroller)
    detail = VBoxContainer.new()
    detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail.add_theme_constant_override("separation",4)
    scroller.add_child(detail)
    title_label = _add_text(detail,"",17,GOLD,true)
    info_label = _add_text(detail,"",12,Color("c8bdcb"))

    level_label = _add_text(detail,"REACTOR LV. 1",15,GOLD,true)
    reactor_controls.append(level_label)
    rate_label = _add_text(detail,"PRODUCTION  5.0 / SEC",15,GREEN,true)
    reactor_controls.append(rate_label)
    upgrade_button = Button.new()
    upgrade_button.custom_minimum_size.y = 36
    upgrade_button.pressed.connect(_buy_upgrade)
    detail.add_child(upgrade_button)
    reactor_controls.append(upgrade_button)
    offline_label = _add_text(detail,"",13,Color("b6a4c6"))
    reactor_controls.append(offline_label)
    if economy.offline_earned > 0.0:
        offline_label.text = "OFFLINE BONUS: +%s essence" % _format_number(economy.offline_earned)
    refining_label = _add_text(detail,"REFINERY READY",13,GREEN,true)
    refinery_controls.append(refining_label)
    refining_progress = _create_progress_bar(Color("c83d58"))
    detail.add_child(refining_progress)
    refinery_controls.append(refining_progress)
    reagent_inventory_label = _add_text(detail, "REAGENTS  •  ICHOR 0  |  SALTS 0", 11, Color("b6a4c6"))
    refinery_controls.append(reagent_inventory_label)
    for id in ["void_ichor","sepulchral_salts","astral_residue"]:
        var recipe: Dictionary = economy.REAGENTS[id]
        var button := Button.new()
        button.text = "%s  |  %d ESS  |  %ds" % [recipe["name"],int(recipe["cost"]),int(recipe["seconds"])]
        button.custom_minimum_size.y = 30
        button.pressed.connect(_start_refining.bind(id))
        detail.add_child(button)
        refining_buttons[id] = button
        refinery_controls.append(button)
    synthesis_label = _add_text(detail,"SYNTHESIS READY",13,GREEN,true)
    synthesis_controls.append(synthesis_label)
    synthesis_progress = _create_progress_bar(Color("b58ad9"))
    detail.add_child(synthesis_progress)
    synthesis_controls.append(synthesis_progress)
    for id in ["vhor_keth","omm_raal","thul_vess"]:
        var recipe: Dictionary = economy.RECIPES[id]
        var button := Button.new()
        button.custom_minimum_size.y = 36
        button.pressed.connect(_start_synthesis.bind(id))
        detail.add_child(button)
        synthesis_buttons[id] = button
        synthesis_controls.append(button)
    collection_label = _add_text(detail,"SPECIMENS: 0",13,GOLD,true)
    synthesis_controls.append(collection_label)
    bestiary_panel = PanelContainer.new()
    bestiary_panel.set_script(load("res://scripts/bestiary.gd"))
    add_child(bestiary_panel)
    bestiary_panel.call("setup",economy)
    bestiary_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bestiary_panel.visible = false
    toast_label = Label.new()
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toast_label.add_theme_font_size_override("font_size", 15)
    toast_label.add_theme_color_override("font_color", GOLD)
    toast_label.add_theme_color_override("font_shadow_color", Color("000000"))
    toast_label.add_theme_constant_override("shadow_offset_x", 1)
    toast_label.add_theme_constant_override("shadow_offset_y", 2)
    toast_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    toast_label.offset_top = -54
    toast_label.offset_bottom = -18
    toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_label.visible = false
    add_child(toast_label)


func _create_progress_bar(fill_color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.custom_minimum_size = Vector2(0, 14)
    bar.min_value = 0.0
    bar.max_value = 100.0
    bar.value = 0.0
    bar.show_percentage = false
    var track := StyleBoxFlat.new()
    track.bg_color = Color("100f18")
    track.border_color = BORDER
    track.set_border_width_all(1)
    track.set_corner_radius_all(3)
    var fill := StyleBoxFlat.new()
    fill.bg_color = fill_color
    fill.set_corner_radius_all(3)
    bar.add_theme_stylebox_override("background", track)
    bar.add_theme_stylebox_override("fill", fill)
    return bar

func _add_text(parent:Node,text_value:String,font_size:int,color:Color,bold:bool=false)->Label:
    var l := Label.new()
    l.text = text_value
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    if bold: l.add_theme_color_override("font_shadow_color",Color("00000088"))
    parent.add_child(l)
    return l

func _style(panel:PanelContainer,color:Color,margin:int=14)->void:
    var sb := StyleBoxFlat.new()
    sb.bg_color=color
    sb.border_color=BORDER
    sb.set_border_width_all(2)
    sb.set_content_margin_all(margin)
    panel.add_theme_stylebox_override("panel",sb)

func _choose(id:String)->void:
    chosen=id
    for control in reactor_controls:
        control.visible = id == "Reactor"
    for control in refinery_controls:
        control.visible = id == "Extractor"
    for control in synthesis_controls:
        control.visible = id == "Tank"
    for item in machines:
        if item["id"] == id:
            title_label.text = item["name"].to_upper()
            info_label.text = item["desc"]
            world.call("select_machine",id)
            return

var dragging := false
var last_mouse := Vector2.ZERO

func _canvas_to_world(canvas_pos: Vector2) -> Vector2:
    var vp: Viewport = cam.get_viewport()
    var local: Vector2 = canvas_pos * Vector2(vp.size) / viewport_area.size
    return cam.get_screen_center_position() + (local - Vector2(vp.size) * 0.5) / cam.zoom

func _handle_canvas_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            cam.zoom = (cam.zoom * 1.1).clamp(Vector2(0.65, 0.65), Vector2(2.2, 2.2))
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            cam.zoom = (cam.zoom / 1.1).clamp(Vector2(0.65, 0.65), Vector2(2.2, 2.2))
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                dragging = true
                last_mouse = event.position
                var clicked_machine: String = world.call("machine_at", _canvas_to_world(event.position))
                if clicked_machine != "":
                    _choose(clicked_machine)
            else:
                dragging = false
    elif event is InputEventMouseMotion and dragging:
        cam.position -= event.relative * Vector2(cam.get_viewport().size) / viewport_area.size / cam.zoom

func _process(delta: float) -> void:
    var was_refining: String = economy.refining_id
    var was_synthesizing: String = economy.synthesis_id
    economy.tick(delta)
    if was_refining != "" and economy.refining_id == "":
        machine_completion_flash["Extractor"] = 1.0
        _show_feedback("%s REFINED" % economy.REAGENTS[was_refining]["name"].to_upper(), GREEN)
        if bestiary_panel.visible:
            bestiary_panel.call("refresh")
    if was_synthesizing != "" and economy.synthesis_id == "" and economy.last_result != "":
        machine_completion_flash["Tank"] = 1.0
        _show_feedback("SPECIMEN CREATED  •  %s" % economy.last_result, GOLD)
        if bestiary_panel.visible:
            bestiary_panel.call("refresh")
    for machine_id in machine_completion_flash:
        machine_completion_flash[machine_id] = maxf(0.0, float(machine_completion_flash[machine_id]) - delta * 1.5)
    if toast_remaining > 0.0:
        toast_remaining = maxf(0.0, toast_remaining - delta)
        toast_label.modulate.a = clampf(toast_remaining / 0.35, 0.0, 1.0)
        if toast_remaining == 0.0:
            toast_label.visible = false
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
    essence_label.text = _format_number(economy.essence) + " ESS"
    level_label.text = "REACTOR LV. %d" % economy.extractor_level
    rate_label.text = "PRODUCTION  %s / SEC" % _format_number(economy.production_rate())
    upgrade_button.text = "UPGRADE REACTOR  (%s)" % _format_number(float(economy.upgrade_cost()))
    upgrade_button.disabled = economy.essence < economy.upgrade_cost()
    if economy.refining_id != "":
        var refining_recipe: Dictionary = economy.REAGENTS[economy.refining_id]
        var refining_total: float = economy.refining_duration(economy.refining_id)
        var refining_left: float = maxf(0.0, economy.refining_remaining)
        refining_label.text = "REFINING: %s  %.0fs" % [refining_recipe["name"], ceil(refining_left)]
        refining_progress.max_value = refining_total
        refining_progress.value = clampf(refining_total - refining_left, 0.0, refining_total)
        var refining_color := Color("c83d58")
        if economy.refining_id == "sepulchral_salts":
            refining_color = Color("a879d6")
        elif economy.refining_id == "astral_residue":
            refining_color = Color("55cde0")
        var refining_fill := StyleBoxFlat.new()
        refining_fill.bg_color = refining_color
        refining_fill.set_corner_radius_all(3)
        refining_progress.add_theme_stylebox_override("fill", refining_fill)
    else:
        refining_label.text = "REFINERY READY"
        refining_progress.value = 0.0
    reagent_inventory_label.text = "REAGENTS  •  ICHOR %d  |  SALTS %d  |  RESIDUE %d" % [
        int(economy.inventory["void_ichor"]),
        int(economy.inventory["sepulchral_salts"]),
        int(economy.inventory["astral_residue"])
    ]
    for id in refining_buttons:
        var button: Button = refining_buttons[id]
        var unlocked: bool = economy.is_reagent_unlocked(id)
        button.disabled = not economy.can_refine(id)
        if not unlocked:
            button.text = "LOCKED  •  Discover Vhor'Keth"
            button.tooltip_text = "Discover Vhor'Keth to unlock Astral Residue."
        else:
            button.text = "%s  x%d  |  %d ESS" % [economy.REAGENTS[id]["name"], int(economy.inventory[id]), int(economy.REAGENTS[id]["cost"])]
            button.tooltip_text = "Owned: %d  •  %.1fs" % [int(economy.inventory[id]), economy.refining_duration(id)]

    if economy.synthesis_id != "":
        var synthesis_recipe: Dictionary = economy.RECIPES[economy.synthesis_id]
        var synthesis_total: float = economy.synthesis_duration(economy.synthesis_id)
        var synthesis_left: float = maxf(0.0, economy.synthesis_remaining)
        synthesis_label.text = "SYNTHESIZING: %s  %.0fs" % [synthesis_recipe["name"], ceil(synthesis_left)]
        synthesis_progress.max_value = synthesis_total
        synthesis_progress.value = clampf(synthesis_total - synthesis_left, 0.0, synthesis_total)
    elif economy.last_result != "":
        synthesis_progress.value = 0.0
        synthesis_label.text = "LATEST: " + economy.last_result
    else:
        synthesis_label.text = "SYNTHESIS READY"
    collection_label.text = "SPECIMENS: %d  |  KNOWLEDGE: %d" % [economy.specimens.size(),economy.knowledge]
    for id in synthesis_buttons:
        var button: Button = synthesis_buttons[id]
        var recipe: Dictionary = economy.RECIPES[id]
        if not economy.is_species_unlocked(id):
            var unlock_text := "Discover Vhor'Keth" if id == "omm_raal" else "Discover Omm'Raal"
            button.text = "LOCKED  •  " + unlock_text
            button.tooltip_text = "Complete the previous species discovery to unlock this synthesis."
            button.disabled = true
            continue
        var needs: Dictionary = recipe["needs"]
        var ingredients: Array[String] = []
        for reagent in needs:
            ingredients.append("%s %d/%d" % [economy.REAGENTS[reagent]["name"], int(economy.inventory[reagent]), int(needs[reagent])])
        button.text = "%s  (%.0fs)  %s" % [recipe["name"], economy.synthesis_duration(id), ", ".join(ingredients)]
        button.disabled = not economy.can_synthesize(id)
        button.tooltip_text = "Base power %d" % int(recipe["power"])

    _refresh_machine_states()

func _refresh_machine_states() -> void:
    if world == null:
        return
    world.call("set_machine_activity", "Reactor", true, Color("49e59a"), 0.0)
    world.call("set_machine_activity", "Extractor", economy.refining_id != "", Color("d64b68"), float(machine_completion_flash.get("Extractor", 0.0)))
    world.call("set_machine_activity", "Tank", economy.synthesis_id != "", Color("b47ae8"), float(machine_completion_flash.get("Tank", 0.0)))
    world.call("set_machine_activity", "Grimoire", false, Color("ff668f"), 0.0)

func _open_bestiary() -> void:
    bestiary_panel.call("open_bestiary")

func _show_feedback(message: String, color: Color = GOLD) -> void:
    if toast_label == null:
        return
    toast_label.text = message
    toast_label.add_theme_color_override("font_color", color)
    toast_label.modulate.a = 1.0
    toast_label.visible = true
    toast_remaining = 2.2

func _start_synthesis(id:String) -> void:
    if economy.start_synthesis(id):
        _show_feedback("SYNTHESIS STARTED  •  %s" % economy.RECIPES[id]["name"], GOLD)
        _refresh_economy()
    else:
        _show_feedback("NOT ENOUGH REAGENTS OR CHAMBER BUSY", Color("ed8a8a"))

func _start_refining(id:String) -> void:
    if economy.start_refining(id):
        _show_feedback("REFINING STARTED  •  %s" % economy.REAGENTS[id]["name"], GREEN)
        _refresh_economy()
    elif economy.refining_id != "":
        _show_feedback("REFINERY IS BUSY", Color("ed8a8a"))
    else:
        _show_feedback("NOT ENOUGH ESSENCE", Color("ed8a8a"))

func _buy_upgrade() -> void:
    if economy.buy_upgrade():
        _show_feedback("REACTOR UPGRADED  •  LEVEL %d" % economy.extractor_level, GREEN)
        _refresh_economy()
    else:
        _show_feedback("NOT ENOUGH ESSENCE", Color("ed8a8a"))

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and economy != null:
        economy.save_game()
