-- 5.4.8 runtime compatibility for the WotLK/Sirus Ability Team Tracker core.
-- The addon data and tracking logic are WotLK-era; this file only bridges the
-- APIs that changed between 3.3.5 and 5.4.8.

local addon, ATTdbs = ...

local _G = _G

-- Group API ---------------------------------------------------------------
-- WotLK used GetNumRaidMembers/GetNumPartyMembers. They do not exist (or are
-- unreliable) on 5.4.8, where GetNumGroupMembers + IsInRaid are canonical.
function _G.ATTCompat_GetNumRaidMembers()
    if IsInRaid and IsInRaid() then
        return GetNumGroupMembers and GetNumGroupMembers() or 0
    end
    return 0
end

function _G.ATTCompat_GetNumPartyMembers()
    if IsInRaid and IsInRaid() then
        return 0
    end
    local total = GetNumGroupMembers and GetNumGroupMembers() or 0
    return total > 0 and total - 1 or 0
end

-- Talent/glyph inspection ------------------------------------------------
-- ATT's WotLK tables use the 3.x talent-tree API. The 5.4.8 client exposes
-- the MoP talent grid instead, so the old tree lookup cannot be mapped 1:1.
-- Returning nil here keeps inspection safe; the tracker still shows all
-- enabled class abilities, trinkets and racials.
local _rawGetTalentInfo = _G.GetTalentInfo

function _G.ATTCompat_GetTalentInfo(i, j, isInspect, isPet, talentGroup)
    -- The old 3.x tree API only exists if the client still exposes the tree
    -- container. On a stock 5.4.8 client it does not, so fail soft instead of
    -- feeding MoP talent data into the WotLK tables.
    if not _rawGetTalentInfo or not _G.GetNumTalentTabs then
        return nil
    end
    local ok, name, icon, tier, column, rank = pcall(_rawGetTalentInfo, i, j, isInspect, isPet, talentGroup)
    if not ok or not name then return nil end
    return name, icon, tier, column, rank
end

function _G.ATTCompat_GetGlyphSocketInfo(...)
    return nil
end

-- Addon-message prefixes used by ATT and its cooldown sync.
if _G.RegisterAddonMessagePrefix then
    _G.RegisterAddonMessagePrefix("ATT-Check")
    _G.RegisterAddonMessagePrefix("LRSATT")
    _G.RegisterAddonMessagePrefix("LRS")
end

-- Player spellbook check ------------------------------------------------
-- The WotLK data marks talent abilities with a 'talent' flag. Since the 5.4.8
-- client cannot map the old talent tree data, use the client spellbook to keep
-- untalented abilities (e.g. Dragon's Breath for a Frost mage) off the player's
-- own bar.
function _G.ATTCompat_IsSpellKnownByPlayer(spellID)
    if _G.IsSpellKnown then
        local known = _G.IsSpellKnown(spellID)
        if known ~= nil then return known end
    end
    if _G.IsPlayerSpell then
        local known = _G.IsPlayerSpell(spellID)
        if known ~= nil then return known end
    end
    if _G.IsSpellKnownOrOverridesKnown then
        return _G.IsSpellKnownOrOverridesKnown(spellID)
    end
    return true
end

-- Removed compat shims that are native on this client:
--   GetActiveTalentGroup, GetSpellCooldown, GetSpellCharges (engine),
--   CooldownFrame_SetTimer (framexml/cooldown.lua),
--   C_Timer.After/NewTimer/NewTicker (engine), GameTooltip_SetTitle and the
--   GameTooltip_Add*Line helpers (engine/sharedxml).
