-- SIMPLEHUNTER - WOW FOREVER (INTERFACE 16001)

------------------------------------------------------------------------------
-- CONFIGURATION
local ADDON_NAME = "SimpleHunter"
local DEFAULT_LOW_AMMO = 400
local MAX_LOW_AMMO = 2000
local DEFAULT_SCALE = 1
local MIN_SCALE = 0.5
local MAX_SCALE = 2
local DEFAULT_OFFSET_Y = 200
local UPDATE_INTERVAL = 0.5
local TARGET_UPDATE_INTERVAL = 0.1

------------------------------------------------------------------------------
-- LAYOUT
local FONT = "Fonts\\FRIZQT__.TTF"
local ICON_SIZE = 42
local COUNT_STRIP_HEIGHT = 18
local PANEL_WIDTH = 200
local PANEL_GAP = 7
local PADDING = 4
local SEGMENT_HEIGHT = 5
local SEGMENT_GAP = 2

------------------------------------------------------------------------------
-- STATE COLORS AND LABELS
local ZONE_COLORS = {
    ranged = { 0.25, 0.9, 0.35 },
    deadzone = { 1, 0.25, 0.2 },
    melee = { 0.4, 0.8, 1 },
    out = { 0.65, 0.65, 0.65 },
    unknown = { 1, 1, 1 },
}
local ZONE_LABELS = {
    ranged = "ON RANGED",
    deadzone = "DEADZONE",
    melee = "MELEE",
    out = "OUT OF RANGE",
}
-- ZONES IN THE ORDER THEY ARE CROSSED WHEN WALKING AWAY FROM THE TARGET
local ZONE_ORDER = { "melee", "deadzone", "ranged", "out" }
-- CAN THE TARGET BE SEEN TO ATTACK IT?
local SIGHT_LABELS = {
    visible = "IN SIGHT",
    blocked = "NO SIGHT",
    facing = "NOT FACING",
}
local SIGHT_COLORS = {
    visible = { 0.25, 0.9, 0.35 },
    blocked = { 1, 0.35, 0.25 },
    facing = { 1, 0.75, 0.2 },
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
ammoFrame:SetSize(ICON_SIZE, ICON_SIZE)
ammoFrame:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULT_OFFSET_Y)
ammoFrame:SetMovable(true)
ammoFrame:EnableMouse(true)
ammoFrame:RegisterForDrag("LeftButton")
ammoFrame:SetClampedToScreen(true)
-- KEEP ROOM ON SCREEN FOR THE TARGET PANEL AT THE RIGHT OF THE ICON
ammoFrame:SetClampRectInsets(-PADDING, PANEL_GAP + PANEL_WIDTH + PADDING, PADDING, -PADDING)

------------------------------------------------------------------------------
-- BACKGROUND
local background = ammoFrame:CreateTexture(nil, "BACKGROUND")
background:SetColorTexture(0.04, 0.04, 0.05, 0.75)

------------------------------------------------------------------------------
-- ICON
local ammoIcon = ammoFrame:CreateTexture(nil, "ARTWORK")
ammoIcon:SetAllPoints(ammoFrame)
ammoIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
ammoIcon:SetTexture("Interface/Icons/INV_Misc_QuestionMark")

------------------------------------------------------------------------------
-- COUNTER, ON A DARK STRIP SO THE ICON ART DOES NOT SHOW BEHIND THE DIGITS
local countStrip = ammoFrame:CreateTexture(nil, "ARTWORK", nil, 1)
countStrip:SetPoint("BOTTOMLEFT", ammoFrame, "BOTTOMLEFT", 0, 0)
countStrip:SetPoint("BOTTOMRIGHT", ammoFrame, "BOTTOMRIGHT", 0, 0)
countStrip:SetHeight(COUNT_STRIP_HEIGHT)
countStrip:SetColorTexture(0, 0, 0, 1)

local ammoCountText = ammoFrame:CreateFontString(nil, "OVERLAY")
ammoCountText:SetFont(FONT, 15, "OUTLINE")
ammoCountText:SetPoint("BOTTOM", ammoFrame, "BOTTOM", 0, 2)
ammoCountText:SetText("...")

------------------------------------------------------------------------------
-- TARGET PANEL: NAME, STATE AND DISTANCE, ZONE BAR
local targetPanel = CreateFrame("Frame", nil, ammoFrame)
targetPanel:SetSize(PANEL_WIDTH, ICON_SIZE)
targetPanel:SetPoint("LEFT", ammoFrame, "RIGHT", PANEL_GAP, 0)

local nameText = targetPanel:CreateFontString(nil, "OVERLAY")
nameText:SetFont(FONT, 11, "OUTLINE")
nameText:SetPoint("TOPLEFT", targetPanel, "TOPLEFT", 0, 0)
nameText:SetJustifyH("LEFT")
nameText:SetWordWrap(false)
nameText:SetTextColor(0.9, 0.9, 0.9)

local sightText = targetPanel:CreateFontString(nil, "OVERLAY")
sightText:SetFont(FONT, 11, "OUTLINE")
sightText:SetPoint("TOPRIGHT", targetPanel, "TOPRIGHT", 0, 0)

local zoneText = targetPanel:CreateFontString(nil, "OVERLAY")
zoneText:SetFont(FONT, 15, "OUTLINE")
zoneText:SetPoint("BOTTOMLEFT", targetPanel, "BOTTOMLEFT", 0, SEGMENT_HEIGHT + 4)

local distanceText = targetPanel:CreateFontString(nil, "OVERLAY")
distanceText:SetFont(FONT, 13, "OUTLINE")
distanceText:SetPoint("BOTTOMRIGHT", targetPanel, "BOTTOMRIGHT", 0, SEGMENT_HEIGHT + 4)

local zoneSegments = {}
local segmentWidth = (PANEL_WIDTH - SEGMENT_GAP * (#ZONE_ORDER - 1)) / #ZONE_ORDER
for index, zone in ipairs(ZONE_ORDER) do
    local segment = targetPanel:CreateTexture(nil, "ARTWORK")
    segment:SetSize(segmentWidth, SEGMENT_HEIGHT)
    segment:SetPoint("BOTTOMLEFT", targetPanel, "BOTTOMLEFT", (index - 1) * (segmentWidth + SEGMENT_GAP), 0)
    zoneSegments[zone] = segment
end

-- LIGHT THE CURRENT ZONE. THE BAR IS HIDDEN WHEN THERE IS NO STATE.
local function UpdateZoneBar(currentZone)
    for zone, segment in pairs(zoneSegments) do
        local color = ZONE_COLORS[zone]
        if zone == currentZone then
            segment:SetColorTexture(color[1], color[2], color[3], 1)
        else
            segment:SetColorTexture(color[1], color[2], color[3], 0.2)
        end
        if currentZone then
            segment:Show()
        else
            segment:Hide()
        end
    end
end

-- SHOW OR HIDE THE PANEL. THE BACKGROUND SHRINKS TO THE ICON WITHOUT IT.
local function ShowTargetPanel(show)
    background:ClearAllPoints()
    background:SetPoint("TOPLEFT", ammoFrame, "TOPLEFT", -PADDING, PADDING)
    if show then
        background:SetPoint("BOTTOMRIGHT", targetPanel, "BOTTOMRIGHT", PADDING, -PADDING)
        targetPanel:Show()
    else
        background:SetPoint("BOTTOMRIGHT", ammoFrame, "BOTTOMRIGHT", PADDING, -PADDING)
        targetPanel:Hide()
    end
end

ShowTargetPanel(false)

------------------------------------------------------------------------------
-- ALERT BORDER
local border = {}

-- CREATE A BORDER SIDE BETWEEN TWO CORNERS, SO IT FOLLOWS THE ICON SIZE
local function CreateBorderTexture(fromPoint, toPoint, setThickness)
    local texture = ammoFrame:CreateTexture(nil, "OVERLAY")
    texture:SetPoint(fromPoint, ammoFrame, fromPoint, 0, 0)
    texture:SetPoint(toPoint, ammoFrame, toPoint, 0, 0)
    texture[setThickness](texture, 2)
    texture:SetColorTexture(1, 0, 0, 1)
    return texture
end

border.top = CreateBorderTexture("TOPLEFT", "TOPRIGHT", "SetHeight")
border.bottom = CreateBorderTexture("BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight")
border.left = CreateBorderTexture("TOPLEFT", "BOTTOMLEFT", "SetWidth")
border.right = CreateBorderTexture("TOPRIGHT", "BOTTOMRIGHT", "SetWidth")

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

-- STORE FRAME POSITION
local function StorePosition()
    AmmoCounterDB = AmmoCounterDB or {}

    local point, _, relativePoint, xOfs, yOfs = ammoFrame:GetPoint(1)
    AmmoCounterDB.point = point
    AmmoCounterDB.relativePoint = relativePoint
    AmmoCounterDB.xOfs = xOfs
    AmmoCounterDB.yOfs = yOfs
end

-- SAVE FRAME POSITION AND TELL THE PLAYER
local function SavePosition()
    StorePosition()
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

-- MOVE THE FRAME BACK TO ITS DEFAULT PLACE. OTHER SETTINGS ARE KEPT.
local function ResetPosition()
    ammoFrame:ClearAllPoints()
    ammoFrame:SetPoint("CENTER", UIParent, "CENTER", 0, DEFAULT_OFFSET_Y / ammoFrame:GetScale())
    StorePosition()
    DebugMessage("Position reset.")
end

------------------------------------------------------------------------------
-- SAVED SETTINGS
local lowAmmoThreshold = DEFAULT_LOW_AMMO

-- READ A SAVED NUMBER, KEPT WITHIN ITS LIMITS
local function ReadNumber(value, default, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, tonumber(value) or default))
end

-- LOAD SETTINGS. THE SCALE GOES BEFORE THE POSITION, WHOSE OFFSETS DEPEND ON IT.
local function LoadSettings()
    AmmoCounterDB = AmmoCounterDB or {}
    lowAmmoThreshold = ReadNumber(AmmoCounterDB.lowAmmo, DEFAULT_LOW_AMMO, 0, MAX_LOW_AMMO)
    ammoFrame:SetScale(ReadNumber(AmmoCounterDB.scale, DEFAULT_SCALE, MIN_SCALE, MAX_SCALE))
    ammoFrame:SetShown(not AmmoCounterDB.hidden)
end

-- RESIZE THE WHOLE INTERFACE. ANCHOR OFFSETS ARE MEASURED IN THE FRAME'S OWN
-- SCALE, SO THEY ARE CONVERTED TO KEEP THE FRAME WHERE THE PLAYER PUT IT.
local function SetInterfaceScale(scale)
    local ratio = ammoFrame:GetScale() / scale
    local point, relativeTo, relativePoint, xOfs, yOfs = ammoFrame:GetPoint(1)
    ammoFrame:SetScale(scale)
    ammoFrame:ClearAllPoints()
    ammoFrame:SetPoint(point, relativeTo or UIParent, relativePoint, xOfs * ratio, yOfs * ratio)
    StorePosition()
    AmmoCounterDB.scale = scale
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
            ammoCountText:SetText("ERR")
            SetBorderColor(1, 0.5, 0)
            ShowBorder(true)
            DebugMessage("ERROR: GetInventorySlotInfo is not available.")
            return
        end

        ammoSlotID = GetInventorySlotInfo("AmmoSlot")
    end

    if not ammoSlotID then
        ammoCountText:SetText("ERR")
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
        ammoCountText:SetText("0")
        ammoCountText:SetTextColor(1, 0.5, 0)
        SetBorderColor(1, 0.5, 0)
        ShowBorder(true)
        return
    end

    ammoCount = tonumber(ammoCount) or 0

    ammoIcon:SetTexture(icon)
    ammoCountText:SetText(tostring(ammoCount))

    if ammoCount < lowAmmoThreshold then
        ammoCountText:SetTextColor(1, 0.3, 0.25)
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

------------------------------------------------------------------------------
-- LINE OF SIGHT
-- THE CLIENT HAS NO "IS THE TARGET IN SIGHT?" CHECK, SO IT IS WORKED OUT FROM:
-- 1. THE ERROR SHOWN WHEN AN ATTACK FAILS (NO LINE OF SIGHT, WRONG FACING).
-- 2. THE TARGET NAMEPLATE, WHICH THE CLIENT DIMS WHEN SOMETHING BLOCKS THE VIEW.
-- 3. AN AUTO SHOT THAT WAS JUST FIRED, WHICH NEEDS A CLEAR VIEW.
local SIGHT_HOLD = 3
local NAMEPLATE_SETTLE = 0.2

-- ERROR TEXTS IN THE LANGUAGE OF THE CLIENT
local SIGHT_ERRORS = {}
for sight, names in pairs({
    blocked = { "SPELL_FAILED_LINE_OF_SIGHT" },
    facing = { "SPELL_FAILED_UNIT_NOT_INFRONT", "ERR_BADATTACKFACING" },
}) do
    for _, name in ipairs(names) do
        if type(_G[name]) == "string" then
            SIGHT_ERRORS[_G[name]] = sight
        end
    end
end

local attackError, attackErrorTime, lastShotTime
local plateReading, plateReadingTime
-- FALSE AFTER AN ATTACK FAILED FOR LACK OF SIGHT WHILE THE NAMEPLATE LOOKED CLEAR
local isClearPlateTrusted = true

local function ResetSight()
    attackError, attackErrorTime, lastShotTime = nil, nil, nil
    plateReading, plateReadingTime = nil, nil
end

-- READ THE TARGET NAMEPLATE: "visible", "blocked", OR nil WITHOUT A USABLE ANSWER
local function ReadTargetNameplate()
    local dimming = tonumber(GetCVar("nameplateOccludedAlphaMult"))
    if not dimming or dimming > 0.9 then
        return nil
    end
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not plate or plate:IsForbidden() then
        return nil
    end
    local alpha = plate:GetAlpha()
    if type(issecretvalue) == "function" and issecretvalue(alpha) then
        return nil
    end
    local fullAlpha = tonumber(GetCVar("nameplateSelectedAlpha")) or 1
    return alpha < fullAlpha * (1 + dimming) / 2 and "blocked" or "visible"
end

-- NAMEPLATES FADE IN AND OUT, SO A READING COUNTS ONCE IT HAS STAYED THE SAME
local function GetNameplateSight()
    local ok, reading = pcall(ReadTargetNameplate)
    reading = ok and reading or nil
    if reading ~= plateReading then
        plateReading, plateReadingTime = reading, GetTime()
    end
    if not reading or GetTime() - plateReadingTime < NAMEPLATE_SETTLE then
        return nil
    end
    if reading == "blocked" then
        isClearPlateTrusted = true
    elseif not isClearPlateTrusted then
        return nil
    end
    return reading
end

-- GET "visible", "blocked", "facing", OR nil WHEN UNKNOWN
local function GetTargetSight()
    if not Ask(UnitCanAttack, "player", "target") or Ask(UnitIsDead, "target") then
        return nil
    end
    local plateSight = GetNameplateSight()
    local now = GetTime()
    if attackError and now - attackErrorTime < SIGHT_HOLD then
        return attackError
    end
    if plateSight then
        return plateSight
    end
    if lastShotTime and now - lastShotTime < SIGHT_HOLD then
        return "visible"
    end
    return nil
end

-- REMEMBER WHY AN ATTACK FAILED
local function OnAttackError(message)
    if type(issecretvalue) == "function" and issecretvalue(message) then
        return
    end
    local sight = message and SIGHT_ERRORS[message]
    if sight then
        attackError, attackErrorTime, lastShotTime = sight, GetTime(), nil
        if sight == "blocked" and plateReading == "visible" then
            isClearPlateTrusted = false
        end
    end
end

-- AN AUTO SHOT WAS FIRED, SO THE LAST ERROR NO LONGER APPLIES
local function OnPlayerSpell(spellID)
    if type(issecretvalue) == "function" and issecretvalue(spellID) then
        return
    end
    if spellID == SPELL_AUTOSHOT then
        attackError, attackErrorTime, lastShotTime = nil, nil, GetTime()
    end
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

-- FILL AND SHOW THE TARGET PANEL
local function DrawTarget(name, zone, distance, sight)
    local color = ZONE_COLORS[zone or "unknown"]
    nameText:SetText(name)
    zoneText:SetText(zone and ZONE_LABELS[zone] or "")
    zoneText:SetTextColor(color[1], color[2], color[3])
    distanceText:SetText(distance or "")
    sightText:SetText(sight and SIGHT_LABELS[sight] or "")
    if sight then
        sightText:SetTextColor(unpack(SIGHT_COLORS[sight]))
    end
    -- A LONG NAME IS CUT BEFORE IT REACHES THE SIGHT TEXT
    nameText:SetWidth(PANEL_WIDTH - (sight and sightText:GetStringWidth() + 6 or 0))
    UpdateZoneBar(zone)
    ShowTargetPanel(true)
end

local isMenuOpen = false

-- UPDATE TARGET PANEL
local function UpdateTarget()
    if not UnitExists("target") then
        if isMenuOpen then
            -- SAMPLE TARGET, SO THE FULL SIZE CAN BE SEEN WHILE ADJUSTING IT
            DrawTarget("Sample target", "ranged", "20-25 yd", "visible")
        else
            ShowTargetPanel(false)
        end
        return
    end

    local zone, low, high = GetTargetRange()
    local exact = GetExactDistance()
    local distance = exact and ("%.1f yd"):format(exact) or FormatDistance(low, high)
    local sight = GetTargetSight()
    -- NOTHING USEFUL TO SHOW, SUCH AS A FRIENDLY NPC OR A DEAD TARGET
    if not zone and not distance and not sight then
        ShowTargetPanel(false)
        return
    end

    DrawTarget(UnitName("target") or "?", zone, distance, sight)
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
-- SHOW OR HIDE THE ADDON
local function SetAddonShown(show)
    AmmoCounterDB = AmmoCounterDB or {}
    AmmoCounterDB.hidden = not show
    ammoFrame:SetShown(show)
    if show then
        UpdateAmmo()
        UpdateTarget()
    end
    DebugMessage(show and "Enabled." or "Disabled.")
end

------------------------------------------------------------------------------
-- OPTIONS MENU
-- BUILT WITHOUT BLIZZARD TEMPLATES, SO IT DOES NOT DEPEND ON THE CLIENT HAVING THEM
local OPTIONS_WIDTH = 270
local INFO_WIDTH = 290
local MENU_PADDING = 16
local MENU_ACCENT = ZONE_COLORS.ranged

local menu = CreateFrame("Frame", "SimpleHunterOptionsFrame", UIParent)
menu:Hide()
menu:SetSize(OPTIONS_WIDTH + INFO_WIDTH, 236)
menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
menu:SetFrameStrata("DIALOG")
menu:SetClampedToScreen(true)
menu:SetMovable(true)
menu:EnableMouse(true)
menu:RegisterForDrag("LeftButton")
menu:SetScript("OnDragStart", menu.StartMoving)
menu:SetScript("OnDragStop", menu.StopMovingOrSizing)
-- CLOSE WITH ESCAPE
if UISpecialFrames then
    table.insert(UISpecialFrames, "SimpleHunterOptionsFrame")
end

local menuBackground = menu:CreateTexture(nil, "BACKGROUND")
menuBackground:SetAllPoints(menu)
menuBackground:SetColorTexture(0.04, 0.04, 0.05, 0.94)

local menuHeader = menu:CreateTexture(nil, "BORDER")
menuHeader:SetPoint("TOPLEFT", menu, "TOPLEFT", 0, 0)
menuHeader:SetPoint("TOPRIGHT", menu, "TOPRIGHT", 0, 0)
menuHeader:SetHeight(30)
menuHeader:SetColorTexture(1, 1, 1, 0.07)

local function CreateMenuText(parent, size)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(FONT, size, "")
    text:SetTextColor(0.9, 0.9, 0.9)
    return text
end

local menuTitle = CreateMenuText(menu, 14)
menuTitle:SetPoint("LEFT", menuHeader, "LEFT", MENU_PADDING, 0)
menuTitle:SetText(ADDON_NAME)

local function CreateMenuButton(label, width, height, onClick)
    local button = CreateFrame("Button", nil, menu)
    button:SetSize(width, height)
    local fill = button:CreateTexture(nil, "ARTWORK")
    fill:SetAllPoints(button)
    fill:SetColorTexture(1, 1, 1, 0.12)
    local text = CreateMenuText(button, 12)
    text:SetPoint("CENTER", button, "CENTER", 0, 0)
    text:SetText(label)
    button:SetScript("OnEnter", function() fill:SetColorTexture(1, 1, 1, 0.25) end)
    button:SetScript("OnLeave", function() fill:SetColorTexture(1, 1, 1, 0.12) end)
    button:SetScript("OnClick", onClick)
    return button
end

-- LABEL AND VALUE ON TOP, SLIDER BELOW. THE MOUSE WHEEL MOVES ONE STEP.
local function CreateMenuSlider(label, offsetY, minValue, maxValue, step, format, onChange)
    local title = CreateMenuText(menu, 12)
    title:SetPoint("TOPLEFT", menu, "TOPLEFT", MENU_PADDING, offsetY)
    title:SetText(label)
    local valueText = CreateMenuText(menu, 12)
    valueText:SetPoint("TOPRIGHT", menu, "TOPLEFT", OPTIONS_WIDTH - MENU_PADDING, offsetY)

    local slider = CreateFrame("Slider", nil, menu)
    slider:SetSize(OPTIONS_WIDTH - 2 * MENU_PADDING, 18)
    slider:SetPoint("TOPLEFT", menu, "TOPLEFT", MENU_PADDING, offsetY - 17)
    slider:SetOrientation("HORIZONTAL")
    slider:EnableMouse(true)

    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    track:SetHeight(4)
    track:SetColorTexture(1, 1, 1, 0.2)

    local thumb = slider:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(10, 18)
    thumb:SetColorTexture(MENU_ACCENT[1], MENU_ACCENT[2], MENU_ACCENT[3], 1)
    slider:SetThumbTexture(thumb)

    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)

    local current
    slider:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value / step + 0.5) * step
        if value ~= current then
            current = value
            valueText:SetText(format(value))
            onChange(value)
        end
    end)
    slider:EnableMouseWheel(true)
    slider:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(math.max(minValue, math.min(maxValue, current + delta * step)))
    end)

    -- SHOW A VALUE WITHOUT APPLYING IT AGAIN
    function slider:Display(value)
        current = value
        valueText:SetText(format(value))
        self:SetValue(value)
    end
    return slider
end

local closeButton = CreateMenuButton("X", 20, 20, function() menu:Hide() end)
closeButton:SetPoint("RIGHT", menuHeader, "RIGHT", -5, 0)

-- SIZE, HANDLED AS A PERCENTAGE
local scaleSlider = CreateMenuSlider("Interface size", -44, MIN_SCALE * 100, MAX_SCALE * 100, 5, function(value)
    return value .. "%"
end, function(value)
    SetInterfaceScale(value / 100)
end)

local lowAmmoSlider = CreateMenuSlider("Low ammo alert", -96, 0, MAX_LOW_AMMO, 50, function(value)
    return value > 0 and "below " .. value or "Off"
end, function(value)
    AmmoCounterDB = AmmoCounterDB or {}
    AmmoCounterDB.lowAmmo = value
    lowAmmoThreshold = value
    UpdateAmmo()
end)

-- SHOW THE ADDON, SAME AS /SH on AND /SH off
local showCheck = CreateFrame("Button", nil, menu)
showCheck:SetSize(OPTIONS_WIDTH - 2 * MENU_PADDING, 18)
showCheck:SetPoint("TOPLEFT", menu, "TOPLEFT", MENU_PADDING, -150)

local showBox = showCheck:CreateTexture(nil, "ARTWORK")
showBox:SetSize(16, 16)
showBox:SetPoint("LEFT", showCheck, "LEFT", 0, 0)
showBox:SetColorTexture(1, 1, 1, 0.2)

local showMark = showCheck:CreateTexture(nil, "OVERLAY")
showMark:SetSize(10, 10)
showMark:SetPoint("CENTER", showBox, "CENTER", 0, 0)
showMark:SetColorTexture(MENU_ACCENT[1], MENU_ACCENT[2], MENU_ACCENT[3], 1)

local showLabel = CreateMenuText(showCheck, 12)
showLabel:SetPoint("LEFT", showBox, "RIGHT", 8, 0)
showLabel:SetText("Show on screen")

local resetButton = CreateMenuButton("Reset position", OPTIONS_WIDTH - 2 * MENU_PADDING, 24, ResetPosition)
resetButton:SetPoint("BOTTOMLEFT", menu, "BOTTOMLEFT", MENU_PADDING, MENU_PADDING)

------------------------------------------------------------------------------
-- ADDON INFORMATION AND COMMANDS, AT THE RIGHT OF THE OPTIONS
local COMMANDS = {
    { "/SH", "Open or close this menu" },
    { "/SH on", "Show the addon" },
    { "/SH off", "Hide the addon" },
    { "/SH reset", "Reset the position" },
}

local menuDivider = menu:CreateTexture(nil, "BORDER")
menuDivider:SetPoint("TOPLEFT", menu, "TOPLEFT", OPTIONS_WIDTH, -44)
menuDivider:SetPoint("BOTTOMLEFT", menu, "BOTTOMLEFT", OPTIONS_WIDTH, MENU_PADDING)
menuDivider:SetWidth(1)
menuDivider:SetColorTexture(1, 1, 1, 0.12)

local function AddInfoText(text, size, offsetX, offsetY, color)
    local line = CreateMenuText(menu, size)
    line:SetPoint("TOPLEFT", menu, "TOPLEFT", OPTIONS_WIDTH + MENU_PADDING + offsetX, offsetY)
    line:SetText(text)
    if color then
        line:SetTextColor(color[1], color[2], color[3])
    end
end

-- READ A FIELD OF THE .TOC FILE
local function GetAddonInfo(field)
    local getMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    return getMetadata and getMetadata(ADDON_NAME, field) or "?"
end

AddInfoText("About", 12, 0, -44, MENU_ACCENT)
AddInfoText("Ammo counter and target range", 11, 0, -62)
AddInfoText("for Hunters on WoW Forever.", 11, 0, -76)
AddInfoText("Version " .. GetAddonInfo("Version") .. "  -  By " .. GetAddonInfo("Author"), 11, 0, -94, ZONE_COLORS.out)

AddInfoText("Commands", 12, 0, -120, MENU_ACCENT)
for index, command in ipairs(COMMANDS) do
    local offsetY = -122 - index * 16
    AddInfoText(command[1], 11, 0, offsetY)
    AddInfoText(command[2], 11, 80, offsetY, ZONE_COLORS.out)
end
AddInfoText("Shift + left click the icon to move it.", 11, 0, -206)

-- SHOW THE CURRENT SETTINGS IN THE MENU
local function RefreshMenu()
    scaleSlider:Display(math.floor(ammoFrame:GetScale() * 100 + 0.5))
    lowAmmoSlider:Display(lowAmmoThreshold)
    showMark:SetShown(ammoFrame:IsShown())
end

showCheck:SetScript("OnClick", function()
    SetAddonShown(not ammoFrame:IsShown())
    RefreshMenu()
end)

menu:SetScript("OnShow", function()
    isMenuOpen = true
    RefreshMenu()
    UpdateTarget()
end)

menu:SetScript("OnHide", function(self)
    self:StopMovingOrSizing()
    isMenuOpen = false
    UpdateTarget()
end)

------------------------------------------------------------------------------
-- COMMANDS
local COMMANDS_HELP = "Commands: /SH (options) | /SH on | /SH off | /SH reset"

SLASH_SIMPLEHUNTER1 = "/SH"
SlashCmdList["SIMPLEHUNTER"] = function(message)
    message = string.lower(message or "")
    message = message:match("^%s*(.-)%s*$")

    if message == "" then
        menu:SetShown(not menu:IsShown())
    elseif message == "on" or message == "off" then
        SetAddonShown(message == "on")
        RefreshMenu()
    elseif message == "reset" then
        ResetPosition()
    else
        DebugMessage(COMMANDS_HELP)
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
eventFrame:RegisterEvent("UI_ERROR_MESSAGE")
eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_SWING")

eventFrame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "PLAYER_TARGET_CHANGED" then
        lastSwingTime = nil
        ResetSight()
        UpdateTarget()
        return
    end

    if event == "UI_ERROR_MESSAGE" then
        OnAttackError(arg2)
        return
    end

    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        OnPlayerSpell(arg3)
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
        LoadSettings()
        RestorePosition()
        LoadRangeItems()
        UpdateAmmo()
        UpdateTarget()
        DebugMessage("SimpleHunter loaded...")
        DebugMessage("Use SHIFT + left click to move the counter.")
        DebugMessage(COMMANDS_HELP)
        if AmmoCounterDB.hidden then
            DebugMessage("The addon is hidden. Use /SH on to show it.")
        end
    end
end)