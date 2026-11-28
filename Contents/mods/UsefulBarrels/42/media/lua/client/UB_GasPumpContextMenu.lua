local UB_Utils = require "UB_Utils"
local UB_Const = require "UB_Const"
local UB_Sandbox = require "UB_Sandbox"
local UB_Barrel = require "UB_Barrel"
local OnTransferFluidFromPump = function(playerObj, fuelPump, entity)
    if not luautils.walkAdj(playerObj, fuelPump:getSquare()) then return end
    ISTimedActionQueue.add(UB_TransferFluidFromGasPumpAction:new(playerObj, fuelPump, entity))
end
UB_GasPumpContextMenu = {}
local AddGasPumpOption = function(menu, source, player, target)
    local pumpName = Translator.getMoveableDisplayName(source) or getText("ContextMenu_UB_PumpFuel")
    local pumpOption = menu:addOption(
        pumpName,
        player,
        OnTransferFluidFromPump,
        source, target
    )
    local fuelPower = (SandboxVars.AllowExteriorGenerator and source and source:getSquare():haveElectricity())
            or (source:getSquare():hasGridPower())
    if not fuelPower then
        UB_Utils.OptionAddTooltip(pumpOption, getText("ContextMenu_FuelPumpNoPower"), source, true, menu)
    elseif source:getPipedFuelAmount() <= 0 then
        UB_Utils.OptionAddTooltip(pumpOption, getText("ContextMenu_FuelPumpEmpty"), source, true, menu)
    else
        UB_Utils.OptionAddTooltip(pumpOption, Fluid.Petrol:getDisplayName(), source)
    end
end
function UB_GasPumpContextMenu.AddGasPumpMenu(context, param)
    if UB_Barrel.IsSealed(param.entity) then
        context:removeOptionByName(param.option.name)
        return
    end
    if not SandboxVars.UsefulBarrels.EnableFillFromGasPump then
        context:removeOptionByName(param.option.name)
        return
    end
    local gasPumps = UB_Utils.GetGasPumpsNearby(param.entity:getSquare(), UB_Sandbox.HoseLength(), true, true)
    if not (#gasPumps > 0) then
        context:removeOptionByName(param.option.name)
        return
    end
    local enforceHose = SandboxVars.UsefulBarrels.FillBarrelFromGasPumpRequiresHose ~= false
    if enforceHose and not UB_Utils.HasRequiredItem(param.playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance()) then
        UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
        return
    end
    local fluidContainer = param.entity:getFluidContainer()
    if not fluidContainer:canAddFluid(Fluid.Petrol) then
        UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_CantAddFluid"), context)
        return
    end
    local pumpMenu = ISContextMenu:getNew(context)
    context:addSubMenu(param.option, pumpMenu)
    for _, gasPump in ipairs(gasPumps) do
        AddGasPumpOption(pumpMenu, gasPump, param.playerObj, param.entity)
    end
end
