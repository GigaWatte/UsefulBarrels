if isClient() then return end
local UB_Barrel = require "UB_Barrel"
local function onAutoDrink(character)
    if ISTimedActionQueue and ISTimedActionQueue.hasActionType
            and ISTimedActionQueue.hasActionType(character, "ISTransferWaterAction") then
        return
    end
    local stats = character:getStats()
    local thirst = stats:get(CharacterStat.THIRST)
    if thirst <= 0.1 then return end
    local items = character:getInventory():getItems()
    local candidates = ArrayList.new()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if not UB_Barrel.itemIsBarrel(item) then
            candidates:add(item)
        end
    end
    local drinkFrom = character:getWaterSource(candidates)
    if not drinkFrom or not drinkFrom:getFluidContainer() then return end
    local fc = drinkFrom:getFluidContainer()
    local amount = math.min(fc:getAmount(), thirst * 2.0)
    local percentage = amount / fc:getAmount()
    character:DrinkFluid(drinkFrom, percentage, false)
    if isServer() and instanceof(character, "IsoPlayer") then
        syncItemFields(character, drinkFrom)
    end
end
Hook.AutoDrink.Add(onAutoDrink)
