extends RefCounted
class_name IdleEconomy

const SAVE_PATH := "user://eldritch_save.json"
const BASE_RATE := 5.0
const RATE_GROWTH := 1.18
const COST_GROWTH := 1.35
const OFFLINE_CAP := 28800.0

var essence: float = 0.0
var extractor_level: int = 1
var lifetime_essence: float = 0.0
var offline_earned: float = 0.0
var autosave_elapsed: float = 0.0
const REAGENTS := {
    "void_ichor": {"name":"Void Ichor", "cost":100.0, "seconds":15.0},
    "sepulchral_salts": {"name":"Sepulchral Salts", "cost":150.0, "seconds":20.0},
    "astral_residue": {"name":"Astral Residue", "cost":250.0, "seconds":30.0}
}
var inventory: Dictionary = {"void_ichor":0, "sepulchral_salts":0, "astral_residue":0}
var refining_id: String = ""
var refining_remaining: float = 0.0

func start_refining(id:String) -> bool:
    if refining_id != "" or not REAGENTS.has(id):
        return false
    var recipe: Dictionary = REAGENTS[id]
    if essence < float(recipe["cost"]):
        return false
    essence -= float(recipe["cost"])
    refining_id = id
    refining_remaining = float(recipe["seconds"])
    save_game()
    return true

func advance_refining(seconds:float) -> void:
    if refining_id == "":
        return
    refining_remaining -= seconds
    if refining_remaining <= 0.0:
        inventory[refining_id] = int(inventory.get(refining_id,0)) + 1
        refining_id = ""
        refining_remaining = 0.0



const RECIPES := {
    "vhor_keth": {"name":"Vhor'Keth","needs":{"void_ichor":2,"sepulchral_salts":1},"seconds":30.0,"power":12},
    "omm_raal": {"name":"Omm'Raal","needs":{"astral_residue":2,"void_ichor":1},"seconds":45.0,"power":28},
    "thul_vess": {"name":"Thul'Vess","needs":{"sepulchral_salts":2,"astral_residue":2},"seconds":60.0,"power":65}
}
const RARITIES := ["Common","Uncommon","Rare","Legendary"]
const MULTIPLIERS := [1.0,1.25,1.6,2.2]
const TRAITS := ["Void Resonance","Unstable Blood","Buried Memory","Astral Hunger"]
var synthesis_id: String = ""
var synthesis_remaining: float = 0.0
var specimens: Array = []
var next_specimen_id: int = 1
var last_result: String = ""
var knowledge: int = 0
var resonance_slots: Array = [-1,-1,-1]

func resonance_bonus() -> float:
    var bonus: float = 0.0
    for uid in resonance_slots:
        for specimen in specimens:
            if int(specimen.get("uid",-1)) == int(uid):
                var specimen_trait: String = str(specimen.get("trait",""))
                if specimen_trait == "Void Resonance":
                    bonus += 0.03
                elif specimen_trait == "Astral Hunger":
                    bonus += 0.05
                break
    return minf(0.15,bonus)

func assign_resonance(uid:int,slot:int) -> bool:
    if slot < 0 or slot >= resonance_slots.size():
        return false
    var found: bool = false
    for specimen in specimens:
        if int(specimen.get("uid",-1)) == uid:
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

func clear_resonance(slot:int) -> void:
    if slot >= 0 and slot < resonance_slots.size():
        resonance_slots[slot] = -1
        save_game()


func can_synthesize(id:String) -> bool:
    if synthesis_id != "" or not RECIPES.has(id):
        return false
    var needs: Dictionary = RECIPES[id]["needs"]
    for reagent in needs:
        if int(inventory.get(reagent,0)) < int(needs[reagent]):
            return false
    return true

func start_synthesis(id:String) -> bool:
    if not can_synthesize(id):
        return false
    var needs: Dictionary = RECIPES[id]["needs"]
    for reagent in needs:
        inventory[reagent] = int(inventory[reagent]) - int(needs[reagent])
    synthesis_id = id
    synthesis_remaining = float(RECIPES[id]["seconds"])
    last_result = ""
    save_game()
    return true

func advance_synthesis(seconds:float) -> void:
    if synthesis_id == "":
        return
    synthesis_remaining -= seconds
    if synthesis_remaining > 0.0:
        return
    var recipe: Dictionary = RECIPES[synthesis_id]
    var roll: float = randf()
    var rarity_index: int = 0
    if roll >= 0.99:
        rarity_index = 3
    elif roll >= 0.90:
        rarity_index = 2
    elif roll >= 0.65:
        rarity_index = 1
    var power: int = roundi(float(recipe["power"]) * MULTIPLIERS[rarity_index] * randf_range(0.95,1.05))
    var first: bool = true
    for old in specimens:
        if old["species"] == synthesis_id:
            first = false
            break
    var specimen: Dictionary = {
        "uid":next_specimen_id,"species":synthesis_id,"name":recipe["name"],
        "rarity":RARITIES[rarity_index],"power":power,
        "trait":TRAITS[randi_range(0,TRAITS.size()-1)],"fusions":0
    }
    next_specimen_id += 1
    specimens.append(specimen)
    if first:
        knowledge += {"vhor_keth":10,"omm_raal":15,"thul_vess":25}.get(synthesis_id,0)
    last_result = "%s  |  %s  |  POWER %d  |  %s" % [specimen["name"],specimen["rarity"],power,specimen["trait"]]
    synthesis_id = ""
    synthesis_remaining = 0.0
    save_game()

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
    if int(data.get("version", 0)) != 1:
        return
    essence = maxf(0.0, float(data.get("essence", 0.0)))
    extractor_level = clampi(int(data.get("extractor_level", 1)), 1, 10000)
    lifetime_essence = maxf(essence, float(data.get("lifetime_essence", essence)))
    var saved_inventory: Variant = data.get("inventory", {})
    if saved_inventory is Dictionary:
        for id in REAGENTS:
            inventory[id] = maxi(0,int(saved_inventory.get(id,0)))
    refining_id = str(data.get("refining_id",""))
    if not REAGENTS.has(refining_id):
        refining_id = ""
    refining_remaining = maxf(0.0,float(data.get("refining_remaining",0.0)))
    synthesis_id = str(data.get("synthesis_id",""))
    if not RECIPES.has(synthesis_id):
        synthesis_id = ""
    synthesis_remaining = maxf(0.0,float(data.get("synthesis_remaining",0.0)))
    var saved_specimens: Variant = data.get("specimens",[])
    if saved_specimens is Array:
        specimens = saved_specimens
    next_specimen_id = maxi(1,int(data.get("next_specimen_id",1)))
    knowledge = maxi(0,int(data.get("knowledge",0)))
    var saved_slots: Variant = data.get("resonance_slots",[-1,-1,-1])
    if saved_slots is Array and saved_slots.size() == 3:
        resonance_slots = saved_slots.duplicate()
    last_result = str(data.get("last_result",""))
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
        "version": 1,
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
