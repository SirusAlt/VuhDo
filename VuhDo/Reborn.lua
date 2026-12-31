local spellName = GetSpellName or GetSpellBookItemName
function VUHDO_bookName(index, book)
    local name, rank = spellName(index, book)
    return name, rank or ""
end

local function dispatch(timestamp, kind, a, b, c, d, e, f, g, h, i, ...)
    if type(c) == "number" and type(f) == "number" then
        return timestamp, kind, a, b, c, d, e, f, g, h, i, ...
    elseif type(c) == "number" and type(g) == "number" then
        return timestamp, kind, a, b, c, e, f, g, i, ...
    elseif type(d) == "number" and type(g) == "number" then
        return timestamp, kind, b, c, d, e, f, g, h, i, ...
    elseif type(d) == "number" and type(h) == "number" then
        return timestamp, kind, b, c, d, f, g, h, ...
    end
end

function VUHDO_combatArgs(...)
    if select("#", ...) == 0 and CombatLogGetCurrentEventInfo then
        return dispatch(CombatLogGetCurrentEventInfo())
    end
    return dispatch(...)
end

function VUHDO_dispatchEvent(frame, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        return VUHDO_OnEvent(frame, event, VUHDO_combatArgs(...))
    end
    return VUHDO_OnEvent(frame, event, ...)
end

local register = RegisterAddonMessagePrefix or (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix)
if register then
    register("LHC40")
    register("PLPWR")
    register("CTRA")
end

function VUHDO_groupRoles(unit)
    local role, heal, damage = UnitGroupRolesAssigned(unit)
    if type(role) == "string" then
        return role == "TANK", role == "HEALER", role == "DAMAGER"
    end
    return role, heal, damage
end
