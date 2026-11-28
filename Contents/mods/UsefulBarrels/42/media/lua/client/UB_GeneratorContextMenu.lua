local UB_Utils = require "UB_Utils"
local UB_Sandbox = require "UB_Sandbox"
UB_GeneratorContextMenu = {}
local doAddFuelGenerator = function(generator, entity, playerObj)
    if luautils.walkAdj(playerObj, generator:getSquare()) then
        if generator:getFuel() < generator:getMaxFuel() then
            ISTimedActionQueue.add(UB_RefuelGeneratorAction:new(playerObj, generator, entity));
        end
    end
end
function UB_GeneratorContextMenu:CreateBarrelOption(containerMenu, barrel, playerObj)
    local containerOption = containerMenu:addOption(
        barrel:GetDisplayName(), self.generator, doAddFuelGenerator, barrel.entity, playerObj
    )
    if containerOption and barrel.iconTexture then
        containerOption.iconTexture = barrel.iconTexture
    end
    UB_Utils.OptionAddTooltip(containerOption, barrel:GetTooltipText(), barrel.entity)
    return containerOption
end
function UB_GeneratorContextMenu:DoRefuelMenu(player, context)
    local generatorMenu = context:getOptionFromName(getText("ContextMenu_Generator"))
    if not generatorMenu then return end
    local subMenu = context:getSubMenu(generatorMenu.subOption)
    local fillOption
    if subMenu:getOptionFromName(getText("ContextMenu_GeneratorAddFuel")) then
        fillOption = subMenu:insertOptionAfter(getText("ContextMenu_GeneratorAddFuel"), getText("ContextMenu_UB_RefuelFromBarrel"))
    elseif subMenu:getOptionFromName(getText("ContextMenu_GeneratorInfo")) then
        fillOption = subMenu:insertOptionAfter(getText("ContextMenu_GeneratorInfo"), getText("ContextMenu_UB_RefuelFromBarrel"))
    end
    if not fillOption then return end
    local enforceHose = SandboxVars.UsefulBarrels.GeneratorRefuelRequiresHose ~= false
    if enforceHose and not UB_Utils.HasRequiredItem(self.playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance()) then
        UB_Utils.DisableOptionAddTooltip(fillOption, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
        return
    end
    local containerMenu = ISContextMenu:getNew(context)
    context:addSubMenu(fillOption, containerMenu)
    for _, barrel in ipairs(self.barrels) do
        self:CreateBarrelOption(containerMenu, barrel, self.playerObj)
    end
end
function UB_GeneratorContextMenu:new(player, context, worldobjects, test)
    if test or not SandboxVars.UsefulBarrels.EnableGeneratorRefuel then return end
    local o = self
    o.playerObj = getSpecificPlayer(player)
    o.playerInv = o.playerObj:getInventory()
    o.generator = ISWorldObjectContextMenu.fetchVars.generator
    if not o.generator or o.playerObj:getVehicle() then return end
    local generatorSquare = o.generator:getSquare()
    if not generatorSquare then return end
    if o.generator:isActivated() or o.generator:getFuel() >= o.generator:getMaxFuel() then return end
    o.barrels = UB_Utils.GetBarrelsNearby(generatorSquare, UB_Sandbox.HoseLength(), Fluid.Petrol)
    if #o.barrels == 0 then return end
    if not AdjacentFreeTileFinder.Find(generatorSquare, o.playerObj) then
        return
    end
    return self:DoRefuelMenu(player, context)
end
Events.OnFillWorldObjectContextMenu.Add(function (player, context, worldobjects, test) return UB_GeneratorContextMenu:new(player, context, worldobjects, test) end)
