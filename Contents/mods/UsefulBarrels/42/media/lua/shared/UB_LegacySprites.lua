local UB_LegacySprites = {}
local TILESET_NAME = "useful_barrels_1"
UB_LegacySprites.LEGACY = {
    { file = 8189, tileset = 1, tiles = 64 },
    { file = 7381, tileset = 2, tiles = 24 },
}
UB_LegacySprites.ALIASES = {}
for _, e in ipairs(UB_LegacySprites.LEGACY) do
    for i = 0, e.tiles - 1 do
        local alias = string.format("UB_legacy_%d_%d_%d", e.file, e.tileset, i)
        UB_LegacySprites.ALIASES[alias] = TILESET_NAME .. "_" .. i
    end
end
local function spriteId(e, i)
    return 1048576 + (e.file - 2) * 262144 + (e.tileset - 1) * 512 + i
end
local function register(spriteManager)
    local namedMap = spriteManager:getNamedMap()
    for _, e in ipairs(UB_LegacySprites.LEGACY) do
        local added, owned, noTarget = 0, 0, 0
        for i = 0, e.tiles - 1 do
            local id = spriteId(e, i)
            local real = namedMap:get(TILESET_NAME .. "_" .. i)
            if IsoSprite.getSprite(spriteManager, id) ~= nil then
                owned = owned + 1
            elseif real == nil then
                noTarget = noTarget + 1
            else
                local alias = string.format("UB_legacy_%d_%d_%d", e.file, e.tileset, i)
                local spr = spriteManager:AddSprite(alias, id)
                spr:setName(alias)
                spr:LoadSingleTexture(TILESET_NAME .. "_" .. i)
                added = added + 1
            end
        end
    end
end
Events.OnLoadedTileDefinitions.Add(register)
return UB_LegacySprites
