local UB_Const = require "UB_Const"
local UB_Sandbox = {}
local function sv(key, default)
    local vars = SandboxVars and SandboxVars.UsefulBarrels
    local v = vars and vars[key]
    if v == nil then return default end
    return v
end
function UB_Sandbox.HoseLength() return sv("HoseLength", 3) end
function UB_Sandbox.ToolSearchDistance() return sv("ToolSearchDistance", 2) end
function UB_Sandbox.BlowTorchUses() return sv("BlowTorchUsesPerCut", 2) end
function UB_Sandbox.TransferTimePerLitre()
    local v = tonumber(sv("TransferTimePerLitre", 0)) or 0
    if v <= 0 then return FluidUtil.getTransferActionTimePerLiter() end
    return v
end
function UB_Sandbox.PlumbingAllowNonWater() return sv("PlumbingAllowNonWater", true) == true end
function UB_Sandbox.HideUnavailableOptions() return sv("HideUnavailableOptions", false) == true end
function UB_Sandbox.BarrelHealth()
    local v = sv("BarrelHealth", 0)
    if v and v > 0 then return math.max(100, v) end
    return UB_Const.MAP_BARREL_HEALTH
end
local function healthOverride()
    local v = sv("BarrelHealth", 0)
    return v and v > 0 and math.max(100, v) or nil
end
function UB_Sandbox.Capacity(amount)
    local v = sv("BarrelCapacity", 0)
    if not v or v <= 0 then return nil end
    return math.max(v, amount or 0)
end
function UB_Sandbox.ApplyContainer(fc, amount)
    if not fc then return end
    local cap = UB_Sandbox.Capacity(amount)
    if cap and cap ~= fc:getCapacity() then
        fc:setCapacity(cap)
    end
    local rain = sv("OpenBarrelRainFactor", 0)
    if rain and rain > 0 and fc:getRainCatcher() > 0 then
        fc:setRainCatcher(rain)
    end
end
function UB_Sandbox.ResolveHealth(health, maxHealth, defaultHealth)
    local target = healthOverride()
    if not maxHealth then
        if target then return target, target end
        return defaultHealth, defaultHealth
    end
    if target and target ~= maxHealth and maxHealth > 0 then
        return math.max(1, math.floor(health / maxHealth * target + 0.5)), target
    end
    return health, maxHealth
end
local function parsePool(text)
    if type(text) ~= "string" then return nil end
    local list = {}
    for name in string.gmatch(text, "[^%s,;]+") do
        local fluid = Fluid.Get(name)
        if fluid then
            table.insert(list, fluid)
        else
        end
    end
    return #list > 0 and list or nil
end
local function poolFor(config, fc)
    local pool = parsePool(sv("InitialFluidPool", ""))
    if not pool then return nil end
    local allowed = {}
    for _, fluid in ipairs(pool) do
        local isWater = fluid:isCategory(FluidCategory.Water)
        if not (config.SPAWN_NO_WATER and isWater) and fc:canAddFluid(fluid) then
            table.insert(allowed, fluid)
        end
    end
    return #allowed > 0 and allowed or nil
end
function UB_Sandbox.RollInitialFluid(object, entityName)
    local UB_Registry = require("UB_Registry")
    local config = UB_Registry.BARREL_REGISTRY[entityName]
    local fc = object and object:getFluidContainer()
    if not config or not fc then return end
    local chance = sv("InitialFluidSpawnChance", 100)
    local minP, maxP = sv("InitialFluidMinPercent", 0), sv("InitialFluidMaxPercent", 0)
    local hasPool = parsePool(sv("InitialFluidPool", "")) ~= nil
    local capOverride = UB_Sandbox.Capacity(0) ~= nil
    if chance >= 100 and not hasPool and minP <= 0 and maxP <= 0 and not capOverride then return end
    local script = object:getEntityScript()
    local fcScript = script and script:containsComponent(ComponentType.FluidContainer)
            and script:getComponentScriptFor(ComponentType.FluidContainer) or nil
    local scriptCap = fcScript and fcScript:getCapacity() or fc:getCapacity()
    local rolledFluid = fc:getPrimaryFluid()
    local rolledRatio = scriptCap > 0 and math.min(1, fc:getAmount() / scriptCap) or 0
    fc:Empty()
    if chance <= 0 or ZombRand(100) >= chance then
        return
    end
    local locked, canEmpty = fc:isInputLocked(), fc:canPlayerEmpty()
    fc:setInputLocked(false)
    fc:setCanPlayerEmpty(true)
    local pool = poolFor(config, fc)
    local fluid = pool and pool[ZombRand(#pool) + 1] or rolledFluid
    if not fluid then
        fc:setInputLocked(locked)
        fc:setCanPlayerEmpty(canEmpty)
        return
    end
    local ratio = rolledRatio
    if minP > 0 or maxP > 0 then
        local lo = minP > 0 and minP or maxP
        local hi = maxP > 0 and maxP or minP
        if lo > hi then lo, hi = hi, lo end
        ratio = ZombRandFloat(lo / 100, hi / 100)
    end
    if ratio > 0 then fc:addFluid(fluid, fc:getCapacity() * ratio) end
    fc:setInputLocked(locked)
    fc:setCanPlayerEmpty(canEmpty)
    if ratio <= 0 then return end
end
return UB_Sandbox
