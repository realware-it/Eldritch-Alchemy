extends RefCounted
class_name IdleEconomy

const SAVE_PATH := "user://eldritch_save.json"
const SAVE_VERSION := 2
const BASE_RATE := 5.0
const RATE_GROWTH := 1.18
const COST_GROWTH := 1.35
const OFFLINE_CAP := 28800.0
const MAX_RESONANCE_BONUS := 0.15
const MAX_FUSIONS := 5
const REAGENTS := {
    "void_ichor": {"name":"Void Ichor", "cost":350.0, "seconds":15.0},
    "sepulchral_salts": {"name":"Sepulchral Salts", "cost":600.0, "seconds":20.0},
    "astral_residue": {"name":"Astral Residue", "cost":800.0, "seconds":30.0}
}
const RECIPES := {
    "vhor_keth": {"name":"Vhor'Keth","needs":{"void_ichor":2,"sepulchral_salts":1},"seconds":30.0,"power":12},
    "omm_raal": {"name":"Omm'Raal","needs":{"astral_residue":2,"void_ichor":1},"seconds":45.0,"power":28},
    "thul_vess": {"name":"Thul'Vess","needs":{"sepulchral_salts":2,"astral_residue":2},"seconds":60.0,"power":65}
}
const RARITIES := ["Common","Uncommon","Rare","Legendary"]
const MULTIPLIERS := [1.0,1.25,1.6,2.2]
const SPECIES_TRAITS := {
    "vhor_keth": ["Void Resonance","Unstable Blood"],
    "omm_raal": ["Buried Memory","Astral Hunger"],
    "thul_vess": ["Void Resonance","Buried Memory","Astral Hunger"]
}
const TRAIT_DESCRIPTIONS := {
    "Void Resonance": "+3% Primordial Essence production",
    "Unstable Blood": "-5% refining time",
    "Buried Memory": "-5% synthesis time",
    "Astral Hunger": "+5% Primordial Essence production"
}

var essence: float = 0.0
var extractor_level: int = 1
var lifetime_essence: float = 0.0
var offline_earned: float = 0.0
var autosave_elapsed: float = 0.0
var inventory: Dictionary = {"void_ichor":0, "sepulchral_salts":0, "astral_residue":0}
var refining_id: String = ""
var refining_remaining: float = 0.0
var synthesis_id: String = ""
var synthesis_remaining: float = 0.0
var specimens: Array = []
var next_specimen_id: int = 1
var last_result: String = ""
var knowledge: int = 0
var resonance_slots: Array = [-1,-1,-1]

func reset_game() -> void:
    essence = 0.0
    extractor_level = 1
    lifetime_essence = 0.0
    offline_earned = 0.0
    autosave_elapsed = 0.0
    inventory = {"void_ichor":0, "sepulchral_salts":0, "astral_residue":0}
    refining_id = ""
    refining_remaining = 0.0
    synthesis_id = ""
    synthesis_remaining = 0.0
    specimens.clear()
    next_specimen_id = 1
    last_result = ""
    knowledge = 0
    resonance_slots = [-1,-1,-1]
    save_game()


func has_discovered(species_id: String) -> bool:
    for specimen in specimens:
        if str(specimen.get("species", "")) == species_id:
            return true
    return false

func is_reagent_unlocked(id: String) -> bool:
    if id == "void_ichor" or id == "sepulchral_salts":
        return true
    return id == "astral_residue" and has_discovered("vhor_keth")

func is_species_unlocked(id: String) -> bool:
    if id == "vhor_keth":
        return true
    if id == "omm_raal":
        return has_discovered("vhor_keth")
    if id == "thul_vess":
        return has_discovered("omm_raal")
    return false

func resonance_unlocked() -> bool:
    return has_discovered("omm_raal")

func resonance_bonus() -> float:
    return minf(MAX_RESONANCE_BONUS, _assigned_trait_bonus("Void Resonance", 0.03) + _assigned_trait_bonus("Astral Hunger", 0.05))

func refining_speed_bonus() -> float:
    return minf(MAX_RESONANCE_BONUS, _assigned_trait_bonus("Unstable Blood", 0.05))

func synthesis_speed_bonus() -> float:
    return minf(MAX_RESONANCE_BONUS, _assigned_trait_bonus("Buried Memory", 0.05))

func _assigned_trait_bonus(trait_name: String, amount: float) -> float:
    if not resonance_unlocked():
        return 0.0
    var bonus := 0.0
    for uid in resonance_slots:
        for specimen in specimens:
            if int(specimen.get("uid", -1)) == int(uid) and str(specimen.get("trait", "")) == trait_name:
                bonus += amount
                break
    return minf(MAX_RESONANCE_BONUS, bonus)

func trait_description(trait_name: String) -> String:
    return str(TRAIT_DESCRIPTIONS.get(trait_name, "No known effect"))

func assign_resonance(uid: int, slot: int) -> bool:
    if not resonance_unlocked() or slot < 0 or slot >= resonance_slots.size():
        return false
    var found := false
    for specimen in specimens:
        if int(specimen.get("uid", -1)) == uid:
            found = true
            break
    if not found:
        return false
    for i in range(resonance_slots.size()):
        if int(resonance_slots[i]) == uid:
            resonance_slots[i] = -1
    resonance_slots[slot] = uid
    save_game()
    return true

func clear_resonance(slot: int) -> void:
    if slot >= 0 and slot < resonance_slots.size():
        resonance_slots[slot] = -1
        save_game()

func refining_duration(id: String) -> float:
    if not REAGENTS.has(id):
        return 0.0
    return float(REAGENTS[id]["seconds"]) * (1.0 - refining_speed_bonus())

func synthesis_duration(id: String) -> float:
    if not RECIPES.has(id):
        return 0.0
    return float(RECIPES[id]["seconds"]) * (1.0 - synthesis_speed_bonus())

func can_refine(id: String) -> bool:
    return REAGENTS.has(id) and is_reagent_unlocked(id) and refining_id == "" and essence >= float(REAGENTS[id]["cost"])

func start_refining(id: String) -> bool:
    if not can_refine(id):
        return false
    essence -= float(REAGENTS[id]["cost"])
    refining_id = id
    refining_remaining = refining_duration(id)
    save_game()
    return true

func advance_refining(seconds: float) -> void:
    if refining_id == "":
        return
    refining_remaining -= seconds
    if refining_remaining <= 0.0:
        inventory[refining_id] = int(inventory.get(refining_id, 0)) + 1
        refining_id = ""
        refining_remaining = 0.0
        save_game()

func can_synthesize(id: String) -> bool:
    if synthesis_id != "" or not RECIPES.has(id) or not is_species_unlocked(id):
        return false
    var needs: Dictionary = RECIPES[id]["needs"]
    for reagent in needs:
        if int(inventory.get(reagent, 0)) < int(needs[reagent]):
            return false
    return true

func start_synthesis(id: String) -> bool:
    if not can_synthesize(id):
        return false
    var needs: Dictionary = RECIPES[id]["needs"]
    for reagent in needs:
        inventory[reagent] = int(inventory[reagent]) - int(needs[reagent])
    synthesis_id = id
    synthesis_remaining = synthesis_duration(id)
    last_result = ""
    save_game()
    return true

func advance_synthesis(seconds: float) -> void:
    if synthesis_id == "":
        return
    synthesis_remaining -= seconds
    if synthesis_remaining > 0.0:
        return
    var recipe: Dictionary = RECIPES[synthesis_id]
    var roll := randf()
    var rarity_index := 0
    if roll >= 0.99:
        rarity_index = 3
    elif roll >= 0.90:
        rarity_index = 2
    elif roll >= 0.65:
        rarity_index = 1
    var power := roundi(float(recipe["power"]) * MULTIPLIERS[rarity_index] * randf_range(0.95, 1.05))
    var first_discovery := not has_discovered(synthesis_id)
    var trait_pool: Array = SPECIES_TRAITS.get(synthesis_id, ["Void Resonance"])
    var specimen := {
        "uid": next_specimen_id,
        "species": synthesis_id,
        "name": recipe["name"],
        "rarity": RARITIES[rarity_index],
        "power": power,
        "trait": trait_pool[randi_range(0, trait_pool.size() - 1)],
        "fusions": 0
    }
    next_specimen_id += 1
    specimens.append(specimen)
    if first_discovery:
        knowledge += int({"vhor_keth":10, "omm_raal":15, "thul_vess":25}.get(synthesis_id, 0))
    last_result = "%s  |  %s  |  POWER %d  |  %s" % [specimen["name"], specimen["rarity"], power, specimen["trait"]]
    synthesis_id = ""
    synthesis_remaining = 0.0
    save_game()

func can_fuse(uid: int) -> bool:
    var target: Dictionary = {}
    for specimen in specimens:
        if int(specimen.get("uid", -1)) == uid:
            target = specimen
            break
    if target.is_empty() or int(target.get("fusions", 0)) >= MAX_FUSIONS:
        return false
    var copies := 0
    for specimen in specimens:
        if int(specimen.get("uid", -1)) != uid and str(specimen.get("species", "")) == str(target.get("species", "")):
            copies += 1
    return copies >= 3

func fuse_specimen(uid: int) -> bool:
    if not can_fuse(uid):
        return false
    var target_index := -1
    var target: Dictionary = {}
    for i in range(specimens.size()):
        if int(specimens[i].get("uid", -1)) == uid:
            target_index = i
            target = specimens[i]
            break
    if target_index < 0:
        return false
    var consumed: Array[int] = []
    for specimen in specimens:
        if consumed.size() >= 3:
            break
        var copy_uid := int(specimen.get("uid", -1))
        if copy_uid != uid and str(specimen.get("species", "")) == str(target.get("species", "")):
            consumed.append(copy_uid)
    if consumed.size() != 3:
        return false
    for slot in range(resonance_slots.size()):
        if consumed.has(int(resonance_slots[slot])):
            resonance_slots[slot] = -1
    for i in range(specimens.size() - 1, -1, -1):
        if consumed.has(int(specimens[i].get("uid", -1))):
            specimens.remove_at(i)
    for i in range(specimens.size()):
        if int(specimens[i].get("uid", -1)) == uid:
            specimens[i]["power"] = roundi(float(specimens[i].get("power", 0)) * 1.05)
            specimens[i]["fusions"] = int(specimens[i].get("fusions", 0)) + 1
            break
    save_game()
    return true

func production_rate() -> float:
    return BASE_RATE * pow(RATE_GROWTH, extractor_level - 1) * (1.0 + resonance_bonus())

func upgrade_cost() -> int:
    return maxi(1, int(ceil(25.0 * pow(COST_GROWTH, extractor_level - 1))))

func buy_upgrade() -> bool:
    var price := upgrade_cost()
    if essence < price:
        return false
    essence -= price
    extractor_level += 1
    save_game()
    return true

func tick(delta: float) -> void:
    var gained := production_rate() * delta
    essence += gained
    lifetime_essence += gained
    advance_refining(delta)
    advance_synthesis(delta)
    autosave_elapsed += delta
    if autosave_elapsed >= 15.0:
        autosave_elapsed = 0.0
        save_game()

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not (parsed is Dictionary):
        return
    var data: Dictionary = parsed
    var version := int(data.get("version", 0))
    if version < 1 or version > SAVE_VERSION:
        return
    essence = maxf(0.0, float(data.get("essence", 0.0)))
    extractor_level = clampi(int(data.get("extractor_level", 1)), 1, 10000)
    lifetime_essence = maxf(essence, float(data.get("lifetime_essence", essence)))
    var saved_inventory: Variant = data.get("inventory", {})
    if saved_inventory is Dictionary:
        for id in REAGENTS:
            inventory[id] = maxi(0, int(saved_inventory.get(id, 0)))
    var saved_specimens: Variant = data.get("specimens", [])
    if saved_specimens is Array:
        specimens = saved_specimens
    refining_id = str(data.get("refining_id", ""))
    if not REAGENTS.has(refining_id) or not is_reagent_unlocked(refining_id):
        refining_id = ""
    refining_remaining = maxf(0.0, float(data.get("refining_remaining", 0.0)))
    var saved_synthesis_id := str(data.get("synthesis_id", ""))
    synthesis_id = saved_synthesis_id if RECIPES.has(saved_synthesis_id) and is_species_unlocked(saved_synthesis_id) else ""
    synthesis_remaining = maxf(0.0, float(data.get("synthesis_remaining", 0.0)))
    next_specimen_id = maxi(1, int(data.get("next_specimen_id", 1)))
    for specimen in specimens:
        next_specimen_id = maxi(next_specimen_id, int(specimen.get("uid", 0)) + 1)
    knowledge = maxi(0, int(data.get("knowledge", 0)))
    var saved_slots: Variant = data.get("resonance_slots", [-1,-1,-1])
    if saved_slots is Array and saved_slots.size() == 3:
        resonance_slots = saved_slots.duplicate()
    last_result = str(data.get("last_result", ""))
    var saved_at := int(data.get("saved_at", Time.get_unix_time_from_system()))
    var elapsed := clampf(float(int(Time.get_unix_time_from_system()) - saved_at), 0.0, OFFLINE_CAP)
    offline_earned = production_rate() * elapsed
    essence += offline_earned
    lifetime_essence += offline_earned
    advance_refining(elapsed)
    advance_synthesis(elapsed)
    save_game()

func save_game() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Unable to save: " + SAVE_PATH)
        return
    file.store_string(JSON.stringify({
        "version": SAVE_VERSION,
        "essence": essence,
        "extractor_level": extractor_level,
        "lifetime_essence": lifetime_essence,
        "inventory": inventory,
        "refining_id": refining_id,
        "refining_remaining": refining_remaining,
        "synthesis_id": synthesis_id,
        "synthesis_remaining": synthesis_remaining,
        "specimens": specimens,
        "next_specimen_id": next_specimen_id,
        "knowledge": knowledge,
        "resonance_slots": resonance_slots,
        "last_result": last_result,
        "saved_at": int(Time.get_unix_time_from_system())
    }))
