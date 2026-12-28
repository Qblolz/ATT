-- Lightweight minimap launcher for ATT.
-- Kept dependency-free so it works on the 5.4.8 client without LibDBIcon.

local addonName, ATTdbs = ...
local ATT = _G.ATT
local Minimap = _G.Minimap

local ICON = "Interface\\AddOns\\ATT\\libs\\icon2.tga"
local BUTTON_SIZE = 31
local ICON_SIZE = 20
local DEFAULT_ANGLE = 220
local RADIUS = 80

local button

local function Clamp(value, minValue, maxValue)
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function UpdatePosition()
    if not button then return end
    local angle = math.rad(ATTDB.minimapPos or DEFAULT_ANGLE)
    local x = math.cos(angle) * RADIUS
    local y = math.sin(angle) * RADIUS
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function OpenOptions()
    if ATT and ATT.panel then
        if ATT.panel:IsShown() then
            ATT.panel:Hide()
        else
            ATT.panel:Show()
        end
        return
    end
    local handler = SlashCmdList and SlashCmdList["ABILITY TEAM TRACKER"]
    if handler then handler() end
end

local function SetShown(shown)
    if not button then return end
    ATTDB.hideMinimap = not shown
    if shown then
        button:Show()
        UpdatePosition()
    else
        button:Hide()
    end
end

local function CreateButton()
    if button or not Minimap then return end

    button = CreateFrame("Button", "ATTMinimapButton", Minimap)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetMovable(true)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    -- Same construction as LibDBIcon-1.0, which is what BigAuras/sArena use:
    -- a 53x53 tracking-border overlay around a cropped 20x20 icon.
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture(ICON)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    icon:SetPoint("TOPLEFT", 7, -5)
    button.icon = icon

    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            SetShown(false)
            print("|cff33ff99ATT|r: minimap icon hidden. Use |cffffff00/attminimap|r to show it again.")
        else
            OpenOptions()
        end
    end)

    button:SetScript("OnEnter", function(self)
        local tooltip = _G.GameTooltip
        if not tooltip then return end
        tooltip:SetOwner(self, "ANCHOR_LEFT")
        tooltip:SetText("Ability Team Tracker", 1, 1, 1)
        tooltip:AddLine("Left-click: options", 0.8, 0.8, 0.8)
        tooltip:AddLine("Drag: move", 0.8, 0.8, 0.8)
        tooltip:AddLine("Right-click: hide", 0.8, 0.8, 0.8)
        tooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if _G.GameTooltip then _G.GameTooltip:Hide() end
    end)

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            mx, my = mx / scale, my / scale
            local cx, cy = Minimap:GetCenter()
            if not cx or not cy then return end
            local angle = math.deg(math.atan2(my - cy, mx - cx))
            ATTDB.minimapPos = Clamp(angle, -180, 180)
            UpdatePosition()
        end)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        UpdatePosition()
    end)

    if ATTDB.hideMinimap then
        button:Hide()
    else
        button:Show()
        UpdatePosition()
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    CreateButton()
end)

SLASH_ATTMINIMAP1 = "/attminimap"
SLASH_ATTMINIMAP2 = "/attmm"
SlashCmdList["ATTMINIMAP"] = function()
    if not button then CreateButton() end
    if not button then return end
    SetShown(not button:IsShown())
    print("|cff33ff99ATT|r: minimap icon " .. (button:IsShown() and "shown" or "hidden") .. ".")
end
