-- ForeverCube - core: settings, session state, sounds, slash commands, events.
local ADDON_NAME = ...

ForeverCube = ForeverCube or {}
local FC = ForeverCube
local Cube = FC.Cube

FC.ADDON_NAME = ADDON_NAME or "ForeverCube"
FC.VERSION = "1.0.0"
FC.MIN_SIZE, FC.MAX_SIZE = 2, 10

local L = FC.L

local DEFAULTS = {
    size = 3,
    view = "bird",        -- bird | top | net
    speed = 0.22,         -- seconds per quarter turn
    bookSpeed = 0.22,     -- seconds per quarter turn when the move book plays
    sound = true,
    autoHideCombat = true,
    lockCenter = false,   -- true: middle slices of odd cubes cannot be turned
    captureKeys = true,   -- true: the open window takes the keyboard; false: keys stay with the game
    scale = 1.0,
    point = "CENTER", x = 0, y = 0,
    minimap = { hide = false, angle = 200 },
    best = {},            -- [size] = { time = seconds, moves = n }
}

local function CopyDefaults(src, dst)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

local function Finite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function FC:InitDB()
    ForeverCubeDB = CopyDefaults(DEFAULTS, ForeverCubeDB)
    local db = ForeverCubeDB
    self.db = db
    db.size = math.floor(tonumber(db.size) or 3)
    if db.size < FC.MIN_SIZE or db.size > FC.MAX_SIZE then db.size = 3 end
    if db.view ~= "bird" and db.view ~= "top" and db.view ~= "net" then db.view = "bird" end
    if not Finite(db.speed) then db.speed = DEFAULTS.speed end
    db.speed = math.max(0.05, math.min(0.6, db.speed))
    if not Finite(db.bookSpeed) then db.bookSpeed = DEFAULTS.bookSpeed end
    db.bookSpeed = math.max(0.03, math.min(0.6, db.bookSpeed))
    if not Finite(db.scale) then db.scale = 1 end
    db.scale = math.max(0.6, math.min(1.6, db.scale))
    if not Finite(db.minimap.angle) then db.minimap.angle = DEFAULTS.minimap.angle end
    -- window position: only known anchors and sane offsets reach SetPoint
    local anchors = { CENTER = true, TOP = true, BOTTOM = true, LEFT = true, RIGHT = true,
        TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
    if not anchors[db.point] then db.point = "CENTER" end
    if not Finite(db.x) or math.abs(db.x) > 5000 then db.x = 0 end
    if not Finite(db.y) or math.abs(db.y) > 5000 then db.y = 0 end
    -- best times: drop anything that is not a plausible record
    if type(db.best) ~= "table" then db.best = {} end
    for n, b in pairs(db.best) do
        local ok = type(n) == "number" and n >= FC.MIN_SIZE and n <= FC.MAX_SIZE and type(b) == "table"
            and Finite(b.time) and b.time > 0 and b.time < 3600000
            and (b.moves == nil or (Finite(b.moves) and b.moves >= 0 and b.moves < 1e7))
        if not ok then db.best[n] = nil end
    end
    -- key bindings: plain key names only (no colour codes or other escapes)
    if db.keys ~= nil and type(db.keys) ~= "table" then db.keys = nil end
    if db.keys then
        for id, key in pairs(db.keys) do
            if type(id) ~= "string" or type(key) ~= "string" or #key > 20 or key:find("[%c|%s]") then
                db.keys[id] = nil
            end
        end
    end
    if db.social ~= nil and type(db.social) ~= "table" then db.social = nil end
end

---------------------------------------------------------------- output
function FC:Print(msg)
    local text = "|cffffd100ForeverCube|r: " .. tostring(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(text)
    else
        print(text)
    end
end

-- Only sounds shipped with the game client are used. Played on the Master
-- channel so they are heard even when the effects channel is muted.
-- { SOUNDKIT name, numeric sound kit id as fallback }
local SOUNDS = {
    open = { "IG_MAINMENU_OPEN", 850 }, close = { "IG_MAINMENU_CLOSE", 851 },
    turn = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 }, click = { "IG_MAINMENU_OPTION", 852 },
    solved = { "LEVEL_UP", 888 }, new = { "IG_ABILITY_PAGE_TURN", 836 },
}
function FC:Sound(kind)
    if not self.db or not self.db.sound or not PlaySound then return end
    if kind == "turn" and GetTime then
        local now = GetTime()
        if self._lastTurnSound and now - self._lastTurnSound < 0.06 then return end
        self._lastTurnSound = now
    end
    local def = SOUNDS[kind]
    if not def then return end
    local kit = (SOUNDKIT and SOUNDKIT[def[1]]) or def[2]
    local ok = pcall(PlaySound, kit, "Master")
    if not ok then pcall(PlaySound, kit) end
end

---------------------------------------------------------------- session state
-- One cube per size, kept only for this session (reset on /reload).
FC.session = {}

function FC:Now()
    return (GetTime and GetTime()) or os.clock()
end

function FC:NewSession(n)
    local cube = Cube.New(n)
    Cube.Scramble(cube)
    local s = { cube = cube, started = nil, elapsed = 0, solved = false, assisted = false }
    self.session[n] = s
    return s
end

function FC:GetSession(n)
    n = n or (self.db and self.db.size) or 3
    return self.session[n] or self:NewSession(n)
end

function FC:Current()
    return self:GetSession(self.db.size)
end

function FC:Elapsed(s)
    s = s or self:Current()
    if s.started and not s.solved then
        return s.elapsed + (self:Now() - s.started)
    end
    return s.elapsed
end

-- Every turn of the player goes through here (mouse, keyboard, buttons,
-- tutorial helper). Animation is handled by the renderer.
function FC:PlayerMove(axis, layer, q, source)
    local s = self:Current()
    local cube = s.cube
    if not Cube.IsValidLayer(cube.n, layer) then return false end
    if self:IsLayerLocked(cube.n, layer) then
        self.seq = nil
        if self.Flash then self:Flash(L.CENTER_BLOCKED) end
        return false
    end
    if source ~= "seq" then self.seq = nil end
    if s.solved then
        -- turning a solved cube starts a fresh (unscrambled-by-us) attempt
        s.solved = false
        s.started = nil
        s.elapsed = 0
        s.assisted = true
    end
    if not s.started then s.started = self:Now() end
    Cube.ApplyMove(cube, axis, layer, q, source == "undo")
    if source == "undo" then cube.moves = (cube.moves or 0) + 1 end
    if source == "help" or source == "seq" then s.assisted = true end
    if self.Render then self.Render:StartTurn(axis, layer, q, source == "seq" and self.db.bookSpeed or nil) end
    self:Sound("turn")
    if self.Tutorial then self.Tutorial:OnMove(axis, layer, q) end
    if Cube.IsSolved(cube) then self:OnSolved(s) end
    if self.RefreshUI then self:RefreshUI() end
    return true
end

function FC:IsLayerLocked(n, layer)
    return self.db and self.db.lockCenter and n % 2 == 1 and layer == 0
end

function FC:ToggleCenterLock()
    self.db.lockCenter = not self.db.lockCenter
    if self.RefreshUI then self:RefreshUI() end
end

-- Play a list of {axis, layer, q} turns one after another (move book).
function FC:PlaySequence(moves)
    if not moves or #moves == 0 then return end
    self.seq = {}
    for i = 2, #moves do self.seq[#self.seq + 1] = moves[i] end
    local m = moves[1]
    self:PlayerMove(m[1], m[2], m[3], "seq")
end

function FC:OnTurnFinished()
    local q = self.seq
    if q and #q > 0 then
        local m = table.remove(q, 1)
        if #q == 0 then self.seq = nil end
        self:PlayerMove(m[1], m[2], m[3], "seq")
    end
end

function FC:Undo()
    local s = self:Current()
    local h = s.cube.history
    local last = h[#h]
    if not last then return end
    h[#h] = nil
    local q = (last[3] == 2) and 2 or -last[3]
    self:PlayerMove(last[1], last[2], q, "undo")
end

function FC:OnSolved(s)
    s.elapsed = self:Elapsed(s)
    s.solved = true
    s.started = nil
    local n = s.cube.n
    local record = false
    if not s.assisted and (s.cube.moves or 0) > 0 then
        local best = self.db.best[n]
        if not best or s.elapsed < (best.time or math.huge) then
            self.db.best[n] = { time = s.elapsed, moves = s.cube.moves }
            record = true
            if self.LeaderboardRecordChanged then self:LeaderboardRecordChanged() end
        end
    end
    self:Sound("solved")
    if self.ShowSolved then self:ShowSolved(s, record) end
end

function FC:Scramble()
    local n = self.db.size
    self:NewSession(n)
    self.seq = nil
    if self.Render then self.Render:StopTurn() end
    if self.Tutorial then self.Tutorial:Reset() end
    self:Sound("new")
    if self.RefreshUI then self:RefreshUI(true) end
end

function FC:SetSize(n)
    n = math.floor(tonumber(n) or 0)
    if n < FC.MIN_SIZE or n > FC.MAX_SIZE then
        self:Print(L.USAGE_SIZE)
        return
    end
    self.db.size = n
    self.seq = nil
    if self.Render then self.Render:StopTurn() end
    self:GetSession(n)
    if self.Tutorial then self.Tutorial:Reset() end
    if self.RefreshUI then self:RefreshUI(true) end
end

function FC:SetView(view)
    if view ~= "bird" and view ~= "top" and view ~= "net" then return end
    if view ~= "net" and self.Render and not self.Render.can3D then
        self:Print(L.NO_3D)
        view = "net"
    end
    self.db.view = view
    if self.Render then self.Render:SetView(view) end
    if self.RefreshUI then self:RefreshUI() end
end

function FC:ToggleSound()
    self.db.sound = not self.db.sound
    if self.RefreshUI then self:RefreshUI() end
end

function FC:FormatTime(t)
    t = t or 0
    local m = math.floor(t / 60)
    local sec = t - m * 60
    return string.format("%d:%04.1f", m, sec)
end

---------------------------------------------------------------- window
function FC:Toggle()
    if not self.frame then return end
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self.frame:Show()
    end
end

function FC:SavePosition()
    local f = self.frame
    if not f then return end
    local cx, cy = f:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not cx or not ux then return end
    local scale = f:GetScale() or 1
    self.db.point = "CENTER"
    self.db.x = (cx * scale - ux) / scale
    self.db.y = (cy * scale - uy) / scale
end

function FC:ResetPosition()
    self.db.point, self.db.x, self.db.y = "CENTER", 0, 0
    if self.frame then
        self.frame:ClearAllPoints()
        self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

function FC:SetScale(v)
    v = tonumber(v)
    if not Finite(v) then self:Print(L.USAGE_SCALE) return end
    v = math.max(0.6, math.min(1.6, v))
    self.db.scale = v
    if self.frame then self.frame:SetScale(v) end
end

---------------------------------------------------------------- slash
function FC:HandleSlash(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")
    if cmd == "" or cmd == "toggle" or cmd == "open" then
        self:Toggle()
    elseif cmd == "new" or cmd == "neu" or cmd == "scramble" then
        self:Scramble()
    elseif cmd == "size" or cmd == "groesse" then
        self:SetSize(arg)
    elseif cmd == "view" or cmd == "ansicht" then
        local map = { bird = "bird", vogel = "bird", top = "top", drauf = "top", net = "net", netz = "net" }
        if map[arg] then self:SetView(map[arg]) else self:Print(L.USAGE_VIEW) end
    elseif cmd == "tutorial" then
        local map = { off = "off", aus = "off", beginner = "beginner", anfaenger = "beginner", advanced = "advanced", profi = "advanced", speed = "speed" }
        if map[arg] and self.Tutorial then self.Tutorial:SetMode(map[arg]) else self:Print(L.USAGE_TUTORIAL) end
    elseif cmd == "sound" then
        self:ToggleSound()
        self:Print(L.SOUND .. ": " .. (self.db.sound and L.ON or L.OFF))
    elseif cmd == "keys" or cmd == "tastatur" then
        self:ToggleKeyboardCapture()
        self:Print(L.OPT_CAPTURE .. ": " .. (self.db.captureKeys and L.ON or L.OFF))
    elseif cmd == "options" or cmd == "optionen" or cmd == "config" then
        if self.ToggleOptions then self:ToggleOptions() end
    elseif cmd == "lb" or cmd == "leaderboard" or cmd == "bestenliste" then
        if self.ToggleLeaderboard then self:ToggleLeaderboard() end
    elseif cmd == "minimap" then
        self.db.minimap.hide = not self.db.minimap.hide
        if self.UpdateMinimapButton then self:UpdateMinimapButton() end
    elseif cmd == "scale" then
        self:SetScale(arg)
    elseif cmd == "resetpos" then
        self:ResetPosition()
    else
        for _, line in ipairs(L.HELP) do self:Print(line) end
    end
end

SLASH_FOREVERCUBE1 = "/fcube"
SLASH_FOREVERCUBE2 = "/forevercube"
SlashCmdList.FOREVERCUBE = function(msg) FC:HandleSlash(msg) end

function ForeverCube_OnAddonCompartmentClick()
    FC:Toggle()
end

---------------------------------------------------------------- events
if CreateFrame then
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event, arg1)
        if event == "ADDON_LOADED" and arg1 == FC.ADDON_NAME then
            FC:InitDB()
            if FC.InitKeys then FC:InitKeys() end
            if FC.CreateUI then FC:CreateUI() end
            if FC.CreateMinimapButton then FC:CreateMinimapButton() end
        elseif event == "PLAYER_LOGIN" then
            if FC.CreateMinimapButton then FC:CreateMinimapButton() end
            if FC.UpdateMinimapButton then FC:UpdateMinimapButton() end
        elseif event == "PLAYER_REGEN_DISABLED" then
            if FC.db and FC.db.autoHideCombat and FC.frame and FC.frame:IsShown() then
                FC.hiddenByCombat = true
                FC.frame:Hide()
            end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if FC.hiddenByCombat and FC.frame then
                FC.hiddenByCombat = false
                FC.frame:Show()
            end
        end
    end)
end
