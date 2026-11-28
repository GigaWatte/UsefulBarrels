if isClient() then return end
local UB_Barrel = require "UB_Barrel"
local UB_Registry = require "UB_Registry"
local UB_Sandbox = require "UB_Sandbox"
local UB_LegacySprites = require "UB_LegacySprites"
local PRIORITY = 5
local function resolveEntityScript(spriteName)
    local info = SpriteConfigManager.getObjectInfoFromSprite(spriteName)
    if info and info:getScript() and info:getScript():getParent() then
        return info:getScript():getParent()
    end
    return nil
end
local PUBLISHED_MOD_KEYS = { "UB_Unscrewed", "UB_CutLid", "UB_OriginalSprite", "UB_CurrentSprite", "UB_Initial_fluid",
                             "UB_Initial_amount", "UB_Health", "UB_MaxHealth" }
local function isPublishedModBarrel(object)
    if not object:hasModData() then return false end
    local md = object:getModData()
    return md.UB_Unscrewed ~= nil or md.UB_CutLid ~= nil
end
local function finishPublishedModBarrel(object)
    local md = object:getModData()
    local maxHealth, health = tonumber(md.UB_MaxHealth), tonumber(md.UB_Health)
    if maxHealth and maxHealth > 0 then object:setMaxHealth(maxHealth) end
    if health then object:setHealth(math.min(health, object:getMaxHealth())) end
    for _, key in ipairs(PUBLISHED_MOD_KEYS) do md[key] = nil end
    object:sync()
    local fc = object:getFluidContainer()
end
local function ConvertToThumpable(object, targetSprite)
    local gameEntityScript = resolveEntityScript(targetSprite)
    if isPublishedModBarrel(object) and UB_Registry.BARE_ITEM_SCRIPT[targetSprite] then
        gameEntityScript = ScriptManager.instance:getGameEntityScript(UB_Registry.BARE_ITEM_SCRIPT[targetSprite])
                or gameEntityScript
    end
    if not gameEntityScript then
        return nil
    end
    local thumpable = UB_Barrel.ReplaceWithEntity(object, gameEntityScript, targetSprite, UB_Sandbox.BarrelHealth())
    return thumpable
end
local function setRealSprite(object, name)
    local sprite = getSprite(name)
    object:setSprite(name)
    object:setSprite(sprite)
    if instanceof(object, "IsoThumpable") then object:setClosedSprite(sprite) end
end
local function hasStaleSprite(object, spriteName)
    local sprite = object:getSprite()
    local real = getSprite(spriteName)
    return sprite ~= nil and real ~= nil and sprite:getID() ~= real:getID()
end
local function needsConversion(object)
    return not (instanceof(object, "IsoThumpable") and object:hasComponent(ComponentType.FluidContainer))
end
local function applyMapFill(object, mapSprite)
    local rule = UB_Registry.MAP_SPRITE_FILL[mapSprite]
    if not rule then
        UB_Sandbox.RollInitialFluid(object, UB_Barrel.GetEntityScriptName(object))
        object:sync()
        return
    end
    local fc = object:getFluidContainer()
    if not fc then return end
    fc:Empty()
    if rule.fluid then
        local ratio = ZombRandFloat(rule.min, rule.max)
        fc:addFluid(rule.fluid, fc:getCapacity() * ratio)
    end
    object:sync()
end
local function OnMapBarrel(object)
    local spriteName = object:getSpriteName()
    local targetSprite = spriteName and UB_Registry.MAP_SPRITES[spriteName]
    if not targetSprite then return end
    if needsConversion(object) then
        local fromPublishedMod = isPublishedModBarrel(object)
        object = ConvertToThumpable(object, targetSprite)
        if not object then return end
        if fromPublishedMod then
            finishPublishedModBarrel(object)
        else
            applyMapFill(object, spriteName)
        end
    elseif (spriteName ~= targetSprite or hasStaleSprite(object, targetSprite)) and UB_Barrel.entityIsBarrel(object) then
        setRealSprite(object, targetSprite)
        if isServer() then object:transmitUpdatedSpriteToClients() end
    end
    UB_Barrel.RefreshOverlay(object)
end
for spriteName, _ in pairs(UB_Registry.MAP_SPRITES) do
    MapObjects.OnNewWithSprite(spriteName, OnMapBarrel, PRIORITY)
    MapObjects.OnLoadWithSprite(spriteName, OnMapBarrel, PRIORITY)
end
local function OnLegacySprite(object)
    local sprite = object:getSprite()
    local alias = (sprite and sprite:getName()) or object:getSpriteName()
    local real = alias and UB_LegacySprites.ALIASES[alias]
    if not real then return end
    setRealSprite(object, real)
    if isServer() then object:transmitUpdatedSpriteToClients() end
    if UB_Registry.MAP_SPRITES[real] then
        OnMapBarrel(object)
    end
end
for alias, _ in pairs(UB_LegacySprites.ALIASES) do
    MapObjects.OnLoadWithSprite(alias, OnLegacySprite, PRIORITY)
end
