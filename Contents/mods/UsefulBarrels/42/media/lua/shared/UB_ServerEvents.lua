local UB_Barrel = require "UB_Barrel"
local UB_Registry = require "UB_Registry"
local UB_Sandbox = require "UB_Sandbox"
local function OnObjectPlaced(_object)
    if isClient() then return end
    if _object then
        if UB_Barrel.entityIsBarrel(_object) then
            UB_Barrel:new(_object):OnPlace()
        end
    end
end
Events.OnObjectAdded.Add(OnObjectPlaced)
local ISMoveableSpriteProps_pickUpMoveableInternal = ISMoveableSpriteProps.pickUpMoveableInternal
function ISMoveableSpriteProps:pickUpMoveableInternal( _character, _square, _object, _sprInstance, _spriteName, _createItem, _rotating )
    local isBarrel = _object and UB_Barrel.entityIsBarrel(_object)
    if isBarrel then
        UB_Barrel:new(_object):OnPickup()
    end
    local item = ISMoveableSpriteProps_pickUpMoveableInternal(self, _character, _square, _object, _sprInstance, _spriteName, _createItem, _rotating)
    return item
end
local UB_PlacePreference = require("UB_PlacePreference")
local function preferredFits(character, item, spriteName)
    if not item or not instanceof(item, "Moveable") then return false end
    if item:getContainer() ~= character:getInventory() then return false end
    if character:getPrimaryHandItem() == item or character:getSecondaryHandItem() == item then return false end
    return item:getWorldSprite() == spriteName
end
local ISMoveableSpriteProps_findInInventory = ISMoveableSpriteProps.findInInventory
function ISMoveableSpriteProps:findInInventory(_character, _spriteName)
    local pref = UB_PlacePreference.Get(_character)
    if pref and preferredFits(_character, pref, _spriteName) then
        return pref
    end
    local item = ISMoveableSpriteProps_findInInventory(self, _character, _spriteName)
    if pref and item and UB_Registry.BARE_ITEM_SCRIPT[_spriteName] then
    end
    return item
end
local function patchMoveablesAction()
    if not ISMoveablesAction or ISMoveablesAction.ubPatched then return end
    ISMoveablesAction.ubPatched = true
    local complete = ISMoveablesAction.complete
    function ISMoveablesAction:complete()
        if self.mode ~= "place" or not self.item then return complete(self) end
        UB_PlacePreference.Set(self.character, self.item)
        local ok, result = pcall(complete, self)
        UB_PlacePreference.Set(self.character, nil)
        if not ok then error(result) end
        return result
    end
    local stop = ISMoveablesAction.stop
    function ISMoveablesAction:stop()
        if self.mode == "scrap" and not (self.moveProps and self.moveProps.object) then
            if self.sound and self.sound ~= 0 then self.character:stopOrTriggerSound(self.sound) end
            return ISBaseTimedAction.stop(self)
        end
        return stop(self)
    end
end
local function expectedScriptName(item)
    local script = item:getEntityScript()
    if script and UB_Registry.BARREL_REGISTRY[script:getName()] then return script:getName() end
    if not item:hasModData() then return nil end
    local md = item:getModData()
    local name = (type(md.modData) == "table" and md.modData.ubEntityScript) or md.ubEntityScript or md.name
    if type(name) == "string" and UB_Registry.BARREL_REGISTRY[name] then return name end
    return nil
end
local function findPlacedObject(square, spriteName)
    local objects = square:getObjects()
    for i = objects:size() - 1, 0, -1 do
        local o = objects:get(i)
        if o:getSpriteName() == spriteName then return o end
    end
    return nil
end
local ISMoveableSpriteProps_placeMoveableInternal = ISMoveableSpriteProps.placeMoveableInternal
function ISMoveableSpriteProps:placeMoveableInternal(_character, _square, _item, _spriteName)
    if isClient() or not _item then
        return ISMoveableSpriteProps_placeMoveableInternal(self, _character, _square, _item, _spriteName)
    end
    local expected = expectedScriptName(_item)
    local isBarrelSprite = UB_Registry.BARE_ITEM_SCRIPT[_spriteName] ~= nil or expected ~= nil
    local result = ISMoveableSpriteProps_placeMoveableInternal(self, _character, _square, _item, _spriteName)
    local placed = findPlacedObject(_square, _spriteName)
    if placed and expected and UB_Barrel.GetEntityScriptName(placed) ~= expected then
        local script = ScriptManager.instance:getGameEntityScript(expected)
        local fixed = script and UB_Barrel.ReplaceWithEntity(placed, script, _spriteName, nil)
        if fixed then
            UB_Barrel:new(fixed):OnPlace()
        end
    elseif placed and not expected and UB_Registry.BARE_ITEM_SCRIPT[_spriteName] then
        local scriptName = UB_Registry.BARE_ITEM_SCRIPT[_spriteName]
        local script = ScriptManager.instance:getGameEntityScript(scriptName)
        local fixed = script and UB_Barrel.ReplaceWithEntity(placed, script, _spriteName, UB_Sandbox.BarrelHealth())
        if fixed then
            fixed:getFluidContainer():Empty()
            UB_Barrel:new(fixed):OnPlace()
        end
    end
    return result
end
local function litresOf(barrel)
    if not barrel then return 0 end
    if instanceof(barrel, "InventoryItem") then
        local script = barrel:getEntityScript()
        if not script or not UB_Registry.BARREL_REGISTRY[script:getName()] then return 0 end
    elseif not UB_Barrel.entityIsBarrel(barrel) then
        return 0
    end
    local fc = barrel:getFluidContainer()
    return fc and fc:getAmount() or 0
end
local function withExtraWeight(self, litres, fn, ...)
    if litres <= 0 or type(self.weight) ~= "number" then
        return fn(self, ...)
    end
    local base = self.weight
    self.weight = base + litres
    local ok, r1, r2 = pcall(fn, self, ...)
    self.weight = base
    if not ok then error(r1) end
    return r1, r2
end
local function withBarrelWeight(self, object, fn, ...)
    return withExtraWeight(self, litresOf(object), fn, ...)
end
local function itemToPlace(self, player)
    local item = UB_PlacePreference.Get(player)
    if item and item:getContainer() == player:getInventory() then return item end
    return self.spriteName and self:findInInventory(player, self.spriteName) or nil
end
local ISMoveableSpriteProps_getInfoPanelDescription = ISMoveableSpriteProps.getInfoPanelDescription
function ISMoveableSpriteProps:getInfoPanelDescription(_square, _object, _player, _mode)
    if _mode == "pickup" or _mode == "rotate" then
        return withBarrelWeight(self, _object, ISMoveableSpriteProps_getInfoPanelDescription, _square, _object, _player, _mode)
    elseif _mode == "place" and _player then
        return withExtraWeight(self, litresOf(itemToPlace(self, _player)),
                ISMoveableSpriteProps_getInfoPanelDescription, _square, _object, _player, _mode)
    end
    return ISMoveableSpriteProps_getInfoPanelDescription(self, _square, _object, _player, _mode)
end
local function barrelHasFluid(object)
    return object ~= nil and UB_Barrel.entityIsBarrel(object) and litresOf(object) > 0
end
local ISMoveableSpriteProps_canScrapObjectInternal = ISMoveableSpriteProps.canScrapObjectInternal
function ISMoveableSpriteProps:canScrapObjectInternal(_result, _object)
    local canScrap = ISMoveableSpriteProps_canScrapObjectInternal(self, _result, _object)
    if canScrap and barrelHasFluid(_object) then
        return false
    end
    return canScrap
end
local ISMoveableSpriteProps_getInfoPanelFlagsPerTile = ISMoveableSpriteProps.getInfoPanelFlagsPerTile
function ISMoveableSpriteProps:getInfoPanelFlagsPerTile(_square, _object, _player, _mode)
    ISMoveableSpriteProps_getInfoPanelFlagsPerTile(self, _square, _object, _player, _mode)
    if _mode == "scrap" and barrelHasFluid(_object) then
        InfoPanelFlags.hasWater = true
    end
end
local ISMoveableSpriteProps_canPickUpMoveable = ISMoveableSpriteProps.canPickUpMoveable
function ISMoveableSpriteProps:canPickUpMoveable(_character, _square, _object)
    return withBarrelWeight(self, _object, ISMoveableSpriteProps_canPickUpMoveable, _character, _square, _object)
end
local function UB_OnGameBoot()
    local instance = ScriptManager.instance
    patchMoveablesAction()
    instance:getItem("Base.Funnel"):DoParam("Tags", "UB_Barrels:FUNNEL")
    instance:getItem("Base.RubberHose"):DoParam("Tags", "UB_Barrels:RUBBER_HOSE")
end
Events.OnGameBoot.Add(UB_OnGameBoot)
local function OnWaterAmountChange(object, prevAmount)
    if UB_Barrel.RefreshOverlay(object) then return end
    if object and object.getUsesExternalWaterSource and object:getUsesExternalWaterSource() then
        local src = UB_Barrel.PlumbingSource(object)
        if src then UB_Barrel.RefreshOverlay(src) end
    end
end
Events.OnWaterAmountChange.Add(OnWaterAmountChange)
