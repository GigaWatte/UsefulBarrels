require "TimedActions/ISBaseTimedAction"
local UB_Barrel = require "UB_Barrel"
UB_TransferFluidFromObjectAction = ISBaseTimedAction:derive("UB_TransferFluidFromObjectAction")
function UB_TransferFluidFromObjectAction:isValid()
    if not self.source or not self.source:getSquare() then return false end
    if not self.target or not self.target:getSquare() then return false end
    if not self.target:getFluidContainer() then return false end
    if UB_Barrel.IsSealed(self.source) or UB_Barrel.IsSealed(self.target) then return false end
    return self.source:getFluidAmount() > 0
end
function UB_TransferFluidFromObjectAction:waitToStart()
    self.character:faceThisObject(self.fixture)
    return self.character:shouldBeTurning()
end
function UB_TransferFluidFromObjectAction:applyProgress(progress)
    local current = math.floor(self.amountToTransfer * progress)
    if current > self.amountSent then
        self.source:transferFluidTo(self.target:getFluidContainer(), current - self.amountSent)
        self.amountSent = current
        self:syncBoth()
    end
end
function UB_TransferFluidFromObjectAction:syncBoth()
    self.source:sync()
    self.target:sync()
    UB_Barrel.RefreshOverlay(self.source)
    UB_Barrel.RefreshOverlay(self.target)
end
function UB_TransferFluidFromObjectAction:update()
    if not isClient() then
        if self.source:getFluidAmount() > 0 and not self.target:getFluidContainer():isFull() then
            local progress = isServer() and self.netAction:getProgress() or self:getJobDelta()
            self:applyProgress(progress)
        else
            if isServer() then
                self.netAction:forceComplete()
            else
                self:forceComplete()
            end
        end
    end
    self.character:setMetabolicTarget(Metabolics.LightWork)
end
function UB_TransferFluidFromObjectAction:start()
    self:setActionAnim("fill_container_tap")
    self:setOverrideHandModels(nil, nil)
    self.character:reportEvent("EventTakeWater");
    self.sound = self.character:playSound("GetWaterFromLake")
end
function UB_TransferFluidFromObjectAction:stop()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.stop(self)
end
function UB_TransferFluidFromObjectAction:serverStop()
    self:applyProgress(self.netAction:getProgress())
end
function UB_TransferFluidFromObjectAction:perform()
    self.character:stopOrTriggerSound(self.sound)
    ISBaseTimedAction.perform(self)
end
function UB_TransferFluidFromObjectAction:complete()
    if not isClient() and self.source and self.target and self.target:getFluidContainer() then
        local remaining = self.amountToTransfer - self.amountSent
        if remaining > 0 then
            self.source:transferFluidTo(self.target:getFluidContainer(), remaining)
            self.amountSent = self.amountToTransfer
        end
        self:syncBoth()
    end
    return true
end
function UB_TransferFluidFromObjectAction:serverStart()
	local period = 1000;
	emulateAnimEvent(self.netAction, period, "update", nil)
end
function UB_TransferFluidFromObjectAction:animEvent(event, parameter)
	if isServer() then
		if event == "update" then
			self:update();
		end
	end
end
function UB_TransferFluidFromObjectAction:getDuration()
    self.amountSent = 0
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Barrel.TransferTime(self.amountToTransfer)
end
function UB_TransferFluidFromObjectAction:new(character, source, target)
    local o = ISBaseTimedAction.new(self, character)
    o.source = source
    o.target = target
    o.fixture = UB_Barrel.entityIsBarrel(source) and target or source
	o.stopOnWalk = true
	o.stopOnRun = true
    local targetFC = target:getFluidContainer()
    local freeCapacity = targetFC and targetFC:getFreeCapacity() or 0
    o.amountToTransfer = math.min(tonumber(source:getFluidAmount()), freeCapacity)
    o.maxTime = o:getDuration()
    return o
end
