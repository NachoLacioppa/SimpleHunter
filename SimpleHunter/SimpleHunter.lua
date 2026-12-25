-- SIMPLEHUNTER - WOW FOREVER (INTERFACE 16001)

------------------------------------------------------------------------------
-- CONFIGURATION
local ADDON_NAME = "SimpleHunter"
local LOW_AMMO_THRESHOLD = 400
local UPDATE_INTERVAL = 0.5
local TARGET_UPDATE_INTERVAL = 0.1

------------------------------------------------------------------------------
-- STATE COLORS AND LABELS
local ZONE_COLORS = {
    ranged = { 0, 1, 0 },
    deadzone = { 1, 0, 0 },
    melee = { 0.4, 0.8, 1 },
    out = { 0.6, 0.6, 0.6 },
    unknown = { 1, 1, 1 },
}
local ZONE_LABELS = {
    ranged = "ON RANGED",
    deadzone = "DEADZONE",
    melee = "MELEE",
    out = "OUT OF RANGE",
}

------------------------------------------------------------------------------
-- RANGE CHECKS
local SPELL_AUTOSHOT = 75
local AUTOSHOT_MIN_RANGE = 8
local AUTOSHOT_MAX_RANGE = 35
local SWING_MAIN_HAND = 0
local INTERACT_FOLLOW = 4
local INTERACT_FOLLOW_RANGE = 28

-- ITEMS WITH A KNOWN RANGE. THE PLAYER DOES NOT NEED TO OWN THEM.
-- THE FIRST ENTRY IS ALSO USED AS THE MELEE CHECK.
local ITEM_RANGES = {
    { yards = 5, items = { 8149, 15826, 17117, 22432 } },
    { yards = 10, items = { 9606, 9618, 17626 } },
    { yards = 15, items = { 4559 } },
    { yards = 20, items = { 10645, 4388, 13892 } },
    { yards = 25, items = { 13289 } },
    { yards = 30, items = { 835, 7734, 1404 } },
    { yards = 35, items = { 18904, 1399 } },
    { yards = 40, items = { 4945, 8348 } },
}

------------------------------------------------------------------------------
-- CHAT MESSAGE
local function DebugMessage(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[" .. ADDON_NAME .. "]|r " .. message)
end

------------------------------------------------------------------------------
-- MAIN FRAME
local ammoFrame = CreateFrame("Button", "AmmoCounterFrame", UIParent)
ammoFrame:SetSize(38, 38)
ammoFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
ammoFrame:SetMovable(true)
ammoFrame:EnableMouse(true)
ammoFrame:RegisterForDrag("LeftButton")
ammoFrame:SetClampedToScreen(true)

------------------------------------------------------------------------------
-- ICON
local ammoIcon = ammoFrame:CreateTexture(nil, "ARTWORK")
ammoIcon:SetAllPoints(ammoFrame)
ammoIcon:SetTexture("Interface/Icons/INV_Misc_QuestionMark")

------------------------------------------------------------------------------
-- COUNTER
local ammoCountText = ammoFrame:CreateFontString(nil, "OVERLAY")
ammoCountText:SetFont("Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
ammoCountText:SetPoint("LEFT", ammoFrame, "RIGHT", 6, 0)
ammoCountText:SetText("...")

------------------------------------------------------------------------------
-- TARGET TEXT
local targetText = ammoFrame:CreateFontString(nil, "OVERLAY")
targetText:SetFont("Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
targetText:SetPoint("BOTTOM", ammoFrame, "TOP", 0, 6)
targetText:SetJustifyH("CENTER")
targetText:SetText("")

-- CENTER TARGET TEXT OVER ICON AND COUNTER
local function CenterTargetText()
    local countWidth = ammoCountText:GetStringWidth() or 0
    targetText:ClearAllPoints()
    targetText:SetPoint("BOTTOM", ammoFrame, "TOP", (6 + countWidth) / 2, 6)
end

CenterTargetText()

------------------------------------------------------------------------------
-- ALERT BORDER
local border = {}

-- CREATE BORDER TEXTURE
local function CreateBorderTexture(point, relativePoint, x, y, width, height)
    local texture = ammoFrame:CreateTexture(nil, "OVERLAY")
    texture:SetPoint(point, ammoFrame, relativePoint, x, y)
    texture:SetSize(width, height)
    texture:SetColorTexture(1, 0, 0, 1)
    return texture
end

border.top = CreateBorderTexture("TOPLEFT", "TOPLEFT", 0, 0, 28, 2)
border.bottom = CreateBorderTexture("BOTTOMLEFT", "BOTTOMLEFT", 0, 0, 28, 2)
border.left = CreateBorderTexture("TOPLEFT", "TOPLEFT", 0, 0, 2, 28)
border.right = CreateBorderTexture("TOPRIGHT", "TOPRIGHT", 0, 0, 2, 28)

-- SET BORDER COLOR
local function SetBorderColor(r, g, b)
    for _, texture in pairs(border) do
        texture:SetColorTexture(r, g, b, 1)
    end
end

-- SHOW OR HIDE BORDER
local function ShowBorder(show)
    for _, texture in pairs(border) do
        if show then
            texture:Show()
        else
            texture:Hide()
        end
    end
end

ShowBorder(false)

------------------------------------------------------------------------------
-- SAVED POSITION

-- SAVE FRAME POSITION
local function SavePosition()
    if not AmmoCounterDB then
        AmmoCounterDB = {}
    end

    local point, _, relativePoint, xOfs, yOfs = ammoFrame:GetPoint(1)
    AmmoCounterDB.point = point
    AmmoCounterDB.relativePoint = relativePoint
    AmmoCounterDB.xOfs = xOfs
    AmmoCounterDB.yOfs = yOfs

    DebugMessage("Position saved.")
end

-- RESTORE FRAME POSITION
local function RestorePosition()
    if AmmoCounterDB and AmmoCounterDB.point then
        ammoFrame:ClearAllPoints()
        ammoFrame:SetPoint(
            AmmoCounterDB.point,
            UIParent,
            AmmoCounterDB.relativePoint or AmmoCounterDB.point,
            AmmoCounterDB.xOfs or 0,
            AmmoCounterDB.yOfs or 0
        )
        DebugMessage("Previous position restored.")
    end
end

------------------------------------------------------------------------------
-- MOVE WITH SHIFT + CLICK
ammoFrame:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and IsShiftKeyDown() then
        self:StartMoving()
    end
end)

ammoFrame:SetScript("OnMouseUp", function(self)
    self:StopMovingOrSizing()
    SavePosition()
end)

ammoFrame:SetScript("OnHide", function(self)
    self:StopMovingOrSizing()
end)

------------------------------------------------------------------------------
-- AMMO
local ammoSlotID

-- UPDATE AMMO COUNTER
local function UpdateAmmo()
    if not ammoSlotID then
        if type(GetInventorySlotInfo) ~= "function" then
            ammoCountText:SetText("API unavailable")
            SetBorderColor(1, 0.5, 0)
            ShowBorder(true)
            DebugMessage("ERROR: GetInventorySlotInfo is not available.")
            return
        end

        ammoSlotID = GetInventorySlotInfo("AmmoSlot")
    end

    if not ammoSlotID then
        ammoCountText:SetText("No slot")
        ammoIcon:SetTexture("Interface/Icons/INV_Misc_QuestionMark")
        SetBorderColor(1, 0.5, 0)
        ShowBorder(true)
        DebugMessage("ERROR: AmmoSlot slot not found.")
        return
    end

    local ammoCount = GetInventoryItemCount("player", ammoSlotID)
    local icon = GetInventoryItemTexture("player", ammoSlotID)

    if not icon then
        ammoIcon:SetTexture("Interface/Icons/INV_Misc_QuestionMark")
        ammoCountText:SetText("No ammo")
        ammoCountText:SetTextColor(1, 0.5, 0)
        SetBorderColor(1, 0.5, 0)
        ShowBorder(true)
        return
    end

    ammoCount = tonumber(ammoCount) or 0

    ammoIcon:SetTexture(icon)
    ammoCountText:SetText(tostring(ammoCount))

    if ammoCount < LOW_AMMO_THRESHOLD then
        ammoCountText:SetTextColor(1, 0, 0)
        SetBorderColor(1, 0, 0)
        ShowBorder(true)
    else
        ammoCountText:SetTextColor(1, 1, 1)
        ShowBorder(false)
    end
end

------------------------------------------------------------------------------
-- TARGET RANGE
-- THE EXACT DISTANCE NEEDS THE TARGET POSITION, WHICH THE CLIENT IS ONLY
-- DOCUMENTED TO GIVE FOR GROUP MEMBERS. FOR ANY OTHER TARGET IT ONLY ANSWERS
-- "IS THE TARGET WITHIN N YARDS?", SO THE DISTANCE IS SHOWN AS A BRACKET.

-- CALL A CLIENT CHECK: true, false, OR nil WHEN IT GIVES NO USABLE ANSWER
local function Ask(func, ...)
    if type(func) ~= "function" then
        return nil
    end
    local ok, result = pcall(func, ...)
    if not ok or (type(issecretvalue) == "function" and issecretvalue(result)) then
        return nil
    end
    if result == true or result == 1 then
        return true
    elseif result == false or result == 0 then
        return false
    end
    return nil
end

-- CHECK ITEM RANGE, USING THE FIRST ITEM THAT ANSWERS
local function WithinItemRange(itemIDs)
    local isItemInRange = C_Item and C_Item.IsItemInRange or IsItemInRange
    for _, itemID in ipairs(itemIDs) do
        local result = Ask(isItemInRange, itemID, "target")
        if result ~= nil then
            return result
        end
    end
    return nil
end

-- ITEM CHECKS ONLY ANSWER ONCE THE ITEM DATA IS LOADED
local function LoadRangeItems()
    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, check in ipairs(ITEM_RANGES) do
            for _, itemID in ipairs(check.items) do
                pcall(C_Item.RequestLoadItemDataByID, itemID)
            end
        end
    end
end

-- GET AUTO SHOT MINIMUM AND MAXIMUM RANGE
local function GetAutoShotRange()
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(SPELL_AUTOSHOT)
    local minRange = info and info.minRange or 0
    local maxRange = info and info.maxRange or 0
    return minRange > 0 and minRange or AUTOSHOT_MIN_RANGE, maxRange > 0 and maxRange or AUTOSHOT_MAX_RANGE
end

local lastSwingTime, lastSwingLength

-- CHECK IF THE TARGET CAN BE HIT IN MELEE
local function CanMelee()
    local result = Ask(C_SwingTimer and C_SwingTimer.IsTargetWithinSwingRange, SWING_MAIN_HAND)
    if result == nil then
        result = WithinItemRange(ITEM_RANGES[1].items)
    end
    if result == nil then
        -- LAST RESORT: A MELEE SWING LANDED A MOMENT AGO
        result = lastSwingTime ~= nil and GetTime() - lastSwingTime < lastSwingLength + 0.5
    end
    return result
end

-- GET TARGET RANGE STATE AND DISTANCE BRACKET (nil WHEN UNKNOWN)
local function GetTargetRange()
    if not Ask(UnitCanAttack, "player", "target") or Ask(UnitIsDead, "target") then
        return nil
    end

    local canShoot = Ask(C_Spell and C_Spell.IsSpellInRange, SPELL_AUTOSHOT, "target")
    local isNear = Ask(CheckInteractDistance, "target", INTERACT_FOLLOW)
    local autoShotMin, autoShotMax = GetAutoShotRange()

    local low, high = 0, nil
    local function Within(yards, result)
        if result == true then
            high = math.min(high or yards, yards)
        elseif result == false then
            low = math.max(low, yards)
        end
    end

    for _, check in ipairs(ITEM_RANGES) do
        Within(check.yards, WithinItemRange(check.items))
    end
    Within(INTERACT_FOLLOW_RANGE, isNear)

    local zone
    if canShoot then
        zone = "ranged"
        Within(autoShotMin, false)
        Within(autoShotMax, true)
    elseif canShoot == false and isNear == false then
        zone = "out"
        Within(autoShotMax, false)
    elseif canShoot == false and isNear then
        zone = CanMelee() and "melee" or "deadzone"
        Within(autoShotMin, true)
    end

    -- THE CHECKS DISAGREE: SHOW NO DISTANCE RATHER THAN A WRONG ONE
    if high and low >= high then
        return zone
    end
    return zone, low, high
end

-- GET UNIT POSITION, OR nil WHEN THE CLIENT DOES NOT GIVE IT
local function GetPosition(unit)
    if type(UnitPosition) ~= "function" then
        return nil
    end
    local ok, y, x, _, mapID = pcall(UnitPosition, unit)
    if not ok then
        return nil
    end
    if type(issecretvalue) == "function" and (issecretvalue(y) or issecretvalue(x) or issecretvalue(mapID)) then
        return nil
    end
    if type(y) ~= "number" or type(x) ~= "number" then
        return nil
    end
    return y, x, mapID
end

-- FIND THE GROUP UNIT THAT IS THE CURRENT TARGET
local function GetTargetGroupUnit()
    if not Ask(UnitIsPlayer, "target") then
        return nil
    end
    local isRaid = Ask(IsInRaid)
    local prefix, count = isRaid and "raid" or "party", isRaid and 40 or 4
    for index = 1, count do
        if Ask(UnitIsUnit, prefix .. index, "target") then
            return prefix .. index
        end
    end
    return nil
end

-- GET EXACT DISTANCE IN YARDS, OR nil WHEN A POSITION IS MISSING
local function GetExactDistance()
    local playerY, playerX, playerMap = GetPosition("player")
    if not playerY then
        return nil
    end

    local targetY, targetX, targetMap = GetPosition("target")
    if not targetY then
        local groupUnit = GetTargetGroupUnit()
        if groupUnit then
            targetY, targetX, targetMap = GetPosition(groupUnit)
        end
    end
    if not targetY or targetMap ~= playerMap then
        return nil
    end

    return math.sqrt((targetY - playerY) ^ 2 + (targetX - playerX) ^ 2)
end

-- DISTANCE BRACKET AS TEXT
local function FormatDistance(low, high)
    if high then
        return low .. "-" .. high .. " yd"
    elseif low and low > 0 then
        return low .. "+ yd"
    end
    return nil
end

-- UPDATE TARGET TEXT
local function UpdateTarget()
    if not UnitExists("target") then
        targetText:SetText("")
        return
    end

    CenterTargetText()

    local text = UnitName("target") or "?"
    local zone, low, high = GetTargetRange()
    local exact = GetExactDistance()
    local distance = exact and ("%.1f yd"):format(exact) or FormatDistance(low, high)
    local color = ZONE_COLORS[zone or "unknown"]

    if zone then
        text = text .. "\n" .. ZONE_LABELS[zone]
    end
    if distance then
        text = text .. "\n" .. distance
    end

    targetText:SetTextColor(color[1], color[2], color[3])
    targetText:SetText(text)
end

------------------------------------------------------------------------------
-- AMMO TOOLTIP
ammoFrame:SetScript("OnEnter", function(self)

    if not ammoSlotID then
        ammoSlotID = GetInventorySlotInfo("AmmoSlot")
    end

    if ammoSlotID and GetInventoryItemTexture("player", ammoSlotID) then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetInventoryItem("player", ammoSlotID)
        GameTooltip:Show()
    end
end)

ammoFrame:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

------------------------------------------------------------------------------
-- COMMANDS
SLASH_SIMPLEHUNTER1 = "/SH"
SlashCmdList["SIMPLEHUNTER"] = function(message)
    message = string.lower(message or "")
    message = message:match("^%s*(.-)%s*$")

    if message == "on" then
        ammoFrame:Show()
        UpdateAmmo()
        UpdateTarget()
        DebugMessage("Enabled.")
    elseif message == "off" then
        ammoFrame:Hide()
        DebugMessage("Disabled.")
    elseif message == "reset" then
        AmmoCounterDB = {}
        ammoFrame:ClearAllPoints()
        ammoFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
        SavePosition()
        DebugMessage("Position reset.")
    else
        DebugMessage("Commands: /SH on | /SH off | /SH reset")
    end
end

------------------------------------------------------------------------------
-- EVENTS
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("BAG_UPDATE")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_SWING")

eventFrame:SetScript("OnEvent", function(self, event, arg1, arg2)
    if event == "PLAYER_TARGET_CHANGED" then
        lastSwingTime = nil
        UpdateTarget()
        return
    end

    if event == "PLAYER_SWING" then
        local isSecret = type(issecretvalue) == "function" and (issecretvalue(arg1) or issecretvalue(arg2))
        if not isSecret and arg2 == SWING_MAIN_HAND and type(arg1) == "number" then
            lastSwingTime, lastSwingLength = GetTime(), arg1
        end
        return
    end

    if event == "UNIT_INVENTORY_CHANGED" and arg1 and arg1 ~= "player" then
        return
    end

    UpdateAmmo()
end)

------------------------------------------------------------------------------
-- PERIODIC UPDATE
local elapsed = 0
local targetElapsed = 0
eventFrame:SetScript("OnUpdate", function(self, delta)
    elapsed = elapsed + delta
    if elapsed >= UPDATE_INTERVAL then
        elapsed = 0
        UpdateAmmo()
    end

    targetElapsed = targetElapsed + delta
    if targetElapsed >= TARGET_UPDATE_INTERVAL then
        targetElapsed = 0
        UpdateTarget()
    end
end)

------------------------------------------------------------------------------
-- STARTUP
eventFrame:HookScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        RestorePosition()
        LoadRangeItems()
        UpdateAmmo()
        UpdateTarget()
        DebugMessage("SimpleHunter loaded...")
        DebugMessage("Use SHIFT + left click to move the counter.")
        DebugMessage("Commands: /SH on | /SH off | /SH reset")
    end
end)