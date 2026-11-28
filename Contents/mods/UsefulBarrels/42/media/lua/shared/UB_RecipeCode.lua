UB_RecipeCode = {}
function UB_RecipeCode.ConsumeFluidContainerInputs(craftRecipeData, character)
    if character and character.isBuildCheat and character:isBuildCheat() then return end
    local items = craftRecipeData:getAllConsumedItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item:getFluidContainer() ~= nil then
            local worldItem = item:getWorldItem()
            local container = item:getContainer()
            if worldItem and worldItem:getSquare() then
                worldItem:getSquare():transmitRemoveItemFromSquare(worldItem)
            elseif container then
                container:DoRemoveItem(item)
                sendRemoveItemFromContainer(container, item)
            end
        end
    end
end
return UB_RecipeCode
