-- GMTeleport v3.4

local RAWID_TO_AREA_ID = {
    -- Eastern Kingdoms
    [16]  = 36,   -- Alterac Mountains
    [17]  = 45,   -- Arathi Highlands
    [18]  = 3,    -- Badlands
    [20]  = 4,    -- Blasted Lands
    [21]  = 85,   -- Tirisfal Glades
    [22]  = 130,  -- Silverpine Forest
    [23]  = 28,   -- Western Plaguelands
    [24]  = 139,  -- Eastern Plaguelands
    [25]  = 267,  -- Hillsbrad Foothills
    [27]  = 47,   -- The Hinterlands
    [28]  = 1,    -- Dun Morogh
    [29]  = 51,   -- Searing Gorge
    [30]  = 46,   -- Burning Steppes
    [31]  = 12,   -- Elwynn Forest
    [33]  = 41,   -- Deadwind Pass
    [35]  = 10,   -- Duskwood
    [36]  = 38,   -- Loch Modan
    [37]  = 44,   -- Redridge Mountains
    [38]  = 33,   -- Stranglethorn Vale
    [39]  = 8,    -- Swamp of Sorrows
    [40]  = 40,   -- Westfall
    [41]  = 11,   -- Wetlands
    [302] = 1519, -- Stormwind City
    [342] = 1537, -- Ironforge
    [383] = 1497, -- Undercity
    -- Kalimdor
    [5]   = 14,   -- Durotar
    [10]  = 215,  -- Mulgore
    [12]  = 17,   -- The Barrens
    [42]  = 141,  -- Teldrassil
    [43]  = 148,  -- Darkshore
    [44]  = 331,  -- Ashenvale
    [62]  = 400,  -- Thousand Needles
    [82]  = 406,  -- Stonetalon Mountains
    [102] = 405,  -- Desolace
    [122] = 357,  -- Feralas
    [142] = 15,   -- Dustwallow Marsh
    [162] = 440,  -- Tanaris
    [182] = 16,   -- Azshara
    [183] = 361,  -- Felwood
    [202] = 490,  -- Un'Goro Crater
    [242] = 493,  -- Moonglade
    [262] = 1377, -- Silithus
    [282] = 618,  -- Winterspring
    [322] = 1637, -- Orgrimmar
    [363] = 1638, -- Thunder Bluff
    [382] = 1657, -- Darnassus
    -- Blood Elf / Draenei zones
    [463] = 3430, -- Eversong Woods
    [464] = 3433, -- Ghostlands
    [465] = 3524, -- Azuremyst Isle
    [472] = 3557, -- The Exodar
    [477] = 3525, -- Bloodmyst Isle
    [481] = 3487, -- Silvermoon City
    [500] = 4080, -- Isle of Quel'Danas
    -- Outland
    [466] = 3483, -- Hellfire Peninsula
    [468] = 3521, -- Zangarmarsh
    [474] = 3520, -- Shadowmoon Valley
    [476] = 3522, -- Blade's Edge Mountains
    [478] = 3518, -- Nagrand
    [479] = 3519, -- Terokkar Forest
    [480] = 3523, -- Netherstorm
    [482] = 3703, -- Shattrath City
    -- Northrend
    [487] = 3537, -- Borean Tundra
    [489] = 65,   -- Dragonblight
    [491] = 394,  -- Grizzly Hills
    [492] = 495,  -- Howling Fjord
    [493] = 210,  -- Icecrown
    [494] = 3711, -- Sholazar Basin
    [496] = 67,   -- The Storm Peaks
    [497] = 66,   -- Zul'Drak
    [502] = 4197, -- Wintergrasp
    [503] = 4298, -- Plaguelands: The Scarlet Enclave
    [505] = 4395, -- Dalaran
    [511] = 2817, -- Crystalsong Forest
}

local SetActive
local teleportBtn, overlay, menuFrame
local active = false

-- ── Debug popup ───────────────────────────────────────────────────────────────

local debugBox

local function ShowDebug(text)
    if not debugBox then
        debugBox = CreateFrame("Frame", "GMTeleportDebugBox", UIParent)
        debugBox:SetSize(480, 90)
        debugBox:SetPoint("CENTER")
        debugBox:SetFrameStrata("DIALOG")
        debugBox:SetBackdrop({
            bgFile   = "Interface/DialogFrame/UI-DialogBox-Background",
            edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        debugBox:SetMovable(true)
        debugBox:EnableMouse(true)
        debugBox:RegisterForDrag("LeftButton")
        debugBox:SetScript("OnDragStart", debugBox.StartMoving)
        debugBox:SetScript("OnDragStop",  debugBox.StopMovingOrSizing)

        local lbl = debugBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("TOPLEFT", debugBox, "TOPLEFT", 16, -14)
        lbl:SetText("GMTeleport Debug  (click box, Ctrl+A, Ctrl+C to copy)")

        local eb = CreateFrame("EditBox", "GMTeleportDebugEB", debugBox)
        eb:SetPoint("TOPLEFT",     debugBox, "TOPLEFT",     16, -30)
        eb:SetPoint("BOTTOMRIGHT", debugBox, "BOTTOMRIGHT", -16, 32)
        eb:SetFontObject(GameFontHighlightSmall)
        eb:SetAutoFocus(false)
        eb:EnableMouse(true)
        eb:SetScript("OnEscapePressed", function() debugBox:Hide() end)
        debugBox.eb = eb

        local closeBtn = CreateFrame("Button", nil, debugBox, "UIPanelButtonTemplate")
        closeBtn:SetSize(60, 20)
        closeBtn:SetPoint("BOTTOM", debugBox, "BOTTOM", 0, 8)
        closeBtn:SetText("Close")
        closeBtn:SetScript("OnClick", function() debugBox:Hide() end)
    end

    debugBox.eb:SetText(text)
    debugBox.eb:HighlightText()
    debugBox:Show()
    debugBox.eb:SetFocus()
end

-- ── Save-position dialog ──────────────────────────────────────────────────────

local saveDialog

local function ShowSaveDialog(cmd, desc)
    if not saveDialog then
        saveDialog = CreateFrame("Frame", "GMTeleportSaveDialog", UIParent)
        saveDialog:SetSize(340, 120)
        saveDialog:SetPoint("CENTER")
        saveDialog:SetFrameStrata("DIALOG")
        saveDialog:SetBackdrop({
            bgFile   = "Interface/DialogFrame/UI-DialogBox-Background",
            edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        saveDialog:SetMovable(true)
        saveDialog:EnableMouse(true)
        saveDialog:RegisterForDrag("LeftButton")
        saveDialog:SetScript("OnDragStart", saveDialog.StartMoving)
        saveDialog:SetScript("OnDragStop",  saveDialog.StopMovingOrSizing)

        local title = saveDialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", saveDialog, "TOPLEFT", 16, -14)
        title:SetText("Save Current Position")

        saveDialog.coordLbl = saveDialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        saveDialog.coordLbl:SetPoint("TOPLEFT", saveDialog, "TOPLEFT", 16, -30)

        local nameLbl = saveDialog:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        nameLbl:SetPoint("TOPLEFT", saveDialog, "TOPLEFT", 16, -52)
        nameLbl:SetText("Name:")

        local eb = CreateFrame("EditBox", "GMTeleportSaveEB", saveDialog)
        eb:SetPoint("TOPLEFT",     saveDialog, "TOPLEFT",     60, -50)
        eb:SetPoint("TOPRIGHT",    saveDialog, "TOPRIGHT",    -16, -50)
        eb:SetHeight(20)
        eb:SetFontObject(GameFontHighlight)
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(40)
        eb:EnableMouse(true)
        saveDialog.eb = eb

        local saveBtn = CreateFrame("Button", nil, saveDialog, "UIPanelButtonTemplate")
        saveBtn:SetSize(80, 22)
        saveBtn:SetPoint("BOTTOMLEFT", saveDialog, "BOTTOMLEFT", 20, 10)
        saveBtn:SetText("Save")
        saveBtn:SetScript("OnClick", function()
            local name = saveDialog.eb:GetText():match("^%s*(.-)%s*$")
            if name == "" then return end
            GMTeleportDB.favorites[name] = saveDialog.pendingCmd
            print(string.format("|cff00ff00GMTeleport:|r Saved '%s'.", name))
            saveDialog:Hide()
        end)

        local cancelBtn = CreateFrame("Button", nil, saveDialog, "UIPanelButtonTemplate")
        cancelBtn:SetSize(80, 22)
        cancelBtn:SetPoint("BOTTOMRIGHT", saveDialog, "BOTTOMRIGHT", -20, 10)
        cancelBtn:SetText("Cancel")
        cancelBtn:SetScript("OnClick", function() saveDialog:Hide() end)

        eb:SetScript("OnEnterPressed", function() saveBtn:Click() end)
        eb:SetScript("OnEscapePressed", function() saveDialog:Hide() end)
    end

    saveDialog.pendingCmd = cmd
    saveDialog.coordLbl:SetText("|cffaaaaaa" .. desc .. "|r")
    saveDialog.eb:SetText("")
    saveDialog:Show()
    saveDialog.eb:SetFocus()
end

-- ── Party summon ──────────────────────────────────────────────────────────────

local function SummonParty()
    local size = GetNumPartyMembers()
    if size == 0 then return end
    local timer   = CreateFrame("Frame")
    local idx     = 1
    local elapsed = 0
    timer:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed >= (1.5 * idx) then
            local name = UnitName("party" .. idx)
            if name then SendChatMessage(".summon " .. name, "SAY") end
            idx = idx + 1
            if idx > size then self:SetScript("OnUpdate", nil) end
        end
    end)
end

-- ── Quick-teleport submenus ───────────────────────────────────────────────────

local function TeleItem(label, name)
    return {
        text         = label,
        notCheckable = true,
        func         = function()
            CloseDropDownMenus()
            SetActive(false)
            SendChatMessage(".teleport " .. name, "SAY")
        end,
    }
end

local CITIES_MENU = {
    { text = "Capital Cities", isTitle = true, notCheckable = true },
    TeleItem("Stormwind",     "Stormwind"),
    TeleItem("Ironforge",     "Ironforge"),
    TeleItem("Darnassus",     "Darnassus"),
    TeleItem("The Exodar",    "TheExodar"),
    TeleItem("Orgrimmar",     "Orgrimmar"),
    TeleItem("Thunder Bluff", "ThunderBluff"),
    TeleItem("Undercity",     "Undercity"),
    TeleItem("Silvermoon",    "SilvermoonCity"),
    TeleItem("Shattrath",     "Shattrath"),
    TeleItem("Dalaran",       "Dalaran"),
    { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end },
}

local CLASSIC_TBC_MENU = {
    { text = "Classic / TBC", isTitle = true, notCheckable = true },
    TeleItem("The Deadmines",     "TheDeadmines"),
    TeleItem("Wailing Caverns",   "WailingCaverns"),
    TeleItem("Shadowfang Keep",   "ShadowFangKeep"),
    TeleItem("Gnomeregan",        "Gnomeregan"),
    TeleItem("Scarlet Monastery", "ScarletMonastery"),
    TeleItem("Uldaman",           "Uldaman"),
    TeleItem("Zul'Farrak",        "ZulFarrak"),
    TeleItem("Blackrock Depths",  "BlackrockDepths"),
    TeleItem("Scholomance",       "Scholomance"),
    TeleItem("Stratholme",        "Stratholme"),
    TeleItem("Karazhan",          "Karazhan"),
    TeleItem("Hellfire Ramparts", "HellfireRamparts"),
    TeleItem("Auchenai Crypts",   "AuchenaiCrypts"),
    TeleItem("Mana-Tombs",        "ManaTombs"),
    TeleItem("Shadow Labyrinth",  "ShadowLabyrinth"),
    TeleItem("Zul'Aman",          "ZulAman"),
    TeleItem("Black Temple",      "BlackTemple"),
    TeleItem("Sunwell Plateau",   "SunwellPlateau"),
    { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end },
}

local WOTLK_MENU = {
    { text = "WotLK Dungeons & Raids", isTitle = true, notCheckable = true },
    TeleItem("Utgarde Keep",          "UtgardeKeep"),
    TeleItem("Utgarde Pinnacle",      "UtgardePinnacle"),
    TeleItem("The Nexus",             "TheNexus"),
    TeleItem("Azjol-Nerub",           "AzjolNerub"),
    TeleItem("Drak'Tharon Keep",      "DrakTharonKeep"),
    TeleItem("Gundrak",               "Gundrak"),
    TeleItem("Violet Hold",           "TheVioletHold"),
    TeleItem("Trial of the Champion", "TrialOfTheChampion"),
    TeleItem("The Frozen Halls",      "TheFrozenHalls"),
    TeleItem("Naxxramas",             "Naxxramas"),
    TeleItem("Vault of Archavon",     "VaultOfArchavon"),
    TeleItem("Ulduar",                "Ulduar"),
    TeleItem("Icecrown Citadel",      "IcecrownCitadelRaid"),
    TeleItem("Chamber of Aspects",    "ChamberOfAspects"),
    { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end },
}

local function BuildFavoritesMenu()
    local favs = GMTeleportDB and GMTeleportDB.favorites or {}

    local names = {}
    for name in pairs(favs) do table.insert(names, name) end
    table.sort(names)

    local menu = { { text = "Favorites", isTitle = true, notCheckable = true } }

    if #names == 0 then
        table.insert(menu, {
            text = "|cff888888No favorites saved|r",
            notCheckable = true,
            func = function() end,
        })
    else
        for _, name in ipairs(names) do
            local pos = favs[name]
            local cmd = pos.cmd or pos  -- support both old {cmd=} and plain string
            table.insert(menu, {
                text         = name,
                notCheckable = true,
                func         = function()
                    CloseDropDownMenus()
                    SetActive(false)
                    SendChatMessage(cmd, "SAY")
                end,
            })
        end

        local removeMenu = { { text = "Remove Favorite", isTitle = true, notCheckable = true } }
        for _, name in ipairs(names) do
            local n = name
            table.insert(removeMenu, {
                text         = n,
                notCheckable = true,
                func         = function()
                    CloseDropDownMenus()
                    GMTeleportDB.favorites[n] = nil
                    print("|cff00ff00GMTeleport:|r Removed '" .. n .. "' from favorites.")
                end,
            })
        end
        table.insert(removeMenu, { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end })

        table.insert(menu, {
            text         = "Remove...",
            notCheckable = true,
            hasArrow     = true,
            menuList     = removeMenu,
        })
    end

    table.insert(menu, { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end })
    return menu
end

-- ── Map click handler ─────────────────────────────────────────────────────────

local function OnMapClick()
    local rawID = GetCurrentMapAreaID()

    if rawID == 0 then
        print("|cffff6600GMTeleport:|r Zoom into a specific zone first (continent view not supported).")
        SetActive(false)
        return
    end

    local areaID = RAWID_TO_AREA_ID[rawID]
    if not areaID then
        local zoneName = GetMapInfo() or "?"
        print(string.format("|cffff6600GMTeleport:|r Unknown zone '%s' (rawID=%d) — run /gmtpdebug.", zoneName, rawID))
        SetActive(false)
        return
    end

    local mf    = WorldMapDetailFrame
    local scale = mf:GetEffectiveScale()
    local cX, cY = GetCursorPosition()
    local relX  = (cX / scale - mf:GetLeft()) / mf:GetWidth()
    local relY  = (mf:GetTop() - cY / scale)  / mf:GetHeight()

    if relX < 0 or relX > 1 or relY < 0 or relY > 1 then return end

    local cmd = string.format(".go zonexy %.4f %.4f %d", relX * 100, relY * 100, areaID)

    local menuList = {
        {
            text         = string.format("Teleport (%.1f%%, %.1f%%)", relX * 100, relY * 100),
            isTitle      = true,
            notCheckable = true,
        },
        {
            text         = "Teleport Self",
            notCheckable = true,
            func         = function()
                CloseDropDownMenus()
                SetActive(false)
                SendChatMessage(cmd, "SAY")
            end,
        },
        {
            text         = "Teleport Self + Party",
            notCheckable = true,
            func         = function()
                CloseDropDownMenus()
                SetActive(false)
                SendChatMessage(cmd, "SAY")
                SummonParty()
            end,
        },
        { text = "Cities",                 notCheckable = true, hasArrow = true, menuList = CITIES_MENU },
        { text = "Classic / TBC Dungeons", notCheckable = true, hasArrow = true, menuList = CLASSIC_TBC_MENU },
        { text = "WotLK Dungeons & Raids", notCheckable = true, hasArrow = true, menuList = WOTLK_MENU },
        { text = "Favorites",              notCheckable = true, hasArrow = true, menuList = BuildFavoritesMenu() },
        { text = "Cancel",                 notCheckable = true, func = function() CloseDropDownMenus() end },
    }
    EasyMenu(menuList, menuFrame, "cursor", 0, 0, "MENU")
end

-- ── SetActive ─────────────────────────────────────────────────────────────────

SetActive = function(enabled)
    active = enabled
    if enabled then
        overlay:Show()
        teleportBtn:SetText("|cffff4444Cancel|r")
        SetCursor("CAST_CURSOR")
    else
        overlay:Hide()
        teleportBtn:SetText("Teleport Here")
        ResetCursor()
    end
end

-- ── Init ──────────────────────────────────────────────────────────────────────

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function()
    GMTeleportDB = GMTeleportDB or {}
    GMTeleportDB.favorites = GMTeleportDB.favorites or {}

    menuFrame = CreateFrame("Frame", "GMTeleportMenuFrame", UIParent, "UIDropDownMenuTemplate")

    overlay = CreateFrame("Button", "GMTeleportOverlay", WorldMapDetailFrame)
    overlay:SetAllPoints(WorldMapDetailFrame)
    overlay:RegisterForClicks("LeftButtonUp")
    overlay:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 10)
    overlay:SetHighlightTexture("")
    overlay:Hide()
    overlay:SetScript("OnClick", OnMapClick)

    -- Teleport Here button
    teleportBtn = CreateFrame("Button", "GMTeleportBtn", WorldMapFrame, "UIPanelButtonTemplate")
    teleportBtn:SetSize(110, 22)
    teleportBtn:SetText("Teleport Here")
    teleportBtn:SetPoint("BOTTOMLEFT", WorldMapFrame, "BOTTOMLEFT", 8, 8)
    teleportBtn:SetScript("OnClick", function()
        SetActive(not active)
    end)

    -- Quick TP button
    local quickBtn = CreateFrame("Button", "GMTeleportQuickBtn", WorldMapFrame, "UIPanelButtonTemplate")
    quickBtn:SetSize(72, 22)
    quickBtn:SetText("Quick TP")
    quickBtn:SetPoint("BOTTOMLEFT", teleportBtn, "BOTTOMRIGHT", 4, 0)
    quickBtn:SetScript("OnClick", function()
        local quickMenu = {
            { text = "Quick Teleport", isTitle = true, notCheckable = true },
            { text = "Cities",                 notCheckable = true, hasArrow = true, menuList = CITIES_MENU },
            { text = "Classic / TBC Dungeons", notCheckable = true, hasArrow = true, menuList = CLASSIC_TBC_MENU },
            { text = "WotLK Dungeons & Raids", notCheckable = true, hasArrow = true, menuList = WOTLK_MENU },
            { text = "Favorites",              notCheckable = true, hasArrow = true, menuList = BuildFavoritesMenu() },
            { text = "Cancel", notCheckable = true, func = function() CloseDropDownMenus() end },
        }
        EasyMenu(quickMenu, menuFrame, "cursor", 0, 0, "MENU")
    end)

    -- Save Position button
    local savePosBtn = CreateFrame("Button", "GMTeleportSaveBtn", WorldMapFrame, "UIPanelButtonTemplate")
    savePosBtn:SetSize(72, 22)
    savePosBtn:SetText("Save Pos")
    savePosBtn:SetPoint("BOTTOMLEFT", quickBtn, "BOTTOMRIGHT", 4, 0)
    savePosBtn:SetScript("OnClick", function()
        -- Zoom map to player's current zone to get their position
        SetMapToCurrentZone()
        local rawID  = GetCurrentMapAreaID()
        local areaID = RAWID_TO_AREA_ID[rawID]
        local px, py = GetPlayerMapPosition("player")

        if not areaID then
            print(string.format("|cffff6600GMTeleport:|r Your zone (rawID=%d) is not in the lookup table.", rawID))
            return
        end
        if not px or px == 0 then
            print("|cffff6600GMTeleport:|r Cannot read your position — try again while in the open world.")
            return
        end

        local zoneName = GetMapInfo() or "Unknown"
        local cmd      = string.format(".go zonexy %.4f %.4f %d", px * 100, py * 100, areaID)
        local desc     = string.format("%s  (%.1f%%, %.1f%%)", zoneName, px * 100, py * 100)
        ShowSaveDialog(cmd, desc)
    end)

    WorldMapFrame:HookScript("OnHide", function()
        if active then SetActive(false) end
    end)

    print("|cff00ff00GMTeleport|r loaded.")
end)

-- ── Slash commands ────────────────────────────────────────────────────────────

SLASH_GMTP1 = "/gmtp"
SlashCmdList["GMTP"] = function()
    print("|cff00ff00GMTeleport:|r Open the world map — 'Teleport Here' to click a spot, 'Quick TP' for cities/dungeons, 'Save Pos' to bookmark your location.")
end

SLASH_GMTPDEBUG1 = "/gmtpdebug"
SlashCmdList["GMTPDEBUG"] = function()
    local rawID    = GetCurrentMapAreaID()
    local areaID   = RAWID_TO_AREA_ID[rawID]
    local zoneName = GetMapInfo()
    ShowDebug(string.format(
        "zone='%s'  rawID=%d  areaID=%s  continent=%d",
        zoneName or "nil",
        rawID,
        areaID and tostring(areaID) or "NOT IN TABLE",
        GetCurrentMapContinent()))
end
