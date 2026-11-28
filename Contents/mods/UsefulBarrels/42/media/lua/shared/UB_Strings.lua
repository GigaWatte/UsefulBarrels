local UB_Strings = {}
local KEYS = {
    requireDropHeavyItem       = "Tooltip_UB_DropHeavyItem",
    inVehicleTooltip           = "Tooltip_UB_InVehicle",
    objectIsUnreachableTooltip = "Tooltip_UB_ObjectUnreachable",
    objectIsTooFarTooltip      = "Tooltip_UB_ObjectTooFar",
    takeRequiresHose           = "Tooltip_UB_TakeRequiresHose",
    fillRequiresFunnel         = "Tooltip_UB_FillRequiresFunnel",
    plumbingSealedTooltip      = "Tooltip_UB_PlumbingSealed",
    plumbingNotWaterTooltip    = "Tooltip_UB_PlumbingNotWater",
}
setmetatable(UB_Strings, {
    __index = function(_, field)
        local key = KEYS[field]
        return key and getText(key) or nil
    end
})
function UB_Strings.GetMissingWrenchTooltip()
    return string.format(
        "<RGB:1,0,0> %s %s %s 0/1",
        getItemNameFromFullType("Base.PipeWrench") or "Pipe Wrench",
        getText("ContextMenu_or") or "or",
        getItemNameFromFullType("Base.Wrench") or "Wrench"
    );
end
function UB_Strings.GetMissingWeldingToolsTooltip()
    return string.format(
        "<RGB:1,0,0> %s + %s 0/1",
        getItemNameFromFullType("Base.BlowTorch") or "Blowtorch",
        getItemNameFromFullType("Base.WeldingMask") or "Welding Mask"
    )
end
return UB_Strings
