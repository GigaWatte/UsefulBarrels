require "ISBaseObject"
local UB_Const = require "UB_Const"
local UB_Registry = require "UB_Registry"
local UB_RainOverlay = require "UB_RainOverlay"
local UB_Sandbox = require "UB_Sandbox"
local UB_Barrel = ISBaseObject:derive("UB_Barrel")
UB_Barrel.__index = UB_Barrel
function UB_Barrel:new(entity)
    local o = ISBaseObject:new()
    setmetatable(o, self)
    self.__index = self
    o.entity = entity
    o.fluidContainer = entity:getFluidContainer()
    o.entityName = UB_Barrel.GetEntityScriptName(entity) or "Unknown"
    o.spriteName = entity:getSpriteName()
    o.iconTexture = UB_Barrel.IconTexture(o.spriteName)
    return o
end
function UB_Barrel.IconTexture(spriteName)
    if not spriteName then return nil end
    local icon = UB_Registry.ICON_BY_SPRITE[spriteName]
    local texture = icon and tryGetTexture(icon)
    if texture then return texture end
    texture = tryGetTexture(spriteName)
    return texture and texture:splitIcon() or nil
end
function UB_Barrel.GetEntityScriptName(entity)
    local script = entity:getEntityScript()
    return script and script:getName() or nil
end
function UB_Barrel.entityIsBarrel(entity)
    if not entity then return false end
    if not instanceof(entity, "IsoObject") then return false end
    local entityName = UB_Barrel.GetEntityScriptName(entity)
    if not entityName or UB_Registry.BARREL_REGISTRY[entityName] == nil then return false end
    return entity:hasComponent(ComponentType.FluidContainer)
end
function UB_Barrel.itemIsBarrel(item)
    if not item or not instanceof(item, "InventoryItem") then return false end
    local entityName = UB_Barrel.GetEntityScriptName(item)
    return entityName ~= nil and UB_Registry.BARREL_REGISTRY[entityName] ~= nil
end
function UB_Barrel.GetConfig(entity)
    if not UB_Barrel.entityIsBarrel(entity) then return nil end
    return UB_Registry.BARREL_REGISTRY[UB_Barrel.GetEntityScriptName(entity)]
end
function UB_Barrel.IsSealed(entity)
    if not UB_Barrel.entityIsBarrel(entity) then return false end
    return entity:getFluidContainer():isHiddenAmount()
end
function UB_Barrel.RequiresFunnel(entity)
    local config = UB_Barrel.GetConfig(entity)
    return config ~= nil and config.OPEN_TOP ~= true
end
function UB_Barrel.RequiresHose(source, target)
    local config = UB_Barrel.GetConfig(source)
    if not config then return false end
    if config.OPEN_TOP ~= true then return true end
    local targetIsItem = target == true or instanceof(target, "InventoryItem")
    if not targetIsItem then return true end
    local fc = source:getFluidContainer()
    return fc:isEmpty() or not fc:isAllCategory(FluidCategory.Water)
end
function UB_Barrel.PlumbingSource(fixture)
    if not fixture or not instanceof(fixture, "IsoObject") or not fixture:getUsesExternalWaterSource() then return nil end
    local src = fixture:FindExternalWaterSource()
    if src and UB_Barrel.entityIsBarrel(src) then return src end
    return nil
end
function UB_Barrel.PlumbingBlocked(fixture)
    local src = UB_Barrel.PlumbingSource(fixture)
    if not src then return nil end
    if UB_Barrel.IsSealed(src) then return "sealed", src end
    if not UB_Sandbox.PlumbingAllowNonWater() then
        local fc = src:getFluidContainer()
        if not fc:isEmpty() and not fc:isAllCategory(FluidCategory.Water) then return "notwater", src end
    end
    return nil, src
end
function UB_Barrel.ReplaceWithEntity(object, gameEntityScript, sprite, defaultHealth)
    if isClient() or not object or not gameEntityScript then return nil end
    local sq = object:getSquare()
    if not sq then return nil end
    local tempCont
    if object:hasComponent(ComponentType.FluidContainer) then
        tempCont = object:getFluidContainer():copy()
    end
    local health, maxHealth
    if instanceof(object, "IsoThumpable") then
        health, maxHealth = object:getHealth(), object:getMaxHealth()
    end
    health, maxHealth = UB_Sandbox.ResolveHealth(health, maxHealth, defaultHealth)
    local modData = object:hasModData() and copyTable(object:getModData()) or nil
    local index = object:getObjectIndex()
    local thumpable = IsoThumpable.new(getWorld():getCell(), sq, sprite, false, {})
    thumpable:setCanPassThrough(false)
    thumpable:setBlockAllTheSquare(true)
    thumpable:setIsThumpable(true)
    thumpable:setBreakSound("BreakObject")
    thumpable:setThumpSound("ZombieThumpMetal")
    thumpable:setName(gameEntityScript:getName())
    GameEntityFactory.CreateIsoObjectEntity(thumpable, gameEntityScript, true)
    if maxHealth then
        thumpable:setMaxHealth(maxHealth)
        thumpable:setHealth(health)
    end
    if modData then
        for k, v in pairs(modData) do thumpable:getModData()[k] = v end
    end
    thumpable:getModData().ubEntityScript = gameEntityScript:getName()
    if thumpable:hasComponent(ComponentType.FluidContainer) then
        UB_Sandbox.ApplyContainer(thumpable:getFluidContainer(), tempCont and tempCont:getAmount() or 0)
    end
    if tempCont then
        if thumpable:hasComponent(ComponentType.FluidContainer) then
            thumpable:getFluidContainer():copyFluidsFrom(tempCont)
        end
        FluidContainer.DisposeContainer(tempCont)
    end
    sq:transmitRemoveItemFromSquare(object)
    sq:AddSpecialObject(thumpable, index)
    thumpable:transmitCompleteItemToClients()
    thumpable:sync()
    return thumpable
end
function UB_Barrel:OnPickup()
    if isClient() then return end
    self.entity:getModData().ubEntityScript = self.entityName
    self.fluidContainer:setInputLocked(true)
    self.fluidContainer:setCanPlayerEmpty(false)
    self.entity:sync()
end
function UB_Barrel:OnPlace()
    if isClient() then return end
    if instanceof(self.entity, "IsoThumpable") then
        self.entity:setThumpSound("ZombieThumpMetal")
    end
    local script = self.entity:getEntityScript()
    local fcScript = script and script:containsComponent(ComponentType.FluidContainer)
            and script:getComponentScriptFor(ComponentType.FluidContainer) or nil
    if fcScript then
        self.fluidContainer:setInputLocked(fcScript:getInputLocked())
        self.fluidContainer:setCanPlayerEmpty(fcScript:getCanEmpty())
    else
        self.fluidContainer:setInputLocked(false)
        self.fluidContainer:setCanPlayerEmpty(true)
    end
    self.entity:sync()
    self:UpdateWaterLevel()
end
function UB_Barrel:GetDisplayName()
    return Translator.getMoveableDisplayName(self.entity)
        or self.fluidContainer:getTranslatedContainerName()
end
function UB_Barrel:GetTooltipText()
    local fc = self.fluidContainer
    if fc:isEmpty() then return getText("ContextMenu_Empty") end
    local text = fc:getUiName()
    if not fc:isHiddenAmount() then
        text = text .. string.format(" <LINE> %.1f / %.1f L", fc:getAmount(), fc:getCapacity())
    end
    return text
end
function UB_Barrel:GetWeight()
    local props = self.entity:getProperties()
    local raw = props and props:has("PickUpWeight") and tonumber(props:get("PickUpWeight")) or 50
    return raw / 10 + self.fluidContainer:getAmount()
end
function UB_Barrel:ContainsFluid(fluid)
    return self.fluidContainer:contains(fluid)
end
function UB_Barrel:getOverlaySprite(type)
    if not UB_Registry.BARREL_REGISTRY[self.entityName] then return end
    if not UB_Registry.BARREL_REGISTRY[self.entityName][type] then return nil end
    return UB_Registry.BARREL_REGISTRY[self.entityName][type]
end
local OVERLAY_ALPHA = 0.9
local COLOR_STEP = 0.05
local function quantize(v)
    return math.floor(v / COLOR_STEP + 0.5) * COLOR_STEP
end
function UB_Barrel:getTargetOverlayType()
    local ratio = self.fluidContainer:getFilledRatio()
    if ratio >= UB_Const.WATER_FULL_LEVEL then return UB_Const.WATER_FULL end
    if ratio >= UB_Const.WATER_HALF_LEVEL then return UB_Const.WATER_HALF end
    if ratio >= UB_Const.WATER_LOW_LEVEL  then return UB_Const.WATER_LOW end
    return nil
end
function UB_Barrel:getCurrentOverlayName()
    local spr = self.entity:getOverlaySprite()
    if not spr then return nil end
    local name = spr:getName()
    if name == nil or name == "" then return nil end
    return name
end
function UB_Barrel:UpdateWaterLevel()
    if isClient() then return false end
    if not self:getOverlaySprite(UB_Const.WATER_LOW) then return false end
    if self.fluidContainer:getRainCatcher() > 0 then
        UB_RainOverlay.Track(self.entity)
    end
    local targetType = self:getTargetOverlayType()
    local targetName = targetType and self:getOverlaySprite(targetType) or nil
    local currentName = self:getCurrentOverlayName()
    local r, g, b
    local colorKey = nil
    if targetName then
        local color = self.fluidContainer:getColor()
        r, g, b = quantize(color:getRedFloat()), quantize(color:getGreenFloat()), quantize(color:getBlueFloat())
        colorKey = string.format("%.2f,%.2f,%.2f", r, g, b)
    end
    local modData = self.entity:getModData()
    if targetName == currentName and (targetName == nil or modData.ubOverlayColor == colorKey) then
        return false
    end
    if targetName then
        self.entity:setOverlaySprite(targetName, r, g, b, OVERLAY_ALPHA)
    else
        self.entity:setOverlaySprite("")
    end
    modData.ubOverlayColor = colorKey
    return true
end
function UB_Barrel.RefreshOverlay(obj)
    if isClient() or not UB_Barrel.entityIsBarrel(obj) then return false end
    local barrel = setmetatable({
        entity = obj,
        fluidContainer = obj:getFluidContainer(),
        entityName = UB_Barrel.GetEntityScriptName(obj),
    }, UB_Barrel)
    return barrel:UpdateWaterLevel()
end
function UB_Barrel.TransferTime(litres)
    return math.max(FluidUtil.getMinTransferActionTime(), (litres or 0) * UB_Sandbox.TransferTimePerLitre())
end
return UB_Barrel
