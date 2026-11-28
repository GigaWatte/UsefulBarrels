local UB_Utils = require "UB_Utils"
local UB_Const = require "UB_Const"
local UB_Sandbox = require "UB_Sandbox"
local UB_Barrel = require "UB_Barrel"
local onPumpFromBarrel = function(playerObj, part, entity)
    if playerObj:getVehicle() then
        ISVehicleMenu.onExit(playerObj)
    end
    if entity then
        local action = ISPathFindAction:pathToVehicleArea(playerObj, part:getVehicle(), part:getArea())
        action:setOnFail(ISVehiclePartMenu.onPumpGasolinePathFail, playerObj)
        ISTimedActionQueue.add(action)
        ISTimedActionQueue.add(UB_TransferVehicleFuelAction:new(playerObj, part, entity, false))
    end
end
local ISVehicleMenu_FillPartMenu = ISVehicleMenu.FillPartMenu
function ISVehicleMenu.FillPartMenu(playerIndex, context, slice, vehicle)
    ISVehicleMenu_FillPartMenu(playerIndex, context, slice, vehicle)
    if not SandboxVars.UsefulBarrels.EnableCarRefuel then return end
    local playerObj = getSpecificPlayer(playerIndex)
    if playerObj:DistToProper(vehicle) >= UB_Const.VEHICLE_INTERACTION_DISTANCE then return end
    if vehicle:isEngineStarted() then return end
    for i=1,vehicle:getPartCount() do
        local part = vehicle:getPartByIndex(i-1)
        local partCategory = part:getCategory()
        if UB_Utils.isValidPart(part, partCategory) then
            local partSquare = vehicle:getSquareForArea(part:getArea())
            local barrels = UB_Utils.GetBarrelsNearby(partSquare, UB_Sandbox.HoseLength(), Fluid.Petrol, true, true)
            if #barrels > 0 then
                local barrel = barrels[1]
                local enforceHose = SandboxVars.UsefulBarrels.CarRefuelRequiresHose ~= false
                local hasHose = UB_Utils.HasRequiredItem(playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance())
                local canRefuel = (not enforceHose) or hasHose
                if slice then
                    if canRefuel then
                        slice:addSlice(
                            getText("ContextMenu_UB_RefuelFromBarrel"),
                            barrel.iconTexture,
                            onPumpFromBarrel, playerObj, part, barrel.entity
                        )
                    elseif not UB_Sandbox.HideUnavailableOptions() then
                        slice:addSlice(
                            getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")),
                            barrel.iconTexture,
                            nil, nil
                        )
                    end
                else
                    local option = context:addOption(
                        getText("ContextMenu_UB_RefuelFromBarrel"),
                        playerObj,
                        onPumpFromBarrel, part, barrel.entity
                    )
                    if option and barrel.iconTexture then
                        option.iconTexture = barrel.iconTexture
                    end
                    UB_Utils.OptionAddTooltip(option, nil, barrel.entity)
                    if not canRefuel then
                        UB_Utils.DisableOptionAddTooltip(option, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
                    end
                end
            end
        end
    end
end
UB_VehicleMenuCode = {}
local OnVehicleTransferFluid = function(playerObj, part, entity)
    if playerObj:getVehicle() then
        ISVehicleMenu.onExit(playerObj)
    end
    if entity then
        local action = ISPathFindAction:pathToVehicleArea(playerObj, part:getVehicle(), part:getArea())
        action:setOnFail(ISVehiclePartMenu.onPumpGasolinePathFail, playerObj)
        ISTimedActionQueue.add(action)
        ISTimedActionQueue.add(UB_TransferVehicleFuelAction:new(playerObj, part, entity, true))
    end
end
function UB_VehicleMenuCode.AddSiphonFromVehicleMenu(context, param)
    if UB_Barrel.IsSealed(param.entity) then
        context:removeOptionByName(param.option.name)
        return
    end
    if not SandboxVars.UsefulBarrels.EnableFillBarrelFromVehicles then
        context:removeOptionByName(param.option.name)
        return
    end
    local vehicles = UB_Utils.GetVehiclesNearby(param.entity:getSquare(), UB_Sandbox.HoseLength())
    if #vehicles == 0 then
        context:removeOptionByName(param.option.name)
        return
    end
    local enforceHose = SandboxVars.UsefulBarrels.FillBarrelFromVehiclesRequiresHose ~= false
    if enforceHose and not UB_Utils.HasRequiredItem(param.playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance()) then
        UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
        return
    end
    local fluidContainer = param.entity:getFluidContainer()
    if not fluidContainer:canAddFluid(Fluid.Petrol) then
        UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_CantAddFluid"), context)
        return
    end
    local vehicleMenu = ISContextMenu:getNew(context)
    context:addSubMenu(param.option, vehicleMenu)
    for _,vehicle in ipairs(vehicles) do
        local carName = vehicle:getScript():getCarModelName() or vehicle:getScript():getName()
        for i=1,vehicle:getPartCount() do
            local part = vehicle:getPartByIndex(i-1)
            local partCategory = part:getCategory()
            if part and partCategory and part:isContainer() and string.find(partCategory, "gastank")~=nil then
                local carOption = vehicleMenu:addOption(
                    getText("IGUI_VehicleName" .. carName),
                    param.playerObj,
                    OnVehicleTransferFluid,
                    part, param.entity
                )
                UB_Utils.OptionAddTooltip(carOption, nil, vehicle)
                if part:getContainerContentAmount() > 0 then
                    local tooltip = ISWorldObjectContextMenu.addToolTip()
                    tooltip.maxLineWidth = 512
                    tooltip.description = getText("Fluid_UB_Show_Info", tostring(math.ceil(part:getContainerContentAmount())) .. "L")
                    carOption.toolTip = tooltip
                else
                    UB_Utils.DisableOptionAddTooltip(carOption, getText("ContextMenu_Empty"), vehicleMenu)
                end
            end
        end
    end
end
