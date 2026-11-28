require "TimedActions/ISBaseTimedAction"
local UB_Barrel = require "UB_Barrel"
UB_TransferVehicleFuelAction = ISBaseTimedAction:derive("UB_TransferVehicleFuelAction")
function UB_TransferVehicleFuelAction:isValid()
    if not self.entity or not self.entity:getSquare() then return false end
    if UB_Barrel.IsSealed(self.entity) then return false end
    return self.vehicle:isInArea(self.part:getArea(), self.character)
end
function UB_TransferVehicleFuelAction:waitToStart()
    self.character:faceThisObject(self.vehicle)
    return self.character:shouldBeTurning()
end
function UB_TransferVehicleFuelAction:update()
    local progress
    if isServer() then
        progress = self.netAction:getProgress()
    else
        progress = self:getJobDelta()
    end
    if not isServer() then
        self.character:faceThisObject(self.vehicle)
    end
    local litres = self.tankStart + (self.tankTarget - self.tankStart) * progress
    litres = self.isSiphon and math.ceil(litres) or math.floor(litres)
    if litres ~= self.amountSent then
        if self.vehicle and self.part then
            self.part:setContainerContentAmount(litres)
        end
        if not isClient() then
            if self.vehicle and self.part then
                self.vehicle:transmitPartModData(self.part)
            end
            local old = self.barrel.fluidContainer:getAmount()
            if self.isSiphon then
                local litresTaken = self.tankStart - litres
                if self.barrel.fluidContainer:isEmpty() and self.barrel.fluidContainer:canAddFluid(Fluid.Petrol) then
                    self.barrel.fluidContainer:addFluid(Fluid.Petrol, litresTaken)
                else
                    self.barrel.fluidContainer:adjustSpecificFluidAmount(Fluid.Petrol, self.barrelStart + litresTaken)
                end
            else
                local litresTaken = litres - self.tankStart
                self.barrel.fluidContainer:adjustAmount(self.barrelStart - litresTaken)
            end
            self.entity:sync()
            LuaEventManager.triggerEvent("OnWaterAmountChange", self.barrel.entity, old)
            self.amountSent = litres
        end
    end
    self.character:setMetabolicTarget(Metabolics.HeavyDomestic)
end
function UB_TransferVehicleFuelAction:animEvent(event, parameter)
    if isServer() and event == "update" then
        self:update()
    end
end
function UB_TransferVehicleFuelAction:serverStart()
    local period = 1000
    emulateAnimEvent(self.netAction, period, "update", nil)
end
function UB_TransferVehicleFuelAction:start()
    self:setActionAnim("fill_container_tap")
    self:setOverrideHandModels(nil, nil)
    if self.isSiphon then
        self.character:reportEvent("EventTakeWater")
        self.sound = self.character:playSound("CanisterAddFuelSiphon")
    else
        self.sound = self.character:playSound("VehicleAddFuelFromGasPump")
    end
end
function UB_TransferVehicleFuelAction:stop()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.stop(self)
end
function UB_TransferVehicleFuelAction:perform()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.perform(self)
end
function UB_TransferVehicleFuelAction:complete()
    if not isClient() then
        local prevAmount = self.barrel.fluidContainer:getAmount()
        self.barrel.fluidContainer:adjustAmount(self.barrelTarget)
        self.entity:sync()
        LuaEventManager.triggerEvent("OnWaterAmountChange", self.barrel.entity, prevAmount)
        if self.vehicle then
            if not self.part then
                return false
            end
            self.part:setContainerContentAmount(self.tankTarget)
            self.vehicle:transmitPartModData(self.part)
        else
        end
    end
    return true
end
function UB_TransferVehicleFuelAction:serverStop()
    local progress = self.netAction:getProgress()
    local litres = self.tankStart + (self.tankTarget - self.tankStart) * progress
    litres = self.isSiphon and math.ceil(litres) or math.floor(litres)
    if litres ~= self.amountSent then
        if self.vehicle and self.part then
            self.part:setContainerContentAmount(litres)
            self.vehicle:transmitPartModData(self.part)
        end
        local old = self.barrel.fluidContainer:getAmount()
        if self.isSiphon then
            local litresTaken = self.tankStart - litres
            if self.barrel.fluidContainer:isEmpty() and self.barrel.fluidContainer:canAddFluid(Fluid.Petrol) then
                self.barrel.fluidContainer:addFluid(Fluid.Petrol, litresTaken)
            else
                self.barrel.fluidContainer:adjustSpecificFluidAmount(Fluid.Petrol, self.barrelStart + litresTaken)
            end
        else
            local litresTaken = litres - self.tankStart
            self.barrel.fluidContainer:adjustAmount(self.barrelStart - litresTaken)
        end
        self.entity:sync()
        LuaEventManager.triggerEvent("OnWaterAmountChange", self.barrel.entity, old)
    end
end
function UB_TransferVehicleFuelAction:getDuration()
    self.tankStart = self.part:getContainerContentAmount()
    self.barrelStart = self.barrel.fluidContainer:getAmount()
    local amountToTransfer = 0
    if self.isSiphon then
        local barrelFreeSpace = self.barrel.fluidContainer:getFreeCapacity()
        amountToTransfer = math.min(barrelFreeSpace, self.tankStart)
        self.tankTarget = self.tankStart - amountToTransfer
        self.barrelTarget = self.barrelStart + amountToTransfer
    else
        local tankLitresRequired = self.part:getContainerCapacity() - self.tankStart
        amountToTransfer = math.min(tankLitresRequired, self.barrelStart)
        self.tankTarget = self.tankStart + amountToTransfer
        self.barrelTarget = self.barrelStart - amountToTransfer
    end
    self.amountSent = self.tankStart
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Barrel.TransferTime(amountToTransfer)
end
function UB_TransferVehicleFuelAction:new(character, part, entity, isSiphon)
    local o = ISBaseTimedAction.new(self, character)
    o.vehicle = part:getVehicle()
    o.part = part
    o.entity = entity
    o.barrel = UB_Barrel:new(entity)
    o.isSiphon = isSiphon
    o.stopOnWalk = true
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end
