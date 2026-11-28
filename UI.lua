-- ForeverCube - window, controls, keyboard and mouse input.
local FC = ForeverCube
local Cube, R, T = FC.Cube, FC.Render, FC.Tutorial
local L = FC.L

local W, H = 960, 720
local CANVAS = 600
local PANEL_X = 640
local GOLD = { 1, 0.82, 0 }

---------------------------------------------------------------- helpers
local function BackdropFrame(parent, name)
    return CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
end

local function GoldBackdrop(f, dark)
    if not f.SetBackdrop then return end
    f:SetBackdrop({
        bgFile = dark and "Interface\\DialogFrame\\UI-DialogBox-Background-Dark" or "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
end

local function ThinBackdrop(f, a)
    if not f.SetBackdrop then return end
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0.05, 0.04, 0.03, a or 0.85)
    f:SetBackdropBorderColor(0.75, 0.60, 0.30, 1)
end

local function Text(parent, template, text, point, rel, relPoint, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetPoint(point, rel or parent, relPoint or point, x or 0, y or 0)
    fs:SetText(text or "")
    return fs
end

local function Button(parent, text, w, h, onClick, tooltip)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, h or 22)
    b:SetText(text)
    b:SetScript("OnClick", function(self, mouse)
        FC:Sound("click")
        onClick(self, mouse)
    end)
    if tooltip then
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(type(tooltip) == "function" and tooltip() or tooltip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return b
end

local function Section(parent, title, y, height)
    local f = BackdropFrame(parent)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", PANEL_X, y)
    f:SetSize(W - PANEL_X - 24, height)
    ThinBackdrop(f, 0.6)
    local t = Text(f, "GameFontNormal", title, "TOPLEFT", f, "TOPLEFT", 10, -8)
    t:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    f.title = t
    return f
end

local function Select(button, on)
    if on then button:LockHighlight() else button:UnlockHighlight() end
    local fs = button:GetFontString()
    if fs then
        if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(1, 0.82, 0) end
    end
end

---------------------------------------------------------------- moves from UI
-- view-relative face move, using the selected layer depth
function FC:FaceTurn(viewFace, prime)
    local n = self:Current().cube.n
    local map = R:ViewMap()
    local face = map[viewFace] or viewFace
    local depth = math.min(self.depth or 1, n)
    local axis, layer, q = Cube.FaceMove(n, face, depth, prime and -1 or 1)
    -- a chosen layer depth counts for one turn, then it is the outer layer again
    self.depth = 1
    if axis then self:PlayerMove(axis, layer, q, "key") end
end

function FC:SetDepth(d)
    local n = self:Current().cube.n
    self.depth = math.max(1, math.min(n, d))
    self:RefreshUI()
end

---------------------------------------------------------------- creation
function FC:CreateUI()
    if self.frame then return end
    local f = BackdropFrame(UIParent, "ForeverCubeFrame")
    f:SetSize(W, H)
    f:SetScale(self.db.scale or 1)
    f:SetPoint(self.db.point or "CENTER", UIParent, self.db.point or "CENTER", self.db.x or 0, self.db.y or 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not (InCombatLockdown and InCombatLockdown()) then self:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        FC:SavePosition()
    end)
    GoldBackdrop(f, true)
    f:Hide()
    self.frame = f
    self.depth = 1

    -- title banner
    local header = f:CreateTexture(nil, "ARTWORK")
    header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    header:SetSize(300, 64)
    header:SetPoint("TOP", f, "TOP", 0, 12)
    local title = Text(f, "GameFontNormal", L.TITLE, "TOP", header, "TOP", 0, -14)
    title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    local sub = Text(f, "GameFontHighlightSmall", L.SUBTITLE .. "  v" .. FC.VERSION, "TOPLEFT", f, "TOPLEFT", 24, -18)
    sub:SetWidth(206); sub:SetJustifyH("LEFT")
    sub:SetTextColor(0.75, 0.68, 0.55)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
    local mute = Button(f, L.SOUND_ON, 90, 20, function() FC:ToggleSound() end)
    mute:SetPoint("TOPRIGHT", f, "TOPRIGHT", -40, -14)
    self.muteButton = mute
    local lb = Button(f, L.LEADERBOARD, 100, 20, function() if FC.ToggleLeaderboard then FC:ToggleLeaderboard() end end)
    lb:SetPoint("RIGHT", mute, "LEFT", -4, 0)
    local book = Button(f, L.MOVEBOOK, 90, 20, function() if FC.ToggleMoveBook then FC:ToggleMoveBook() end end)
    book:SetPoint("RIGHT", lb, "LEFT", -4, 0)
    local opt = Button(f, L.OPTIONS, 86, 20, function() if FC.ToggleOptions then FC:ToggleOptions() end end)
    opt:SetPoint("TOPLEFT", f, "TOPLEFT", 236, -14)

    -- canvas
    local holder = BackdropFrame(f)
    holder:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -44)
    holder:SetSize(CANVAS + 8, CANVAS + 8)
    ThinBackdrop(holder, 0.9)
    local canvas = CreateFrame("Frame", nil, holder)
    canvas:SetPoint("TOPLEFT", holder, "TOPLEFT", 4, -4)
    canvas:SetSize(CANVAS, CANVAS)
    if canvas.SetClipsChildren then canvas:SetClipsChildren(true) end
    local glow = canvas:CreateTexture(nil, "BACKGROUND")
    glow:SetAllPoints()
    glow:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background-Dark")
    glow:SetVertexColor(0.55, 0.45, 0.30, 1)
    canvas:EnableMouse(true)
    if canvas.EnableMouseWheel then canvas:EnableMouseWheel(true) end
    self.canvas = canvas
    R:Init(canvas)

    -- solved banner
    local banner = Text(canvas, "GameFontNormalHuge", "", "TOP", canvas, "TOP", 0, -24)
    banner:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    local banner2 = Text(canvas, "GameFontHighlight", "", "TOP", banner, "BOTTOM", 0, -6)
    self.banner, self.banner2 = banner, banner2
    local help = Text(canvas, "GameFontDisableSmall", L.HELP_MOUSE, "BOTTOM", canvas, "BOTTOM", 0, 8)
    help:SetWidth(CANVAS - 20)
    self.helpText = help

    -- status line
    self.statusMoves = Text(f, "GameFontHighlight", "", "TOPLEFT", holder, "BOTTOMLEFT", 6, -10)
    self.statusTime = Text(f, "GameFontHighlight", "", "TOP", holder, "BOTTOM", 0, -10)
    self.statusBest = Text(f, "GameFontHighlight", "", "TOPRIGHT", holder, "BOTTOMRIGHT", -6, -10)

    self:CreatePanel(f)
    self:SetupInput(f, canvas)
    self:RefreshUI(true)
end

function FC:CreatePanel(f)
    local pw = W - PANEL_X - 24

    -- size + new
    local sec = Section(f, L.SIZE, -44, 62)
    local minus = Button(sec, "<", 28, 22, function() FC:SetSize(FC.db.size - 1) end)
    minus:SetPoint("TOPLEFT", sec, "TOPLEFT", 10, -28)
    local sizeText = Text(sec, "GameFontHighlightLarge", "3x3", "LEFT", minus, "RIGHT", 10, 0)
    sizeText:SetWidth(56)
    self.sizeText = sizeText
    local plus = Button(sec, ">", 28, 22, function() FC:SetSize(FC.db.size + 1) end)
    plus:SetPoint("LEFT", sizeText, "RIGHT", 10, 0)
    local new = Button(sec, L.NEW, 112, 22, function() FC:Scramble() end)
    new:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -10, -28)

    -- view
    sec = Section(f, L.VIEW, -110, 62)
    self.viewButtons = {}
    local views = { { "bird", L.VIEW_BIRD }, { "top", L.VIEW_TOP }, { "net", L.VIEW_NET } }
    local bw = math.floor((pw - 28) / 3)
    for i, v in ipairs(views) do
        local b = Button(sec, v[2], bw, 22, function() FC:SetView(v[1]) end)
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", 10 + (i - 1) * (bw + 4), -28)
        self.viewButtons[v[1]] = b
    end

    -- turns
    sec = Section(f, L.TURNS, -176, 200)
    local layerLabel = Text(sec, "GameFontNormalSmall", L.LAYER, "TOPRIGHT", sec, "TOPRIGHT", -104, -10)
    layerLabel:SetTextColor(0.9, 0.85, 0.7)
    local dm = Button(sec, "-", 24, 20, function() FC:SetDepth((FC.depth or 1) - 1) end)
    dm:SetPoint("LEFT", layerLabel, "RIGHT", 6, 0)
    self.depthText = Text(sec, "GameFontHighlight", "1", "LEFT", dm, "RIGHT", 6, 0)
    self.depthText:SetWidth(20)
    local dp = Button(sec, "+", 24, 20, function() FC:SetDepth((FC.depth or 1) + 1) end)
    dp:SetPoint("LEFT", self.depthText, "RIGHT", 6, 0)

    local faces = { "U", "D", "F", "B", "R", "L" }
    local tbw = math.floor((pw - 20 - 3 * 4) / 4)
    for i, face in ipairs(faces) do
        for j = 0, 1 do
            local idx = (i - 1) * 2 + j
            local col = idx % 4
            local row = math.floor(idx / 4)
            local label = face .. (j == 1 and "'" or "")
            local b = Button(sec, label, tbw, 22, function() FC:FaceTurn(face, j == 1) end, function()
                return L.FACE_WORDS[face] .. ", " .. (j == 1 and L.DIR_CCW or L.DIR_CW)
                    .. "\n" .. L.TUT_KEY .. ": " .. (j == 1 and "Shift+" or "") .. ((FC.FACE_KEY and FC.FACE_KEY[face]) or "-")
            end)
            b:SetPoint("TOPLEFT", sec, "TOPLEFT", 10 + col * (tbw + 4), -32 - row * 26)
        end
    end
    local undo = Button(sec, L.UNDO, 112, 22, function() FC:Undo() end)
    undo:SetPoint("TOPLEFT", sec, "TOPLEFT", 10, -112)
    local lock = Button(sec, L.CENTER_FREE, 150, 22, function() FC:ToggleCenterLock() end, L.CENTER_TIP)
    lock:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -10, -112)
    self.lockButton = lock
    -- camera arrows: own row
    local camLabel = Text(sec, "GameFontNormalSmall", L.CAMERA, "TOPLEFT", sec, "TOPLEFT", 12, -144)
    camLabel:SetTextColor(0.9, 0.85, 0.7)
    local step = math.rad(15)
    local cams = {
        { "<", function() R:Orbit(step, 0) end }, { ">", function() R:Orbit(-step, 0) end },
        { "^", function() R:Orbit(0, step) end }, { "v", function() R:Orbit(0, -step) end },
    }
    self.camButtons = {}
    for i, c in ipairs(cams) do
        local b = Button(sec, c[1], 40, 22, c[2])
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", 90 + (i - 1) * 46, -140)
        self.camButtons[i] = b
    end
    local keysHint = Text(sec, "GameFontDisableSmall", "", "BOTTOMLEFT", sec, "BOTTOMLEFT", 10, 10)
    self.keysHint = keysHint
    keysHint:SetWidth(pw - 20)
    keysHint:SetJustifyH("LEFT")

    -- tutorial
    sec = Section(f, L.TUTORIAL, -380, H - 380 - 20)
    self.tutSection = sec
    self.tutButtons = {}
    local modes = { { "off", L.TUT_OFF }, { "beginner", L.TUT_BEGINNER }, { "advanced", L.TUT_ADVANCED }, { "speed", L.TUT_SPEED } }
    local mw = math.floor((pw - 20 - 3 * 4) / 4)
    for i, m in ipairs(modes) do
        local b = Button(sec, m[2], mw, 22, function() T:SetMode(m[1]) end, L["TUT_TIP_" .. m[1]:upper()])
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", 10 + (i - 1) * (mw + 4), -28)
        self.tutButtons[m[1]] = b
    end
    local stage = Text(sec, "GameFontNormal", "", "TOPLEFT", sec, "TOPLEFT", 12, -60)
    stage:SetWidth(pw - 24); stage:SetJustifyH("LEFT")
    self.tutStage = stage
    local stext = Text(sec, "GameFontHighlightSmall", "", "TOPLEFT", stage, "BOTTOMLEFT", 0, -4)
    stext:SetWidth(pw - 24); stext:SetJustifyH("LEFT")
    self.tutText = stext
    local pattern = Text(sec, "GameFontNormalSmall", "", "TOPLEFT", stext, "BOTTOMLEFT", 0, -8)
    pattern:SetWidth(pw - 24); pattern:SetJustifyH("LEFT")
    self.tutPattern = pattern
    local nextMove = Text(sec, "GameFontNormalHuge", "", "TOPLEFT", pattern, "BOTTOMLEFT", 0, -8)
    nextMove:SetTextColor(1, 1, 1)
    self.tutNext = nextMove
    local nextDesc = Text(sec, "GameFontHighlightSmall", "", "LEFT", nextMove, "RIGHT", 10, 0)
    nextDesc:SetWidth(pw - 100); nextDesc:SetJustifyH("LEFT")
    self.tutNextDesc = nextDesc
    local msg = Text(sec, "GameFontRedSmall", "", "TOPLEFT", nextMove, "BOTTOMLEFT", 0, -6)
    msg:SetWidth(pw - 24); msg:SetJustifyH("LEFT")
    self.tutMsg = msg
    local doBtn = Button(sec, L.TUT_DO, 170, 22, function() T:DoNext() end)
    doBtn:SetPoint("BOTTOMLEFT", sec, "BOTTOMLEFT", 10, 10)
    self.tutDo = doBtn
    local remain = Text(sec, "GameFontDisableSmall", "", "LEFT", doBtn, "RIGHT", 8, 0)
    self.tutRemain = remain
end

---------------------------------------------------------------- input
local function SetPropagate(frame, on)
    if frame.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
        pcall(frame.SetPropagateKeyboardInput, frame, on)
    end
end

local FACE_OF_ACTION = { faceU = "U", faceD = "D", faceL = "L", faceR = "R", faceF = "F", faceB = "B" }

function FC:HandleKey(key)
    if key == "ESCAPE" then
        if self.capture then self:CaptureKey(key) return true end
        if self.optFrame and self.optFrame:IsShown() then self.optFrame:Hide()
        elseif self.lbFrame and self.lbFrame:IsShown() then self.lbFrame:Hide()
        else self.frame:Hide() end
        return true
    end
    if self:CaptureKey(key) then return true end
    local d = tonumber(key)
    if d and #key == 1 then
        self:SetDepth(d == 0 and 10 or d)
        return true
    end
    local action = self.keyToAction and self.keyToAction[key]
    if not action then return false end
    local step = math.rad(15)
    if FACE_OF_ACTION[action] then
        self:FaceTurn(FACE_OF_ACTION[action], IsShiftKeyDown and IsShiftKeyDown())
    elseif action == "camLeft" then R:Orbit(step, 0)
    elseif action == "camRight" then R:Orbit(-step, 0)
    elseif action == "camUp" then R:Orbit(0, step)
    elseif action == "camDown" then R:Orbit(0, -step)
    elseif action == "undo" then self:Undo()
    elseif action == "next" then if T.mode ~= "off" then T:DoNext() end
    elseif action == "view" then
        local nextView = { bird = "top", top = "net", net = "bird" }
        self:SetView(nextView[self.db.view] or "bird")
    elseif action == "book" then if self.ToggleMoveBook then self:ToggleMoveBook() end
    end
    return true
end

function FC:KeysHintText()
    local k = self.FACE_KEY or {}
    return string.format(L.TUT_HINT_KEYS, k.U or "-", k.D or "-", k.L or "-", k.R or "-", k.F or "-", k.B or "-")
end

local function CursorIn(canvas)
    local x, y = GetCursorPosition()
    local s = canvas:GetEffectiveScale()
    return x / s - (canvas:GetLeft() or 0), y / s - (canvas:GetBottom() or 0)
end

-- Keyboard on: the window takes every key (W/A/S/D turn the cube).
-- Keyboard off: all keys stay with the game (walking etc.), the cube is used with the mouse
-- and the buttons; Esc still closes the window through the game's own frame list.
function FC:ApplyKeyboard()
    local f = self.frame
    if not f or (InCombatLockdown and InCombatLockdown()) then return end
    local on = (self.db.captureKeys ~= false) or (self.capture ~= nil)
    if f.EnableKeyboard then pcall(f.EnableKeyboard, f, on) end
    if on then SetPropagate(f, false) end
end

function FC:ToggleKeyboardCapture()
    self.db.captureKeys = not self.db.captureKeys
    self:ApplyKeyboard()
    if self.RefreshOptions then self:RefreshOptions() end
    if self.RefreshUI then self:RefreshUI() end
end

function FC:SetupInput(f, canvas)
    f:EnableKeyboard(true)
    if UISpecialFrames then table.insert(UISpecialFrames, "ForeverCubeFrame") end
    f:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown and InCombatLockdown() then return end
        local handled = false
        if not (IsControlKeyDown and IsControlKeyDown()) and not (IsAltKeyDown and IsAltKeyDown()) then
            local ok, res = pcall(FC.HandleKey, FC, key)
            handled = ok and res
            if not ok then FC:Print(tostring(res)) end
        end
        -- the window keeps every key while it is open (like ForeverBlocks)
        SetPropagate(self, false)
        if not FC.capture and FC.db.captureKeys == false then FC:ApplyKeyboard() end
    end)

    canvas:SetScript("OnMouseDown", function(_, button)
        local x, y = CursorIn(canvas)
        if button == "LeftButton" then
            if R.anim then R:StopTurn(); R:OnUpdate(0) end
            local id, st = R:Pick(x, y)
            if id then
                FC.drag = { kind = "turn", sticker = st, x = x, y = y }
                return
            end
        end
        FC.drag = { kind = "orbit", x = x, y = y }
    end)
    canvas:SetScript("OnMouseUp", function() FC.drag = nil end)
    canvas:SetScript("OnHide", function() FC.drag = nil end)
    canvas:SetScript("OnMouseWheel", function(_, delta) R:Zoom(delta) end)

    local timerAcc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        local d = FC.drag
        if d then
            local x, y = CursorIn(canvas)
            local dx, dy = x - d.x, y - d.y
            if d.kind == "orbit" then
                if dx ~= 0 or dy ~= 0 then
                    R:Orbit(-dx * 0.010, dy * 0.010)
                    d.x, d.y = x, y
                end
            elseif d.kind == "turn" and (dx * dx + dy * dy) > 100 then
                local axis, layer, q = R:DragMove(d.sticker, dx, dy)
                FC.drag = nil
                if axis then FC:PlayerMove(axis, layer, q, "mouse") end
            end
        end
        if T.job then T:Step(elapsed) end
        R:OnUpdate(elapsed)
        timerAcc = timerAcc + elapsed
        if timerAcc > 0.1 then
            timerAcc = 0
            FC:RefreshStatus()
            if FC.bannerUntil and FC:Now() > FC.bannerUntil then
                FC.bannerUntil = nil
                FC.banner:SetText("")
                FC.banner2:SetText("")
            end
        end
    end)

    f:SetScript("OnShow", function(self)
        FC:ApplyKeyboard()
        FC:Sound("open")
        R.dirty = true
        FC:RefreshUI(true)
    end)
    f:SetScript("OnHide", function()
        FC.drag = nil
        FC:Sound("close")
        -- the stopwatch pauses while the window is closed
        local s = FC:Current()
        if s.started and not s.solved then
            s.elapsed = s.elapsed + (FC:Now() - s.started)
            s.started = nil
        end
    end)
end

---------------------------------------------------------------- refresh
function FC:RefreshStatus()
    if not self.frame then return end
    local s = self:Current()
    self.statusMoves:SetText(L.MOVES .. ": |cffffffff" .. (s.cube.moves or 0) .. "|r")
    self.statusTime:SetText(L.TIME .. ": |cffffffff" .. self:FormatTime(self:Elapsed(s)) .. "|r")
    local best = self.db.best[s.cube.n]
    local bestText = best and (self:FormatTime(best.time) .. "  (" .. (best.moves or 0) .. " " .. L.MOVES .. ")") or L.NONE
    self.statusBest:SetText(L.BEST .. " " .. s.cube.n .. "x" .. s.cube.n .. ": |cffffffff" .. bestText .. "|r")
end

function FC:RefreshUI(full)
    if not self.frame then return end
    local s = self:Current()
    local n = s.cube.n
    self.depth = math.max(1, math.min(n, self.depth or 1))
    self.sizeText:SetText(n .. "x" .. n)
    self.muteButton:SetText(self.db.sound and L.SOUND_ON or L.SOUND_OFF)
    if self.db.captureKeys == false then
        self.keysHint:SetText("|cffff9040" .. L.KEYS_FREE .. "|r")
    else
        self.keysHint:SetText(self:KeysHintText())
    end
    self.lockButton:SetText(self.db.lockCenter and L.CENTER_LOCKED or L.CENTER_FREE)
    Select(self.lockButton, self.db.lockCenter)
    if n % 2 == 1 then self.lockButton:Enable() else self.lockButton:Disable() end
    self.depthText:SetText(tostring(self.depth))
    for v, b in pairs(self.viewButtons) do
        Select(b, self.db.view == v)
        if v ~= "net" and not R.can3D then b:Disable() end
    end
    for _, b in ipairs(self.camButtons) do
        if self.db.view == "net" then b:Disable() else b:Enable() end
    end
    for m, b in pairs(self.tutButtons) do Select(b, T.mode == m) end
    if full then
        self.banner:SetText("")
        self.banner2:SetText("")
        if T.mode ~= "off" then T:Replan() end
    end
    self:RefreshTutorial()
    self:RefreshStatus()
    R.dirty = true
end

function FC:RefreshTutorial()
    local sec = self.tutSection
    local show = function(fs, txt) fs:SetText(txt or "") end
    show(self.tutMsg, T.message)
    if T.mode == "off" then
        show(self.tutStage, "")
        show(self.tutText, L.TUT_CHOOSE)
        show(self.tutPattern, ""); show(self.tutNext, ""); show(self.tutNextDesc, ""); show(self.tutRemain, "")
        self.tutDo:Hide()
        return
    end
    local s = self:Current()
    if not T:Supported(s.cube.n) then
        show(self.tutStage, "")
        show(self.tutText, L.TUT_UNAVAILABLE)
        show(self.tutPattern, ""); show(self.tutNext, ""); show(self.tutNextDesc, ""); show(self.tutRemain, "")
        self.tutDo:Hide()
        return
    end
    if T.busy then
        show(self.tutStage, L.TUT_BUSY)
        show(self.tutText, ""); show(self.tutPattern, ""); show(self.tutNext, ""); show(self.tutNextDesc, ""); show(self.tutRemain, "")
        self.tutDo:Hide()
        return
    end
    local st = T:Current()
    if not st then
        show(self.tutStage, Cube.IsSolved(s.cube) and L.TUT_DONE or "")
        show(self.tutText, ""); show(self.tutPattern, ""); show(self.tutNext, ""); show(self.tutNextDesc, ""); show(self.tutRemain, "")
        self.tutDo:Hide()
        return
    end
    local _, title, text, idx, total = T:StageInfo()
    show(self.tutStage, string.format(L.TUT_STAGE, idx, total, title))
    show(self.tutText, text)
    local pname, pseq, front, apos, alen = T:PatternInfo()
    if st.undo then
        show(self.tutPattern, "|cffff6060" .. L.TUT_UNDO .. "|r")
    elseif T.mode == "advanced" then
        local p = "|cffffd100" .. L.TUT_PATTERN .. ":|r " .. pname .. "\n|cffffffff" .. pseq .. "|r"
        if st.meta.alg ~= "cross" and st.meta.alg ~= "auf" and not st.meta.seqText then
            p = p .. "\n" .. string.format(L.TUT_FRONT, front)
        end
        show(self.tutPattern, p)
    else
        local p = "|cffffd100" .. L.TUT_PATTERN .. ":|r " .. pname
        if alen > 1 then p = p .. "  (" .. string.format(L.TUT_IN_PATTERN, apos, alen) .. ")" end
        show(self.tutPattern, p)
    end
    if T:ShowsArrows() or st.undo then
        local name, desc = T:Describe(st)
        if st.split then name = name .. "  (2/2)" end
        show(self.tutNext, name)
        show(self.tutNextDesc, desc)
        show(self.tutRemain, string.format(L.TUT_REMAIN, T:Remaining()))
    else
        show(self.tutNext, ""); show(self.tutNextDesc, "")
        show(self.tutRemain, "")
    end
    self.tutDo:Show()
    local _ = sec
end

function FC:Flash(text)
    if not self.banner2 or (self.bannerUntil and self.banner:GetText() ~= "") then return end
    self.banner:SetText("")
    self.banner2:SetText("|cffff8080" .. text .. "|r")
    self.bannerUntil = self:Now() + 2.5
end

function FC:ShowSolved(s, record)
    if not self.banner then return end
    self.banner:SetText(L.SOLVED)
    local line = self:FormatTime(s.elapsed) .. "  -  " .. (s.cube.moves or 0) .. " " .. L.MOVES
    if record then
        line = line .. "\n|cff40ff40" .. L.SOLVED_RECORD .. "|r"
    elseif s.assisted then
        line = line .. "\n|cffaaaaaa" .. L.SOLVED_ASSISTED .. "|r"
    end
    self.banner2:SetText(line)
    self.bannerUntil = self:Now() + 8
end

---------------------------------------------------------------- minimap button
local function Atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 then return math.atan(y / x) + ((y >= 0) and math.pi or -math.pi) end
    return (y > 0 and math.pi / 2) or (y < 0 and -math.pi / 2) or 0
end

function FC:UpdateMinimapButton()
    local b = self.minimapButton
    if not b or not Minimap or not self.db then return end
    if self.db.minimap.hide then b:Hide() return end
    b:Show()
    b:ClearAllPoints()
    local w, h = Minimap:GetWidth(), Minimap:GetHeight()
    if not w or w <= 0 then w = 140 end
    if not h or h <= 0 then h = 140 end
    local radius = math.min(w, h) / 2 + 7
    local a = math.rad(self.db.minimap.angle or 200)
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * radius, math.sin(a) * radius)
end

function FC:CreateMinimapButton()
    if self.minimapButton or not Minimap or not self.db then return end
    local b = CreateFrame("Button", "ForeverCubeMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -6)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Gem_Variety_01")
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then FC:Scramble() else FC:Toggle() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("ForeverCube", 1, 0.82, 0)
        GameTooltip:AddLine(L.MINIMAP_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.MINIMAP_RIGHT, 1, 1, 1)
        GameTooltip:AddLine(L.MINIMAP_DRAG, 0.65, 0.65, 0.65)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart", function(self) self.dragging = true; GameTooltip:Hide() end)
    b:SetScript("OnDragStop", function(self) self.dragging = false; FC:UpdateMinimapButton() end)
    b:SetScript("OnUpdate", function(self)
        if not self.dragging then return end
        local mx, my = Minimap:GetCenter()
        local scale = Minimap:GetEffectiveScale()
        local cx, cy = GetCursorPosition()
        if not mx or not cx or not scale or scale <= 0 then return end
        FC.db.minimap.angle = math.deg(Atan2(cy / scale - my, cx / scale - mx))
        FC:UpdateMinimapButton()
    end)
    self.minimapButton = b
    self:UpdateMinimapButton()
end
