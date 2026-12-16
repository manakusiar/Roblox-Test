-- Run from project root with: luau tests/abilities.luau
local Controller = require("../src/server/AbilityController")
local build = require("../src/shared/Abilities/Registry")
local Stats = require("../src/shared/StatModifiers")
local loadout = require("../src/shared/Abilities/Loadout")
local rules = require("../src/shared/Abilities/LoadoutRules")
local leap = require("../src/shared/Abilities/Definitions/Leap")
local punch = require("../src/shared/Abilities/Definitions/Punch")
local dash = require("../src/shared/Abilities/Definitions/Dash")
local haste = require("../src/shared/Abilities/Definitions/Haste")
local focus = require("../src/shared/Abilities/Definitions/Focus")
local stun = table.clone(leap)
stun.Id, stun.InterruptsWindup = "stun", true
local paid = table.clone(leap)
paid.Cost = { Mana = 10 }
local registry = build({ punch = punch, dash = dash, leap = paid, haste = haste, focus = focus, stun = stun })
assert(not pcall(build, { a = leap, b = leap }))
assert(not pcall(build, { broken = { Id = "missing" } }))
local auraLeap = table.clone(leap)
auraLeap.WindupAura = "Fire"
assert(build({leap = auraLeap}).Get("leap").WindupAura == "Fire")
auraLeap.Aura = "Fire"
assert(not pcall(build, {leap = auraLeap}))
local presets = require("../src/shared/AbilityAuras/Presets")
assert(presets[registry.Get("haste").Aura])
assert(registry.Get("focus").Aura == "AnimeShield" and presets.AnimeShield)
assert(not pcall(function() registry.Get("leap").Stats.Speed = 0 end))
assert(#registry.GetByTag("Buff") == 1 and #registry.GetBySlot("Primary") == 3)

local time, hits, active, healing = 0, 0, 0, 0
local function new(usePunch)
    time, hits, active, healing = 0, 0, 0, 0
    local character = { Mana = 10 }
    function character:GetAttribute(key) return self[key] end
    function character:SetAttribute(key, value) self[key] = value end
    local function effect()
        active += 1
        return function() active -= 1 end
    end
    local c = Controller.new(character, registry, {
        punch = {
            begin = function(cast)
                character.step = cast.index
                character.slow = true
                return function() character.slow = false end
            end,
            resolve = function(cast) hits += cast.stats.Damage end,
        },
        dash = {
            validate = function(_, aim) return aim == "forward", "Invalid direction" end,
            resolve = function(cast) cast.character.dashAim = cast.aim end,
        },
        leap = function() hits += 1 end,
        haste = effect,
        focus = function() return effect(), function(dt) healing += dt end end,
    }, function() return time end, Stats, loadout, rules)
    for slot, id in pairs(loadout.Defaults) do
        c:Grant(id, "base")
        assert(c:Assign(slot, id))
    end
    if not usePunch then
        c:Grant("leap", "base")
        assert(c:Assign("Primary", "leap"))
    end
    return c, character
end

local c, ch = new()
local function at(t)
    time = t
    c:Step()
end
assert(c.slots.Utility == "dash" and c.slots.Skill == "haste")
assert(table.find(dash.AllowedSlots, "Utility"))
for _, entry in ipairs(loadout.Slots) do
    if entry.Slot == "Utility" then assert(entry.Key == "Q") end
end
assert(not c:Activate("Utility") and c:GetCooldown("dash") == 0)
assert(c:Activate("Utility", "forward") and ch.dashAim == "forward")
assert(c:GetCooldown("dash") == 1 and not c:Activate("Utility", "forward"))
at(1)
assert(c:Activate("Special") and not c:Activate("Utility", "forward"))
at(2)
assert(not c:Activate("Utility", "forward"))
assert(c:Cancel("Special") and c:Activate("Utility", "forward"))
c, ch = new()
assert(c:Activate("Primary"))
assert(ch.Mana == 0 and not c:Activate("Skill") and hits == 0)
assert(not c:InterruptWindup("haste"))
at(0.25)
assert(hits == 1 and c:GetCooldown("leap") == 3)
at(4)
assert(not c:Activate("Primary"))
c, ch = new()
assert(c:Activate("Primary") and c:InterruptWindup("stun"))
at(1)
assert(hits == 0 and ch.Mana == 0 and c:GetCooldown("leap") == 2)
c, ch = new()
assert(c:Activate("Special") and c:Cancel("Special"))
assert(c:GetCooldown("focus") == 8 and active == 0)
c, ch = new()
assert(c:Activate("Special"))
at(0.5)
assert(not c:Activate("Skill") and active == 1)
at(2)
assert(c:Cancel("Special") and active == 0 and healing == 1.5)
assert(c:GetCooldown("focus") == 8 and c:Activate("Skill"))
at(2.3)
assert(active == 1 and not c.cast)
assert(c:Activate("Skill"))
at(2.6)
assert(active == 1 and c:GetCooldown("haste") == 0)
at(7.4)
assert(active == 1)
at(7.6)
assert(active == 0 and math.abs(c:GetCooldown("haste") - 12) < 0.001)
c, ch = new()
c:SetModifier("*", "CastingSpeed", "tree", { percent = 1 })
c:SetModifier("haste", "Duration", "tree", { flat = 1 })
assert(c:Activate("Skill"))
at(0.15)
assert(ch.Effect_haste == 6.15 and c:Activate("Special"))
at(0.5)
assert(active == 2)
at(6.5)
assert(active == 0 and healing == 6 and not c.cast)
c, ch = new()
assert(c:Activate("Skill"))
at(0.3)
c:Grant("haste", "staff")
c:Revoke("haste", "base")
assert(active == 1)
c:Revoke("haste", "staff")
assert(active == 0 and c:GetCooldown("haste") == 12)
c:Grant("haste", "staff")
assert(not c:Activate("Skill"))
assert(c:Activate("Primary"))
c:Revoke("leap", "base")
at(1)
assert(hits == 1)
c, ch = new()
assert(c:Activate("Skill"))
c:SetEquipmentReady("haste", false)
at(0.3)
assert(active == 0 and not c.cast and c:GetCooldown("haste") == 12)
at(13)
assert(not c:Activate("Skill"))
c:SetEquipmentReady("haste", true)
assert(c:Activate("Skill"))
at(14)
assert(active == 1)
c:SetEquipmentReady("haste", false)
assert(active == 0 and ch.Unavailable_haste and c:GetCooldown("haste") == 12)
c, ch = new()
assert(c:Activate("Skill"))
at(0.3)
assert(c:Activate("Skill") and c:Cancel("Skill"))
at(5.3)
assert(active == 0 and math.abs(c:GetCooldown("haste") - 7) < 0.0001)
c, ch = new()
assert(c:Activate("Skill"))
at(0.3)
at(5.2)
assert(c:Activate("Skill"))
at(5.3)
assert(active == 0 and c:GetCooldown("haste") == 0)
at(5.5)
assert(active == 1 and c:GetCooldown("haste") == 0)
c:Destroy()
c, ch = new()
assert(c:Activate("Special"))
at(1)
c:Destroy()
assert(active == 0 and not c:Activate("Skill") and not ch.Casting)
c, ch = new(true)
assert(c.slots.Primary == "punch")
assert(c:Activate("Primary") and ch.slow and ch.step == 1)
assert(not c:Activate("Primary") and not c:Activate("Utility", "forward"))
local total = 0
local fps = 60 * punch.Stats.AttackSpeed
assert(ch.CastUntil == 31 / 60 / punch.Stats.AttackSpeed)
for i,frame in ipairs({31,29,30,28}) do
    local start = time
    local contact = start + frame / fps
    local ready = start + (if i == 4 then 58 else 44) / fps
    at(math.min(contact - 0.01, ready - punch.Combo.Buffer - 0.01))
    assert(not c:Activate("Primary"))
    at(contact - 0.001)
    assert(ch.step == i and ch.slow and hits == total)
    at(contact + 0.01) -- A late update must not extend recovery.
    total += punch.Combo.Steps[i].Damage
    assert(hits == total and not ch.slow)
    if i == 1 then
        at(ready - 0.1)
        for _ = 1, 2 do assert(c:Activate("Primary")) end -- Only one click can queue.
    end
    at(ready - 0.001)
    assert(ch.step == i)
    at(ready + 0.001)
    if i == 2 or i == 3 then assert(c:Activate("Primary")) end
end
assert(hits == 27)
assert(c:Activate("Primary") and ch.step == 1)
at(time + 0.53)
at(time + 0.8)
assert(c:Activate("Primary") and ch.step == 1)
assert(c:InterruptWindup("stun") and not ch.slow and hits == 32)
c, ch = new(true)
c:SetModifier("punch", "AttackSpeed", "perk", { multiplier = 2 })
c:SetModifier("punch", "Damage", "perk", { flat = 2 })
assert(c:Activate("Primary"))
at(31 / (2 * fps) + 0.001)
assert(hits == 7)
at(44 / (2 * fps) + 0.001)
assert(c:Activate("Primary") and ch.step == 2)
c:Destroy()
assert(not ch.slow)
print("Registry and ability lifecycle tests passed")

-- Atomic edits, server revisions, and cooldowns across reassignments.
c, ch = new(true)
c:Grant("leap", "base")
local before = c:Snapshot()
assert(not c:ChangeLoadout("Swap", "Skill", "Utility", before.Revision))
assert(c.slots.Skill == "haste" and c.slots.Utility == "dash" and c.revision == before.Revision)
assert(not c:ChangeLoadout("Move", "Skill", "Utility"))
assert(not c:ChangeLoadout("Move", "Skill"))
assert(not c:ChangeLoadout("Swap", nil, "Skill"))
assert(not c:ChangeLoadout("Equip", "Primary", "unknown"))
assert(not c:Assign("Utility", "leap"))
assert(not c:Assign("Missing", "punch"))
assert(not c:ChangeLoadout("Unequip", "Missing"))
assert(not c:ChangeLoadout("Unknown"))
assert(c:ChangeLoadout("Unequip", "Utility", before.Revision))
assert(not c:ChangeLoadout("Reset", nil, nil, before.Revision))
assert(before.Assignments.Utility == "dash" and not c.slots.Utility)
assert(not c:Assign("Utility", "haste"))
assert(c:ChangeLoadout("Move", "Skill", "Utility"))
assert(c.slots.Utility == "haste" and not c.slots.Skill)
assert(c:Activate("Utility"))
assert(not c:ChangeLoadout("Reset"))
at(0.31)
assert(c.effects.haste and c:ChangeLoadout("Reset"))
assert(c.effects.haste and c.slots.Skill == "haste")
assert(c:Assign("Primary", "leap") and c:Activate("Primary"))
at(0.6)
assert(c:Assign("Primary", "punch") and c:Assign("Primary", "leap"))
assert(c:GetCooldown("leap") > 0 and not c:Activate("Primary"))
c:Revoke("leap", "base")
assert(c:Snapshot().Blocked.leap and c.slots.Primary == "leap")
local saved = c:Snapshot().Assignments
local respawn = new(true)
respawn.slots = rules.restore(respawn, saved)
assert(respawn.slots.Primary == "leap" and not respawn.grants.leap)
assert(not respawn:Activate("Primary"))
assert(respawn:Assign("Primary", "punch"))
respawn:Grant("leap", "item")
assert(respawn.slots.Primary == "punch")
assert(next(rules.restore(respawn, {})) == nil)

-- Additional slots can reuse a type without editing any definitions.
c, ch = new(true)
c.config = table.clone(loadout)
c.config.Slots = table.clone(loadout.Slots)
table.insert(c.config.Slots, { Slot = "Alternate", Type = "Primary" })
table.insert(c.config.Slots, { Slot = "Locked", Type = "Primary", Enabled = false })
c.slotIndex = rules.index(c.config)
c:Grant("leap", "base")
assert(not c:Assign("Locked", "leap"))
assert(c:Assign("Alternate", "leap"))
assert(c:ChangeLoadout("Swap", "Primary", "Alternate"))
assert(c.slots.Primary == "leap" and c.slots.Alternate == "punch")
c.config.AllowDuplicates = true
assert(c:Assign("Alternate", "leap"))
ch.Stunned = true
assert(not c:ChangeLoadout("Reset"))
ch.Stunned = false
ch.LastCombatHit = 0
assert(not c:ChangeLoadout("Reset"))
at(5)
assert(c:ChangeLoadout("Reset"))
assert(c:Activate("Special"))
at(5.6)
assert(not c:ChangeLoadout("Unequip", "Special"))
assert(c:Cancel("Special"))
assert(c:Activate("Primary"))
at(5.8)
assert(not c:ChangeLoadout("Reset"))
at(7)
assert(c:ChangeLoadout("Reset"))
print("Dynamic loadout tests passed")

local buildActions = require("../src/client/LoadoutActions")
c, ch = new(true)
c:Grant("leap", "base")
local primary, utility, skill = table.unpack(loadout.Slots)
local function choices()
    return buildActions(c:Snapshot(), registry, rules, c.config, c.config.Slots)
end
local function applyDrop(id, source, target, expected)
    local action = choices().drop(id, source, target)
    assert(action and action[1] == expected)
    assert(c:ChangeLoadout(table.unpack(action)))
end
assert(not choices().drop("haste", skill, utility))
assert(not choices().drop("leap", nil, skill))
assert(not choices().drop("punch", primary, primary))
applyDrop("leap", nil, primary, "Equip")
assert(c.slots.Primary == "leap")
assert(c:ChangeLoadout("Unequip", "Utility"))
applyDrop("haste", nil, utility, "Move")
assert(not c.slots.Skill and c.slots.Utility == "haste")
applyDrop("haste", utility, skill, "Move")
c.config = table.clone(loadout)
c.config.Slots = table.clone(loadout.Slots)
local alt = { Slot = "Alternate", Type = "Primary" }
table.insert(c.config.Slots, alt)
c.slotIndex = rules.index(c.config)
assert(c:Assign("Alternate", "punch"))
applyDrop("punch", alt, primary, "Swap")
assert(c.slots.Primary == "punch" and c.slots.Alternate == "leap")
c:Revoke("leap", "base")
assert(not choices().drop("punch", primary, alt))
print("Loadout menu and drag action tests passed")
c:Grant("leap","item1")
c:Grant("leap","item2")
c:Revoke("leap","item1",true)
assert(c.slots.Alternate=="leap")
c:Revoke("leap","item2",true)
assert(not c.slots.Alternate and not c:Snapshot().Available.leap)
c:Grant("leap","item1")
assert(not c.slots.Alternate)
