require "TimedActions/ISBaseTimedAction"
local UB_Barrel = require "UB_Barrel"
UB_TransferFluidFromGasPumpAction = ISBaseTimedAction:derive("UB_TransferFluidFromGasPumpAction")
function UB_TransferFluidFromGasPumpAction:isValid()
    if not self.fuelStation or not self.fuelStation:getSquare() then return false end
    if not self.entity or not self.entity:getSquare() then return false end
    if UB_Barrel.IsSealed(self.entity) then return false end
    return self.fuelStation:getPipedFuelAmount() > 0
end
function UB_TransferFluidFromGasPumpAction:waitToStart()
    self.character:faceThisObject(self.fuelStation)
    return self.character:shouldBeTurning()
end
function UB_TransferFluidFromGasPumpAction:applyProgress(progress)
    local delivered = math.floor(self.takeLitres * progress)
    if delivered > self.amountSent then
        self.barrel.fluidContainer:addFluid(Fluid.Petrol, delivered - self.amountSent)
        self.amountSent = delivered
        self.fuelStation:setPipedFuelAmount(math.ceil(self.pumpStart - delivered / self.conversionRate))
        self.entity:sync()
        UB_Barrel.RefreshOverlay(self.entity)
    end
end
function UB_TransferFluidFromGasPumpAction:update()
    if not isClient() then
        local progress = isServer() and self.netAction:getProgress() or self:getJobDelta()
        self:applyProgress(progress)
    end
    self.character:setMetabolicTarget(Metabolics.LightWork)
end
function UB_TransferFluidFromGasPumpAction:start()
    self:setActionAnim("TakeGasFromPump")
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventTakeWater");
    self.sound = self.character:playSound("CanisterAddFuelFromGasPump")
end
function UB_TransferFluidFromGasPumpAction:stop()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.stop(self)
end
function UB_TransferFluidFromGasPumpAction:serverStop()
    self:applyProgress(self.netAction:getProgress())
end
function UB_TransferFluidFromGasPumpAction:perform()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.perform(self)
end
function UB_TransferFluidFromGasPumpAction:complete()
    if self.fuelStation and not isClient() then
        local remaining = self.takeLitres - self.amountSent
        if remaining > 0 then
            self.barrel.fluidContainer:addFluid(Fluid.Petrol, remaining)
            self.amountSent = self.takeLitres
        end
        self.fuelStation:setPipedFuelAmount(math.ceil(self.pumpTarget))
        self.entity:sync()
        UB_Barrel.RefreshOverlay(self.entity)
    end
    return true
end
function UB_TransferFluidFromGasPumpAction:serverStart()
	local period = 1000;
	emulateAnimEvent(self.netAction, period, "update", nil)
end
function UB_TransferFluidFromGasPumpAction:animEvent(event, parameter)
	if isServer() then
		if event == "update" then
			self:update()
		end
	end
end
function UB_TransferFluidFromGasPumpAction:getDuration()
    self.pumpStart = self.fuelStation:getPipedFuelAmount()
    self.conversionRate = Vehicles.JerryCanLitres / 8
    local pumpLitresAvail = self.pumpStart * self.conversionRate
    local destFreeCapacity = self.barrel.fluidContainer:getFreeCapacity()
    self.takeLitres = math.min(destFreeCapacity, pumpLitresAvail)
    self.pumpTarget = self.pumpStart - (self.takeLitres / self.conversionRate)
    self.amountSent = 0
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Barrel.TransferTime(self.takeLitres)
end
function UB_TransferFluidFromGasPumpAction:new(character, fuelStation, entity)
    local o = ISBaseTimedAction.new(self, character)
    o.fuelStation = fuelStation
    o.entity = entity
    o.barrel = UB_Barrel:new(entity)
	o.stopOnWalk = true
	o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end
