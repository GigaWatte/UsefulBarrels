require "TimedActions/ISBaseTimedAction"
local UB_Barrel = require "UB_Barrel"
UB_RefuelGeneratorAction = ISBaseTimedAction:derive("UB_RefuelGeneratorAction");
function UB_RefuelGeneratorAction:isValid()
    if not self.entity or not self.entity:getSquare() then return false end
    if UB_Barrel.IsSealed(self.entity) then return false end
    if not self.generator or self.generator:getObjectIndex() == -1 then return false end
    return self.generator:getFuel() < self.generator:getMaxFuel() and self.barrel.fluidContainer:getAmount() > 0
end
function UB_RefuelGeneratorAction:waitToStart()
    self.character:faceThisObject(self.generator)
    return self.character:shouldBeTurning()
end
function UB_RefuelGeneratorAction:update()
    local progress
    if isServer() then
        progress = self.netAction:getProgress()
    else
        progress = self:getJobDelta()
    end
    self.character:faceThisObject(self.generator)
    local currentFuel = math.floor(self.generatorStart + self.amountToTransfer * progress)
    if currentFuel ~= self.amountSent then
        self.generator:setFuel(currentFuel)
        if not isClient() then
            local fuelAdded = currentFuel - self.generatorStart
            local prevBarrelAmount = self.barrel.fluidContainer:getAmount()
            self.barrel.fluidContainer:adjustAmount(self.barrelStart - fuelAdded)
            self.entity:sync()
            self.generator:sync()
            LuaEventManager.triggerEvent("OnWaterAmountChange", self.entity, prevBarrelAmount)
        end
        self.amountSent = currentFuel
    end
    self.character:setMetabolicTarget(Metabolics.HeavyDomestic);
end
function UB_RefuelGeneratorAction:animEvent(event, parameter)
    if isServer() and event == "update" then
        self:update()
    end
end
function UB_RefuelGeneratorAction:serverStart()
    local period = 1000
    emulateAnimEvent(self.netAction, period, "update", nil)
end
function UB_RefuelGeneratorAction:start()
    self:setActionAnim("refuelgascan")
    self.sound = self.character:playSound("GeneratorAddFuel")
end
function UB_RefuelGeneratorAction:stop()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.stop(self);
end
function UB_RefuelGeneratorAction:serverStop()
    local progress = self.netAction:getProgress()
    local currentFuel = math.floor(self.generatorStart + self.amountToTransfer * progress)
    if currentFuel ~= self.amountSent then
        self.generator:setFuel(currentFuel)
        local fuelAdded = currentFuel - self.generatorStart
        local prevBarrelAmount = self.barrel.fluidContainer:getAmount()
        self.barrel.fluidContainer:adjustAmount(self.barrelStart - fuelAdded)
        self.entity:sync()
        self.generator:sync()
        LuaEventManager.triggerEvent("OnWaterAmountChange", self.barrel.entity, prevBarrelAmount)
    end
end
function UB_RefuelGeneratorAction:perform()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.perform(self);
end
function UB_RefuelGeneratorAction:complete()
    if not isClient() then
        if self.generatorTarget > self.amountSent then
            self.generator:setFuel(self.generatorTarget)
            local fuelAdded = self.generatorTarget - self.generatorStart
            local prevBarrelAmount = self.barrel.fluidContainer:getAmount()
            self.barrel.fluidContainer:adjustAmount(self.barrelStart - fuelAdded)
            self.barrel.entity:sync()
            self.generator:sync()
            LuaEventManager.triggerEvent("OnWaterAmountChange", self.barrel.entity, prevBarrelAmount)
        end
    end
    return true
end
function UB_RefuelGeneratorAction:getDuration()
    self.generatorStart = self.generator:getFuel()
    self.barrelStart = self.barrel.fluidContainer:getAmount()
    self.amountToTransfer = math.min(self.barrelStart, self.generator:getMaxFuel() - self.generatorStart)
    self.generatorTarget = self.generatorStart + self.amountToTransfer
    self.barrelTarget = self.barrelStart - self.amountToTransfer
    self.amountSent = self.generatorStart
    local time = UB_Barrel.TransferTime(self.amountToTransfer)
    if self.character:isTimedActionInstant() then
        return 1
    end
    return time
end
function UB_RefuelGeneratorAction:new(character, generator, entity)
    local o = ISBaseTimedAction.new(self, character)
    o.entity = entity
    o.barrel = UB_Barrel:new(entity)
    o.generator = generator
    o.stopOnWalk = true
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o;
end
