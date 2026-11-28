require "TimedActions/ISBaseTimedAction"
local UB_Barrel = require "UB_Barrel"
local UB_Const = require "UB_Const"
local UB_Sandbox = require "UB_Sandbox"
UB_BarrelUncutAction = ISBaseTimedAction:derive("UB_BarrelUncutAction");
function UB_BarrelUncutAction:isValid()
    if not self.barrelObj or not self.barrelObj:getSquare() then
        return false
    end
    if SandboxVars.UsefulBarrels.RequireWeldingTorch then
        if not self.blowTorch then return false end
        if SandboxVars.UsefulBarrels.ForceEquipTools then
            return self.character:isEquipped(self.blowTorch)
        else
            return self.character:getInventory():contains(self.blowTorch, true)
        end
    end
    return true
end
function UB_BarrelUncutAction:update()
    if self.blowTorch ~= nil then
        self.blowTorch:setJobDelta(self:getJobDelta())
    end
    self.character:setMetabolicTarget(Metabolics.HeavyWork)
end
function UB_BarrelUncutAction:start()
    if self.blowTorch ~= nil then
        self.blowTorch:setJobType(getText("ContextMenu_UB_BarrelUncutAction"))
        self.blowTorch:setJobDelta(0.0)
    end
    self:setActionAnim("BlowTorch")
    self:setOverrideHandModels(self.blowTorch or getItemStaticModel("Base.BlowTorch"), nil)
    self.character:faceThisObject(self.barrelObj)
    self.sound = self.character:playSound("BlowTorch")
end
function UB_BarrelUncutAction:stop()
    if self.sound ~= 0 then
        self.character:getEmitter():stopSound(self.sound)
    end
    if self.blowTorch ~= nil then
        self.blowTorch:setJobDelta(0.0)
    end
    ISBaseTimedAction.stop(self);
end
function UB_BarrelUncutAction:perform()
    if self.sound ~= 0 then
        self.character:getEmitter():stopSound(self.sound)
    end
    if self.blowTorch ~= nil then
        self.blowTorch:setJobDelta(0.0)
    end
    ISBaseTimedAction.perform(self);
end
function UB_BarrelUncutAction:complete()
    if self.barrelObj ~= nil then
        local script = ScriptManager.instance:getGameEntityScript(self.targetScript)
        local newbarrel = script and UB_Barrel.ReplaceWithEntity(self.barrelObj, script, self.targetSprite,
                UB_Sandbox.BarrelHealth())
        if not newbarrel then
            return false
        end
        UB_Barrel.RefreshOverlay(newbarrel)
        if self.blowTorch ~= nil then
            for i=1,UB_Sandbox.BlowTorchUses() do
                self.blowTorch:Use(false, false, true)
            end
            addXp(self.character, Perks.MetalWelding, UB_Const.UNCUT_XP_REWARD)
        end
    else
    end
    return true
end
function UB_BarrelUncutAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return UB_Const.UNCUT_BASE_DURATION - (self.character:getPerkLevel(Perks.MetalWelding) * 10)
end
function UB_BarrelUncutAction:new(character, barrelObj, blowTorch, useModelOverride, targetScript, targetSprite)
    local o = ISBaseTimedAction.new(self, character)
    o.character = character
    o.barrelObj = barrelObj
    o.blowTorch = blowTorch
    o.useModelOverride = useModelOverride
    o.sound = 0
    o.targetScript = targetScript
    o.targetSprite = targetSprite
    o.maxTime = o:getDuration()
    return o
end
