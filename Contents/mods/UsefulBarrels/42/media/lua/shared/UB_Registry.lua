local UB_Const = require "UB_Const"
local UB_Strings = require "UB_Strings"
local UB_Inventory = require "UB_Inventory"
local UB_Sandbox = require "UB_Sandbox"
local UB_Registry = {}
local TYPES = {
    OrangeBarrel = {
        icon = "Item_Drum_Orange",
        sealed = { N = "industry_01_22", S = "industry_01_23" },
        open = { N = "useful_barrels_1_17", S = "useful_barrels_1_4" },
        overlays = { "useful_barrels_1_5", "useful_barrels_1_6", "useful_barrels_1_7" },
    },
    MetalDrum = {
        icon = "Item_Drum_Grey",
        sealed = { N = "crafted_01_32" },
        open = { N = "crafted_01_24" },
        overlays = { "useful_barrels_1_14", "useful_barrels_1_15", "useful_barrels_1_16" },
    },
    DarkGreenBarrel = {
        icon = "Item_Drum_Green",
        sealed = { N = "location_military_generic_01_14", S = "location_military_generic_01_15" },
        open = { N = "useful_barrels_1_0", S = "useful_barrels_1_1" },
        overlays = { "useful_barrels_1_8", "useful_barrels_1_9", "useful_barrels_1_10" },
    },
    LightGreenBarrel = {
        icon = "Item_Drum_Olive",
        sealed = { N = "location_military_generic_01_6", S = "location_military_generic_01_7" },
        open = { N = "useful_barrels_1_2", S = "useful_barrels_1_3" },
        overlays = { "useful_barrels_1_11", "useful_barrels_1_12", "useful_barrels_1_13" },
    },
}
UB_Registry.TYPES = TYPES
for key, _ in pairs(TYPES) do
    for _, prefix in ipairs({ "UB_", "UB_Unscrewed_", "UB_Uncutted_", "UB_Covered_" }) do
        UB_Registry[prefix .. key] = prefix .. key
    end
end
UB_Registry.STATE = {}
local BARREL_REGISTRY = {}
for key, t in pairs(TYPES) do
    local spawnNoWater = t.spawnNoWater == true or nil
    BARREL_REGISTRY["UB_" .. key] = { SPAWN_NO_WATER = spawnNoWater }
    BARREL_REGISTRY["UB_Unscrewed_" .. key] = { SPAWN_NO_WATER = spawnNoWater }
    BARREL_REGISTRY["UB_Uncutted_" .. key] = {
        [UB_Const.WATER_LOW] = t.overlays[1],
        [UB_Const.WATER_HALF] = t.overlays[2],
        [UB_Const.WATER_FULL] = t.overlays[3],
        ALLOW_DRINK = true,
        ALLOW_WASH = true,
        OPEN_TOP = true,
        SPAWN_NO_WATER = spawnNoWater,
    }
    BARREL_REGISTRY["UB_Covered_" .. key] = { SPAWN_NO_WATER = spawnNoWater }
    UB_Registry.STATE["UB_" .. key] = "sealed"
    UB_Registry.STATE["UB_Unscrewed_" .. key] = "unscrewed"
    UB_Registry.STATE["UB_Uncutted_" .. key] = "cut"
    UB_Registry.STATE["UB_Covered_" .. key] = "covered"
end
UB_Registry.BARREL_REGISTRY = BARREL_REGISTRY
UB_Registry.MAP_SPRITES = {}
for _, t in pairs(TYPES) do
    for _, faces in ipairs({ t.sealed, t.open }) do
        for _, sprite in pairs(faces) do
            UB_Registry.MAP_SPRITES[sprite] = sprite
        end
    end
end
UB_Registry.MAP_SPRITES["crafted_01_28"] = "useful_barrels_1_17"
UB_Registry.MAP_SPRITES["crafted_01_29"] = "useful_barrels_1_17"
UB_Registry.MAP_SPRITES["crafted_01_25"] = "crafted_01_24"
UB_Registry.ICON_BY_SPRITE = {}
for _, t in pairs(TYPES) do
    for _, faces in ipairs({ t.sealed, t.open }) do
        for _, sprite in pairs(faces) do UB_Registry.ICON_BY_SPRITE[sprite] = t.icon end
    end
end
UB_Registry.ICON_BY_SPRITE["crafted_01_28"] = TYPES.OrangeBarrel.icon
UB_Registry.MAP_SPRITE_FILL = {
    ["crafted_01_28"] = { empty = true },
    ["crafted_01_29"] = { fluid = "TaintedWater", min = 0.60, max = 0.70 },
    ["crafted_01_24"] = { empty = true },
    ["crafted_01_25"] = { fluid = "TaintedWater", min = 0.60, max = 0.70 },
}
UB_Registry.BARE_ITEM_SCRIPT = {}
for key, t in pairs(TYPES) do
    for _, sprite in pairs(t.sealed) do UB_Registry.BARE_ITEM_SCRIPT[sprite] = "UB_Unscrewed_" .. key end
    for _, sprite in pairs(t.open) do UB_Registry.BARE_ITEM_SCRIPT[sprite] = "UB_Uncutted_" .. key end
end
UB_Registry.BARE_ITEM_SCRIPT["crafted_01_28"] = UB_Registry.UB_Uncutted_OrangeBarrel
local function validateWeldingTools(playerObj, primaryItem, secondaryItem)
    local torch = UB_Inventory.GetBlowTorch(playerObj, primaryItem, secondaryItem, UB_Sandbox.BlowTorchUses())
    local mask = UB_Inventory.GetWeldingMask(playerObj)
    if not torch or not mask then
        return false, UB_Strings.GetMissingWeldingToolsTooltip(), nil
    end
    return true, nil, torch, mask
end
local function validateWrench(playerObj, primaryItem, secondaryItem)
    local wrench = UB_Inventory.GetWrench(playerObj, primaryItem, secondaryItem)
    if not wrench then
        return false, UB_Strings.GetMissingWrenchTooltip(), nil
    end
    return true, nil, wrench
end
local function faceMap(from, to)
    local map = {}
    for face, sprite in pairs(from) do map[sprite] = to[face] end
    return map
end
local ACTION_REGISTRY = {}
for key, t in pairs(TYPES) do
    ACTION_REGISTRY[key .. "_UncutLid"] = {
        targetScript = "UB_Uncutted_" .. key,
        sprites = faceMap(t.sealed, t.open),
        requireToolOption = "RequireWeldingTorch",
        defaultIconTex = "Base.BlowTorch",
        actionClass = "UB_BarrelUncutAction",
        validateToolsFunc = validateWeldingTools,
    }
    ACTION_REGISTRY[key .. "_UnscrewLid"] = {
        targetScript = "UB_Unscrewed_" .. key,
        sprites = {},
        requireToolOption = "RequirePipeWrench",
        defaultIconTex = "Base.PipeWrench",
        actionClass = "UB_BarrelUnscrewAction",
        validateToolsFunc = validateWrench,
    }
    ACTION_REGISTRY[key .. "_CloseLid"] = {
        targetScript = "UB_Covered_" .. key,
        sprites = faceMap(t.open, t.sealed),
        actionClass = "UB_BarrelLidAction",
    }
    ACTION_REGISTRY[key .. "_OpenLid"] = {
        targetScript = "UB_Uncutted_" .. key,
        sprites = faceMap(t.sealed, t.open),
        actionClass = "UB_BarrelLidAction",
    }
end
ACTION_REGISTRY["OrangeBarrel_CloseLid"].sprites["crafted_01_28"] = "industry_01_22"
UB_Registry.ACTION_REGISTRY = ACTION_REGISTRY
return UB_Registry
