require "Vehicles/ISUI/ISVehiclePartMenu"
local UB_Barrel = require "UB_Barrel"
local UB_Registry = require "UB_Registry"
local UB_Utils = require "UB_Utils"
local UB_Sandbox = require "UB_Sandbox"
local UB_Strings = require "UB_Strings"
local function blockTransfer(self, panel, textKey)
    self.disableTransfer = true
    self.btnTransfer:setEnable(false)
    self.errorLabel:setNameWithoutMoving(getText(textKey))
    panel:setInvalid(true)
end
local original_ISFluidTransferUI_validatePanel = ISFluidTransferUI.validatePanel
function ISFluidTransferUI:validatePanel(_forceUpdate)
    original_ISFluidTransferUI_validatePanel(self, _forceUpdate)
    if self.disableTransfer or not self.panelLeft or not self.panelRight then return end
    local fromOwner = self.panelLeft:getContainerOwner()
    local toOwner = self.panelRight:getContainerOwner()
    if UB_Barrel.PlumbingBlocked(fromOwner) then
        return blockTransfer(self, self.panelLeft, "IGUI_UB_PlumbingBlocked")
    end
    if UB_Barrel.RequiresHose(fromOwner, toOwner) then
        local enforceTake = SandboxVars.UsefulBarrels.RequireHoseForTake ~= false
        if enforceTake and not UB_Utils.HasRequiredItem(self.player, UB_ItemTag.RUBBER_HOSE, UB_Sandbox.ToolSearchDistance()) then
            return blockTransfer(self, self.panelLeft, "IGUI_UB_RequiresHose")
        end
    end
    if UB_Barrel.RequiresFunnel(toOwner) then
        local enforceFill = SandboxVars.UsefulBarrels.RequireFunnelForFill ~= false
        if enforceFill and not UB_Utils.HasRequiredItem(self.player, UB_ItemTag.FUNNEL, UB_Sandbox.ToolSearchDistance()) then
            return blockTransfer(self, self.panelRight, "IGUI_UB_RequiresFunnel")
        end
    end
end
local original_ISFluidContainerMenu_createMenu = ISFluidContainerMenu.createMenu
function ISFluidContainerMenu.createMenu(context, item, waterContainer, playerObj)
    original_ISFluidContainerMenu_createMenu(context, item, waterContainer, playerObj)
    if not UB_Barrel.itemIsBarrel(waterContainer) then return end
    local fluidName = getText("ContextMenu_Fluid")
    for i = #context.options, 1, -1 do
        local option = context.options[i]
        if option.name == fluidName then
            local subMenu = option.subOption and context:getSubMenu(option.subOption)
            if subMenu then
                subMenu:removeOptionByName(getText("ContextMenu_DisableAutodrink"))
                subMenu:removeOptionByName(getText("ContextMenu_EnableAutodrink"))
                if #subMenu.options == 0 then
                    context:removeOptionByName(fluidName)
                end
            end
            return
        end
    end
end
local function isInputLockedItem(item)
    local fc = item and item.getFluidContainer and item:getFluidContainer()
    return fc ~= nil and fc:isInputLocked()
end
local function filterSiphonMenu(menu)
    if not menu or not menu.options then return true end
    local toRemove = {}
    for _, opt in ipairs(menu.options) do
        local remove = false
        if opt.onSelect == ISVehiclePartMenu.onTakeFuelNew then
            if type(opt.param2) == "table" then
                for i = #opt.param2, 1, -1 do
                    if isInputLockedItem(opt.param2[i]) then table.remove(opt.param2, i) end
                end
                if #opt.param2 == 0 and opt.param3 == nil then remove = true end
            end
            if opt.param3 ~= nil and isInputLockedItem(opt.param3) then remove = true end
        elseif opt.subOption then
            remove = filterSiphonMenu(menu:getSubMenu(opt.subOption))
        end
        if remove then table.insert(toRemove, opt.name) end
    end
    for _, name in ipairs(toRemove) do menu:removeOptionByName(name) end
    return #menu.options == 0
end
local original_doSiphonFuelMenu = ISVehiclePartMenu.doSiphonFuelMenu
ISVehiclePartMenu.doSiphonFuelMenu = function(playerObj, part, context)
    local result = original_doSiphonFuelMenu(playerObj, part, context)
    local option = context and context:getOptionFromName(getText("ContextMenu_VehicleSiphonGas"))
    if option and option.subOption then
        if filterSiphonMenu(context:getSubMenu(option.subOption)) then
            context:removeOptionByName(option.name)
        end
    end
    return result
end
local function canSiphonInto(item)
    local fc = item and item:getFluidContainer()
    return fc ~= nil and not fc:isInputLocked()
end
local function petrolNotFull(item)
    return canSiphonInto(item) and item:getFluidContainer():contains(Fluid.Petrol) and item:getFluidContainer():getFreeCapacity() > 0
end
local function emptyPetrol(item)
    return canSiphonInto(item) and item:hasTag(ItemTag.PETROL) and item:getFluidContainer():isEmpty()
end
local function emptyContainer(item)
    return canSiphonInto(item) and item:getFluidContainer():isEmpty()
end
local original_getGasCanNotFull = ISVehiclePartMenu.getGasCanNotFull
ISVehiclePartMenu.getGasCanNotFull = function(playerObj, typeToItem)
    local item = original_getGasCanNotFull(playerObj, typeToItem)
    if item == nil or canSiphonInto(item) then return item end
    local equipped = playerObj:getPrimaryHandItem()
    if equipped and (petrolNotFull(equipped) or emptyPetrol(equipped)) then return equipped end
    local inv = playerObj:getInventory()
    local best, amount = nil, -1
    local all = inv:getAllEvalRecurse(petrolNotFull)
    for i = 0, all:size() - 1 do
        local it = all:get(i)
        if it:getFluidContainer():getAmount() > amount then
            best, amount = it, it:getFluidContainer():getAmount()
        end
    end
    return best or inv:getFirstEvalRecurse(emptyPetrol) or inv:getFirstEvalRecurse(emptyContainer)
end
require "Vehicles/ISUI/ISVehicleMenu"
local function hasSiphonTarget(playerObj)
    local inv = playerObj:getInventory()
    return ISVehiclePartMenu.getGasCanNotFull(playerObj, nil) ~= nil
            or inv:containsEvalRecurse(emptyContainer) or inv:containsEvalRecurse(petrolNotFull)
end
local function removeSiphonSlices(menu)
    local needHose = getText("ContextMenu_VehicleNeedHose")
    local kept, removed = {}, 0
    for _, slice in ipairs(menu.slices) do
        local cmd = slice.command and slice.command[1]
        if cmd == ISVehiclePartMenu.onTakeGasoline or slice.text == needHose then
            removed = removed + 1
        else
            table.insert(kept, slice)
        end
    end
    if removed == 0 then return end
    menu.slices = kept
    if menu.javaObject then
        menu.javaObject:clear()
        for _, slice in ipairs(kept) do menu.javaObject:addSlice(slice.text, slice.texture) end
    end
end
local original_FillPartMenu = ISVehicleMenu.FillPartMenu
ISVehicleMenu.FillPartMenu = function(playerIndex, context, slice, vehicle)
    local result = original_FillPartMenu(playerIndex, context, slice, vehicle)
    if slice and slice.slices then
        local playerObj = getSpecificPlayer(playerIndex)
        if playerObj and not hasSiphonTarget(playerObj) then removeSiphonSlices(slice) end
    end
    return result
end
require "ISUI/ISWorldObjectContextMenu"
local function isOutputLockedItem(item)
    local fc = item and item.getFluidContainer and item:getFluidContainer()
    return fc ~= nil and not fc:canPlayerEmpty()
end
local function pourOutEntry(opt, handler)
    if opt.onSelect == handler then return true, opt.param2, opt.param3 end
    if opt.onSelect == ISContextMenu.onGetUpAndThen and opt.param1 == handler then return true, opt.param4, opt.param5 end
    return false
end
local function filterPourOutMenu(menu, handler, label)
    if not menu or not menu.options then return true end
    local toRemove = {}
    for _, opt in ipairs(menu.options) do
        local remove = false
        local isEntry, list, item = pourOutEntry(opt, handler)
        if isEntry then
            if type(list) == "table" then
                for i = #list, 1, -1 do
                    if isOutputLockedItem(list[i]) then table.remove(list, i) end
                end
                if #list == 0 and item == nil then remove = true end
            end
            if item ~= nil and isOutputLockedItem(item) then remove = true end
            if remove then  end
        elseif opt.subOption then
            remove = filterPourOutMenu(menu:getSubMenu(opt.subOption), handler, label)
        end
        if remove then table.insert(toRemove, opt.name) end
    end
    for _, name in ipairs(toRemove) do menu:removeOptionByName(name) end
    return #menu.options == 0
end
local function filterPourOutOption(context, optionText, handler, label)
    local option = context and context:getOptionFromName(optionText)
    if option and option.subOption and filterPourOutMenu(context:getSubMenu(option.subOption), handler, label) then
        context:removeOptionByName(option.name)
    end
end
local original_onAddFuelGenerator = ISWorldObjectContextMenu.onAddFuelGenerator
ISWorldObjectContextMenu.onAddFuelGenerator = function(worldobjects, petrolCan, generator, player, context)
    local result = original_onAddFuelGenerator(worldobjects, petrolCan, generator, player, context)
    filterPourOutOption(context, getText("ContextMenu_GeneratorAddFuel"), ISWorldObjectContextMenu.doAddFuelGenerator, "Generator Add Fuel")
    return result
end
local original_doAddFuelMenu = ISVehiclePartMenu.doAddFuelMenu
ISVehiclePartMenu.doAddFuelMenu = function(playerObj, part, context)
    local result = original_doAddFuelMenu(playerObj, part, context)
    filterPourOutOption(context, getText("ContextMenu_VehicleAddGas"), ISVehiclePartMenu.onAddFuelNew, "Vehicle Add Gasoline")
    return result
end
local function canPourOutPetrol(item)
    local fc = item and item:getFluidContainer()
    return fc ~= nil and fc:canPlayerEmpty() and fc:contains(Fluid.Petrol) and fc:getAmount() > 0
end
local original_getGasCanNotEmpty = ISVehiclePartMenu.getGasCanNotEmpty
ISVehiclePartMenu.getGasCanNotEmpty = function(playerObj, typeToItem)
    local item = original_getGasCanNotEmpty(playerObj, typeToItem)
    if item == nil or not isOutputLockedItem(item) then return item end
    local equipped = playerObj:getPrimaryHandItem()
    if canPourOutPetrol(equipped) then return equipped end
    local best, amount = nil, -1
    local all = playerObj:getInventory():getAllEvalRecurse(canPourOutPetrol)
    for i = 0, all:size() - 1 do
        local it = all:get(i)
        if it:getFluidContainer():getAmount() > amount then best, amount = it, it:getFluidContainer():getAmount() end
    end
    return best
end
local function removeAddGasSlices(menu)
    local kept, removed = {}, 0
    for _, s in ipairs(menu.slices) do
        local cmd = s.command and s.command[1]
        if cmd == ISVehiclePartMenu.onAddGasoline then removed = removed + 1 else table.insert(kept, s) end
    end
    if removed == 0 then return end
    menu.slices = kept
    if menu.javaObject then
        menu.javaObject:clear()
        for _, s in ipairs(kept) do menu.javaObject:addSlice(s.text, s.texture) end
    end
end
local original_FillPartMenu_addGas = ISVehicleMenu.FillPartMenu
ISVehicleMenu.FillPartMenu = function(playerIndex, context, slice, vehicle)
    local result = original_FillPartMenu_addGas(playerIndex, context, slice, vehicle)
    if slice and slice.slices then
        local playerObj = getSpecificPlayer(playerIndex)
        if playerObj and not playerObj:getInventory():containsEvalRecurse(canPourOutPetrol) then removeAddGasSlices(slice) end
    end
    return result
end
local function findParamObject(menu, option, depth)
    for i = 1, 10 do
        local p = option["param" .. i]
        if p and instanceof(p, "IsoObject") and p:getUsesExternalWaterSource() then return p end
    end
    if option.subOption and depth < 3 then
        local sub = menu:getSubMenu(option.subOption)
        if sub and sub.options then
            for _, subOpt in ipairs(sub.options) do
                local found = findParamObject(sub, subOpt, depth + 1)
                if found then return found end
            end
        end
    end
    return nil
end
local function onFillPlumbingMenu(playerNum, context, worldobjects, test)
    if test or not context or not context.options then return end
    local options = {}
    for _, opt in ipairs(context.options) do
        if opt.subOption then table.insert(options, opt) end
    end
    local names = {
        [getText("ContextMenu_Drink")] = true, [getText("ContextMenu_Fill")] = true, [getText("ContextMenu_Wash")] = true,
    }
    for _, opt in ipairs(options) do
        local sub = context:getSubMenu(opt.subOption)
        local isWaterSource = false
        if sub and sub.options then
            for _, subOpt in ipairs(sub.options) do
                if names[subOpt.name] then isWaterSource = true break end
            end
        end
        local fixture = isWaterSource and findParamObject(context, opt, 0)
        local reason = fixture and UB_Barrel.PlumbingBlocked(fixture)
        if reason then
            local text = reason == "sealed" and UB_Strings.plumbingSealedTooltip or UB_Strings.plumbingNotWaterTooltip
            UB_Utils.DisableOptionAddTooltip(opt, "<RGB:1,0,0> " .. text, context)
        end
    end
end
Events.OnFillWorldObjectContextMenu.Add(onFillPlumbingMenu)
local barrelIconBySpriteIcon
local function onFillBarrelIcons(playerNum, context, worldobjects, test)
    if test then return end
    if not barrelIconBySpriteIcon then
        barrelIconBySpriteIcon = {}
        for sprite, _ in pairs(UB_Registry.ICON_BY_SPRITE) do
            local spriteTex = tryGetTexture(sprite)
            local icon = UB_Barrel.IconTexture(sprite)
            if spriteTex and icon then barrelIconBySpriteIcon[spriteTex:splitIcon()] = icon end
        end
    end
    for _, opt in ipairs(context.options) do
        local icon = opt.iconTexture and barrelIconBySpriteIcon[opt.iconTexture]
        if icon then opt.iconTexture = icon end
    end
end
Events.OnFillWorldObjectContextMenu.Add(onFillBarrelIcons)
