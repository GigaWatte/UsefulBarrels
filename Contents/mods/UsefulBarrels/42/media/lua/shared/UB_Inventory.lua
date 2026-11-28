local UB_Inventory = {}
function UB_Inventory.PredicateWrench(item)
    if not item then return false end
    return (item:hasTag(ItemTag.PIPE_WRENCH) or item:hasTag(ItemTag.WRENCH)) and not item:isBroken()
end
function UB_Inventory.GetWrench(playerObj, primaryItem, secondaryItem)
    if UB_Inventory.PredicateWrench(primaryItem) then return primaryItem end
    if UB_Inventory.PredicateWrench(secondaryItem) then return secondaryItem end
    return playerObj:getInventory():getFirstEvalRecurse(UB_Inventory.PredicateWrench)
end
function UB_Inventory.PredicateBlowTorch(item)
    if not item then return false end
    return item:hasTag(ItemTag.BLOW_TORCH) and item:getCurrentUses() > 0
end
function UB_Inventory.GetBlowTorch(playerObj, primaryItem, secondaryItem, requiredUses)
    if UB_Inventory.PredicateBlowTorch(primaryItem) then return primaryItem end
    if UB_Inventory.PredicateBlowTorch(secondaryItem) then return secondaryItem end
    local comparator = function(a, b)
        local aUses = a:getCurrentUses()
        local bUses = b:getCurrentUses()
        local aValid = (aUses >= requiredUses)
        local bValid = (bUses >= requiredUses)
        if aValid and not bValid then return 1 end
        if bValid and not aValid then return -1 end
        return bUses - aUses
    end
    local bestTorch = playerObj:getInventory():getBestEvalRecurse(UB_Inventory.PredicateBlowTorch, comparator)
    if bestTorch and bestTorch:getCurrentUses() >= requiredUses then
        return bestTorch
    end
    return nil
end
function UB_Inventory.PredicateWeldingMask(item)
    if not item then return false end
    return item:hasTag(ItemTag.WELDING_MASK) and not item:isBroken()
end
function UB_Inventory.GetWeldingMask(playerObj)
    local wornItems = playerObj:getWornItems()
    for i=0, wornItems:size()-1 do
        local item = wornItems:get(i):getItem()
        if UB_Inventory.PredicateWeldingMask(item) then
            return item
        end
    end
    return playerObj:getInventory():getFirstEvalRecurse(UB_Inventory.PredicateWeldingMask)
end
return UB_Inventory
