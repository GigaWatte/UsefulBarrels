local UB_Barrel = require "UB_Barrel"
local UB_Sandbox = require "UB_Sandbox"
local UB_Utils = {}
function UB_Utils.RemoveOption(menu, option)
    if not menu or not option or not menu.options then return false end
    local index
    for i, v in ipairs(menu.options) do
        if v == option then index = i break end
    end
    if not index then return false end
    table.insert(menu.optionPool, option)
    for i = index + 1, #menu.options do
        menu.options[i - 1] = menu.options[i]
        menu.options[i - 1].id = i - 1
    end
    menu.options[#menu.options] = nil
    menu.numOptions = menu.numOptions - 1
    menu:calcHeight()
    if #menu.options == 0 and menu.parent then
        UB_Utils.RemoveOption(menu.parent, UB_Utils.getParentOption(menu))
    end
    return true
end
function UB_Utils.DisableOptionAddTooltip(option, description, menu)
    if option and menu and UB_Sandbox.HideUnavailableOptions() and UB_Utils.RemoveOption(menu, option) then
        return
    end
    if option then
        option.notAvailable = true
        option.toolTip = ISWorldObjectContextMenu.addToolTip()
        if description then option.toolTip.description = description else option.toolTip.description = "" end
        if option.subOption then option.subOption = nil end
    end
end
local highlightedVehicles = {}
local function drawVehicleHighlights()
    for playerNum, vehicle in pairs(highlightedVehicles) do
        local sq = vehicle:getSquare()
        local menu = getPlayerContextMenu and getPlayerContextMenu(playerNum)
        if not sq or not menu or not menu:getIsVisible() then
            highlightedVehicles[playerNum] = nil
        else
            local color = getCore():getObjectHighlitedColor()
            local cx, cy, z = sq:getX(), sq:getY(), sq:getZ()
            for x = cx - 4, cx + 4 do
                for y = cy - 4, cy + 4 do
                    local s = getCell():getGridSquare(x, y, z)
                    if s and s:getVehicleContainer() == vehicle then
                        addAreaHighlightForPlayer(playerNum, x, y, x + 1, y + 1, z,
                                color:getR(), color:getG(), color:getB(), 0.5)
                    end
                end
            end
        end
    end
end
if Events.OnPreUIDraw then Events.OnPreUIDraw.Add(drawVehicleHighlights) end
local onHighlightWorldObject = function(option, menu, isHighlighted, object)
    if instanceof(object, "BaseVehicle") then
        highlightedVehicles[menu.player] = isHighlighted and object or nil
        return
    end
    local color = getCore():getObjectHighlitedColor()
    object:setHighlighted(menu.player, isHighlighted, false)
    object:setHighlightColor(menu.player, color)
    object:setOutlineHighlight(menu.player, isHighlighted)
    object:setOutlineHighlightCol(menu.player, color)
end
function UB_Utils.OptionAddTooltip(option, description, object, disable, menu)
    if option and disable and menu and UB_Sandbox.HideUnavailableOptions() and UB_Utils.RemoveOption(menu, option) then
        return
    end
    if option then
        if disable == nil then disable = false end
        if disable then
            option.notAvailable = disable
            if option.subOption then option.subOption = nil end
        end
        if object then
            option.onHighlightParams = { object }
            option.onHighlight = onHighlightWorldObject
        end
        if description then
            option.toolTip = ISWorldObjectContextMenu.addToolTip()
            option.toolTip.description = description
        end
    end
end
function UB_Utils.isInRange(playerObj, object, maxRange)
    if math.floor(playerObj:getZ()) ~= math.floor(object:getZ()) then
        return false
    end
    local dist = IsoUtils.DistanceTo(
        playerObj:getX(),
        playerObj:getY(),
        playerObj:getZ(),
        object:getX(),
        object:getY(),
        object:getZ()
    )
    return dist <= maxRange
end
function UB_Utils.getParentOption(childMenu)
    local parentMenu = childMenu.parent
    if not parentMenu then
        return nil
    end
    for _, option in ipairs(parentMenu.options) do
        if option.subOption then
            local sub = parentMenu:getSubMenu(option.subOption)
            if sub == childMenu then
                return option
            end
        end
    end
    return nil
end
function UB_Utils.isPuddle(waterObject)
    local props = waterObject:getProperties()
    local hasWaterFlag = (props ~= nil) and props:has(IsoFlagType.water)
    local isInventoryItem = instanceof(waterObject, "IsoWorldInventoryObject")
    local sprite = waterObject:getSprite()
    local isLakeOrRiver = not isInventoryItem and (props ~= nil) and sprite and luautils.stringStarts(sprite:getName(), 'blends_natural_02')
    return not hasWaterFlag and not isLakeOrRiver and (props ~= nil) and props:has(IsoFlagType.solidfloor)
end
function UB_Utils.GetSquaresInRange(square, distance, includeInitialSquare, isDiamondShape)
    if not distance then distance = 1 end
    if isDiamondShape == nil then isDiamondShape = true end
    local x = square:getX()
    local y = square:getY()
    local z = square:getZ()
    local cell = square:getCell()
    local squares = ArrayList.new();
    for xx = -distance,distance do
        for yy = -distance,distance do
            if (xx == 0) and (yy == 0) then
                local nextSquare = cell:getGridSquare(x+xx, y+yy, z)
                if nextSquare and includeInitialSquare == true then squares:add(nextSquare) end
            elseif isDiamondShape and math.abs(xx) + math.abs(yy) <= distance then
                local nextSquare = cell:getGridSquare(x+xx, y+yy, z)
                if nextSquare then squares:add(nextSquare) end
            elseif not isDiamondShape then
                local nextSquare = cell:getGridSquare(x+xx, y+yy, z)
                if nextSquare then squares:add(nextSquare) end
            end
        end
    end
    return squares
end
function UB_Utils.GetWorldObjectsNearby(square, distance, includeInitialSquare, isDiamondShape)
    local worldObjects = ArrayList.new()
    if not square then return worldObjects end
    local squares = UB_Utils.GetSquaresInRange(square, distance, includeInitialSquare, isDiamondShape)
    for i=0,squares:size() - 1 do
        worldObjects:addAll(squares:get(i):getWorldObjects())
    end
    return worldObjects
end
function UB_Utils.GetObjectsNearby(square, distance, includeInitialSquare, isDiamondShape)
    local objects = ArrayList.new()
    if not square then return objects end
    local squares = UB_Utils.GetSquaresInRange(square, distance, includeInitialSquare, isDiamondShape)
    for i=0,squares:size() - 1 do
        objects:addAll(squares:get(i):getObjects())
    end
    return objects
end
function UB_Utils.GetBarrelsNearby(square, distance, fluid, sortByDistance, isDiamondShape, includeSealed)
    if not square then return {} end
    local objects = UB_Utils.GetObjectsNearby(square, distance, false, isDiamondShape)
    local barrels = {}
    for i=0, objects:size() - 1 do
        local isoObject = objects:get(i)
        if UB_Barrel.entityIsBarrel(isoObject) and (includeSealed or not UB_Barrel.IsSealed(isoObject)) then
            local barrel = UB_Barrel:new(isoObject)
            if fluid == nil or barrel:ContainsFluid(fluid) then
                table.insert(barrels, barrel)
            end
        end
    end
    if #barrels > 1 and sortByDistance ~= nil and sortByDistance then
        table.sort(barrels, function(a,b) return IsoUtils.DistanceTo(
                a.entity:getX(), a.entity:getY(), square:getX(), square:getY()
        ) < IsoUtils.DistanceTo(
                b.entity:getX(), b.entity:getY(), square:getX(), square:getY()
        ) end)
    end
    return barrels
end
function UB_Utils.GetVehiclesNearby(square, distance)
    if not square then return {} end
    local squares = UB_Utils.GetSquaresInRange(square, distance, false, true)
    local vehicles = {}
    for i=0,squares:size() - 1 do
        local curr = squares:get(i)
        local vehicle = curr:getVehicleContainer()
        if vehicle and not luautils.tableContains(vehicles, vehicle) then table.insert(vehicles, vehicle) end
    end
    return vehicles
end
function UB_Utils.GetGasPumpsNearby(square, distance, sortByDistance, isDiamondShape)
    if not square then return {} end
    local objects = UB_Utils.GetObjectsNearby(square, distance, false, isDiamondShape)
    local gasPumps = {}
    for i=0, objects:size() - 1 do
        local isoObject = objects:get(i)
        if isoObject:getPipedFuelAmount() >= 0 then
            table.insert(gasPumps, isoObject)
        end
    end
    if #gasPumps > 1 and sortByDistance ~= nil and sortByDistance then
        table.sort(gasPumps, function(a,b) return IsoUtils.DistanceTo(
                a:getX(), a:getY(), square:getX(), square:getY()
        ) < IsoUtils.DistanceTo(
                b:getX(), b:getY(), square:getX(), square:getY()
        ) end)
    end
    return gasPumps
end
function UB_Utils.GetMapObjectsNearby(square, distance, sortByDistance, requireLOSClear, isDiamondShape)
    if not square then return {} end
    local objects = UB_Utils.GetObjectsNearby(square, distance, false, isDiamondShape)
    local sinks = {}
    for i=0, objects:size() - 1 do
        local isoObject = objects:get(i)
        if isoObject:hasWater()
            and not UB_Utils.isPuddle(isoObject)
            and not instanceof(isoObject, "IsoClothingDryer")
            and not instanceof(isoObject, "IsoClothingWasher")
            and not instanceof(isoObject, "IsoCombinationWasherDryer")
            and not instanceof(isoObject, "IsoWorldInventoryObject")
            and not UB_Barrel.PlumbingBlocked(isoObject)
        then
            if requireLOSClear == true then
                local cell = square:getCell()
                local x1, y1, z1 = square:getX(), square:getY(), square:getZ()
                local x2, y2, z2 = isoObject:getX(), isoObject:getY(), isoObject:getZ()
                local state = tostring(LosUtil.lineClear(cell, x1, y1, z1, x2, y2, z2, false))
                if state == "Clear" then
                    table.insert(sinks, isoObject)
                end
            else
                table.insert(sinks, isoObject)
            end
        end
    end
    if #sinks > 1 and sortByDistance ~= nil and sortByDistance then
        table.sort(sinks, function(a,b) return IsoUtils.DistanceTo(
                a:getX(), a:getY(), square:getX(), square:getY()
        ) < IsoUtils.DistanceTo(
                b:getX(), b:getY(), square:getX(), square:getY()
        ) end)
    end
    return sinks
end
function UB_Utils.GetFluidTargetsNearby(square, distance, sourceContainer, exclude, sortByDistance, requireLOSClear, isDiamondShape)
    if not square or not sourceContainer then return {} end
    local objects = UB_Utils.GetObjectsNearby(square, distance, false, isDiamondShape)
    local targets = {}
    for i=0, objects:size() - 1 do
        local isoObject = objects:get(i)
        if isoObject ~= exclude
            and isoObject:hasComponent(ComponentType.FluidContainer)
            and not instanceof(isoObject, "IsoWorldInventoryObject")
            and not instanceof(isoObject, "IsoClothingDryer")
            and not instanceof(isoObject, "IsoClothingWasher")
            and not instanceof(isoObject, "IsoCombinationWasherDryer")
        then
            local fc = isoObject:getFluidContainer()
            if fc and not fc:isFull() and FluidContainer.CanTransfer(sourceContainer, fc) then
                if requireLOSClear ~= true or UB_Utils.IsLOSClear(square, isoObject) then
                    table.insert(targets, isoObject)
                end
            end
        end
    end
    if #targets > 1 and sortByDistance then
        table.sort(targets, function(a, b)
            return IsoUtils.DistanceTo(a:getX(), a:getY(), square:getX(), square:getY())
                 < IsoUtils.DistanceTo(b:getX(), b:getY(), square:getX(), square:getY())
        end)
    end
    return targets
end
function UB_Utils.IsLOSClear(square, isoObject)
    local state = LosUtil.lineClear(square:getCell(), square:getX(), square:getY(), square:getZ(),
            isoObject:getX(), isoObject:getY(), isoObject:getZ(), false)
    return tostring(state) == "Clear"
end
function UB_Utils.WorldObjectsContainItemTag(worldObjects, itemTag)
    for i=0, worldObjects:size() - 1 do
        local item = worldObjects:get(i):getItem()
        if item and item:hasTag(itemTag) then return true end
    end
    return false
end
function UB_Utils.HasRequiredItem(playerObj, itemTag, distance)
    if not itemTag then return true end
    if playerObj:getInventory():containsTagRecurse(itemTag) then
        return true
    end
    local worldItems = UB_Utils.GetWorldObjectsNearby(playerObj:getSquare(), distance, true, true)
    return UB_Utils.WorldObjectsContainItemTag(worldItems, itemTag)
end
function UB_Utils.isValidPart(part, partCategory)
    return part ~= nil and partCategory ~=nil and part:isContainer()
            and string.find(partCategory, "gastank") ~=nil
            and string.find(part:getContainerContentType() or "", "Gasoline")
            and part:getContainerContentAmount() < part:getContainerCapacity()
end
return UB_Utils
