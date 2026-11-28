local UB_PlacePreference = {}
local preferred = {}
function UB_PlacePreference.Set(character, item)
    if character then preferred[character] = item end
end
function UB_PlacePreference.Get(character)
    return character and preferred[character] or nil
end
return UB_PlacePreference
