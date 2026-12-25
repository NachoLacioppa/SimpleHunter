-- SIMPLEHUNTER - RANGE DIAGNOSTICS (/SH debug)
-- Records what every range check answers for the current target, so the
-- range states can be built on the checks that really work in this client.

local _, ns = ...

------------------------------------------------------------------------------
-- CHECKS TO MEASURE
local SPELLS = {
    { 6603, "Attack" },
    { 2973, "Raptor Strike" },
    { 2974, "Wing Clip" },
    { 1495, "Mongoose Bite" },
    { 75, "Auto Shot" },
    { 3044, "Arcane Shot" },
    { 1978, "Serpent Sting" },
    { 5116, "Concussive Shot" },
    { 19503, "Scatter Shot" },
    { 1130, "Hunter's Mark" },
}

-- ITEMS WITH A KNOWN RANGE, THE PLAYER DOES NOT NEED TO OWN THEM
local ITEMS = {
    { 8149, 5 },
    { 15826, 5 },
    { 17117, 5 },
    { 22432, 5 },
    { 9606, 10 },
    { 17626, 10 },
    { 10645, 20 },
    { 835, 30 },
    { 7734, 30 },
}

local INTERACT = {
    { 3, "duel, 7 yd" },
    { 2, "trade, 8 yd" },
    { 4, "follow, 28 yd" },
}

local MAX_ACTION_SLOT = 120

------------------------------------------------------------------------------
-- SAFE CALLS

-- TURN ANY RESULT INTO TEXT
local function Describe(value)
    if type(issecretvalue) == "function" and issecretvalue(value) then
        return "SECRET"
    end
    if value == true or value == 1 then
        return "YES"
    elseif value == false or value == 0 then
        return "no"
    end
    return tostring(value)
end

-- CALL A CLIENT FUNCTION THAT MAY BE MISSING OR BLOCKED
local function Try(func, ...)
    if type(func) ~= "function" then
        return "missing"
    end
    local ok, result = pcall(func, ...)
    if not ok then
        return "ERROR"
    end
    return Describe(result)
end

------------------------------------------------------------------------------
-- SNAPSHOT
local snapshots = {}

-- ADD THE ACTION BAR BUTTONS THAT HOLD A MEASURED SPELL
local function AddActionBar(add)
    if type(GetActionInfo) ~= "function" then
        add("  GetActionInfo missing")
        return
    end

    local names = {}
    for _, spell in ipairs(SPELLS) do
        names[ns.GetSpellNameByID(spell[1]) or spell[2]] = spell[2]
    end

    local modern = C_ActionBar and C_ActionBar.IsActionInRange
    local found = false
    for slot = 1, MAX_ACTION_SLOT do
        local actionType, id = GetActionInfo(slot)
        local name = actionType == "spell" and id and ns.GetSpellNameByID(id)
        if name and names[name] then
            found = true
            add(("  slot %d %s: new=%s old=%s"):format(
                slot,
                names[name],
                Try(modern, slot, "target"),
                Try(IsActionInRange, slot, "target")
            ))
        end
    end
    if not found then
        add("  none found")
    end
end

-- MEASURE THE CURRENT TARGET
local function TakeSnapshot(label)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = text
    end

    add(("=== #%d %s ==="):format(#snapshots + 1, label ~= "" and label or "(no label)"))
    add(("target: player=%s canAttack=%s dead=%s | inCombat=%s"):format(
        Try(UnitIsPlayer, "target"),
        Try(UnitCanAttack, "player", "target"),
        Try(UnitIsDead, "target"),
        Try(UnitAffectingCombat, "player")
    ))

    local ok, zone = pcall(ns.GetRangeZone, "target")
    add("state shown now: " .. (ok and tostring(zone) or "ERROR"))

    add("spells:")
    local modern = C_Spell and C_Spell.IsSpellInRange
    for _, spell in ipairs(SPELLS) do
        local id, label = spell[1], spell[2]
        local name = ns.GetSpellNameByID(id)
        add(("  %s: id=%s name=%s old=%s"):format(
            label,
            Try(modern, id, "target"),
            name and Try(modern, name, "target") or "no name",
            name and Try(IsSpellInRange, name, "target") or "no name"
        ))
    end

    add("action bars:")
    AddActionBar(add)

    add("items:")
    local itemInRange = C_Item and C_Item.IsItemInRange or IsItemInRange
    for _, item in ipairs(ITEMS) do
        add(("  %d yd (%d): %s"):format(item[2], item[1], Try(itemInRange, item[1], "target")))
    end

    add("interact:")
    for _, check in ipairs(INTERACT) do
        add(("  %s: %s"):format(check[2], Try(CheckInteractDistance, "target", check[1])))
    end

    snapshots[#snapshots + 1] = table.concat(lines, "\n")
end

-- FULL REPORT TEXT
local function BuildReport()
    local version, build, _, interface = GetBuildInfo()
    local header = ("SimpleHunter debug | client %s (%s) interface %s | level %s"):format(
        tostring(version), tostring(build), tostring(interface), tostring(UnitLevel("player"))
    )
    return header .. "\n\n" .. table.concat(snapshots, "\n\n")
end

------------------------------------------------------------------------------
-- COPY WINDOW
local window

local function CreateWindow()
    window = CreateFrame("Frame", "SimpleHunterDebugFrame", UIParent)
    window:SetSize(460, 380)
    window:SetPoint("LEFT", UIParent, "LEFT", 40, 0)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)

    local background = window:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(window)
    background:SetColorTexture(0, 0, 0, 0.85)

    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -10)
    title:SetText("SimpleHunter debug: click the text, Ctrl+A, Ctrl+C")

    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)

    local scroll = CreateFrame("ScrollFrame", "SimpleHunterDebugScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 12, -34)
    scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -32, 12)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject("ChatFontNormal")
    editBox:SetWidth(410)
    editBox:SetScript("OnEscapePressed", editBox.ClearFocus)
    scroll:SetScrollChild(editBox)
    window.editBox = editBox
end

------------------------------------------------------------------------------
-- COMMAND: /SH debug [label] | /SH debug clear
function ns.RunDebug(argument)
    if argument == "clear" then
        snapshots = {}
        if window then
            window:Hide()
        end
        ns.DebugMessage("Debug measurements cleared.")
        return
    end

    if UnitExists("target") then
        TakeSnapshot(argument)
        ns.DebugMessage("Measurement #" .. #snapshots .. " recorded.")
    elseif #snapshots == 0 then
        ns.DebugMessage("Select a target first, then use /SH debug <label>.")
        return
    end

    if not window then
        CreateWindow()
    end
    window.editBox:SetText(BuildReport())
    window:Show()
end

------------------------------------------------------------------------------
-- ITEM RANGE CHECKS ONLY ANSWER ONCE THE ITEM DATA IS LOADED
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    if C_Item and C_Item.RequestLoadItemDataByID then
        for _, item in ipairs(ITEMS) do
            pcall(C_Item.RequestLoadItemDataByID, item[1])
        end
    end
end)
