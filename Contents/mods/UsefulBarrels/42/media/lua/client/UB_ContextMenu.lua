local UB_Utils = require "UB_Utils"
local UB_Strings = require "UB_Strings"
local UB_Sandbox = require "UB_Sandbox"
local UB_Registry = require "UB_Registry"
local UB_Barrel = require "UB_Barrel"
UB_ContextMenuCode = {}
function UB_ContextMenuCode.MenuHandler(context, param)
    local entity = param.entity
    local entityName = UB_Barrel.GetEntityScriptName(entity)
    local config = entityName and UB_Registry.BARREL_REGISTRY[entityName]
    if not config then
        return
    end
    UB_ContextMenuCode.RemoveVanillaOptions(context, param, config)
    UB_ContextMenuCode.TweakVanillaOptions(context, param, config)
    UB_ContextMenuCode.AddWorldItemOptions(context, param, config)
end
function UB_ContextMenuCode.RemoveVanillaOptions(context, param, config)
    context:removeOptionByName(param.option.name)
    if config.ALLOW_DRINK ~= true then
        context:removeOptionByName(getText("ContextMenu_Drink"))
    end
    if config.ALLOW_WASH ~= true then
        context:removeOptionByName(getText("ContextMenu_Wash"))
    end
end
function UB_ContextMenuCode.TweakVanillaOptions(context, param, config)
    local addOption = context:getOptionFromName(getText("ContextMenu_AddFluidFromItem"))
    if addOption then
        local enforceFill = SandboxVars.UsefulBarrels.RequireFunnelForFill ~= false
        if enforceFill and UB_Barrel.RequiresFunnel(param.entity)
                and not UB_Utils.HasRequiredItem(param.playerObj, UB_ItemTag.FUNNEL, UB_Sandbox.ToolSearchDistance()) then
            UB_Utils.DisableOptionAddTooltip(addOption, UB_Strings.fillRequiresFunnel, context)
        end
        UB_ContextMenuCode.AddPourAllOption(context, param)
    end
    local fillOption = UB_ContextMenuCode.RebuildFillOption(context, param)
    if fillOption then
        local enforceTake = SandboxVars.UsefulBarrels.RequireHoseForTake ~= false
        if enforceTake and UB_Barrel.RequiresHose(param.entity, true)
                and not UB_Utils.HasRequiredItem(param.playerObj, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance()) then
            UB_Utils.DisableOptionAddTooltip(fillOption, UB_Strings.takeRequiresHose, context)
        end
    end
end
function UB_ContextMenuCode.AddWorldItemOptions(context, param, config) end
local function onPourAll(playerObj, barrel, items)
    if not luautils.walkAdjObject(playerObj, barrel, true, true) then return end
    for _, item in ipairs(items) do
        ISWorldObjectContextMenu.equip(playerObj, playerObj:getPrimaryHandItem(), item, true)
        ISTimedActionQueue.add(ISAddFluidFromItemAction:new(playerObj, item, barrel))
    end
end
function UB_ContextMenuCode.AddPourAllOption(context, param)
    local addOption = context:getOptionFromName(getText("ContextMenu_AddFluidFromItem"))
    if not addOption or addOption.notAvailable or not addOption.subOption then return end
    local subMenu = context:getSubMenu(addOption.subOption)
    if not subMenu or not subMenu.options then return end
    local items = {}
    for _, opt in ipairs(subMenu.options) do
        if opt.param2 and instanceof(opt.param2, "InventoryItem") then table.insert(items, opt.param2) end
    end
    if #items < 2 then return end
    subMenu:addOptionOnTop(getText("ContextMenu_AddAll"), param.playerObj, onPourAll, param.entity, items)
end
function UB_ContextMenuCode.RebuildFillOption(context, param)
    local entity, playerObj = param.entity, param.playerObj
    local fillName = getText("ContextMenu_Fill")
    local anchor
    local addName = getText("ContextMenu_AddFluidFromItem")
    for i, opt in ipairs(context.options) do
        if opt.name == addName then anchor = addName break end
        if opt.name == fillName and i > 1 then anchor = context.options[i - 1].name end
    end
    context:removeOptionByName(fillName)
    local function addFill()
        if anchor then return context:insertOptionAfter(anchor, fillName, nil, nil) end
        return context:addOption(fillName, nil, nil)
    end
    local fc = entity:getFluidContainer()
    if not fc or fc:isEmpty() or not fc:canPlayerEmpty() or UB_Barrel.IsSealed(entity) then return nil end
    local sq = entity:getSquare()
    if not sq or sq:getBuilding() ~= playerObj:getBuilding() then return nil end
    if playerObj:hasFullInventory() then
        local option = addFill()
        UB_Utils.DisableOptionAddTooltip(option, getText("ContextMenu_FullInventory"), context)
        return nil
    end
    local found = playerObj:getInventory():getAllEvalRecurse(function(item)
        local itemFC = item:getFluidContainer()
        return itemFC ~= nil and not itemFC:isFull() and entity:canTransferFluidTo(itemFC)
    end, ArrayList.new())
    if found:isEmpty() then return nil end
    local items = {}
    for i = 0, found:size() - 1 do table.insert(items, found:get(i)) end
    table.sort(items, function(a, b) return a:getName() < b:getName() end)
    local option = addFill()
    local subMenu = ISContextMenu:getNew(context)
    context:addSubMenu(option, subMenu)
    local playerNum = playerObj:getPlayerNum()
    if #items > 1 then
        subMenu:addGetUpOption(getText("ContextMenu_FillAll"), nil, ISWorldObjectContextMenu.onTakeWater, entity, items, nil, playerNum)
    end
    for _, item in ipairs(items) do
        local itemFC = item:getFluidContainer()
        local name = item:getName()
        if not itemFC:isEmpty() then
            name = string.format("%s (%.1f L)", name, itemFC:getAmount())
        end
        local itemOption = subMenu:addGetUpOption(name, nil, ISWorldObjectContextMenu.onTakeWater, entity, nil, item, playerNum)
        itemOption.itemForTexture = item
    end
    return option
end
function UB_ContextMenuCode.ProcessBarrelAction(context, param)
    local option = param.option
    local entity = param.entity
    local playerObj = param.playerObj
    local extraParam = param.extraParam
    if extraParam == nil then
        return
    end
    local config = UB_Registry.ACTION_REGISTRY[extraParam]
    if not config then
        return
    end
    local actionClass = _G[config.actionClass]
    if not actionClass then
        context:removeOptionByName(option.name)
        return
    end
    local parentOption = UB_Utils.getParentOption(context)
    if config.defaultIconTex then
        option.iconTexture = getItemTex(config.defaultIconTex)
    end
    if not UB_Utils.isInRange(playerObj, entity, 3.0) then
        if context.parent then
            if parentOption then
                return UB_Utils.DisableOptionAddTooltip(parentOption, UB_Strings.objectIsTooFarTooltip, context.parent)
            end
        end
        return UB_Utils.DisableOptionAddTooltip(option, UB_Strings.objectIsTooFarTooltip, context)
    end
    if playerObj:getVehicle() then
        if context.parent then
            if parentOption then
                return UB_Utils.DisableOptionAddTooltip(parentOption, UB_Strings.inVehicleTooltip, context.parent)
            end
        end
        return UB_Utils.DisableOptionAddTooltip(option, UB_Strings.inVehicleTooltip, context)
    end
    local primaryItem = playerObj:getPrimaryHandItem()
    local secondaryItem = playerObj:getSecondaryHandItem()
    if primaryItem ~= nil and isForceDropHeavyItem(primaryItem) then
        return UB_Utils.DisableOptionAddTooltip(option, UB_Strings.requireDropHeavyItem, context)
    end
    local mainTool, wearItem
    if config.requireToolOption and SandboxVars.UsefulBarrels[config.requireToolOption] then
        local isValid, missingTooltip, tool, wear = config.validateToolsFunc(playerObj, primaryItem, secondaryItem)
        if not isValid then
            return UB_Utils.DisableOptionAddTooltip(option, missingTooltip, context)
        end
        mainTool = tool
        wearItem = wear
        if mainTool then
            option.iconTexture = mainTool:getTexture()
        end
    end
    local currentSprite = entity:getSpriteName()
    local targetScript = config.targetScript
    local targetSprite = config.sprites[currentSprite] or currentSprite
    option.onSelect = function()
        local canReachAndWalk = luautils.walkAdjObject(playerObj, entity, false, true)
        if not canReachAndWalk then
            HaloTextHelper.addBadText(playerObj, UB_Strings.objectIsUnreachableTooltip)
            return
        end
        local wasTwoHanded = (primaryItem ~= nil) and (primaryItem == secondaryItem)
        local playerInv = playerObj:getInventory()
        local forceEquip = SandboxVars.UsefulBarrels.ForceEquipTools
        local useModelOverride = not forceEquip
        if forceEquip and wearItem and not playerObj:isEquippedClothing(wearItem) then
            ISInventoryPaneContextMenu.wearItem(wearItem, playerObj:getPlayerNum())
        end
        if mainTool then
            local originalContainer = mainTool:getContainer()
            if forceEquip then
                if luautils.haveToBeTransfered(playerObj, mainTool) then
                    ISTimedActionQueue.add(ISInventoryTransferAction:new(playerObj, mainTool, originalContainer, playerInv))
                end
                ISTimedActionQueue.add(ISEquipWeaponAction:new(playerObj, mainTool, 25, true))
            end
            ISTimedActionQueue.add(actionClass:new(playerObj, entity, mainTool, useModelOverride, targetScript, targetSprite))
            if forceEquip and not GameKeyboard.isKeyDown(Keyboard.KEY_LSHIFT) then
                if originalContainer and originalContainer ~= playerInv then
                    ISTimedActionQueue.add(ISInventoryTransferAction:new(playerObj, mainTool, playerInv, originalContainer))
                end
                if primaryItem then
                    ISTimedActionQueue.add(ISEquipWeaponAction:new(playerObj, primaryItem, 25, true, wasTwoHanded))
                end
            end
        else
            ISTimedActionQueue.add(actionClass:new(playerObj, entity, nil, useModelOverride, targetScript, targetSprite))
        end
    end
end
