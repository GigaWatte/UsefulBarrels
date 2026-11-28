local UB_Utils = require "UB_Utils"
local UB_Sandbox = require "UB_Sandbox"
local UB_Barrel = require "UB_Barrel"
UB_MapObjectContextMenu = {}
local function onTransfer(playerObj, source, target, fixture)
    if not luautils.walkAdj(playerObj, fixture:getSquare(), true) then return end
    ISTimedActionQueue.add(UB_TransferFluidFromObjectAction:new(playerObj, source, target))
end
local function objectDisplayName(obj)
    if UB_Barrel.entityIsBarrel(obj) then
        return UB_Barrel:new(obj):GetDisplayName()
    end
    local name = Translator.getMoveableDisplayName(obj)
    if name then return name end
    local fc = obj:getFluidContainer()
    if fc then return fc:getTranslatedContainerName() end
    return getText("ContextMenu_NaturalWaterSource")
end
local function setObjectIcon(option, obj)
    local texture = UB_Barrel.IconTexture(obj:getSpriteName())
    if texture then option.iconTexture = texture end
end
local function prepareMenu(context, param)
    if not SandboxVars.UsefulBarrels.EnableInteractWithMapObjects then
        context:removeOptionByName(param.option.name)
        return false
    end
    if UB_Barrel.IsSealed(param.entity) then
        context:removeOptionByName(param.option.name)
        return false
    end
    return true
end
local function hoseMissing(playerObj)
    if SandboxVars.UsefulBarrels.InteractBarrelWithMapObjectsRequiresHose == false then return false end
    return not UB_Utils.HasRequiredItem(playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance())
end
function UB_MapObjectContextMenu.AddFillFromMapObjectsMenu(context, param)
    if not prepareMenu(context, param) then return end
    local barrelEntity = param.entity
    local barrelFC = barrelEntity:getFluidContainer()
    local mapObjects = UB_Utils.GetMapObjectsNearby(barrelEntity:getSquare(), UB_Sandbox.HoseLength(), true, true, true)
    local sources, seen = {}, {}
    for _, obj in ipairs(mapObjects) do
        if obj ~= barrelEntity then
            table.insert(sources, obj)
            seen[obj] = true
        end
    end
    for _, barrel in ipairs(UB_Utils.GetBarrelsNearby(barrelEntity:getSquare(), UB_Sandbox.HoseLength(), nil, true, true, false)) do
        local obj = barrel.entity
        if obj ~= barrelEntity and not seen[obj] and obj:getFluidAmount() > 0
                and UB_Utils.IsLOSClear(barrelEntity:getSquare(), obj) then
            table.insert(sources, obj)
            seen[obj] = true
        end
    end
    if #sources == 0 then
        context:removeOptionByName(param.option.name)
        return
    end
    if barrelFC:isFull() then
        return UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_BarrelFull"), context)
    end
    if hoseMissing(param.playerObj) then
        return UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
    end
    local subMenu = ISContextMenu:getNew(context)
    context:addSubMenu(param.option, subMenu)
    for _, source in ipairs(sources) do
        local option = subMenu:addOption(objectDisplayName(source), param.playerObj, onTransfer, source, barrelEntity, source)
        setObjectIcon(option, source)
        if source:canTransferFluidTo(barrelFC) then
            UB_Utils.OptionAddTooltip(option, nil, source)
        else
            UB_Utils.OptionAddTooltip(option, getText("Tooltip_UB_CantAddFluid"), source, true, subMenu)
        end
    end
end
function UB_MapObjectContextMenu.AddPourIntoMapObjectsMenu(context, param)
    if not prepareMenu(context, param) then return end
    local barrelEntity = param.entity
    local barrelFC = barrelEntity:getFluidContainer()
    if barrelFC:isEmpty() then
        context:removeOptionByName(param.option.name)
        return
    end
    local targets = UB_Utils.GetFluidTargetsNearby(barrelEntity:getSquare(), UB_Sandbox.HoseLength(), barrelFC,
            barrelEntity, true, true, true)
    if #targets == 0 then
        context:removeOptionByName(param.option.name)
        return
    end
    if hoseMissing(param.playerObj) then
        return UB_Utils.DisableOptionAddTooltip(param.option, getText("Tooltip_UB_HoseMissing", getItemName("Base.RubberHose")), context)
    end
    local subMenu = ISContextMenu:getNew(context)
    context:addSubMenu(param.option, subMenu)
    for _, target in ipairs(targets) do
        local option = subMenu:addOption(objectDisplayName(target), param.playerObj, onTransfer, barrelEntity, target, target)
        setObjectIcon(option, target)
        local fc = target:getFluidContainer()
        local info = string.format("%.1f / %.1f L", fc:getAmount(), fc:getCapacity())
        if not fc:isEmpty() and not fc:isHiddenAmount() then
            info = fc:getUiName() .. " <LINE> " .. info
        end
        UB_Utils.OptionAddTooltip(option, info, target)
    end
end
