extends Control

const BG := Color("10121b")
const PANEL := Color("22202d")
const BORDER := Color("65536d")
const GOLD := Color("e0bf87")
const GREEN := Color("75df97")
const GAME_TICK := 5.0
const ROOMS := [
    {"id":"reactor", "name":"REACTOR", "machines":["Reactor"], "background":"res://assets/lab/bg_reactor.png"},
    {"id":"summoning", "name":"SUMMON", "machines":["Summoner"], "background":"res://assets/lab/bg_summon.png"},
    {"id":"synthesis", "name":"SYNTH", "machines":["SynthesisChamber"], "background":"res://assets/lab/bg_synthesis.png"}
]
const BESTIARY_SCRIPT = preload("res://scripts/bestiary.gd")
var creature_textures: Dictionary = {}
var reagent_textures: Dictionary = {}
var ritual_circle_texture: Texture2D
var green_particles_texture: Texture2D
var purple_particles_texture: Texture2D
var occult_card_frame_texture: Texture2D
var game_tick_accumulator := 0.0
var tick_progress_bar: ProgressBar
var tick_counter_label: Label
var music_player: AudioStreamPlayer
var music_tracks: Array[String] = [
    "res://assets/music/crypt_whispers.mp3",
    "res://assets/music/eldritch_lab.mp3"
]
var music_track_index := -1
var music_muted := true
var music_button: Button
var sfx_manager: Node
var audio_popup: PopupPanel
var music_volume_slider: HSlider
var sfx_volume_slider: HSlider
var sfx_enabled_button: CheckButton
var music_enabled_button: CheckButton
var display_font: Font

var viewport_area: Control
var world: Node2D
var cam: Camera2D
var room_name_label: Label
var current_room_index := -1
var touch_start_position := Vector2.ZERO
var touch_start_valid := false
var drag_candidate_id := ""
var drag_start_screen := Vector2.ZERO
var drag_start_machine_position := Vector2.ZERO
var machine_dragging := false
const MACHINE_DRAG_THRESHOLD := 8.0
var reactor_x_input: SpinBox
var reactor_y_input: SpinBox
var detail: VBoxContainer
var title_label: Label
var info_label: Label
var chosen := ""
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
var reagent_detail_label: Label
var selected_reagent_id := "void_ichor"
var synthesis_buttons: Dictionary = {}
var synthesis_info_popup: Control
var synthesis_info_label: Label
var synthesis_action_button: Button
var selected_synthesis_id := ""
var synthesis_label: Label
var collection_label: Label
var bestiary_panel: PanelContainer
var reactor_controls: Array[Control] = []
var refinery_controls: Array[Control] = []
var synthesis_controls: Array[Control] = []
var ui_elapsed := 0.0
var toast_label: Label
var toast_remaining := 0.0
var discovery_overlay: Control
var discovery_card: PanelContainer
var discovery_symbol_label: Label
var discovery_creature_texture: TextureRect
var discovery_ritual_texture: TextureRect
var discovery_frame_texture: TextureRect
var green_particle_atlas: AtlasTexture
var purple_particle_atlas: AtlasTexture
var discovery_name_label: Label
var discovery_meta_label: Label
var discovery_trait_label: Label
var discovery_reward_label: Label
var discovery_eyebrow_label: Label
var discovery_particles: CPUParticles2D
var dev_panel: HBoxContainer
var dev_tools_popup: PopupPanel
var dev_speed_multiplier: float = 1.0
var dev_speed_button: Button
var dev_reset_dialog: ConfirmationDialog
var dev_mode_button: Button
var machine_completion_flash: Dictionary = {"SynthesisChamber": 0.0}
# MACHINE POSITIONS: edit Vector2(x, y) to move each machine. X = left/right, Y = up/down.
var machines := [
    {"id":"Reactor", "name":"Primordial Reactor", "position":Vector2(10, 50), "cell":Vector2i(0,0), "color":Color("398f6f"), "desc":"Generates Primordial Essence continuously."},
    {"id":"SynthesisChamber", "name":"Synthesis Chamber", "position":Vector2(140, 205), "cell":Vector2i(3,-1), "color":Color("8556a3"), "desc":"Consumes refined reagents and specimens to synthesize new life."},
    {"id":"Summoner", "name":"Summoner", "position":Vector2(140, 0), "cell":Vector2i(5,1), "color":Color("b34d70"), "desc":"Interprets the hidden properties of specimens and channels their eldritch essence."}
]

func _ready() -> void:
    get_window().min_size = Vector2i(360, 640)
    _load_art_assets()
    _load_machine_layout()
    economy.load_game()
    _setup_ui_theme()
    _build_ui()
    _setup_music()
    _setup_sfx()
    _set_room(0, false)
    _refresh_economy()

func _load_art_assets() -> void:
    creature_textures = {
        "vhor_keth": _load_png_texture("res://assets/creatures/vhor_keth.png"),
        "omm_raal": _load_png_texture("res://assets/creatures/omm_raal.png"),
        "thul_vess": _load_png_texture("res://assets/creatures/thul_vess.png")
    }
    reagent_textures = {
        "void_ichor": _load_png_texture_scaled("res://assets/icons/void_ichor_icon.png", 30),
        "sepulchral_salts": _load_png_texture_scaled("res://assets/icons/sepulchral_salts_icon.png", 30),
        "astral_residue": _load_png_texture_scaled("res://assets/icons/astral_residue_icon.png", 30)
    }
    ritual_circle_texture = _load_png_texture("res://assets/effects/ritual_circle.png")
    green_particles_texture = _load_png_texture("res://assets/effects/green_particles.png")
    purple_particles_texture = _load_png_texture("res://assets/effects/purple_particles.png")
    occult_card_frame_texture = _load_png_texture("res://assets/ui/occult_card_frame.png")


func _load_png_texture(path: String) -> Texture2D:
    # Decode the source PNG directly. This avoids ResourceLoader errors when
    # the editor has not generated the .godot/imported cache yet.
    var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
    if image == null or image.is_empty():
        push_warning("Unable to load PNG texture asset: " + path)
        return null
    return ImageTexture.create_from_image(image)


func _load_png_texture_scaled(path: String, max_dimension: int) -> Texture2D:
    var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
    if image == null or image.is_empty():
        push_warning("Unable to load PNG texture asset: " + path)
        return null
    var scale_factor := float(max_dimension) / float(maxi(image.get_width(), image.get_height()))
    var target_size := Vector2i(
        maxi(1, roundi(image.get_width() * scale_factor)),
        maxi(1, roundi(image.get_height() * scale_factor))
    )
    image.resize(target_size.x, target_size.y, Image.INTERPOLATE_LANCZOS)
    return ImageTexture.create_from_image(image)


func _setup_ui_theme() -> void:
    # Serif headings with a clean sans-serif body; system fallbacks avoid external font dependencies.
    var body_font := SystemFont.new()
    body_font.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Arial", "DejaVu Sans"])
    var heading_font := SystemFont.new()
    heading_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "Times New Roman"])
    display_font = heading_font
    var ui_theme := Theme.new()
    ui_theme.default_font = body_font
    ui_theme.default_font_size = 16
    theme = ui_theme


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
    header.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    _style(header, Color("151923"), 6)
    root.add_child(header)

    # Five-second tick bar: slightly taller, with a readable live counter centered inside.
    var tick_frame := PanelContainer.new()
    tick_frame.custom_minimum_size = Vector2(0, 38)
    var tick_frame_style := StyleBoxFlat.new()
    tick_frame_style.bg_color = Color("151923")
    tick_frame_style.border_color = Color("4b5964")
    tick_frame_style.set_border_width_all(2)
    tick_frame_style.set_corner_radius_all(6)
    tick_frame_style.set_content_margin_all(3)
    tick_frame.add_theme_stylebox_override("panel", tick_frame_style)
    root.add_child(tick_frame)

    var tick_display := Control.new()
    tick_display.custom_minimum_size = Vector2(0, 30)
    tick_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tick_frame.add_child(tick_display)

    tick_progress_bar = ProgressBar.new()
    tick_progress_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tick_progress_bar.min_value = 0.0
    tick_progress_bar.max_value = GAME_TICK
    tick_progress_bar.value = 0.0
    tick_progress_bar.show_percentage = false
    tick_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var tick_track := StyleBoxFlat.new()
    tick_track.bg_color = Color("100d15")
    tick_track.set_corner_radius_all(4)
    var tick_fill := StyleBoxFlat.new()
    tick_fill.bg_color = Color("d85b7d")
    tick_fill.set_corner_radius_all(4)
    tick_progress_bar.add_theme_stylebox_override("background", tick_track)
    tick_progress_bar.add_theme_stylebox_override("fill", tick_fill)
    tick_display.add_child(tick_progress_bar)

    tick_counter_label = Label.new()
    tick_counter_label.text = "TICK  0.0 / %.0fs" % GAME_TICK
    tick_counter_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tick_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tick_counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    tick_counter_label.add_theme_font_size_override("font_size", 15)
    tick_counter_label.add_theme_color_override("font_color", Color("fff0f4"))
    tick_counter_label.add_theme_color_override("font_outline_color", Color("25101a"))
    tick_counter_label.add_theme_constant_override("outline_size", 4)
    tick_counter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tick_display.add_child(tick_counter_label)

    var header_row := HBoxContainer.new()
    header_row.add_theme_constant_override("separation", 8)
    header.add_child(header_row)
    var brand := _add_text(header_row,"ELDRITCH ALCHEMY",18,GOLD,true)
    brand.autowrap_mode = TextServer.AUTOWRAP_OFF
    brand.clip_text = true
    brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    room_name_label = _add_text(header_row,"REACTOR",15,GREEN,true)
    room_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    room_name_label.custom_minimum_size.x = 105
    essence_label = _add_text(header_row,"0 ESS",17,GREEN,true)
    essence_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    essence_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    essence_label.custom_minimum_size.x = 82

    var room_nav_frame := PanelContainer.new()
    room_nav_frame.custom_minimum_size.y = 64
    _style(room_nav_frame, Color("151923"), 7)
    root.add_child(room_nav_frame)
    var room_nav := HBoxContainer.new()
    room_nav.add_theme_constant_override("separation", 8)
    room_nav_frame.add_child(room_nav)
    for room_index in range(ROOMS.size()):
        var room_button := Button.new()
        room_button.text = ["REACTOR", "SUMMON", "SYNTH"][room_index]
        room_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        room_button.custom_minimum_size.y = 58
        var room_accents := [Color("4d8dff"), Color("ff3434"), Color("b66bff")]
        _style_choice_button(room_button, room_accents[room_index])
        var room_normal_style := room_button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
        room_normal_style.shadow_color = Color(room_accents[room_index].r, room_accents[room_index].g, room_accents[room_index].b, 0.38)
        room_normal_style.shadow_size = 7
        room_button.add_theme_stylebox_override("normal", room_normal_style)
        var room_hover_style := room_button.get_theme_stylebox("hover").duplicate() as StyleBoxFlat
        room_hover_style.border_color = Color("8062a6")
        room_button.add_theme_stylebox_override("hover", room_hover_style)
        var room_pressed_style := room_button.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
        room_pressed_style.border_color = Color("8062a6")
        room_button.add_theme_stylebox_override("pressed", room_pressed_style)
        room_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
        room_button.add_theme_font_size_override("font_size", 15)
        room_button.pressed.connect(_set_room.bind(room_index))
        room_nav.add_child(room_button)

    # DEV and audio controls are placed as small circular overlays on the game artwork.

    dev_panel = HBoxContainer.new()
    dev_panel.visible = false
    var reset_button := Button.new()
    reset_button.text = "RESET SAVE"
    reset_button.tooltip_text = "Erase this save and restart from the beginning"
    reset_button.add_theme_color_override("font_color", Color("ffb0b0"))
    reset_button.pressed.connect(_request_game_reset)
    dev_panel.add_child(reset_button)
    var tools_button := Button.new()
    tools_button.text = "DEV TOOLS"
    tools_button.tooltip_text = "Open testing tools for economy, specimens and UI"
    tools_button.pressed.connect(_open_dev_tools)
    dev_panel.add_child(tools_button)
    root.add_child(dev_panel)

    dev_tools_popup = PopupPanel.new()
    dev_tools_popup.name = "DeveloperToolbox"
    dev_tools_popup.size = Vector2i(440, 640)
    _style_transparent_popup(dev_tools_popup, Color("ff526d"))
    var dev_tools_scroll := ScrollContainer.new()
    dev_tools_scroll.custom_minimum_size = Vector2(420, 620)
    dev_tools_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    dev_tools_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    dev_tools_popup.add_child(dev_tools_scroll)
    var dev_tools_content := VBoxContainer.new()
    dev_tools_content.custom_minimum_size.x = 410
    dev_tools_content.add_theme_constant_override("separation", 7)
    dev_tools_scroll.add_child(dev_tools_content)
    var dev_tools_title := _add_text(dev_tools_content, "✦  DEVELOPER TOOLBOX  ✦", 18, GOLD, true)
    dev_tools_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dev_tools_content.add_child(HSeparator.new())
    _add_text(dev_tools_content, "ECONOMY TESTS", 13, GREEN, true)
    _add_dev_tool_button(dev_tools_content, "+100,000 ESSENCE", _dev_add_essence)
    _add_dev_tool_button(dev_tools_content, "+100 ALL REAGENTS", _dev_add_reagents)
    _add_dev_tool_button(dev_tools_content, "+10 REACTOR LEVELS", _dev_add_levels)
    dev_speed_button = _add_dev_tool_button(dev_tools_content, "SIMULATION SPEED: x1", _dev_toggle_speed)
    _add_dev_tool_button(dev_tools_content, "COMPLETE ACTIVE TIMER", _dev_complete_timer)
    dev_tools_content.add_child(HSeparator.new())
    _add_text(dev_tools_content, "SPECIMEN & COLLECTION TESTS", 13, Color("b58bea"), true)
    _add_dev_tool_button(dev_tools_content, "UNLOCK ALL SPECIES + RESOURCES", _dev_unlock_all)
    _add_dev_tool_button(dev_tools_content, "GRANT ONE OF EACH SPECIMEN", _dev_grant_all_specimens)
    dev_tools_content.add_child(HSeparator.new())
    _add_text(dev_tools_content, "DISCOVERY CARD • SPECIES / RARITY", 13, Color("69d9c8"), true)
    var rarity_names := ["Common", "Uncommon", "Rare", "Legendary"]
    var species_names := {"vhor_keth":"VHOR'KETH", "omm_raal":"OMM'RAAL", "thul_vess":"THUL'VESS"}
    for species_id in ["vhor_keth", "omm_raal", "thul_vess"]:
        var preview_row := HBoxContainer.new()
        preview_row.add_theme_constant_override("separation", 4)
        dev_tools_content.add_child(preview_row)
        for rarity_name in rarity_names:
            var short_rarity: String = str({"Common":"C", "Uncommon":"U", "Rare":"R", "Legendary":"L"}[rarity_name])
            _add_dev_tool_button(preview_row, "%s %s" % [species_names[species_id], short_rarity], _dev_preview_specimen.bind(species_id, rarity_name))
    dev_tools_content.add_child(HSeparator.new())
    _add_text(dev_tools_content, "MACHINE PLACEMENT", 13, Color("69d9c8"), true)
    _add_text(dev_tools_content, "REACTOR POSITION • WORLD COORDINATES", 13, Color("69d9c8"), true)
    var coordinate_row := HBoxContainer.new()
    coordinate_row.add_theme_constant_override("separation", 6)
    dev_tools_content.add_child(coordinate_row)
    var x_column := VBoxContainer.new()
    x_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    coordinate_row.add_child(x_column)
    _add_text(x_column, "X • LEFT / RIGHT", 11, GOLD, true)
    reactor_x_input = SpinBox.new()
    reactor_x_input.min_value = -1200
    reactor_x_input.max_value = 1200
    reactor_x_input.step = 5
    reactor_x_input.value = float(machines[0]["position"].x)
    x_column.add_child(reactor_x_input)
    var y_column := VBoxContainer.new()
    y_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    coordinate_row.add_child(y_column)
    _add_text(y_column, "Y • UP / DOWN", 11, GOLD, true)
    reactor_y_input = SpinBox.new()
    reactor_y_input.min_value = -1200
    reactor_y_input.max_value = 1200
    reactor_y_input.step = 5
    reactor_y_input.value = float(machines[0]["position"].y)
    y_column.add_child(reactor_y_input)
    _add_dev_tool_button(dev_tools_content, "APPLY REACTOR POSITION", _apply_reactor_coordinates)
    dev_tools_content.add_child(HSeparator.new())
    _add_text(dev_tools_content, "SOUND EFFECT TESTS", 13, Color("b58bea"), true)
    var sound_events := ["click", "select", "start", "refine", "synthesis", "discovery", "upgrade", "error"]
    for row_start in [0, 4]:
        var sound_row := HBoxContainer.new()
        sound_row.add_theme_constant_override("separation", 4)
        dev_tools_content.add_child(sound_row)
        for sound_index in range(row_start, row_start + 4):
            var sound_name: String = sound_events[sound_index]
            _add_dev_tool_button(sound_row, sound_name.to_upper(), _dev_test_sound.bind(sound_name))
    _add_dev_tool_button(dev_tools_content, "CLOSE TOOLBOX", func(): dev_tools_popup.hide())
    # PopupPanel is a Window: it must be in the SceneTree before popup_centered().
    get_tree().root.add_child.call_deferred(dev_tools_popup)

    dev_reset_dialog = ConfirmationDialog.new()
    dev_reset_dialog.title = "RESET GAME"
    dev_reset_dialog.dialog_text = "This will permanently erase the current save and restart Eldritch Alchemy. Continue?"
    dev_reset_dialog.ok_button_text = "RESET EVERYTHING"
    dev_reset_dialog.confirmed.connect(_reset_game)
    add_child(dev_reset_dialog)

    var content := VBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 0)
    root.add_child(content)
    # The artwork viewport fills its row with no panel frame or exposed gray gutters.
    var center := Control.new()
    center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    center.size_flags_vertical = Control.SIZE_EXPAND_FILL
    center.size_flags_stretch_ratio = 1.8
    center.clip_contents = true
    content.add_child(center)
    viewport_area = Control.new()
    viewport_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    viewport_area.clip_contents = true
    viewport_area.mouse_filter = Control.MOUSE_FILTER_STOP
    viewport_area.gui_input.connect(_handle_canvas_input)
    center.add_child(viewport_area)
    var sub := SubViewportContainer.new()
    sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sub.stretch = true
    sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
    viewport_area.add_child(sub)
    var vp := SubViewport.new()
    vp.transparent_bg = true
    vp.size = Vector2i(720,440)
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    vp.gui_disable_input = true
    sub.add_child(vp)

    var overlay_controls := HBoxContainer.new()
    overlay_controls.name = "GameOverlayControls"
    overlay_controls.add_theme_constant_override("separation", 6)
    overlay_controls.alignment = BoxContainer.ALIGNMENT_BEGIN
    overlay_controls.anchor_left = 0.0
    overlay_controls.anchor_top = 1.0
    overlay_controls.anchor_right = 0.0
    overlay_controls.anchor_bottom = 1.0
    overlay_controls.offset_left = 8.0
    overlay_controls.offset_top = -48.0
    overlay_controls.offset_right = 88.0
    overlay_controls.offset_bottom = -8.0
    overlay_controls.z_index = 30
    viewport_area.add_child(overlay_controls)

    music_button = Button.new()
    music_button.text = "♫"
    music_button.tooltip_text = "Open audio settings"
    music_button.custom_minimum_size = Vector2(36, 36)
    music_button.add_theme_font_size_override("font_size", 20)
    music_button.pressed.connect(_open_audio_settings)
    _style_round_overlay_button(music_button, Color("62e6a0"), Color("174d39"))
    overlay_controls.add_child(music_button)

    dev_mode_button = Button.new()
    dev_mode_button.text = "D"
    dev_mode_button.tooltip_text = "Show developer tools"
    dev_mode_button.custom_minimum_size = Vector2(36, 36)
    dev_mode_button.add_theme_font_size_override("font_size", 17)
    dev_mode_button.pressed.connect(_toggle_dev_mode)
    _style_round_overlay_button(dev_mode_button, Color("ff526d"), Color("641d31"))
    overlay_controls.add_child(dev_mode_button)

    world = Node2D.new()
    world.set_script(load("res://scripts/laboratory.gd"))
    vp.add_child(world)
    cam = Camera2D.new()
    cam.position = Vector2.ZERO
    cam.zoom = Vector2.ONE
    cam.enabled = true
    vp.add_child(cam)
    world.call("set_machines",machines)
    var sidebar := PanelContainer.new()
    sidebar.custom_minimum_size.y = 0
    sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sidebar.size_flags_stretch_ratio = 1.0
    _style(sidebar,Color("151923"), 8)
    content.add_child(sidebar)
    var scroller := ScrollContainer.new()
    scroller.custom_minimum_size.y = 0
    scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    sidebar.add_child(scroller)
    detail = VBoxContainer.new()
    detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail.add_theme_constant_override("separation",8)
    scroller.add_child(detail)
    title_label = _add_text(detail,"",20,GOLD,true)
    info_label = _add_text(detail,"",15,Color("d4cbd9"))

    level_label = _add_text(detail,"REACTOR LV. 1",18,GOLD,true)
    reactor_controls.append(level_label)
    rate_label = _add_text(detail,"PRODUCTION  5.0 / SEC",18,GREEN,true)
    reactor_controls.append(rate_label)
    upgrade_button = Button.new()
    upgrade_button.custom_minimum_size.y = 58
    upgrade_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
    upgrade_button.add_theme_font_size_override("font_size", 17)
    _style_choice_button(upgrade_button, Color("39d9c3"))
    upgrade_button.pressed.connect(_buy_upgrade)
    detail.add_child(upgrade_button)
    reactor_controls.append(upgrade_button)
    offline_label = _add_text(detail,"",13,Color("b6a4c6"))
    reactor_controls.append(offline_label)
    if economy.offline_earned > 0.0:
        offline_label.text = "OFFLINE BONUS: +%s essence" % _format_number(economy.offline_earned)
    refining_label = _add_text(detail,"REFINERY READY",16,GREEN,true)
    refinery_controls.append(refining_label)
    refining_progress = _create_progress_bar(Color("c83d58"))
    detail.add_child(refining_progress)
    refinery_controls.append(refining_progress)
    reagent_inventory_label = _add_text(detail, "REAGENTS  •  ICHOR 0  |  SALTS 0", 14, Color("c9bed5"))
    refinery_controls.append(reagent_inventory_label)
    var reagent_list := HBoxContainer.new()
    reagent_list.add_theme_constant_override("separation", 4)
    reagent_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reagent_list.size_flags_stretch_ratio = 1.0
    detail.add_child(reagent_list)
    var reagent_colors := {"void_ichor":Color("c83d58"), "sepulchral_salts":Color("a879d6"), "astral_residue":Color("55cde0")}
    for id in ["void_ichor","sepulchral_salts","astral_residue"]:
        var recipe: Dictionary = economy.REAGENTS[id]
        var button := Button.new()
        button.custom_minimum_size = Vector2(0, 104)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.size_flags_stretch_ratio = 1.0
        button.alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.expand_icon = false
        button.icon = reagent_textures.get(id) as Texture2D
        button.add_theme_font_size_override("font_size", 15)
        var short_name: String = _reagent_short_name(str(id))
        button.text = "%s\n0 • %d ESS" % [short_name, int(recipe["cost"])]
        button.tooltip_text = "%s • %ds to refine" % [recipe["name"], int(recipe["seconds"])]
        _style_choice_button(button, reagent_colors[id])
        button.pressed.connect(_select_refining.bind(id))
        reagent_list.add_child(button)
        refining_buttons[id] = button
        refinery_controls.append(button)
    reagent_detail_label = _add_text(detail, "SELECT A REAGENT TO VIEW ITS PROPERTIES.", 15, Color("e1d7ec"), true)
    reagent_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    refinery_controls.append(reagent_detail_label)
    _update_reagent_detail(selected_reagent_id)
    synthesis_label = _add_text(detail,"SYNTHESIS READY",16,GREEN,true)
    synthesis_controls.append(synthesis_label)
    synthesis_progress = _create_progress_bar(Color("b58ad9"))
    detail.add_child(synthesis_progress)
    synthesis_controls.append(synthesis_progress)
    var species_list := HBoxContainer.new()
    species_list.name = "SummonChoices"
    species_list.add_theme_constant_override("separation", 6)
    species_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail.add_child(species_list)
    var species_colors := {"vhor_keth":Color("69d9c8"), "omm_raal":Color("b58bea"), "thul_vess":Color("e47783")}
    for id in ["vhor_keth","omm_raal","thul_vess"]:
        var recipe: Dictionary = economy.RECIPES[id]
        var button := Button.new()
        button.custom_minimum_size = Vector2(88, 86)
        button.size_flags_horizontal = Control.SIZE_FILL
        button.text = str(recipe["name"])
        button.tooltip_text = "Select to view summon requirements and specimen details."
        button.alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.add_theme_font_size_override("font_size", 14)
        _style_choice_button(button, species_colors[id])
        button.pressed.connect(_show_synthesis_info.bind(id))
        species_list.add_child(button)
        synthesis_buttons[id] = button
        synthesis_controls.append(button)
    collection_label = _add_text(detail,"SPECIMENS: 0",16,GOLD,true)
    synthesis_controls.append(collection_label)
    # Instantiate the custom script directly so the book methods/signals are present.
    bestiary_panel = BESTIARY_SCRIPT.new() as PanelContainer
    add_child(bestiary_panel)
    bestiary_panel.call("setup",economy)
    bestiary_panel.connect("summon_selection_confirmed", _on_summon_selection_confirmed)
    bestiary_panel.connect("summon_selection_cancelled", _on_summon_selection_cancelled)
    bestiary_panel.connect("economy_changed", _refresh_economy)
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
    _build_discovery_overlay()
    _build_audio_popup()

    _build_synthesis_info_popup()

    var codex_margin := MarginContainer.new()
    codex_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    codex_margin.add_theme_constant_override("margin_left", 12)
    codex_margin.add_theme_constant_override("margin_right", 12)
    codex_margin.add_theme_constant_override("margin_top", 10)
    codex_margin.add_theme_constant_override("margin_bottom", 22)
    root.add_child(codex_margin)

    var codex_center := CenterContainer.new()
    codex_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    codex_margin.add_child(codex_center)

    var codex_bar := Button.new()
    codex_bar.name = "CodexBottomBar"
    codex_bar.text = "✦   OPEN CODEX   ✦"
    codex_bar.tooltip_text = "Open the Bestiary and specimen collection"
    codex_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    codex_bar.custom_minimum_size = Vector2(0, 68)
    codex_bar.alignment = HORIZONTAL_ALIGNMENT_CENTER
    _style_choice_button(codex_bar, Color("b58bea"))
    codex_bar.add_theme_font_size_override("font_size", 20)
    codex_bar.add_theme_constant_override("h_separation", 10)
    codex_bar.pressed.connect(_open_bestiary)
    codex_center.add_child(codex_bar)


func _build_discovery_overlay() -> void:
    discovery_overlay = Control.new()
    discovery_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_overlay.visible = false
    discovery_overlay.z_index = 100
    add_child(discovery_overlay)

    var shade := ColorRect.new()
    shade.color = Color(0.025, 0.018, 0.055, 0.94)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    discovery_overlay.add_child(shade)

    discovery_particles = CPUParticles2D.new()
    discovery_particles.position = get_viewport_rect().size * 0.5
    discovery_particles.amount = 72
    discovery_particles.lifetime = 1.35
    discovery_particles.one_shot = true
    discovery_particles.explosiveness = 0.96
    discovery_particles.direction = Vector2(0, -1)
    discovery_particles.spread = 180.0
    discovery_particles.gravity = Vector2(0, 18)
    discovery_particles.initial_velocity_min = 45.0
    discovery_particles.initial_velocity_max = 155.0
    discovery_particles.scale_amount_min = 0.16
    discovery_particles.scale_amount_max = 0.30
    discovery_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    green_particle_atlas = AtlasTexture.new()
    green_particle_atlas.atlas = green_particles_texture
    green_particle_atlas.region = Rect2(1129, 559, 48, 48)
    purple_particle_atlas = AtlasTexture.new()
    purple_particle_atlas.atlas = purple_particles_texture
    purple_particle_atlas.region = Rect2(1084, 606, 48, 48)
    discovery_particles.texture = green_particle_atlas
    discovery_particles.emitting = false
    discovery_overlay.add_child(discovery_particles)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_overlay.add_child(center)

    # Keep the card and its actions together, with the buttons outside the frame.
    var stack := VBoxContainer.new()
    stack.alignment = BoxContainer.ALIGNMENT_CENTER
    stack.add_theme_constant_override("separation", 10)
    stack.custom_minimum_size = Vector2(340, 556)
    center.add_child(stack)

    discovery_card = PanelContainer.new()
    discovery_card.custom_minimum_size = Vector2(340, 500)
    discovery_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    discovery_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var card_style := StyleBoxFlat.new()
    card_style.bg_color = Color("191827")
    card_style.border_color = Color("63d6c6")
    card_style.set_border_width_all(3)
    card_style.set_corner_radius_all(8)
    card_style.set_content_margin_all(14)
    discovery_card.add_theme_stylebox_override("panel", card_style)
    stack.add_child(discovery_card)

    # A single surface lets the decorative frame sit behind the live card content.
    var card_surface := Control.new()
    card_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
    discovery_card.add_child(card_surface)

    discovery_frame_texture = TextureRect.new()
    discovery_frame_texture.texture = occult_card_frame_texture
    discovery_frame_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_frame_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    discovery_frame_texture.stretch_mode = TextureRect.STRETCH_SCALE
    discovery_frame_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    discovery_frame_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    card_surface.add_child(discovery_frame_texture)

    var card_content := VBoxContainer.new()
    card_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card_content.offset_left = 25
    card_content.offset_top = 34
    card_content.offset_right = -25
    card_content.offset_bottom = -34
    card_content.add_theme_constant_override("separation", 9)
    card_surface.add_child(card_content)

    discovery_eyebrow_label = _add_text(card_content, "✦  SPECIMEN MANIFESTED  ✦", 13, GOLD, true)
    discovery_eyebrow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_eyebrow_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    var art := PanelContainer.new()
    art.custom_minimum_size = Vector2(0, 190)
    var art_style := StyleBoxFlat.new()
    art_style.bg_color = Color("101b27")
    art_style.border_color = Color("397c83")
    art_style.set_border_width_all(1)
    art_style.set_corner_radius_all(5)
    art.add_theme_stylebox_override("panel", art_style)
    card_content.add_child(art)

    var art_content := Control.new()
    art_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    art_content.clip_contents = true
    art_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art.add_child(art_content)

    discovery_ritual_texture = TextureRect.new()
    discovery_ritual_texture.texture = ritual_circle_texture
    discovery_ritual_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_ritual_texture.offset_left = 16
    discovery_ritual_texture.offset_top = 8
    discovery_ritual_texture.offset_right = -16
    discovery_ritual_texture.offset_bottom = -8
    discovery_ritual_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    discovery_ritual_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    discovery_ritual_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    discovery_ritual_texture.modulate = Color(1, 1, 1, 0.42)
    discovery_ritual_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art_content.add_child(discovery_ritual_texture)

    discovery_creature_texture = TextureRect.new()
    discovery_creature_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_creature_texture.offset_left = 34
    discovery_creature_texture.offset_top = 22
    discovery_creature_texture.offset_right = -34
    discovery_creature_texture.offset_bottom = -22
    discovery_creature_texture.clip_contents = true
    discovery_creature_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    discovery_creature_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    discovery_creature_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    discovery_creature_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art_content.add_child(discovery_creature_texture)

    discovery_symbol_label = _add_text(art_content, "◈", 76, Color("69e5d0"), true)
    discovery_symbol_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    discovery_symbol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_symbol_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    discovery_symbol_label.visible = false

    discovery_name_label = _add_text(card_content, "VHOR'KETH", 25, GOLD, true)
    discovery_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    discovery_meta_label = _add_text(card_content, "COMMON  •  POWER 12", 14, Color("d8d0e5"), true)
    discovery_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    discovery_trait_label = _add_text(card_content, "TRAIT: VOID ATTUNEMENT", 13, Color("9fe6d7"))
    discovery_trait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_trait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    discovery_reward_label = _add_text(card_content, "+10 FORBIDDEN KNOWLEDGE", 13, GOLD, true)
    discovery_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    discovery_reward_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    discovery_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    var actions := HBoxContainer.new()
    actions.custom_minimum_size = Vector2(340, 54)
    actions.add_theme_constant_override("separation", 10)
    stack.add_child(actions)

    var continue_button := Button.new()
    continue_button.text = "BACK TO LAB"
    continue_button.custom_minimum_size.y = 46
    continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_choice_button(continue_button, Color("69d9c8"))
    continue_button.pressed.connect(_close_discovery)
    actions.add_child(continue_button)

    var book_button := Button.new()
    book_button.text = "OPEN\nBESTIARY"
    book_button.custom_minimum_size.y = 54
    book_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
    book_button.add_theme_font_size_override("font_size", 13)
    book_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_choice_button(book_button, Color("b58bea"))
    book_button.pressed.connect(func():
        _close_discovery()
        _open_bestiary()
    )
    actions.add_child(book_button)


func _style_choice_button(button: Button, accent: Color) -> void:
    button.add_theme_font_size_override("font_size", 15)
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.add_theme_color_override("font_color", Color("f5edff"))
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color("fff4ff"))
    button.add_theme_color_override("font_disabled_color", Color("827b8a"))

    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("292039")
    normal.border_color = Color("8062a6")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(9)
    normal.set_content_margin_all(11)
    normal.shadow_color = Color(0.35, 0.18, 0.55, 0.38)
    normal.shadow_size = 7

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("403052")
    hover.border_color = accent.lightened(0.38)
    hover.set_border_width_all(3)
    hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.58)
    hover.shadow_size = 8

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("21172f")
    pressed.border_color = accent.lightened(0.18)
    pressed.set_border_width_all(3)
    pressed.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
    pressed.shadow_size = 2

    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color("191821")
    disabled.border_color = Color("484250")
    disabled.shadow_size = 0

    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("disabled", disabled)
    button.set_meta("default_disabled_style", disabled.duplicate())
    button.pivot_offset = button.size * 0.5
    button.mouse_entered.connect(_on_choice_button_hover.bind(button, true))
    button.mouse_exited.connect(_on_choice_button_hover.bind(button, false))
    button.button_down.connect(_on_choice_button_press.bind(button, true))
    button.button_up.connect(_on_choice_button_press.bind(button, false))


func _style_dev_button(button: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("5b1d2b")
    normal.border_color = Color("ff526d")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(9)
    normal.set_content_margin_all(11)
    normal.shadow_color = Color(1.0, 0.12, 0.28, 0.48)
    normal.shadow_size = 8
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("81283d")
    hover.border_color = Color("ff8b9d")
    hover.shadow_size = 13
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("35121d")
    pressed.border_color = Color("ff7188")
    pressed.shadow_size = 3
    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color("302027")
    disabled.border_color = Color("65404a")
    disabled.shadow_size = 0
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("disabled", disabled)
    button.set_meta("default_disabled_style", disabled.duplicate())


func _style_round_overlay_button(button: Button, accent: Color, fill: Color) -> void:
    button.focus_mode = Control.FOCUS_NONE
    button.alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    var normal := StyleBoxFlat.new()
    normal.bg_color = fill
    normal.border_color = accent
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(24)
    normal.set_content_margin_all(0)
    normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.5)
    normal.shadow_size = 7
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = fill.lightened(0.18)
    hover.border_color = accent.lightened(0.2)
    hover.shadow_size = 11
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = fill.darkened(0.2)
    pressed.shadow_size = 2
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _set_button_activity_glow(button: Button, accent: Color, active: bool) -> void:
    if active:
        var glow := StyleBoxFlat.new()
        glow.bg_color = accent.darkened(0.66)
        glow.border_color = accent.lightened(0.38)
        glow.set_border_width_all(3)
        glow.set_corner_radius_all(9)
        glow.set_content_margin_all(11)
        glow.shadow_color = Color(accent.r, accent.g, accent.b, 0.95)
        glow.shadow_size = 15
        button.add_theme_stylebox_override("disabled", glow)
        button.add_theme_color_override("font_disabled_color", Color.WHITE)
    else:
        var base_disabled = button.get_meta("default_disabled_style", null)
        if base_disabled is StyleBox:
            button.add_theme_stylebox_override("disabled", base_disabled)
        button.add_theme_color_override("font_disabled_color", Color("827b8a"))


func _on_choice_button_hover(button: Button, hovering: bool) -> void:
    if not is_instance_valid(button):
        return
    # Keep the control inside its layout slot; hover feedback comes from its glow/border.
    button.scale = Vector2.ONE


func _on_choice_button_press(button: Button, pressing: bool) -> void:
    if not is_instance_valid(button):
        return
    # No scale animation: square choices and narrow layouts must never overflow.
    button.scale = Vector2.ONE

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
    # Keep secondary labels readable; very small sizes were disappearing at normal window scale.
    var readable_size := maxi(font_size, 14)
    if readable_size <= 15:
        readable_size += 1
    l.add_theme_font_size_override("font_size", readable_size)
    if bold and display_font != null:
        l.add_theme_font_override("font", display_font)
    l.add_theme_color_override("font_color", color)
    if bold:
        l.add_theme_color_override("font_shadow_color", Color("00000088"))
    parent.add_child(l)
    return l

func _style(panel:PanelContainer,color:Color,margin:int=14)->void:
    var sb := StyleBoxFlat.new()
    sb.bg_color=color
    sb.border_color=BORDER
    sb.set_border_width_all(2)
    sb.set_content_margin_all(margin)
    panel.add_theme_stylebox_override("panel",sb)

func _machines_for_room(room_index: int) -> Array:
    var allowed: Array = ROOMS[room_index]["machines"]
    var result: Array = []
    for item in machines:
        if allowed.has(str(item["id"])):
            result.append(item)
    return result


func _set_room(room_index: int, play_sound: bool = true) -> void:
    if room_index < 0 or room_index >= ROOMS.size():
        return
    if current_room_index == room_index and world != null:
        return
    if play_sound:
        play_sfx("select")
    current_room_index = room_index
    room_name_label.text = str(ROOMS[room_index]["name"])
    world.call("set_machines", _machines_for_room(room_index))
    world.call("set_room_background", str(ROOMS[room_index]["background"]))
    _choose("")


func _navigate_room(direction: int) -> void:
    var next_index := clampi(current_room_index + direction, 0, ROOMS.size() - 1)
    if next_index != current_room_index:
        _set_room(next_index)


func _choose(id:String)->void:
    if chosen != id and id != "":
        play_sfx("select")
    chosen = id
    for control in reactor_controls:
        control.visible = id == "Reactor"
    for control in refinery_controls:
        control.visible = id == "SynthesisChamber"
    for control in synthesis_controls:
        control.visible = id == "SynthesisChamber"
    if id == "":
        title_label.text = "NO MACHINE SELECTED"
        info_label.text = "Tap a machine to inspect it."
        world.call("select_machine", "")
        return
    for item in machines:
        if item["id"] == id:
            title_label.text = item["name"].to_upper()
            info_label.text = item["desc"]
            world.call("select_machine",id)
            return


func _toggle_machine_selection(id:String)->void:
    _choose("" if chosen == id else id)


func _load_machine_layout() -> void:
    var config := ConfigFile.new()
    if config.load("user://machine_layout.cfg") != OK:
        return
    for item in machines:
        var machine_id := str(item["id"])
        if config.has_section_key("machines", machine_id):
            item["position"] = config.get_value("machines", machine_id, item["position"])


func _save_machine_layout() -> void:
    var config := ConfigFile.new()
    config.load("user://machine_layout.cfg")
    for item in machines:
        config.set_value("machines", str(item["id"]), item["position"])
    var error := config.save("user://machine_layout.cfg")
    if error != OK:
        push_warning("Unable to save machine layout: %s" % error)


func _apply_reactor_coordinates() -> void:
    var new_position := Vector2(reactor_x_input.value, reactor_y_input.value)
    for item in machines:
        if str(item["id"]) == "Reactor":
            item["position"] = new_position
            break
    if current_room_index == 0:
        world.call("set_machines", _machines_for_room(current_room_index))
        world.call("set_reactor_life", true)
        world.call("select_machine", chosen)
    _save_machine_layout()
    _show_feedback("REACTOR POSITION: X %.0f • Y %.0f" % [new_position.x, new_position.y], Color("69d9c8"))


func _canvas_to_world(canvas_pos: Vector2) -> Vector2:
    var vp: Viewport = cam.get_viewport()
    var local: Vector2 = canvas_pos * Vector2(vp.size) / viewport_area.size
    return cam.get_screen_center_position() + (local - Vector2(vp.size) * 0.5) / cam.zoom

func _handle_canvas_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_start_position = event.position
            touch_start_valid = true
            _begin_machine_drag(event.position)
        else:
            var touched_machine := drag_candidate_id != ""
            if touched_machine:
                _finish_machine_drag()
            elif touch_start_valid:
                var swipe_delta: float = event.position.x - touch_start_position.x
                if absf(swipe_delta) >= 80.0:
                    _navigate_room(-1 if swipe_delta > 0.0 else 1)
            touch_start_valid = false
    elif event is InputEventScreenDrag:
        if drag_candidate_id != "":
            _update_machine_drag(event.position)
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            _begin_machine_drag(event.position)
        elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
            _finish_machine_drag()
    elif event is InputEventMouseMotion:
        if drag_candidate_id != "" and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
            _update_machine_drag(event.position)


func _begin_machine_drag(screen_position: Vector2) -> void:
    drag_candidate_id = ""
    machine_dragging = false
    var clicked_machine: String = world.call("machine_at", _canvas_to_world(screen_position))
    if clicked_machine == "":
        return
    drag_candidate_id = clicked_machine
    drag_start_screen = screen_position
    drag_start_machine_position = _machine_position_for(clicked_machine)
    _toggle_machine_selection(clicked_machine)


func _update_machine_drag(screen_position: Vector2) -> void:
    if drag_candidate_id == "":
        return
    var screen_delta := screen_position - drag_start_screen
    if not machine_dragging and screen_delta.length() < MACHINE_DRAG_THRESHOLD:
        return
    machine_dragging = true
    var vp: Viewport = cam.get_viewport()
    var world_delta := (screen_delta * Vector2(vp.size) / viewport_area.size) / cam.zoom
    var new_position := drag_start_machine_position + world_delta
    for item in machines:
        if str(item.get("id", "")) == drag_candidate_id:
            item["position"] = new_position
            break
    world.call("move_machine", drag_candidate_id, new_position)
    if drag_candidate_id == "Reactor":
        if reactor_x_input != null:
            reactor_x_input.value = new_position.x
        if reactor_y_input != null:
            reactor_y_input.value = new_position.y


func _finish_machine_drag() -> void:
    if drag_candidate_id != "" and machine_dragging:
        _save_machine_layout()
        _show_feedback("%s POSITION SAVED" % drag_candidate_id.to_upper(), Color("69d9c8"))
    drag_candidate_id = ""
    machine_dragging = false


func _machine_position_for(machine_id: String) -> Vector2:
    for item in machines:
        if str(item.get("id", "")) == machine_id:
            return item.get("position", Vector2.ZERO)
    return Vector2.ZERO

func _setup_music() -> void:
    music_player = AudioStreamPlayer.new()
    music_player.name = "LaboratoryMusic"
    music_player.volume_db = -10.0
    music_player.finished.connect(_play_next_music)
    add_child(music_player)
    _play_next_music()


func _play_next_music() -> void:
    if music_muted or music_tracks.is_empty():
        return
    for attempt in range(music_tracks.size()):
        music_track_index = (music_track_index + 1) % music_tracks.size()
        var path := music_tracks[music_track_index]
        if not FileAccess.file_exists(path):
            push_warning("Music file not found: " + path)
            continue
        # Load MP3 bytes directly: this avoids relying on the editor import cache
        # when the project is launched immediately after a Git checkout.
        var stream := AudioStreamMP3.load_from_file(path)
        if stream == null:
            push_warning("Unable to load music track: " + path)
            continue
        music_player.stream = stream
        music_player.play()
        return
    music_button.text = "♫ --"
    music_button.tooltip_text = "No music tracks could be loaded"



func _setup_sfx() -> void:
    sfx_manager = Node.new()
    sfx_manager.set_script(load("res://scripts/audio_manager.gd"))
    sfx_manager.name = "ProceduralAudio"
    add_child(sfx_manager)


func play_sfx(event_name: String) -> void:
    if sfx_manager != null:
        sfx_manager.call("play_event", event_name)


func _build_synthesis_info_popup() -> void:
    # In-app modal: it stays inside the portrait game viewport instead of
    # opening a separate OS window with its own sizing and aspect ratio.
    synthesis_info_popup = Control.new()
    synthesis_info_popup.name = "SummonDetailsOverlay"
    synthesis_info_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    synthesis_info_popup.mouse_filter = Control.MOUSE_FILTER_STOP
    synthesis_info_popup.visible = false
    synthesis_info_popup.z_index = 80

    var dimmer := ColorRect.new()
    dimmer.color = Color(0.015, 0.012, 0.025, 0.76)
    dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
    synthesis_info_popup.add_child(dimmer)

    var window := PanelContainer.new()
    window.name = "SummonDetailsWindow"
    window.anchor_left = 0.07
    window.anchor_top = 0.275
    window.anchor_right = 0.93
    window.anchor_bottom = 0.725
    window.offset_left = 0.0
    window.offset_top = 0.0
    window.offset_right = 0.0
    window.offset_bottom = 0.0
    var window_style := StyleBoxFlat.new()
    window_style.bg_color = Color("171421")
    window_style.border_color = Color("e47783")
    window_style.set_border_width_all(2)
    window_style.set_corner_radius_all(14)
    window_style.set_content_margin_all(15)
    window_style.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
    window_style.shadow_size = 18
    window.add_theme_stylebox_override("panel", window_style)
    synthesis_info_popup.add_child(window)

    var panel := VBoxContainer.new()
    panel.add_theme_constant_override("separation", 9)
    window.add_child(panel)

    var heading := _add_text(panel, "✦  SPECIMEN DETAILS  ✦", 16, GOLD, true)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    var separator := HSeparator.new()
    panel.add_child(separator)

    var details_scroll := ScrollContainer.new()
    details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    details_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    details_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    panel.add_child(details_scroll)

    synthesis_info_label = _add_text(details_scroll, "Select a specimen.", 14, Color("e1d7ec"))
    synthesis_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    synthesis_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    synthesis_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 8)
    panel.add_child(actions)

    var close_button := Button.new()
    close_button.text = "CLOSE"
    close_button.custom_minimum_size.y = 46
    close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_choice_button(close_button, Color("777184"))
    close_button.pressed.connect(func(): synthesis_info_popup.hide())
    actions.add_child(close_button)

    synthesis_action_button = Button.new()
    synthesis_action_button.text = "BEGIN SUMMON"
    synthesis_action_button.custom_minimum_size.y = 46
    synthesis_action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_choice_button(synthesis_action_button, Color("e47783"))
    synthesis_action_button.pressed.connect(_confirm_synthesis_selection)
    actions.add_child(synthesis_action_button)

    add_child(synthesis_info_popup)


func _show_synthesis_info(species_id: String) -> void:
    selected_synthesis_id = species_id
    var recipe: Dictionary = economy.RECIPES[species_id]
    var ingredient_lines: Array[String] = []
    for reagent_id in recipe["needs"]:
        ingredient_lines.append("%s: %d / %d" % [
            economy.REAGENTS[reagent_id]["name"],
            int(economy.inventory.get(reagent_id, 0)),
            int(recipe["needs"][reagent_id])
        ])
    var requirements: Dictionary = economy.summon_requirements(species_id)
    var sacrifice_lines: Array[String] = []
    for required_species in requirements:
        sacrifice_lines.append("%d × %s  (%d available)" % [
            int(requirements[required_species]),
            economy.RECIPES[required_species]["name"],
            economy.eligible_specimen_count(required_species)
        ])
    var can_summon: bool = economy.can_prepare_synthesis(species_id)
    var status_text := "READY TO SUMMON" if can_summon else _synthesis_block_reason(species_id)
    var details := "%s\n\nREAGENTS\n%s\n\nSACRIFICE\n%s\n\nTIME: %.0f sec   •   POWER: %d\n\nSTATUS\n%s" % [
        str(recipe["name"]).to_upper(),
        "\n".join(ingredient_lines),
        "None required" if sacrifice_lines.is_empty() else "\n".join(sacrifice_lines),
        economy.synthesis_duration(species_id),
        int(recipe["power"]),
        status_text
    ]
    synthesis_info_label.text = details
    synthesis_action_button.disabled = economy.synthesis_id != "" or not can_summon
    synthesis_action_button.text = "CHAMBER BUSY" if economy.synthesis_id != "" else ("SUMMON SPECIMEN" if can_summon else "REQUIREMENTS NOT MET")
    synthesis_action_button.tooltip_text = "All requirements met." if can_summon else status_text
    synthesis_info_popup.visible = true
    play_sfx("select")


func _confirm_synthesis_selection() -> void:
    if selected_synthesis_id == "":
        return
    synthesis_info_popup.visible = false
    _start_synthesis(selected_synthesis_id)


func _build_audio_popup() -> void:
    audio_popup = PopupPanel.new()
    audio_popup.name = "AudioSettings"
    _style_transparent_popup(audio_popup, Color("62e6a0"))
    var panel := VBoxContainer.new()
    panel.custom_minimum_size = Vector2(230, 150)
    panel.add_theme_constant_override("separation", 7)
    audio_popup.add_child(panel)

    var heading := _add_text(panel, "AUDIO SETTINGS", 13, GOLD, true)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    var music_enabled := CheckButton.new()
    music_enabled.text = "Music enabled"
    music_enabled.button_pressed = not music_muted
    music_enabled.toggled.connect(_set_music_enabled)
    panel.add_child(music_enabled)
    music_enabled_button = music_enabled
    _add_text(panel, "MUSIC VOLUME", 10, Color("d8c6d4"), true)
    music_volume_slider = HSlider.new()
    music_volume_slider.min_value = -30.0
    music_volume_slider.max_value = 0.0
    music_volume_slider.step = 1.0
    music_volume_slider.value = -10.0
    music_volume_slider.value_changed.connect(_set_music_volume)
    panel.add_child(music_volume_slider)

    _add_text(panel, "SOUND EFFECTS", 10, Color("d8c6d4"), true)
    sfx_volume_slider = HSlider.new()
    sfx_volume_slider.min_value = -30.0
    sfx_volume_slider.max_value = 0.0
    sfx_volume_slider.step = 1.0
    sfx_volume_slider.value = -8.0
    sfx_volume_slider.value_changed.connect(_set_sfx_volume)
    panel.add_child(sfx_volume_slider)

    sfx_enabled_button = CheckButton.new()
    sfx_enabled_button.text = "Effects enabled"
    sfx_enabled_button.button_pressed = true
    sfx_enabled_button.toggled.connect(_set_sfx_enabled)
    panel.add_child(sfx_enabled_button)
    add_child(audio_popup)


func _style_transparent_popup(popup: PopupPanel, accent: Color) -> void:
    var surface := StyleBoxFlat.new()
    surface.bg_color = Color(0.025, 0.035, 0.055, 0.82)
    surface.border_color = Color(accent.r, accent.g, accent.b, 0.82)
    surface.set_border_width_all(1)
    surface.set_corner_radius_all(12)
    surface.set_content_margin_all(12)
    surface.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
    surface.shadow_size = 12
    popup.add_theme_stylebox_override("panel", surface)


func _open_audio_settings() -> void:
    play_sfx("click")
    audio_popup.popup_centered()


func _set_music_volume(value: float) -> void:
    if music_player != null:
        music_player.volume_db = value


func _set_music_enabled(enabled: bool) -> void:
    music_muted = not enabled
    if music_player == null:
        return
    if enabled:
        if music_player.stream == null:
            _play_next_music()
        elif not music_player.playing:
            music_player.play()
    else:
        music_player.stop()


func _set_sfx_volume(value: float) -> void:
    if sfx_manager != null:
        sfx_manager.call("set_volume", value)


func _set_sfx_enabled(enabled: bool) -> void:
    if sfx_manager != null:
        sfx_manager.call("set_muted", not enabled)
    if enabled:
        play_sfx("click")


func _toggle_music() -> void:
    music_muted = not music_muted
    if music_enabled_button != null and is_instance_valid(music_enabled_button):
        music_enabled_button.button_pressed = not music_muted
    if music_muted:
        music_player.stop()
        music_button.text = "♫ OFF"
        music_button.tooltip_text = "Resume laboratory music"
    else:
        music_button.text = "♫ ON"
        music_button.tooltip_text = "Mute laboratory music"
        if music_player.stream == null:
            _play_next_music()
        else:
            music_player.play()


func _process(delta: float) -> void:
    game_tick_accumulator += maxf(delta, 0.0)
    while game_tick_accumulator >= GAME_TICK:
        _run_game_tick()
        game_tick_accumulator -= GAME_TICK
    tick_progress_bar.value = game_tick_accumulator
    tick_counter_label.text = "TICK  %.1f / %.0fs" % [game_tick_accumulator, GAME_TICK]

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


func _run_game_tick() -> void:
    var was_refining: String = economy.refining_id
    var was_synthesizing: String = economy.synthesis_id
    var first_discovery := was_synthesizing != "" and not economy.has_discovered(was_synthesizing)
    economy.tick(GAME_TICK * dev_speed_multiplier)

    if was_refining != "" and economy.refining_id == "":
        machine_completion_flash["SynthesisChamber"] = 1.0
        var refining_burst_color := Color("c83d58")
        if was_refining == "sepulchral_salts":
            refining_burst_color = Color("a879d6")
        elif was_refining == "astral_residue":
            refining_burst_color = Color("55cde0")
        world.call("play_completion_burst", "SynthesisChamber", refining_burst_color)
        play_sfx("refine")
        _show_feedback("%s REFINED" % economy.REAGENTS[was_refining]["name"].to_upper(), GREEN)
        if bestiary_panel.visible:
            bestiary_panel.call("refresh")

    if was_synthesizing != "" and economy.synthesis_id == "" and economy.last_result != "":
        machine_completion_flash["SynthesisChamber"] = 1.0
        var synthesis_burst_color := Color("69d9c8")
        if was_synthesizing == "omm_raal":
            synthesis_burst_color = Color("b58bea")
        elif was_synthesizing == "thul_vess":
            synthesis_burst_color = Color("e47783")
        world.call("play_completion_burst", "SynthesisChamber", synthesis_burst_color)
        play_sfx("synthesis")
        if not economy.specimens.is_empty():
            _show_discovery(economy.specimens.back(), first_discovery)
        else:
            _show_feedback("SPECIMEN CREATED  •  %s" % economy.last_result, GOLD)
        if bestiary_panel.visible:
            bestiary_panel.call("refresh")

func _format_number(value: float) -> String:
    if value < 1000.0:
        return "%.1f" % value
    if value < 1000000.0:
        return "%.1fK" % (value / 1000.0)

    var thresholds: Array[float] = [
        1.0e33, 1.0e30, 1.0e27, 1.0e24, 1.0e21,
        1.0e18, 1.0e15, 1.0e12, 1.0e9, 1.0e6
    ]
    var suffixes: Array[String] = [
        "dc", "no", "oc", "sp", "sx",
        "qu", "qa", "tri", "bil", "mil"
    ]
    for i in range(thresholds.size()):
        if value >= thresholds[i]:
            return "%.2f%s" % [value / thresholds[i], suffixes[i]]
    return "%.1fK" % (value / 1000.0)

func _refresh_economy() -> void:
    # UI can be refreshed by signals during initialization; recover a missing level label safely.
    if detail == null:
        return
    if level_label == null or not is_instance_valid(level_label):
        level_label = _add_text(detail, "REACTOR LV. 1", 15, GOLD, true)
        reactor_controls.append(level_label)
    if essence_label != null and is_instance_valid(essence_label):
        essence_label.text = _format_number(economy.essence) + " ESS"
    level_label.text = "REACTOR LV. %d" % economy.reactor_level
    rate_label.text = "PRODUCTION  %s / SEC" % _format_number(economy.production_rate())
    upgrade_button.text = "UPGRADE REACTOR  (%s)" % _format_number(float(economy.upgrade_cost()))
    upgrade_button.disabled = economy.essence < economy.upgrade_cost()
    if economy.refining_id != "":
        var refining_recipe: Dictionary = economy.REAGENTS[economy.refining_id]
        var refining_total: float = economy.refining_duration(economy.refining_id)
        var refining_left: float = maxf(0.0, economy.refining_remaining)
        refining_progress.max_value = refining_total
        refining_progress.value = clampf(refining_total - refining_left, 0.0, refining_total)
        var refining_percent := roundi((refining_progress.value / maxf(1.0, refining_total)) * 100.0)
        refining_label.text = "REFINING  •  %s  •  %ds LEFT  •  %d%%" % [
            str(refining_recipe["name"]).to_upper(), ceili(refining_left), refining_percent
        ]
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
        refining_label.text = "REFINERY READY  •  SELECT A REAGENT"
        refining_progress.value = 0.0
    reagent_inventory_label.text = "REAGENTS  •  ICHOR %d  |  SALTS %d  |  RESIDUE %d" % [
        int(economy.inventory["void_ichor"]),
        int(economy.inventory["sepulchral_salts"]),
        int(economy.inventory["astral_residue"])
    ]
    for id in refining_buttons:
        var button: Button = refining_buttons[id]
        var unlocked: bool = economy.is_reagent_unlocked(id)
        var is_active: bool = economy.refining_id == str(id) and economy.refining_id != ""
        var refinery_busy: bool = economy.refining_id != ""
        # Lock every reagent choice while a batch is running; keep the active one visibly glowing.
        button.disabled = not unlocked or refinery_busy
        _set_button_activity_glow(button, reagent_colors_for_id(str(id)), is_active)
        var short_name: String = _reagent_short_name(str(id))
        if not unlocked:
            button.text = "RESIDUE\nLOCKED"
            button.tooltip_text = "Discover Vhor'Keth to unlock Astral Residue."
        elif is_active:
            button.text = "%s\nIN PROGRESS" % short_name
            button.tooltip_text = "Currently refining %s • %.0f seconds remaining." % [
                economy.REAGENTS[id]["name"], maxf(0.0, economy.refining_remaining)
            ]
        elif refinery_busy:
            button.text = "%s\nWAIT" % short_name
            button.tooltip_text = "Refinery busy with %s. Wait for the current batch to finish." % [
                economy.REAGENTS[economy.refining_id]["name"]
            ]
        else:
            button.text = "%s\n%d • %d ESS" % [
                short_name, int(economy.inventory[id]), int(economy.REAGENTS[id]["cost"])
            ]
            button.tooltip_text = "%s • Owned: %d • Cost: %d Essence • %.1fs to refine" % [
                economy.REAGENTS[id]["name"], int(economy.inventory[id]),
                int(economy.REAGENTS[id]["cost"]), economy.refining_duration(id)
            ]

    # Bestiary/economy signals can arrive while the sidebar is still being built.
    # Update synthesis controls only after both references exist.
    if synthesis_label != null and is_instance_valid(synthesis_label):
        if economy.synthesis_id != "":
            var synthesis_recipe: Dictionary = economy.RECIPES[economy.synthesis_id]
            var synthesis_total: float = economy.synthesis_duration(economy.synthesis_id)
            var synthesis_left: float = maxf(0.0, economy.synthesis_remaining)
            if synthesis_progress != null and is_instance_valid(synthesis_progress):
                synthesis_progress.max_value = synthesis_total
                synthesis_progress.value = clampf(synthesis_total - synthesis_left, 0.0, synthesis_total)
            var synthesis_percent := 0
            if synthesis_progress != null and is_instance_valid(synthesis_progress):
                synthesis_percent = roundi((synthesis_progress.value / maxf(1.0, synthesis_total)) * 100.0)
            synthesis_label.text = "SYNTHESIZING  •  %s  •  %ds LEFT  •  %d%%" % [
                str(synthesis_recipe["name"]).to_upper(), ceili(synthesis_left), synthesis_percent
            ]
        elif economy.last_result != "":
            if synthesis_progress != null and is_instance_valid(synthesis_progress):
                synthesis_progress.value = 0.0
            synthesis_label.text = "LATEST: " + economy.last_result
        else:
            synthesis_label.text = "SYNTHESIS READY"
    # The collection counter can be absent if an earlier UI build was interrupted; recreate it safely.
    if collection_label == null or not is_instance_valid(collection_label):
        collection_label = _add_text(detail, "SPECIMENS: 0", 13, GOLD, true)
        if not synthesis_controls.has(collection_label):
            synthesis_controls.append(collection_label)
    collection_label.text = "SPECIMENS: %d  |  KNOWLEDGE: %d" % [economy.specimens.size(), economy.knowledge]
    for id in synthesis_buttons:
        var button: Button = synthesis_buttons[id]
        var recipe: Dictionary = economy.RECIPES[id]
        var synthesis_active: bool = economy.synthesis_id == str(id) and economy.synthesis_id != ""
        var synthesis_busy: bool = economy.synthesis_id != ""
        if not economy.is_species_unlocked(id):
            var unlock_text := "Vhor'Keth" if id == "omm_raal" else "Omm'Raal"
            button.text = "%s\nLOCKED" % str(recipe["name"])
            button.tooltip_text = "Discover %s to unlock this specimen." % unlock_text
            button.disabled = true
            _set_button_activity_glow(button, species_colors_for_id(str(id)), false)
            continue
        if synthesis_busy:
            button.disabled = true
            button.text = "%s\n%s" % [str(recipe["name"]), "WORKING" if synthesis_active else "WAIT"]
            button.tooltip_text = "Synthesis Chamber busy with %s. Current specimen is being created." % [
                economy.RECIPES[economy.synthesis_id]["name"]
            ]
            _set_button_activity_glow(button, species_colors_for_id(str(id)), synthesis_active)
        else:
            button.disabled = false
            button.text = str(recipe["name"])
            var can_summon: bool = economy.can_prepare_synthesis(str(id))
            button.tooltip_text = "READY • Select to inspect requirements." if can_summon else (
                _synthesis_block_reason(str(id)) + " • Select to inspect requirements."
            )
            _set_button_activity_glow(button, species_colors_for_id(str(id)), false)

    _refresh_machine_states()

func reagent_colors_for_id(id: String) -> Color:
    match id:
        "void_ichor": return Color("c83d58")
        "sepulchral_salts": return Color("a879d6")
        "astral_residue": return Color("55cde0")
    return GOLD


func species_colors_for_id(id: String) -> Color:
    match id:
        "vhor_keth": return Color("69d9c8")
        "omm_raal": return Color("b58bea")
        "thul_vess": return Color("e47783")
    return GOLD


func _refresh_machine_states() -> void:
    if world == null:
        return
    world.call("set_machine_activity", "Reactor", true, Color("49e59a"), 0.0)
    world.call("set_reactor_life", true)
    var chamber_active: bool = bool(str(economy.refining_id).length() > 0 or str(economy.synthesis_id).length() > 0)
    var chamber_color := Color("d64b68") if economy.refining_id != "" else Color("b47ae8")
    world.call("set_machine_activity", "SynthesisChamber", chamber_active, chamber_color, float(machine_completion_flash.get("SynthesisChamber", 0.0)))
    world.call("set_machine_activity", "Summoner", false, Color("ff668f"), 0.0)


func _add_dev_tool_button(parent: Control, caption: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size.y = 36
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _style_choice_button(button, Color("b58bea"))
    button.pressed.connect(action)
    parent.add_child(button)
    return button


func _open_dev_tools() -> void:
    play_sfx("click")
    if dev_tools_popup != null and is_instance_valid(dev_tools_popup) and dev_tools_popup.is_inside_tree():
        dev_tools_popup.popup_centered()


func _dev_add_essence() -> void:
    economy.essence += 100000.0
    economy.lifetime_essence += 100000.0
    economy.save_game()
    _refresh_economy()
    _show_feedback("+100,000 ESSENCE", GREEN)


func _dev_add_reagents() -> void:
    for reagent_id in economy.REAGENTS:
        economy.inventory[reagent_id] = int(economy.inventory.get(reagent_id, 0)) + 100
    economy.save_game()
    _refresh_economy()
    _show_feedback("+100 OF EACH REAGENT", GREEN)


func _dev_add_levels() -> void:
    economy.reactor_level = mini(economy.reactor_level + 10, 10000)
    economy.save_game()
    _refresh_economy()
    _show_feedback("REACTOR +10 LEVELS", GREEN)


func _dev_toggle_speed() -> void:
    dev_speed_multiplier = 10.0 if dev_speed_multiplier == 1.0 else 1.0
    dev_speed_button.text = "SIMULATION SPEED: x%d" % int(dev_speed_multiplier)
    _show_feedback("DEV SPEED x%d" % int(dev_speed_multiplier), Color("b58bea"))


func _dev_complete_timer() -> void:
    if economy.refining_id == "" and economy.synthesis_id == "":
        _show_feedback("NO ACTIVE TIMER", Color("ed8a8a"))
        return
    if economy.refining_id != "":
        economy.refining_remaining = 0.0
    if economy.synthesis_id != "":
        economy.synthesis_remaining = 0.0
    _run_game_tick()
    _refresh_economy()


func _dev_unlock_all() -> void:
    for species_id in economy.RECIPES:
        if not economy.discovered_species.has(species_id):
            economy.discovered_species.append(species_id)
    for reagent_id in economy.REAGENTS:
        economy.inventory[reagent_id] = maxi(100, int(economy.inventory.get(reagent_id, 0)))
    economy.knowledge += 100
    economy.save_game()
    _refresh_economy()
    if bestiary_panel.visible:
        bestiary_panel.call("refresh")
    _show_feedback("ALL SPECIES UNLOCKED", GOLD)


func _dev_grant_all_specimens() -> void:
    for species_id in economy.RECIPES:
        _dev_grant_specimen(species_id)
    economy.save_game()
    _refresh_economy()
    if bestiary_panel.visible:
        bestiary_panel.call("refresh")
    _show_feedback("SPECIMENS ADDED TO COLLECTION", GOLD)


func _dev_grant_specimen(species_id: String) -> void:
    var recipe: Dictionary = economy.RECIPES[species_id]
    if not economy.discovered_species.has(species_id):
        economy.discovered_species.append(species_id)
    var trait_pool: Array = economy.SPECIES_TRAITS[species_id]
    var specimen: Dictionary = {
        "uid": economy.next_specimen_id,
        "species": species_id,
        "name": recipe["name"],
        "rarity": "Common",
        "power": int(recipe["power"]),
        "trait": str(trait_pool[0]),
        "fusions": 0
    }
    economy.next_specimen_id += 1
    economy.specimens.append(specimen)
    economy.specimen_storage[species_id] = maxi(
        int(economy.specimen_storage.get(species_id, economy.BASE_SPECIMEN_CAPACITY)),
        economy.specimen_count(species_id)
    )


func _dev_preview_specimen(species_id: String, rarity: String) -> void:
    if dev_tools_popup != null:
        dev_tools_popup.hide()
    var recipe: Dictionary = economy.RECIPES[species_id]
    var trait_pool: Array = economy.SPECIES_TRAITS[species_id]
    var rarity_index: int = economy.RARITIES.find(rarity)
    if rarity_index < 0:
        rarity_index = 0
    var multiplier: float = economy.MULTIPLIERS[rarity_index]
    var preview: Dictionary = {
        "uid": -1,
        "species": species_id,
        "name": recipe["name"],
        "rarity": rarity,
        "power": roundi(float(recipe["power"]) * multiplier),
        "trait": str(trait_pool[0]),
        "fusions": 0
    }
    _show_discovery(preview, false)


func _dev_test_sound(event_name: String) -> void:
    play_sfx(event_name)


func _toggle_dev_mode() -> void:
    play_sfx("click")
    if dev_tools_popup != null and is_instance_valid(dev_tools_popup) and dev_tools_popup.is_inside_tree():
        if dev_tools_popup.visible:
            dev_tools_popup.hide()
        else:
            dev_tools_popup.popup_centered()


func _request_game_reset() -> void:
    dev_reset_dialog.popup_centered()


func _reset_game() -> void:
    economy.reset_game()
    game_tick_accumulator = 0.0
    ui_elapsed = 0.0
    toast_remaining = 0.0
    toast_label.visible = false
    discovery_overlay.visible = false
    bestiary_panel.visible = false
    for machine_id in machine_completion_flash:
        machine_completion_flash[machine_id] = 0.0
    # A new experiment always returns to the normal, unzoomed Reactor view.
    cam.position = Vector2.ZERO
    cam.zoom = Vector2.ONE
    _set_room(0, false)
    _choose("")
    _refresh_economy()
    _show_feedback("NEW EXPERIMENT STARTED", Color("ff7777"))


func _open_bestiary() -> void:
    play_sfx("click")
    if bestiary_panel == null or not bestiary_panel.has_method("open_bestiary"):
        push_error("Bestiary script was not initialized. Check scripts/bestiary.gd for parse errors.")
        return
    bestiary_panel.call("open_bestiary")

func _show_discovery(specimen: Dictionary, first_discovery: bool = true) -> void:
    var species := str(specimen.get("species", "vhor_keth"))
    var species_accent := Color("69e5d0")
    var symbol := "◈"
    var knowledge_reward := 10
    match species:
        "omm_raal":
            species_accent = Color("b58bea")
            symbol = "✧"
            knowledge_reward = 15
        "thul_vess":
            species_accent = Color("e47783")
            symbol = "✹"
            knowledge_reward = 25

    var rarity := str(specimen.get("rarity", "Common"))
    var rarity_accent := Color("c9c4d2")
    match rarity:
        "Uncommon":
            rarity_accent = Color("79d99a")
        "Rare":
            rarity_accent = Color("68b9f0")
        "Legendary":
            rarity_accent = Color("f2bd61")

    discovery_eyebrow_label.text = "✦  FIRST DISCOVERY  ✦" if first_discovery else "✦  SPECIMEN MANIFESTED  ✦"
    discovery_eyebrow_label.add_theme_color_override("font_color", GOLD if first_discovery else species_accent)
    discovery_name_label.text = str(specimen.get("name", "UNKNOWN")).to_upper()
    discovery_creature_texture.texture = creature_textures.get(species)
    discovery_creature_texture.visible = discovery_creature_texture.texture != null
    discovery_symbol_label.visible = not discovery_creature_texture.visible
    discovery_symbol_label.text = symbol
    discovery_symbol_label.add_theme_color_override("font_color", species_accent)
    discovery_ritual_texture.modulate = Color(species_accent.r, species_accent.g, species_accent.b, 0.34)
    discovery_ritual_texture.rotation = -0.08
    discovery_particles.texture = green_particle_atlas if species == "vhor_keth" else purple_particle_atlas
    discovery_meta_label.text = "%s  •  POWER %d" % [rarity.to_upper(), int(specimen.get("power", 0))]
    discovery_meta_label.add_theme_color_override("font_color", rarity_accent)
    discovery_trait_label.text = "TRAIT: " + str(specimen.get("trait", "UNKNOWN")).to_upper()
    discovery_reward_label.text = ("+%d FORBIDDEN\nKNOWLEDGE" % knowledge_reward) if first_discovery else "SPECIMEN ADDED TO\nCOLLECTION"
    discovery_reward_label.add_theme_color_override("font_color", GOLD if first_discovery else species_accent)

    var style := discovery_card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
    style.border_color = rarity_accent
    style.set_border_width_all(3 if rarity == "Legendary" else 2)
    discovery_card.add_theme_stylebox_override("panel", style)

    discovery_overlay.visible = true
    discovery_overlay.modulate.a = 0.0
    discovery_card.scale = Vector2(0.78, 0.78)
    discovery_card.rotation = deg_to_rad(-3.0 if rarity == "Legendary" else -1.5)
    discovery_card.pivot_offset = discovery_card.size * 0.5
    discovery_symbol_label.scale = Vector2(0.55, 0.55)
    discovery_symbol_label.rotation = deg_to_rad(-18.0)
    discovery_creature_texture.modulate.a = 0.0
    discovery_ritual_texture.scale = Vector2(0.88, 0.88)
    discovery_particles.color = species_accent
    discovery_particles.amount = 110 if rarity == "Legendary" else (88 if rarity == "Rare" else 72)
    discovery_particles.position = get_viewport_rect().size * 0.5
    discovery_particles.emitting = false
    discovery_particles.restart()

    var reveal := create_tween().set_parallel(true)
    play_sfx("discovery")
    reveal.tween_property(discovery_overlay, "modulate:a", 1.0, 0.24)
    reveal.tween_property(discovery_card, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reveal.tween_property(discovery_card, "rotation", 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reveal.tween_property(discovery_symbol_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    reveal.tween_property(discovery_symbol_label, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reveal.tween_property(discovery_creature_texture, "modulate:a", 1.0, 0.42)
    reveal.tween_property(discovery_ritual_texture, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reveal.tween_property(discovery_ritual_texture, "rotation", 0.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    discovery_particles.emitting = true


func _close_discovery() -> void:
    play_sfx("click")
    if discovery_overlay == null:
        return
    var tween := create_tween()
    tween.tween_property(discovery_overlay, "modulate:a", 0.0, 0.18)
    tween.tween_callback(func(): discovery_overlay.visible = false)


func _show_feedback(message: String, color: Color = GOLD) -> void:
    if toast_label == null:
        return
    toast_label.text = message
    toast_label.add_theme_color_override("font_color", color)
    toast_label.modulate.a = 1.0
    toast_label.visible = true
    toast_remaining = 2.2

func _start_synthesis(id:String) -> void:
    if not economy.can_prepare_synthesis(id):
        _show_feedback(_synthesis_block_reason(id), Color("ed8a8a"))
        return
    var requirements: Dictionary = economy.summon_requirements(id)
    if not requirements.is_empty():
        bestiary_panel.call("begin_summon_selection", id)
        return
    if economy.start_synthesis(id, []):
        _show_feedback("SYNTHESIS STARTED  •  %s" % economy.RECIPES[id]["name"], GOLD)
        play_sfx("start")
        _refresh_economy()
    else:
        _show_feedback("SYNTHESIS COULD NOT START", Color("ed8a8a"))

func _on_summon_selection_confirmed(target_species: String, selected_uids: Array) -> void:
    if economy.start_synthesis(target_species, selected_uids):
        _show_feedback("SACRIFICE ACCEPTED  •  SYNTHESIS STARTED", GOLD)
        play_sfx("start")
        _refresh_economy()
    else:
        _show_feedback("SACRIFICE OR REAGENTS NO LONGER VALID", Color("ed8a8a"))
        _refresh_economy()

func _on_summon_selection_cancelled() -> void:
    pass

func _synthesis_block_reason(id: String) -> String:
    if economy.synthesis_id != "":
        return "SYNTHESIS CHAMBER IS BUSY"
    if not economy.is_species_unlocked(id):
        return "SPECIES NOT DISCOVERED YET"
    if not economy.can_receive_specimen(id):
        return "STORAGE FULL  •  UNLOCK AN EXTRA BESTIARY SLOT"
    var needs: Dictionary = economy.RECIPES[id]["needs"]
    for reagent_id in needs:
        var owned := int(economy.inventory.get(reagent_id, 0))
        var required := int(needs[reagent_id])
        if owned < required:
            return "NEED %d MORE %s  •  HAVE %d / %d" % [
                required - owned, str(economy.REAGENTS[reagent_id]["name"]).to_upper(), owned, required
            ]
    var requirements: Dictionary = economy.summon_requirements(id)
    for species_id in requirements:
        var available := economy.eligible_specimen_count(species_id)
        var required_count := int(requirements[species_id])
        if available < required_count:
            return "NEED %d %s SPECIMEN(S)  •  %d AVAILABLE" % [
                required_count, str(economy.RECIPES[species_id]["name"]).to_upper(), available
            ]
    return "READY TO SUMMON"

func _select_refining(id: String) -> void:
    selected_reagent_id = id
    _update_reagent_detail(id)
    _start_refining(id)

func _reagent_short_name(id: String) -> String:
    match id:
        "void_ichor":
            return "ICHOR"
        "sepulchral_salts":
            return "SALTS"
        "astral_residue":
            return "RESIDUE"
    return "REAGENT"


func _update_reagent_detail(id: String) -> void:
    if reagent_detail_label == null or not is_instance_valid(reagent_detail_label):
        return
    var descriptions := {
        "void_ichor": "VOID ICHOR  •  A living extract drawn from the outer dark. Used to bind unstable matter.  REFINE: 15s.",
        "sepulchral_salts": "SEPULCHRAL SALTS  •  Crystallized remnants of forgotten tombs. They stabilize the synthesis.  REFINE: 20s.",
        "astral_residue": "ASTRAL RESIDUE  •  Condensed starlight from beyond the veil. Required for advanced specimens.  REFINE: 30s."
    }
    reagent_detail_label.text = descriptions.get(id, "Select a reagent.")

func _start_refining(id:String) -> void:
    if economy.start_refining(id):
        _show_feedback("REFINING STARTED  •  %s" % economy.REAGENTS[id]["name"], GREEN)
        play_sfx("start")
        _refresh_economy()
    elif economy.refining_id != "":
        var active_name: String = str(economy.REAGENTS[economy.refining_id]["name"])
        _show_feedback("REFINERY BUSY  •  %s IN PROGRESS" % active_name.to_upper(), Color("ed8a8a"))
        play_sfx("error")
    else:
        var required_cost := int(economy.REAGENTS[id]["cost"])
        _show_feedback("NEED %s ESSENCE  •  HAVE %s" % [
            _format_number(float(required_cost)), _format_number(economy.essence)
        ], Color("ed8a8a"))
        play_sfx("error")

func _buy_upgrade() -> void:
    if economy.buy_upgrade():
        _show_feedback("REACTOR UPGRADED  •  LEVEL %d" % economy.reactor_level, GREEN)
        play_sfx("upgrade")
        _refresh_economy()
    else:
        _show_feedback("UPGRADE NEEDS %s ESSENCE  •  HAVE %s" % [
            _format_number(float(economy.upgrade_cost())), _format_number(economy.essence)
        ], Color("ed8a8a"))
        play_sfx("error")

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and economy != null:
        economy.save_game()
