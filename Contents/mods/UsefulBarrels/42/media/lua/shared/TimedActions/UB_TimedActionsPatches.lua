require "Fluids/ISFluidUtil"
require "Fluids/ISFluidTransferAction"
require "Fluids/ISFluidEmptyAction"
require "TimedActions/ISAddFluidFromItemAction"
require "TimedActions/ISTakeWaterAction"
require "TimedActions/UB_TransferFluidFromObjectAction"
require "TimedActions/UB_TransferFluidFromGasPumpAction"
require "TimedActions/UB_RefuelGeneratorAction"
require "TimedActions/UB_TransferVehicleFuelAction"
require "TimedActions/UB_BarrelUnscrewAction"
require "TimedActions/UB_BarrelUncutAction"
require "Vehicles/TimedActions/ISTakeGasolineFromVehicle"
require "Vehicles/TimedActions/ISAddGasolineToVehicle"
require "TimedActions/ISAddFuel"
require "TimedActions/ISWashYourself"
require "TimedActions/ISWashClothing"
require "TimedActions/ISCleanBandage"
local UB_Utils = require "UB_Utils"
local UB_Sandbox = require "UB_Sandbox"
local UB_Barrel = require "UB_Barrel"
local function barrelPourTime(maxTime, litres)
    if not maxTime or maxTime <= 1 or not litres then return maxTime end
    return UB_Barrel.TransferTime(litres)
end
local function applyFunnelSpeed(o, character, targetOwner, targetFC)
    o.ubBaseMaxTime = o.maxTime
    o.ubFunnel = false
    if not targetFC or not o.maxTime or o.maxTime <= 1 then return end
    local isGlobal = SandboxVars.UsefulBarrels.FunnelIsGlobal
    local isFunnelBarrel = UB_Barrel.RequiresFunnel(targetOwner)
    local isOpenBarrel = UB_Barrel.entityIsBarrel(targetOwner) and not isFunnelBarrel
    local isRainCatcher = targetFC:isQualifiesForMetaStorage()
    if (isGlobal or isFunnelBarrel) and not isRainCatcher and not isOpenBarrel then
        if UB_Utils.HasRequiredItem(character, UB_ItemTag.FUNNEL, UB_Sandbox.ToolSearchDistance()) then
            local speedMultiplier = SandboxVars.UsefulBarrels.FunnelSpeedUpFillModifier or 1
            if speedMultiplier > 0 then
                o.maxTime = math.max(1, o.maxTime / speedMultiplier)
                o.ubFunnel = speedMultiplier
            end
        end
    end
end
local original_fluidAction_new = ISFluidTransferAction.new
function ISFluidTransferAction:new(character, sourceContainer, sourceFluidObject, targetContainer, targetFluidObject, amount)
    local o = original_fluidAction_new(self, character, sourceContainer, sourceFluidObject, targetContainer, targetFluidObject, amount)
    if UB_Barrel.entityIsBarrel(o.sourceOwner) or UB_Barrel.entityIsBarrel(o.targetOwner) then
        o.maxTime = barrelPourTime(o.maxTime, o.amount)
    end
    applyFunnelSpeed(o, character, o.targetOwner, o.target and o.target:getFluidContainer())
    return o
end
local original_addFluidAction_new = ISAddFluidFromItemAction.new
function ISAddFluidFromItemAction:new(character, itemFrom, objectTo)
    local o = original_addFluidAction_new(self, character, itemFrom, objectTo)
    if UB_Barrel.entityIsBarrel(objectTo) then o.maxTime = barrelPourTime(o.maxTime, o.addUnits) end
    applyFunnelSpeed(o, character, objectTo, objectTo and objectTo:getFluidContainer())
    if UB_Barrel.entityIsBarrel(objectTo) then o.ubMaxTime = o.maxTime end
    return o
end
local original_takeWater_new = ISTakeWaterAction.new
function ISTakeWaterAction:new(character, item, waterObject, waterTaintedCL)
    local o = original_takeWater_new(self, character, item, waterObject, waterTaintedCL)
    if item and UB_Barrel.entityIsBarrel(waterObject) then
        o.maxTime = barrelPourTime(o.maxTime, o.waterUnit)
        o.ubMaxTime = o.maxTime
    end
    o.ubBaseMaxTime = o.maxTime
    return o
end
local function useBarrelDuration(class)
    local original = class.getDuration
    function class:getDuration()
        if self.ubMaxTime and not self.character:isTimedActionInstant() then return self.ubMaxTime end
        return original(self)
    end
end
useBarrelDuration(ISAddFluidFromItemAction)
useBarrelDuration(ISTakeWaterAction)
local function isWorldBarrel(owner)
    return owner ~= nil and instanceof(owner, "IsoObject") and UB_Barrel.entityIsBarrel(owner)
end
local original_fluidAction_start = ISFluidTransferAction.start
function ISFluidTransferAction:start()
    original_fluidAction_start(self)
    local barrel, item
    if isWorldBarrel(self.sourceOwner) and instanceof(self.targetOwner, "InventoryItem") then
        barrel, item = self.sourceOwner, self.targetOwner
    elseif isWorldBarrel(self.targetOwner) and instanceof(self.sourceOwner, "InventoryItem") then
        barrel, item = self.targetOwner, self.sourceOwner
    end
    if not barrel then return end
    self:setAnimVariable("PourType", item:getPourType())
    self:setActionAnim("fill_container_tap")
    self:setOverrideHandModels(item:getStaticModel(), nil)
    self.character:faceThisObject(barrel)
end
local original_fluidAction_update = ISFluidTransferAction.update
function ISFluidTransferAction:update()
    original_fluidAction_update(self)
    UB_Barrel.RefreshOverlay(self.sourceOwner)
    UB_Barrel.RefreshOverlay(self.targetOwner)
end
local original_fluidAction_complete = ISFluidTransferAction.complete
function ISFluidTransferAction:complete()
    local result = original_fluidAction_complete(self)
    UB_Barrel.RefreshOverlay(self.sourceOwner)
    UB_Barrel.RefreshOverlay(self.targetOwner)
    return result
end
local function transferToProgress(action, progress)
    local sourceFC, targetFC = action.source:getFluidContainer(), action.target:getFluidContainer()
    if not sourceFC or not targetFC then return end
    local sourceAmountTarget = action.sourceStartAmount - action.amount * progress
    local amountToTransfer = math.max(0, sourceFC:getAmount() - sourceAmountTarget)
    if amountToTransfer <= 0 then return end
    FluidContainer.Transfer(sourceFC, targetFC, amountToTransfer)
    action.source:sync()
    action.target:sync()
    UB_Barrel.RefreshOverlay(action.sourceOwner)
    UB_Barrel.RefreshOverlay(action.targetOwner)
end
local original_fluidAction_serverStart = ISFluidTransferAction.serverStart
function ISFluidTransferAction:serverStart()
    if original_fluidAction_serverStart then original_fluidAction_serverStart(self) end
    if self.netAction and (UB_Barrel.entityIsBarrel(self.sourceOwner) or UB_Barrel.entityIsBarrel(self.targetOwner)) then
        emulateAnimEvent(self.netAction, 100, "UB_transferFluid", nil)
    end
end
local original_fluidAction_animEvent = ISFluidTransferAction.animEvent
function ISFluidTransferAction:animEvent(event, parameter)
    if isServer() and event == "UB_transferFluid" and self.netAction then
        return transferToProgress(self, self.netAction:getProgress())
    end
    if original_fluidAction_animEvent then return original_fluidAction_animEvent(self, event, parameter) end
end
local original_emptyAction_updateEmpty = ISFluidEmptyAction.updateEmpty
function ISFluidEmptyAction:updateEmpty(delta)
    original_emptyAction_updateEmpty(self, delta)
    UB_Barrel.RefreshOverlay(self.container:getOwner())
end
local original_emptyAction_complete = ISFluidEmptyAction.complete
function ISFluidEmptyAction:complete()
    local result = original_emptyAction_complete(self)
    UB_Barrel.RefreshOverlay(self.container:getOwner())
    return result
end
local original_takeGas_isValid = ISTakeGasolineFromVehicle.isValid
function ISTakeGasolineFromVehicle:isValid()
    local fc = self.item and self.item:getFluidContainer()
    if fc and fc:isInputLocked() then return false end
    return original_takeGas_isValid(self)
end
local function outputLocked(item)
    local fc = item and item:getFluidContainer()
    return fc ~= nil and not fc:canPlayerEmpty()
end
local original_addFuel_isValid = ISAddFuel.isValid
function ISAddFuel:isValid()
    if outputLocked(self.petrol) then return false end
    return original_addFuel_isValid(self)
end
local original_addGas_isValid = ISAddGasolineToVehicle.isValid
function ISAddGasolineToVehicle:isValid()
    if outputLocked(self.item) then return false end
    return original_addGas_isValid(self)
end
local function guardPlumbing(class, field)
    local original_isValid = class.isValid
    class.isValid = function(self)
        if UB_Barrel.PlumbingBlocked(self[field]) then return false end
        return original_isValid(self)
    end
end
guardPlumbing(ISTakeWaterAction, "waterObject")
guardPlumbing(ISCleanBandage, "waterObject")
guardPlumbing(ISWashYourself, "sink")
guardPlumbing(ISWashClothing, "sink")
local original_fluidTransfer_isValid = ISFluidTransferAction.isValid
function ISFluidTransferAction:isValid()
    local owner = self.source and self.source.getOwner and self.source:getOwner()
    if owner and UB_Barrel.PlumbingBlocked(owner) then return false end
    return original_fluidTransfer_isValid(self)
end
