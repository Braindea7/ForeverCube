-- ForeverCube - move book: a toggleable window with typical moves for placing
-- colours and building patterns. Every entry can be played on the cube.
local FC = ForeverCube
local Cube, R = FC.Cube, FC.Render
local L = FC.L

local DE = (GetLocale and GetLocale() == "deDE")

-- { group, sequence, German name, German text, English name, English text }
local ENTRIES = {
    { 1, "R U R' U'", "Rechte-Hand-Trick", "Grundbaustein fast aller Muster. Sechsmal hintereinander ergibt wieder den Ausgangszustand.",
        "Right-hand trick", "The building block of most patterns. Six times in a row gives the starting position again." },
    { 1, "L' U' L U", "Linke-Hand-Trick", "Spiegelbild des Rechte-Hand-Tricks für die linke Seite.",
        "Left-hand trick", "Mirror of the right-hand trick for the left side." },
    { 2, "R U R'", "Ecke einsetzen: Farbe rechts", "Die Ecke liegt oben vorne rechts, ihre Unterseiten-Farbe zeigt nach rechts.",
        "Insert corner: colour right", "The corner is at top-front-right, its bottom colour faces right." },
    { 2, "F' U' F", "Ecke einsetzen: Farbe vorne", "Die Ecke liegt oben vorne rechts, ihre Unterseiten-Farbe zeigt nach vorne.",
        "Insert corner: colour front", "The corner is at top-front-right, its bottom colour faces you." },
    { 2, "R U2 R' U' R U R'", "Ecke einsetzen: Farbe oben", "Die Unterseiten-Farbe der Ecke zeigt nach oben. Dreht die Ecke und setzt sie ein.",
        "Insert corner: colour up", "The corner's bottom colour faces up. Turns the corner and inserts it." },
    { 3, "U R U' R' U' F' U F", "Kante nach rechts einsetzen", "Kante oben vorne, ihre Vorderfarbe passt zur Mitte vorne: in die mittlere Ebene rechts.",
        "Insert edge to the right", "Edge at top-front, its front colour matches the front centre: goes into the middle layer on the right." },
    { 3, "U' L' U L U F U' F'", "Kante nach links einsetzen", "Wie oben, aber in die mittlere Ebene links.",
        "Insert edge to the left", "As above, but into the middle layer on the left." },
    { 4, "F R U R' U' F'", "Kreuz oben: Linie", "Aus Punkt wird Winkel, aus waagerechter Linie wird das Kreuz.",
        "Top cross: line", "A dot becomes an angle, a horizontal line becomes the cross." },
    { 4, "F U R U' R' F'", "Kreuz oben: Winkel", "Winkel hinten links: direkt zum Kreuz.",
        "Top cross: angle", "Angle at back-left: straight to the cross." },
    { 4, "R U R' U R U2 R'", "Sune", "Tauscht obere Kanten und dreht drei obere Ecken.",
        "Sune", "Swaps top edges and twists three top corners." },
    { 4, "R U2 R' U' R U' R'", "Anti-Sune", "Rückwärts-Version der Sune.",
        "Anti-Sune", "Reverse version of the Sune." },
    { 4, "U R U' L' U R' U' L", "Ecken tauschen (Niklas)", "Drei obere Ecken wechseln den Platz, vorne rechts bleibt stehen.",
        "Swap corners (Niklas)", "Three top corners change place, front-right stays." },
    { 4, "R' D' R D", "Ecke drehen", "Zweimal oder viermal: dreht die Ecke vorne rechts oben. Die unteren Ebenen kommen am Ende zurück.",
        "Twist corner", "Two or four times: twists the top-front-right corner. The lower layers come back at the end." },
    { 5, "R U' R U R U R U' R' U' R2", "Drei Kanten tauschen (U-Perm)", "Drei obere Kanten wechseln den Platz, die Ecken bleiben.",
        "Cycle three edges (U perm)", "Three top edges change place, the corners stay." },
    { 5, "R U R' U' R' F R2 U' R' U' R U R' F'", "T-Perm", "Tauscht zwei obere Ecken und zwei obere Kanten.",
        "T perm", "Swaps two top corners and two top edges." },
    { 6, "R2 L2 U2 D2 F2 B2", "Schachbrett", "Auf einem gelösten Würfel: jede Seite wird zum Schachbrett.",
        "Checkerboard", "On a solved cube: every face becomes a checkerboard." },
    { 6, "U D' R L' F B' U D'", "Punkte", "Auf einem gelösten Würfel: jede Mitte bekommt eine andere Farbe als ihr Rand.",
        "Dots", "On a solved cube: every centre gets a different colour than its border." },
    { 6, "F L F U' R U F2 L2 U' L' B D' B' L2 U", "Würfel im Würfel", "Auf einem gelösten Würfel: ein kleiner Würfel steckt in der Ecke.",
        "Cube in a cube", "On a solved cube: a small cube sits in the corner." },
    { 6, "U R2 F B R B2 R U2 L B2 R U' D' R2 F R' L B2 U2 F2", "Superflip", "Auf einem gelösten Würfel: alle Kanten sind umgedreht, alles andere stimmt.",
        "Superflip", "On a solved cube: every edge is flipped, everything else is in place." },
}
FC.MOVEBOOK = ENTRIES

local GROUPS_DE = { "Grundlagen", "Ecken unten positionieren", "Mittlere Ebene", "Oberseite", "Für Fortgeschrittene", "Muster bauen" }
local GROUPS_EN = { "Basics", "Placing bottom corners", "Middle layer", "Top face", "Advanced", "Build patterns" }

local function Invert(tok)
    local f, m = tok:sub(1, 1), tok:sub(2)
    if m == "" then return f .. "'" elseif m == "'" then return f end
    return tok
end

-- turn a notation string into model moves, relative to the current view
function FC:SequenceMoves(seq, reverse)
    local n = self:Current().cube.n
    local map = R:ViewMap()
    local toks = {}
    for t in seq:gmatch("%S+") do toks[#toks + 1] = t end
    if reverse then
        local rev = {}
        for i = #toks, 1, -1 do rev[#rev + 1] = Invert(toks[i]) end
        toks = rev
    end
    local moves = {}
    for _, t in ipairs(toks) do
        local f, m = t:sub(1, 1), t:sub(2)
        local q = (m == "" and 1) or (m == "'" and -1) or 2
        local axis, layer, qq = Cube.FaceMove(n, map[f] or f, 1, q)
        if axis then moves[#moves + 1] = { axis, layer, qq } end
    end
    return moves
end

function FC:PlayBookEntry(i, reverse)
    local e = ENTRIES[i]
    if not e then return end
    self:PlaySequence(self:SequenceMoves(e[2], reverse))
end

---------------------------------------------------------------- window
function FC:ToggleMoveBook()
    if not self.frame then return end
    if not self.bookFrame then self:CreateMoveBook() end
    if not self.frame:IsShown() then self.frame:Show() end
    if self.bookFrame:IsShown() then self.bookFrame:Hide() else self.bookFrame:Show() end
end

function FC:CreateMoveBook()
    local main = self.frame
    local f = CreateFrame("Frame", "ForeverCubeMoveBook", main, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(400, main:GetHeight())
    f:SetPoint("TOPLEFT", main, "TOPRIGHT", -6, 0)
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
    self.bookFrame = f

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", f, "TOP", 0, -20)
    title:SetText(L.MOVEBOOK)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -6)
    hint:SetWidth(350)
    hint:SetText(L.MOVEBOOK_HINT)

    local scroll = CreateFrame("ScrollFrame", "ForeverCubeMoveBookScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -66)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -38, 18)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(340, 10)
    scroll:SetScrollChild(content)

    local groups = DE and GROUPS_DE or GROUPS_EN
    local y, lastGroup = -4, nil
    for i, e in ipairs(ENTRIES) do
        if e[1] ~= lastGroup then
            lastGroup = e[1]
            local g = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            g:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y - 6)
            g:SetText(groups[e[1]] or "")
            g:SetTextColor(1, 0.82, 0)
            local line = content:CreateTexture(nil, "ARTWORK")
            line:SetTexture("Interface\\Buttons\\WHITE8X8")
            line:SetVertexColor(0.75, 0.60, 0.30, 0.6)
            line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y - 24)
            line:SetSize(330, 1)
            y = y - 32
        end
        local name = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("TOPLEFT", content, "TOPLEFT", 4, y)
        name:SetText(DE and e[3] or e[5])
        local seq = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        seq:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        seq:SetWidth(240); seq:SetJustifyH("LEFT")
        seq:SetText("|cffffffff" .. e[2] .. "|r")
        local desc = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        desc:SetPoint("TOPLEFT", seq, "BOTTOMLEFT", 0, -3)
        desc:SetWidth(240); desc:SetJustifyH("LEFT")
        desc:SetText(DE and e[4] or e[6])
        desc:SetTextColor(0.8, 0.76, 0.66)
        local idx = i
        local run = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
        run:SetSize(86, 20)
        run:SetText(L.MOVEBOOK_DO)
        run:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, y - 30)
        run:SetScript("OnClick", function() FC:Sound("click"); FC:PlayBookEntry(idx, false) end)
        local back = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
        back:SetSize(86, 20)
        back:SetText(L.MOVEBOOK_BACK)
        back:SetPoint("TOP", run, "BOTTOM", 0, -2)
        back:SetScript("OnClick", function() FC:Sound("click"); FC:PlayBookEntry(idx, true) end)
        y = y - 98
    end
    content:SetHeight(-y + 10)
end
