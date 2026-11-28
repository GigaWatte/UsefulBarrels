local UB_RainOverlay = {}
local tracked = {}
function UB_RainOverlay.Track(obj)
    if isClient() or not obj then return end
    local sq = obj:getSquare()
    if not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local key = x .. "," .. y .. "," .. z
    if not tracked[key] then
        tracked[key] = { x, y, z }
    end
end
local function Sweep()
    if isClient() then return end
    local UB_Barrel = require("UB_Barrel")
    for key, pos in pairs(tracked) do
        local found = false
        local sq = getSquare(pos[1], pos[2], pos[3])
        if sq then
            local objects = sq:getObjects()
            for i = 0, objects:size() - 1 do
                local obj = objects:get(i)
                if UB_Barrel.entityIsBarrel(obj) then
                    found = true
                    UB_Barrel.RefreshOverlay(obj)
                    break
                end
            end
        end
        if not found then
            tracked[key] = nil
        end
    end
end
Events.EveryTenMinutes.Add(Sweep)
return UB_RainOverlay
