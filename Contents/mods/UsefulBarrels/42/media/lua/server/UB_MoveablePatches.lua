require "BuildingObjects/ISMoveableCursor"
local UB_PlacePreference = require("UB_PlacePreference")
if ISMoveableCursor and not ISMoveableCursor.ubPatched then
    ISMoveableCursor.ubPatched = true
    local original_tryInitialItem = ISMoveableCursor.tryInitialItem
    function ISMoveableCursor:tryInitialItem(_item)
        if _item then UB_PlacePreference.Set(self.character, _item) end
        return original_tryInitialItem(self, _item)
    end
end
