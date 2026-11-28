require "TimedActions/ISBaseTimedAction"
local UB_Const = require "UB_Const"
local UB_Barrel = require "UB_Barrel"
local UB_Sandbox = require "UB_Sandbox"
UB_BarrelLidAction = ISBaseTimedAction:derive("UB_BarrelLidAction")
function UB_BarrelLidAction:isValid()
    if not self.barrelObj or not self.barrelObj:getSquare() then return false end
    return UB_Barrel.GetEntityScriptName(self.barrelObj) == self.sourceScript
end
function UB_BarrelLidAction:waitToStart()
    self.character:faceThisObject(self.barrelObj)
    return self.character:shouldBeTurning()
end
function UB_BarrelLidAction:update()
    self.character:faceThisObject(self.barrelObj)
    self.character:setMetabolicTarget(Metabolics.HeavyDomestic)
end
function UB_BarrelLidAction:start()
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
end
function UB_BarrelLidAction:stop()
    ISBaseTimedAction.stop(self)
end
function UB_BarrelLidAction:perform()
    ISBaseTimedAction.perform(self)
end
function UB_BarrelLidAction:complete()
    local script = ScriptManager.instance:getGameEntityScript(self.targetScript)
    if not script then
        return false
    end
    local newbarrel = UB_Barrel.ReplaceWithEntity(self.barrelObj, script, self.targetSprite, UB_Sandbox.BarrelHealth())
    if not newbarrel then return false end
    UB_Barrel.RefreshOverlay(newbarrel)
    return true
end
function UB_BarrelLidAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Const.LID_TOGGLE_DURATION
end
function UB_BarrelLidAction:new(character, barrelObj, tool, useModelOverride, targetScript, targetSprite)
    local o = ISBaseTimedAction.new(self, character)
    o.character = character
    o.barrelObj = barrelObj
    o.sourceScript = UB_Barrel.GetEntityScriptName(barrelObj)
    o.targetScript = targetScript
    o.targetSprite = targetSprite
    o.stopOnWalk = true
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end
