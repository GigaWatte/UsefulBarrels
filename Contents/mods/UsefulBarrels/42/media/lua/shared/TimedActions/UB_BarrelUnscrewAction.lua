require "TimedActions/ISBaseTimedAction"
local UB_Const = require "UB_Const"
local UB_Barrel = require "UB_Barrel"
local UB_Sandbox = require "UB_Sandbox"
UB_BarrelUnscrewAction = ISBaseTimedAction:derive("UB_BarrelUnscrewAction");
function UB_BarrelUnscrewAction:isValid()
    if not self.barrelObj or not self.barrelObj:getSquare() then
        return false
    end
    if SandboxVars.UsefulBarrels.RequirePipeWrench then
        if not self.wrench then return false end
        if SandboxVars.UsefulBarrels.ForceEquipTools then
            return self.character:isEquipped(self.wrench)
        else
            return self.character:getInventory():contains(self.wrench, true)
        end
    end
    return true
end
function UB_BarrelUnscrewAction:update()
    if self.wrench ~= nil then
        self.wrench:setJobDelta(self:getJobDelta())
    end
    self.character:setMetabolicTarget(Metabolics.MediumWork)
end
function UB_BarrelUnscrewAction:start()
    if self.wrench ~= nil then
        self.wrench:setJobType(getText("ContextMenu_UB_UnscrewAction"))
        self.wrench:setJobDelta(0.0)
    end
    self:setActionAnim("VehicleWorkOnMid")
    self:setOverrideHandModels(self.wrench or getItemStaticModel("Base.PipeWrench"), nil)
    self.character:faceThisObject(self.barrelObj)
    self.sound = self.character:playSound("RepairWithWrench")
end
function UB_BarrelUnscrewAction:stop()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
    end
    if self.wrench ~= nil then
        self.wrench:setJobDelta(0.0)
    end
    ISBaseTimedAction.stop(self);
end
function UB_BarrelUnscrewAction:perform()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
    end
    if self.wrench ~= nil then
        self.wrench:setJobDelta(0.0)
    end
    ISBaseTimedAction.perform(self);
end
function UB_BarrelUnscrewAction:complete()
    if not self.barrelObj or not self.barrelObj:getSquare() then
        return false
    end
    local script = ScriptManager.instance:getGameEntityScript(self.targetScript)
    if not script then
        return false
    end
    local newbarrel = UB_Barrel.ReplaceWithEntity(self.barrelObj, script, self.targetSprite, UB_Sandbox.BarrelHealth())
    return newbarrel ~= nil
end
function UB_BarrelUnscrewAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Const.UNCAP_DURATION
end
function UB_BarrelUnscrewAction:new(character, barrelObj, wrench, useModelOverride, targetScript, targetSprite)
    local o = ISBaseTimedAction.new(self, character)
    o.character = character
    o.barrelObj = barrelObj
    o.wrench = wrench
    o.useModelOverride = useModelOverride
    o.sound = 0
    o.targetScript = targetScript
    o.targetSprite = targetSprite
    o.maxTime = o:getDuration()
    return o;
end
