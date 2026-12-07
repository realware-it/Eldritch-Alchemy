extends PanelContainer

signal summon_selection_confirmed(target_species: String, selected_uids: Array)
signal summon_selection_cancelled
signal economy_changed

# Economy is a project-specific RefCounted script; keep this dynamic so its API remains callable.
var economy: Variant
var listing: VBoxContainer
var summary: Label
var heading: Label
var selected_uid: int = -1
var selection_mode: String = ""
var selection_target: String = ""
var fusion_target_uid: int = -1
var selected_for_action: Array[int] = []
var page_tabs: HBoxContainer
var page_buttons: Dictionary = {}
var current_page := "bestiary"

const SPECIES_ORDER := ["vhor_keth", "omm_raal", "thul_vess"]
const SPECIES_META := {
    "vhor_keth": {"symbol":"◈", "color":Color("69d9c8"), "description":"The first entity drawn from the primordial reagents."},
    "omm_raal": {"symbol":"✧", "color":Color("b58bea"), "description":"A buried intelligence awakened by Astral Residue."},
    "thul_vess": {"symbol":"✹", "color":Color("e47783"), "description":"A powerful presence formed from the rarest refined substances."}
}

func setup(source: Variant) -> void:
    economy = source

func _ready() -> void:
    visible = false
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("141622")
    style.border_color = Color("83699d")
    style.set_border_width_all(3)
    style.set_content_margin_all(12)
    add_theme_stylebox_override("panel", style)

    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 8)
    add_child(root)

    var header := HBoxContainer.new()
    root.add_child(header)
    heading = Label.new()
    heading.text = "FORBIDDEN BESTIARY"
    heading.add_theme_color_override("font_color", Color("e0bf87"))
    heading.add_theme_font_size_override("font_size", 20)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(heading)

    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(_close_panel)
    header.add_child(close)

    page_tabs = HBoxContainer.new()
    page_tabs.add_theme_constant_override("separation", 6)
    root.add_child(page_tabs)
    var page_definitions := [
        {"id":"bestiary", "label":"BESTIARY"},
        {"id":"collection", "label":"COLLECTION"},
        {"id":"resonance", "label":"RESONANCE"}
    ]
    for page_definition in page_definitions:
        var page_id: String = str(page_definition["id"])
        var tab := Button.new()
        tab.text = str(page_definition["label"])
        tab.custom_minimum_size = Vector2(0, 34)
        tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tab.add_theme_font_size_override("font_size", 11)
        tab.pressed.connect(_set_page.bind(page_id))
        page_tabs.add_child(tab)
        page_buttons[page_id] = tab

    summary = Label.new()
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_color_override("font_color", Color("c9bfd4"))
    root.add_child(summary)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(scroll)
    listing = VBoxContainer.new()
    listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.add_theme_constant_override("separation", 10)
    scroll.add_child(listing)

func open_bestiary() -> void:
    _clear_selection_mode()
    current_page = "bestiary"
    visible = true
    refresh()

func _set_page(page_id: String) -> void:
    if not ["bestiary", "collection", "resonance"].has(page_id):
        return
    _clear_selection_mode()
    current_page = page_id
    refresh()

func _refresh_page_tabs() -> void:
    page_tabs.visible = selection_mode == ""
    for page_id in page_buttons:
        var tab: Button = page_buttons[page_id]
        tab.disabled = page_id == current_page

func begin_summon_selection(target_species: String) -> void:
    if not economy.RECIPES.has(target_species):
        return
    selection_mode = "summon"
    selection_target = target_species
    fusion_target_uid = -1
    selected_for_action.clear()
    visible = true
    refresh()

func begin_fusion_selection(target_uid: int) -> void:
    var target := _find_specimen(target_uid)
    if target.is_empty():
        return
    selection_mode = "fusion"
    selection_target = str(target.get("species", ""))
    fusion_target_uid = target_uid
    selected_for_action.clear()
    visible = true
    refresh()

func _clear_selection_mode() -> void:
    selection_mode = ""
    selection_target = ""
    fusion_target_uid = -1
    selected_for_action.clear()

func _close_panel() -> void:
    var was_summon := selection_mode == "summon"
    _clear_selection_mode()
    visible = false
    if was_summon:
        summon_selection_cancelled.emit()

func _make_section_title(value: String) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 15)
    label.add_theme_color_override("font_color", Color("e0bf87"))
    listing.add_child(label)
    return label

func _make_card(accent: Color) -> VBoxContainer:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("201d2b")
    style.border_color = accent.darkened(0.25)
    style.set_border_width_all(2)
    style.set_corner_radius_all(6)
    style.set_content_margin_all(10)
    panel.add_theme_stylebox_override("panel", style)
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.add_child(panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 4)
    panel.add_child(content)
    return content

func _add_card_label(parent: Control, value: String, size: int, color: Color, is_bold: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if is_bold:
        label.add_theme_color_override("font_shadow_color", Color("000000"))
    parent.add_child(label)
    return label

func refresh() -> void:
    if listing == null or economy == null:
        return
    for child in listing.get_children():
        listing.remove_child(child)
        child.queue_free()

    _refresh_page_tabs()
    if selection_mode != "":
        _refresh_selection_mode()
        return

    var discovered_count: int = 0
    for species_id in SPECIES_ORDER:
        if economy.has_discovered(species_id):
            discovered_count += 1
    summary.text = "DISCOVERED %d/3 SPECIES  •  STORED SPECIMENS %d  •  FORBIDDEN KNOWLEDGE %d" % [
        discovered_count, economy.specimens.size(), economy.knowledge
    ]

    match current_page:
        "bestiary":
            heading.text = "FORBIDDEN CODEX  /  BESTIARY"
            _refresh_bestiary_page()
        "collection":
            heading.text = "FORBIDDEN CODEX  /  COLLECTION"
            _refresh_collection_page()
        "resonance":
            heading.text = "FORBIDDEN CODEX  /  RESONANCE"
            _refresh_resonance_page()


func _refresh_bestiary_page() -> void:
    _make_section_title("SPECIES RECORDS  •  DISCOVERIES ARE PERMANENT")
    for species_id in SPECIES_ORDER:
        var meta: Dictionary = SPECIES_META[species_id]
        var discovered: bool = economy.has_discovered(species_id)
        var accent: Color = meta["color"] if discovered else Color("625d6b")
        var count: int = int(economy.specimen_count(species_id))
        var best_power: int = 0
        for specimen in economy.specimens:
            if str(specimen.get("species", "")) == species_id:
                best_power = maxi(best_power, int(specimen.get("power", 0)))

        var card: VBoxContainer = _make_card(accent)
        var art := PanelContainer.new()
        art.custom_minimum_size = Vector2(0, 104)
        var art_style := StyleBoxFlat.new()
        art_style.bg_color = Color("111923")
        art_style.border_color = accent.darkened(0.2)
        art_style.set_border_width_all(1)
        art_style.set_corner_radius_all(5)
        art.add_theme_stylebox_override("panel", art_style)
        card.add_child(art)

        var sigil := Label.new()
        sigil.text = str(meta["symbol"]) if discovered else "?"
        sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        sigil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        sigil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        sigil.add_theme_font_size_override("font_size", 52)
        sigil.add_theme_color_override("font_color", accent)
        art.add_child(sigil)

        var creature_name: String = str(economy.RECIPES[species_id]["name"]).to_upper() if discovered else "UNKNOWN ENTITY"
        _add_card_label(card, creature_name, 19, accent, true)
        if discovered:
            _add_card_label(card, str(meta["description"]), 12, Color("c9bfd4"))
            _add_card_label(card, "SPECIMENS HELD: %d  •  BEST POWER: %d" % [count, best_power], 12, Color("f0dfb8"), true)
            if count == 0:
                _add_card_label(card, "All specimens have been used. This discovery remains permanently recorded.", 11, Color("a99bb5"))
        else:
            _add_card_label(card, "No records recovered. Discover this entity through alchemical synthesis.", 12, Color("a99bb5"))

    _add_card_label(listing, "The Bestiary records every species you have discovered, even after its specimens are sacrificed.", 12, Color("c9bfd4"))


func _refresh_collection_page() -> void:
    _make_section_title("SPECIMEN STORAGE  •  CAPACITY PER SPECIES")
    var discovered_count: int = 0
    for species_id in SPECIES_ORDER:
        if not economy.has_discovered(species_id):
            continue
        discovered_count += 1
        var meta: Dictionary = SPECIES_META[species_id]
        var count: int = int(economy.specimen_count(species_id))
        var capacity: int = int(economy.specimen_capacity(species_id))
        var card: VBoxContainer = _make_card(meta["color"])
        _add_card_label(card, "%s  •  %d/%d" % [economy.RECIPES[species_id]["name"], count, capacity], 16, meta["color"], true)
        var best_power: int = 0
        for specimen in economy.specimens:
            if str(specimen.get("species", "")) == species_id:
                best_power = maxi(best_power, int(specimen.get("power", 0)))
        _add_card_label(card, "BEST POWER: %d  •  FREE SPACE: %d" % [best_power, capacity - count], 12, Color("f0dfb8"))
        var cost: int = int(economy.storage_slot_cost(species_id))
        if cost >= 0:
            var expand := Button.new()
            expand.text = "UNLOCK +1 STORAGE SLOT  •  %d KNOWLEDGE" % cost
            expand.disabled = economy.knowledge < cost
            expand.pressed.connect(_unlock_storage.bind(species_id))
            card.add_child(expand)
        else:
            _add_card_label(card, "MAX STORAGE REACHED", 11, Color("a99bb5"))

    if discovered_count == 0:
        _add_card_label(listing, "No specimens yet. Synthesize Vhor'Keth to begin your collection.", 13, Color("c9bfd4"))

    _make_section_title("YOUR SPECIMENS  •  SELECT ONE TO MANAGE")
    if economy.specimens.is_empty():
        _add_card_label(listing, "No specimens currently stored. Discovered species remain in the Bestiary.", 13, Color("c9bfd4"))

    for specimen in economy.specimens:
        var uid: int = int(specimen.get("uid", -1))
        var trait_name: String = str(specimen.get("trait", ""))
        var rarity: String = str(specimen.get("rarity", "Common"))
        var accent: Color = _rarity_color(rarity)
        var card: VBoxContainer = _make_card(accent)
        var entry := Button.new()
        entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
        entry.custom_minimum_size.y = 42
        var assigned_text: String = "  •  ASSIGNED TO RESONANCE" if economy.is_specimen_assigned(uid) else ""
        var selected_text: String = "  •  SELECTED" if uid == selected_uid else ""
        entry.text = "%s  #%d   •   %s   •   POWER %d%s%s" % [
            specimen.get("name", "Unknown"), uid, rarity, int(specimen.get("power", 0)), assigned_text, selected_text
        ]
        entry.add_theme_color_override("font_color", accent)
        entry.pressed.connect(_select.bind(uid))
        card.add_child(entry)
        _add_card_label(card, "TRAIT: %s — %s" % [trait_name, economy.trait_description(trait_name)], 12, Color("c9bfd4"))
        _add_card_label(card, "FUSIONS: %d/%d" % [int(specimen.get("fusions", 0)), economy.MAX_FUSIONS], 11, Color("b9a9c8"))

    var selected: Dictionary = _get_selected_specimen()
    if not selected.is_empty():
        _make_section_title("SELECTED SPECIMEN")
        var fusion := Button.new()
        fusion.text = "CHOOSE 2 DUPLICATES TO FUSE  •  +5% POWER"
        fusion.disabled = int(selected.get("fusions", 0)) >= economy.MAX_FUSIONS or _available_duplicate_count(selected_uid) < economy.FUSION_DUPLICATES_REQUIRED
        fusion.tooltip_text = "Select exactly two other specimens of the same species. The target plus two duplicates fit the initial three storage slots."
        fusion.pressed.connect(func(): begin_fusion_selection(selected_uid))
        listing.add_child(fusion)

        var resonance_button := Button.new()
        resonance_button.text = "MANAGE RESONANCE FOR THIS SPECIMEN"
        resonance_button.disabled = not economy.resonance_unlocked()
        resonance_button.pressed.connect(func(): _set_page("resonance"))
        listing.add_child(resonance_button)

        var fusion_note := Label.new()
        fusion_note.text = "Fusion consumes two selected duplicates and increases this specimen's power by 5%. Power has no combat effect yet."
        fusion_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        fusion_note.add_theme_color_override("font_color", Color("c9bfd4"))
        listing.add_child(fusion_note)


func _refresh_resonance_page() -> void:
    _make_section_title("ACTIVE BONUSES")
    if economy.resonance_unlocked():
        _add_card_label(listing, "ESSENCE +%.0f%%  •  REFINING -%.0f%%  •  SYNTHESIS -%.0f%%" % [
            economy.resonance_bonus() * 100.0,
            economy.refining_speed_bonus() * 100.0,
            economy.synthesis_speed_bonus() * 100.0
        ], 13, Color("9fe6d7"), true)
    else:
        _add_card_label(listing, "Resonance unlocks after discovering Omm'Raal.", 13, Color("c9bfd4"))

    var selected: Dictionary = _get_selected_specimen()
    if selected.is_empty():
        _add_card_label(listing, "Select a specimen in COLLECTION, then return here to assign it to a slot.", 12, Color("c9bfd4"))
    else:
        _add_card_label(listing, "SELECTED: %s  #%d  •  %s  •  %s" % [
            selected.get("name", "Unknown"), selected_uid, selected.get("rarity", "Common"), selected.get("trait", "")
        ], 12, Color("f0dfb8"), true)

    _make_section_title("RESONANCE SLOTS")
    for slot in range(3):
        var row := HBoxContainer.new()
        listing.add_child(row)
        var uid: int = int(economy.resonance_slots[slot])
        var label := Label.new()
        label.text = "SLOT %d: %s" % [slot + 1, _specimen_name(uid)]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.add_theme_color_override("font_color", Color("e2d9e8"))
        row.add_child(label)

        var assign := Button.new()
        assign.text = "ASSIGN"
        assign.disabled = selected.is_empty() or not economy.resonance_unlocked()
        assign.pressed.connect(_assign.bind(slot))
        row.add_child(assign)

        var clear := Button.new()
        clear.text = "CLEAR"
        clear.disabled = uid < 0 or not economy.resonance_unlocked()
        clear.pressed.connect(_clear.bind(slot))
        row.add_child(clear)


func _refresh_selection_mode() -> void:
    var target_recipe: Dictionary = economy.RECIPES.get(selection_target, {})
    var target_name := str(target_recipe.get("name", "SPECIMEN"))
    var summon_requirements: Dictionary = economy.summon_requirements(selection_target)
    summary.add_theme_color_override("font_color", Color("f0dfb8"))
    if selection_mode == "summon":
        heading.text = "SELECT SUMMON SACRIFICE"
        var requirement_parts: Array[String] = []
        for required_species_id in summon_requirements:
            requirement_parts.append("%d × %s" % [int(summon_requirements[required_species_id]), economy.RECIPES[required_species_id]["name"]])
        var required_total := 0
        for required_species_id in summon_requirements:
            required_total += int(summon_requirements[required_species_id])
        summary.text = "To summon %s, select %d specimen(s): %s. Assigned specimens must first be cleared from resonance." % [
            target_name, required_total, ", ".join(requirement_parts)
        ]
        _make_section_title("CHOOSE THE EXACT SPECIMENS TO CONSUME")
    else:
        heading.text = "SELECT FUSION DUPLICATES"
        summary.text = "Choose exactly %d unassigned duplicate(s) matching the selected specimen. The selected target will be kept." % economy.FUSION_DUPLICATES_REQUIRED
        _make_section_title("FUSION TARGET: %s #%d" % [target_name, fusion_target_uid])

    for specimen in economy.specimens:
        var uid := int(specimen.get("uid", -1))
        var species_id := str(specimen.get("species", ""))
        var eligible := false
        if selection_mode == "summon":
            eligible = summon_requirements.has(species_id) and not economy.is_specimen_assigned(uid)
        else:
            eligible = species_id == selection_target and uid != fusion_target_uid and not economy.is_specimen_assigned(uid)

        var chosen := selected_for_action.has(uid)
        var card := _make_card(_rarity_color(str(specimen.get("rarity", "Common"))))
        var pick := Button.new()
        pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
        pick.custom_minimum_size.y = 44
        var marker := "✓ SELECTED" if chosen else "SELECT"
        pick.text = "%s  #%d  •  %s  •  POWER %d  •  %s" % [
            specimen.get("name", "Unknown"), uid, specimen.get("rarity", "Common"), int(specimen.get("power", 0)), marker
        ]
        pick.disabled = not eligible and not chosen
        pick.pressed.connect(_toggle_action_selection.bind(uid))
        card.add_child(pick)
        if not eligible and not chosen:
            var reason := "Not required for this summon"
            if economy.is_specimen_assigned(uid):
                reason = "Assigned to resonance — clear that slot first"
            elif selection_mode == "fusion" and species_id == selection_target:
                reason = "This is the fusion target"
            _add_card_label(card, reason, 11, Color("a99bb5"))
        _add_card_label(card, "TRAIT: %s" % str(specimen.get("trait", "")), 11, Color("c9bfd4"))

    var footer := VBoxContainer.new()
    footer.add_theme_constant_override("separation", 6)
    listing.add_child(footer)
    _add_card_label(footer, "SELECTED: %s" % _selection_count_text(), 13, Color("f0dfb8"), true)

    var confirm := Button.new()
    if selection_mode == "summon":
        confirm.text = "CONFIRM SACRIFICE AND SUMMON"
        confirm.disabled = not _summon_selection_complete()
        confirm.pressed.connect(_confirm_summon_selection)
    else:
        confirm.text = "FUSE SELECTED DUPLICATES"
        confirm.disabled = selected_for_action.size() != economy.FUSION_DUPLICATES_REQUIRED
        confirm.pressed.connect(_confirm_fusion_selection)
    footer.add_child(confirm)

    var cancel := Button.new()
    cancel.text = "CANCEL"
    cancel.pressed.connect(_close_panel)
    footer.add_child(cancel)

func _selection_count_text() -> String:
    if selection_mode == "fusion":
        return "%d/%d duplicates" % [selected_for_action.size(), economy.FUSION_DUPLICATES_REQUIRED]
    var requirements: Dictionary = economy.summon_requirements(selection_target)
    var parts: Array[String] = []
    for species_id in requirements:
        var count := 0
        for uid in selected_for_action:
            if _specimen_species(uid) == species_id:
                count += 1
        parts.append("%s %d/%d" % [economy.RECIPES[species_id]["name"], count, int(requirements[species_id])])
    return ", ".join(parts)

func _summon_selection_complete() -> bool:
    var requirements: Dictionary = economy.summon_requirements(selection_target)
    var required_total := 0
    for species_id in requirements:
        var count := 0
        required_total += int(requirements[species_id])
        for uid in selected_for_action:
            if _specimen_species(uid) == species_id and not economy.is_specimen_assigned(uid):
                count += 1
        if count != int(requirements[species_id]):
            return false
    return selected_for_action.size() == required_total

func _toggle_action_selection(uid: int) -> void:
    if selected_for_action.has(uid):
        selected_for_action.erase(uid)
        refresh()
        return

    var specimen := _find_specimen(uid)
    if specimen.is_empty() or economy.is_specimen_assigned(uid):
        return
    var species_id := str(specimen.get("species", ""))
    if selection_mode == "summon":
        var requirements: Dictionary = economy.summon_requirements(selection_target)
        if not requirements.has(species_id):
            return
        var already_selected := 0
        for selected_id in selected_for_action:
            if _specimen_species(selected_id) == species_id:
                already_selected += 1
        if already_selected >= int(requirements[species_id]):
            return
    else:
        if species_id != selection_target or uid == fusion_target_uid:
            return
        if selected_for_action.size() >= economy.FUSION_DUPLICATES_REQUIRED:
            return
    selected_for_action.append(uid)
    refresh()

func _confirm_summon_selection() -> void:
    if not _summon_selection_complete():
        return
    var target := selection_target
    var chosen := selected_for_action.duplicate()
    _clear_selection_mode()
    visible = false
    summon_selection_confirmed.emit(target, chosen)

func _confirm_fusion_selection() -> void:
    if selection_mode != "fusion" or selected_for_action.size() != economy.FUSION_DUPLICATES_REQUIRED:
        return
    if economy.fuse_specimen(fusion_target_uid, selected_for_action):
        _clear_selection_mode()
        economy_changed.emit()
        refresh()
    else:
        _add_card_label(listing, "Fusion could not be completed. Check specimen selection and resonance assignments.", 12, Color("ed8a8a"))

func _get_selected_specimen() -> Dictionary:
    return _find_specimen(selected_uid)

func _find_specimen(uid: int) -> Dictionary:
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) == uid:
            return specimen
    return {}

func _specimen_species(uid: int) -> String:
    var specimen := _find_specimen(uid)
    return str(specimen.get("species", ""))

func _available_duplicate_count(target_uid: int) -> int:
    var target := _find_specimen(target_uid)
    if target.is_empty():
        return 0
    var count := 0
    var species_id := str(target.get("species", ""))
    for specimen in economy.specimens:
        var uid := int(specimen.get("uid", -1))
        if uid != target_uid and str(specimen.get("species", "")) == species_id and not economy.is_specimen_assigned(uid):
            count += 1
    return count

func _specimen_name(uid: int) -> String:
    for specimen in economy.specimens:
        if int(specimen.get("uid", -1)) == uid:
            return "%s #%d" % [specimen.get("name", "Unknown"), uid]
    return "EMPTY"

func _rarity_color(rarity: String) -> Color:
    match rarity:
        "Uncommon": return Color("9fe6aa")
        "Rare": return Color("8bbcff")
        "Legendary": return Color("f4c17d")
    return Color("f0eaf4")

func _select(uid: int) -> void:
    selected_uid = uid
    refresh()

func _assign(slot: int) -> void:
    if economy.assign_resonance(selected_uid, slot):
        economy_changed.emit()
        refresh()

func _clear(slot: int) -> void:
    economy.clear_resonance(slot)
    economy_changed.emit()
    refresh()

func _unlock_storage(species_id: String) -> void:
    if economy.unlock_storage_slot(species_id):
        economy_changed.emit()
        refresh()
    else:
        summary.text = "Not enough Forbidden Knowledge or storage is already at its maximum."
