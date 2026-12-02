-- Default settings
local defaults = {
    scale = 1.0,
    locked = false,
}

local MAX_WIDTH = 135
local MAX_HEIGHT = 44
local BASE_FONT = 20
local MIN_SCALE = 0.8 -- ~108 x 35
local MAX_SCALE = 1.5 -- ~202 x 66

-- Main widget frame
local frame = CreateFrame("Frame", "MountedSpeedFrame", UIParent)
frame:SetSize(MAX_WIDTH, MAX_HEIGHT)
frame:SetPoint("CENTER", 0, -150)

-- Dark translucent background + thicker bright gold Blizzard border
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 }
})
frame:SetBackdropColor(0, 0, 0, 0.85)
frame:SetBackdropBorderColor(1, 0.82, 0, 1)

-- Dragging setup
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")

-- Inner border box around the mount icon
local iconBox = CreateFrame("Frame", nil, frame)
iconBox:SetSize(28, 28)
iconBox:SetPoint("LEFT", frame, "LEFT", 9, 0)
iconBox:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
})
iconBox:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)

-- Golden Gryphon mount icon
local icon = iconBox:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", 2, -2)
icon:SetPoint("BOTTOMRIGHT", -2, 2)
icon:SetTexture("Interface\\Icons\\Ability_Mount_GoldenGryphon")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

-- Large outlined speed text (centered between icon and right edge)
local speedText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
speedText:SetPoint("LEFT", iconBox, "RIGHT", 2, 0)
speedText:SetPoint("RIGHT", frame, "RIGHT", -9, 0)
speedText:SetJustifyH("CENTER")
speedText:SetJustifyV("MIDDLE")
speedText:SetFont("Fonts\\FRIZQT__.TTF", BASE_FONT, "OUTLINE")

-- Bottom-right corner resize handle (visible only when unlocked)
local resizeBtn = CreateFrame("Button", nil, frame)
resizeBtn:SetSize(14, 14)
resizeBtn:SetFrameLevel(frame:GetFrameLevel() + 1)
resizeBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
resizeBtn:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeBtn:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeBtn:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

local function SaveTopLeftPosition()
    local scale = frame:GetScale()
    local left = frame:GetLeft()
    local top = frame:GetTop()
    if left and top then
        MountedSpeedDB.left = left * scale
        MountedSpeedDB.top = top * scale
    end
end

local function RestoreTopLeftPosition()
    if MountedSpeedDB.left and MountedSpeedDB.top then
        local scale = frame:GetScale()
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", MountedSpeedDB.left / scale, MountedSpeedDB.top / scale)
    end
end

local function UpdateLockState()
    if MountedSpeedDB.locked then
        resizeBtn:Hide()
    else
        resizeBtn:Show()
    end
end

-- Drag main box to move anywhere on screen
frame:SetScript("OnDragStart", function(self)
    if not MountedSpeedDB.locked then
        self:StartMoving()
    end
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SaveTopLeftPosition()
    RestoreTopLeftPosition()
end)

-- Smooth corner scaling between 0.8 and 1.5
local startX, startScale, anchorLeft, anchorTop
resizeBtn:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and not MountedSpeedDB.locked then
        frame.isResizing = true
        startX = GetCursorPosition()
        startScale = frame:GetScale()
        anchorLeft = frame:GetLeft() * startScale
        anchorTop = frame:GetTop() * startScale

        self:SetScript("OnUpdate", function()
            local currX = GetCursorPosition()
            local uiScale = UIParent:GetEffectiveScale()
            local delta = (currX - startX) / uiScale
            local newScale = startScale + (delta / MAX_WIDTH)
            newScale = math.max(MIN_SCALE, math.min(MAX_SCALE, newScale))

            frame:SetScale(newScale)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", anchorLeft / newScale, anchorTop / newScale)
            MountedSpeedDB.scale = newScale
            MountedSpeedDB.left = anchorLeft
            MountedSpeedDB.top = anchorTop
        end)
    end
end)

resizeBtn:SetScript("OnMouseUp", function(self)
    if frame.isResizing then
        frame.isResizing = false
        self:SetScript("OnUpdate", nil)
        SaveTopLeftPosition()
    end
end)

-- Initialize SavedVariables on login
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "MountedSpeed" then
        MountedSpeedDB = MountedSpeedDB or {}
        for k, v in pairs(defaults) do
            if MountedSpeedDB[k] == nil then
                MountedSpeedDB[k] = v
            end
        end
        local savedScale = math.max(MIN_SCALE, math.min(MAX_SCALE, MountedSpeedDB.scale or 1.0))
        MountedSpeedDB.scale = savedScale
        frame:SetScale(savedScale)
        RestoreTopLeftPosition()
        UpdateLockState()
    end
end)

-- Hover tooltip
frame:SetScript("OnEnter", function(self)
    local speed = GetUnitSpeed("player")
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("|cffffd100MountedSpeed|r")
    GameTooltip:AddLine(string.format("Speed: %.1f yds/sec", speed), 1, 1, 1)
    if MountedSpeedDB.locked then
        GameTooltip:AddLine("Status: Locked (/ms unlock)", 0.7, 0.7, 0.7)
    else
        GameTooltip:AddLine("Drag box: Move  |  Drag corner: Resize", 0.2, 1, 0.2)
        GameTooltip:AddLine("Type /ms lock when finished", 0.7, 0.7, 0.7)
    end
    GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- Update speed and color every frame
frame:SetScript("OnUpdate", function(self, elapsed)
    local speed = GetUnitSpeed("player")
    local percent = math.floor((speed / 7) * 100 + 0.5)

    if percent == 0 then
        speedText:SetTextColor(0.6, 0.6, 0.6)      -- Gray when stopped
    elseif percent <= 100 then
        speedText:SetTextColor(1, 1, 1)            -- White when running
    elseif percent <= 200 then
        speedText:SetTextColor(0.2, 1, 0.2)        -- Green on ground mounts
    else
        speedText:SetTextColor(1, 0.82, 0)         -- Bright gold when flying
    end

    speedText:SetText(percent .. "%")
end)

-- Slash commands (/ms or /mountedspeed)
SLASH_MOUNTEDSPEED1 = "/ms"
SLASH_MOUNTEDSPEED2 = "/mountedspeed"
SlashCmdList["MOUNTEDSPEED"] = function(msg)
    msg = string.lower(string.trim(msg or ""))

    if msg == "lock" then
        MountedSpeedDB.locked = true
        UpdateLockState()
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100MountedSpeed:|r Frame locked.")
    elseif msg == "unlock" then
        MountedSpeedDB.locked = false
        UpdateLockState()
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100MountedSpeed:|r Frame unlocked. Drag box to move, drag corner to resize.")
    elseif msg == "reset" then
        MountedSpeedDB.scale = defaults.scale
        MountedSpeedDB.locked = defaults.locked
        MountedSpeedDB.left = nil
        MountedSpeedDB.top = nil
        frame:SetScale(defaults.scale)
        UpdateLockState()
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", 0, -150)
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100MountedSpeed:|r Position and size reset.")
    elseif msg == "toggle" or msg == "hide" or msg == "show" then
        if frame:IsShown() then
            frame:Hide()
        else
            frame:Show()
        end
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100MountedSpeed commands:|r /ms lock, /ms unlock, /ms reset, /ms toggle")
    end
end
