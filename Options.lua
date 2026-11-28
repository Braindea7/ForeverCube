-- ForeverCube - options window and key bindings.
local FC = ForeverCube
local L = FC.L

FC.KEY_ACTIONS = {
    { id = "faceU", face = "U" }, { id = "faceD", face = "D" },
    { id = "faceL", face = "L" }, { id = "faceR", face = "R" },
    { id = "faceF", face = "F" }, { id = "faceB", face = "B" },
    { id = "undo" }, { id = "view" }, { id = "next" }, { id = "book" },
    { id = "camLeft" }, { id = "camRight" }, { id = "camUp" }, { id = "camDown" },
}
FC.DEFAULT_KEYS = {
    faceU = "W", faceD = "S", faceL = "A", faceR = "D", faceF = "Q", faceB = "E",
    undo = "BACKSPACE", view = "V", next = "SPACE", book = "M",
    camLeft = "LEFT", camRight = "RIGHT", camUp = "UP", camDown = "DOWN",
}
FC.SPEEDS = { { 0.40, "SPEED_SLOW" }, { 0.22, "SPEED_MID" }, { 0.12, "SPEED_FAST" } }
FC.BOOK_SPEEDS = { { 0.40, "SPEED_SLOW" }, { 0.22, "SPEED_MID" }, { 0.12, "SPEED_FAST" }, { 0.05, "SPEED_INSTANT" } }

local RESERVED = {
    ESCAPE = true, LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
    ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true, ["5"] = true,
    ["6"] = true, ["7"] = true, ["8"] = true, ["9"] = true, ["0"] = true,
}

function FC:InitKeys()
    local db = self.db
    if type(db.keys) ~= "table" then db.keys = {} end
    for id, key in pairs(self.DEFAULT_KEYS) do
        if type(db.keys[id]) ~= "string" then db.keys[id] = key end
    end
    self:RebuildKeyMap()
end

function FC:RebuildKeyMap()
    self.keyToAction = {}
    for id, key in pairs(self.db.keys) do
        if key ~= "" then self.keyToAction[key] = id end
    end
    self.FACE_KEY = {}
    for _, a in ipairs(self.KEY_ACTIONS) do
        if a.face then self.FACE_KEY[a.face] = self:KeyLabel(self.db.keys[a.id]) end
    end
end

function FC:KeyLabel(key)
    if not key or key == "" then return "-" end
    return (L.KEY_NAMES and L.KEY_NAMES[key]) or key
end

function FC:SetKey(action, key)
    for id, k in pairs(self.db.keys) do
        if k == key and id ~= action then self.db.keys[id] = "" end
    end
    self.db.keys[action] = key
    self:RebuildKeyMap()
    self:RefreshOptions()
    if self.RefreshUI then self:RefreshUI() end
end

function FC:ResetKeys()
    for id, key in pairs(self.DEFAULT_KEYS) do self.db.keys[id] = key end
    self:RebuildKeyMap()
    self:RefreshOptions()
    if self.RefreshUI then self:RefreshUI() end
end

-- returns true when the key was used for capturing a binding
function FC:CaptureKey(key)
    if not self.capture then return false end
    if key == "ESCAPE" then
        self.capture = nil
    elseif RESERVED[key] then
        return true -- modifiers / digits / escape cannot be bound, keep waiting
    else
        local action = self.capture
        self.capture = nil
        self:SetKey(action, key)
    end
    self:RefreshOptions()
    if self.ApplyKeyboard then self:ApplyKeyboard() end
    return true
end

---------------------------------------------------------------- window
function FC:ToggleOptions()
    if not self.frame then return end
    if not self.optFrame then self:CreateOptions() end
    if not self.frame:IsShown() then self.frame:Show() end
    if self.optFrame:IsShown() then
        self.optFrame:Hide()
    else
        self.optFrame:Show()
        self:RefreshOptions()
    end
end

local function Btn(parent, text, w, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    b:SetScript("OnClick", function(self, mouse) FC:Sound("click"); onClick(self, mouse) end)
    return b
end

local function Sel(b, on)
    if on then b:LockHighlight() else b:UnlockHighlight() end
    local fs = b:GetFontString()
    if fs then if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(1, 0.82, 0) end end
end

local function Label(parent, text, x, y, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

function FC:CreateOptions()
    local main = self.frame
    local f = CreateFrame("Frame", "ForeverCubeOptions", main, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(500, 668)
    f:SetPoint("CENTER", main, "CENTER", 0, 0)
    f:SetFrameLevel(main:GetFrameLevel() + 45)
    f:EnableMouse(true)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
    end
    f:Hide()
    f:SetScript("OnHide", function() FC.capture = nil end)
    self.optFrame = f

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", f, "TOP", 0, -20)
    title:SetText(L.OPTIONS)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)

    -- speeds
    local y = -54
    Label(f, L.OPT_SPEED, 26, y)
    f.speedButtons = {}
    for i, sp in ipairs(self.SPEEDS) do
        local b = Btn(f, L[sp[2]], 92, function() FC.db.speed = sp[1]; FC:RefreshOptions() end)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 26 + (i - 1) * 96, y - 18)
        b.value = sp[1]
        f.speedButtons[i] = b
    end
    y = y - 52
    Label(f, L.OPT_BOOK_SPEED, 26, y)
    f.bookButtons = {}
    for i, sp in ipairs(self.BOOK_SPEEDS) do
        local b = Btn(f, L[sp[2]], 92, function() FC.db.bookSpeed = sp[1]; FC:RefreshOptions() end)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 26 + (i - 1) * 96, y - 18)
        b.value = sp[1]
        f.bookButtons[i] = b
    end

    -- scale
    y = y - 58
    Label(f, L.OPT_SCALE, 26, y)
    local slider = CreateFrame("Slider", "ForeverCubeScaleSlider", f, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", f, "TOPLEFT", 30, y - 22)
    slider:SetWidth(300)
    slider:SetMinMaxValues(0.6, 1.6)
    slider:SetValueStep(0.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local low = _G["ForeverCubeScaleSliderLow"]; if low then low:SetText("60%") end
    local high = _G["ForeverCubeScaleSliderHigh"]; if high then high:SetText("160%") end
    f.scaleText = _G["ForeverCubeScaleSliderText"]
    slider:SetScript("OnValueChanged", function(_, v)
        if f.settingScale then return end
        v = math.floor(v * 20 + 0.5) / 20
        if f.scaleText then f.scaleText:SetText(string.format("%d%%", v * 100 + 0.5)) end
        FC.pendingScale = v
    end)
    slider:SetScript("OnMouseUp", function()
        if FC.pendingScale then FC:SetScale(FC.pendingScale); FC.pendingScale = nil end
    end)
    f.slider = slider

    -- toggles
    y = y - 66
    local toggles = {
        { "sound", L.OPT_SOUND, function() FC:ToggleSound() end },
        { "autoHideCombat", L.OPT_COMBAT, function() FC.db.autoHideCombat = not FC.db.autoHideCombat end },
        { "minimap", L.OPT_MINIMAP, function()
            FC.db.minimap.hide = not FC.db.minimap.hide
            if FC.UpdateMinimapButton then FC:UpdateMinimapButton() end
        end },
        { "lockCenter", L.OPT_LOCK, function() FC:ToggleCenterLock() end },
        { "captureKeys", L.OPT_CAPTURE, function() FC:ToggleKeyboardCapture() end },
    }
    f.toggles = {}
    for i, t in ipairs(toggles) do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        local b = Btn(f, "", 218, function() t[3](); FC:RefreshOptions() end)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 26 + col * 226, y - row * 26)
        b.key, b.label = t[1], t[2]
        f.toggles[i] = b
    end

    -- key bindings
    y = y - 92
    Label(f, L.OPT_KEYS, 26, y)
    local hint = Label(f, L.OPT_KEYS_HINT, 26, y - 16, "GameFontDisableSmall")
    hint:SetWidth(440); hint:SetJustifyH("LEFT")
    y = y - 40
    f.keyButtons = {}
    for i, a in ipairs(self.KEY_ACTIONS) do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        local x = 26 + col * 226
        local yy = y - row * 26
        local lbl = Label(f, L.ACTION_NAMES[a.id] or a.id, x, yy - 4, "GameFontHighlightSmall")
        lbl:SetWidth(118); lbl:SetJustifyH("LEFT")
        local b = Btn(f, "", 92, function(_, mouse)
            if mouse == "RightButton" then
                FC.db.keys[a.id] = ""
                FC:RebuildKeyMap()
                FC.capture = nil
            else
                FC.capture = a.id
                FC:ApplyKeyboard() -- take the keyboard for this one key press
            end
            FC:RefreshOptions()
            if FC.RefreshUI then FC:RefreshUI() end
        end)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetPoint("TOPLEFT", f, "TOPLEFT", x + 120, yy)
        b.action = a.id
        f.keyButtons[i] = b
    end
    local reset = Btn(f, L.OPT_KEYS_RESET, 140, function() FC:ResetKeys() end)
    reset:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 26, 20)
    local done = Btn(f, L.LB_CLOSE, 120, function() f:Hide() end)
    done:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 20)
end

function FC:RefreshOptions()
    local f = self.optFrame
    if not f or not f:IsShown() then return end
    local db = self.db
    for _, b in ipairs(f.speedButtons) do Sel(b, math.abs((db.speed or 0) - b.value) < 0.001) end
    for _, b in ipairs(f.bookButtons) do Sel(b, math.abs((db.bookSpeed or 0) - b.value) < 0.001) end
    f.settingScale = true
    f.slider:SetValue(db.scale or 1)
    f.settingScale = false
    if f.scaleText then f.scaleText:SetText(string.format("%d%%", (db.scale or 1) * 100 + 0.5)) end
    for _, b in ipairs(f.toggles) do
        local on
        if b.key == "minimap" then on = not db.minimap.hide
        elseif b.key == "captureKeys" then on = db.captureKeys ~= false
        else on = db[b.key] and true or false end
        b:SetText(b.label .. ": " .. (on and L.ON or L.OFF))
        Sel(b, on)
    end
    for _, b in ipairs(f.keyButtons) do
        if self.capture == b.action then
            b:SetText(L.OPT_PRESS_KEY)
            Sel(b, true)
        else
            b:SetText(self:KeyLabel(db.keys[b.action]))
            Sel(b, false)
        end
    end
end
