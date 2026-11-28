-- ForeverCube - tutorial: follows a solution step by step.
-- beginner: every turn is shown on the cube (highlighted layer + arrows)
-- advanced: only the stage and the pattern (algorithm) are shown
-- speed:    faster method (F2L, 2-look OLL/PLL), turns shown on the cube
-- Sizes: 2x2, 3x3 and 4x4 (reduction; the same ideas work on bigger cubes).
local FC = ForeverCube
local Cube, Solver = FC.Cube, FC.Solver
local L = FC.L

local T = { mode = "off", plan = nil, pos = 1, undoCount = 0, message = nil }
FC.Tutorial = T

local MAX_UNDO = 3
local MODES = { off = true, beginner = true, advanced = true, speed = true }

function T:Supported(n)
    n = n or FC:Current().cube.n
    return n == 2 or n == 3 or n == 4
end

function T:Method()
    return (self.mode == "speed") and "speed" or "beginner"
end

local function ToMove(n, tok)
    local pre, f, m = tok:match("^(%d*)([UDFBRL])(.*)$")
    local q = (m == "" and 1) or (m == "'" and -1) or 2
    return Cube.FaceMove(n, f, tonumber(pre) or 1, q)
end

local function BuildPlan(n, steps)
    local plan = {}
    for _, st in ipairs(steps) do
        local axis, layer, q = st.axis, st.layer, st.q
        if not axis then axis, layer, q = ToMove(n, st.tok) end
        plan[#plan + 1] = { axis = axis, layer = layer, q = q, meta = st }
    end
    return plan
end

-- Larger cubes are solved in a coroutine so the game does not stutter.
function T:Replan()
    self.plan, self.pos, self.undoCount = nil, 1, 0
    self.col, self.job = nil, nil
    self.busy = false
    local s = FC:Current()
    if self.mode == "off" or not self:Supported(s.cube.n) then
        self:UpdateHint()
        return
    end
    local cube = Cube.Copy(s.cube)
    local method = self:Method()
    local function run()
        return Solver.SolveCube(cube, method)
    end
    if (cube.n == 4 or method == "speed") and coroutine and FC.frame then
        self.busy = true
        self.job = { co = coroutine.create(run), cube = s.cube, n = cube.n }
        self:UpdateHint()
        self:Step(0)
    else
        local ok, steps, col = pcall(run)
        if not ok then steps, col = nil, steps end
        self:Finish(steps, col, cube.n)
    end
end

function T:Finish(steps, col, n)
    self.busy = false
    self.job = nil
    if not steps then
        self.message = L.ERROR .. ": " .. tostring(col)
        self:UpdateHint()
        return
    end
    self.col = col
    self.plan = BuildPlan(n, steps)
    self.pos = 1
    if self.mode == "speed" and n == 2 then self.message = L.TUT_SPEED_2X2 end
    self:UpdateHint()
end

-- advance a running solver job (called every frame by the UI)
function T:Step(budget)
    local job = self.job
    if not job then return end
    local S4 = FC.Solver4
    local start = debugprofilestop and debugprofilestop() or nil
    local hook = function()
        if start and debugprofilestop() - start > 12 then coroutine.yield() end
    end
    if S4 then S4.yield = hook end
    Solver.yield = hook
    local ok, steps, col = coroutine.resume(job.co)
    if S4 then S4.yield = nil end
    Solver.yield = nil
    if not ok then
        self:Finish(nil, steps, job.n)
    elseif coroutine.status(job.co) == "dead" then
        if FC:Current().cube ~= job.cube then return self:Replan() end
        self:Finish(steps, col, job.n)
    end
    if FC.RefreshUI and not self.job then FC:RefreshUI() end
    local _ = budget
end

function T:SetMode(mode)
    if not MODES[mode] then return end
    self.mode = mode
    self.message = nil
    self:Replan()
    if FC.RefreshUI then FC:RefreshUI() end
end

function T:Reset()
    self.message = nil
    self:Replan()
end

function T:Current()
    if not self.plan then return nil end
    return self.plan[self.pos]
end

function T:ShowsArrows()
    return self.mode == "beginner" or self.mode == "speed"
end

function T:UpdateHint()
    if not FC.Render then return end
    local st = self:Current()
    if st and (self:ShowsArrows() or st.undo) then
        FC.Render:SetHint(st)
    else
        FC.Render:SetHint(nil)
    end
end

-- called after every player turn (already applied to the model)
function T:OnMove(axis, layer, q)
    if self.mode == "off" then return end
    if self.job then return self:Replan() end
    if not self.plan then return end
    local st = self.plan[self.pos]
    self.message = nil
    if not st then
        if not Cube.IsSolved(FC:Current().cube) then self:Replan() end
        return
    end
    if st.axis == axis and st.layer == layer then
        if st.q == q or (st.q == 2 and q == -2) then
            self.pos = self.pos + 1
            if st.undo then self.undoCount = math.max(0, self.undoCount - 1) end
        elseif st.q == 2 or st.q == -2 then
            -- half turn done as two quarter turns: the rest is the same direction
            st.q = q
            st.split = true
        else
            self:Deviate(axis, layer, q, st)
        end
    else
        self:Deviate(axis, layer, q, st)
    end
    self:UpdateHint()
end

function T:Deviate(axis, layer, q, st)
    self.undoCount = self.undoCount + 1
    if self.undoCount > MAX_UNDO then
        self:Replan()
        self.message = L.TUT_REPLAN
        return
    end
    local inv = (q == 2 or q == -2) and 2 or -q
    table.insert(self.plan, self.pos, { axis = axis, layer = layer, q = inv, undo = true, meta = st.meta })
end

-- "show me": perform the next step
function T:DoNext()
    local st = self:Current()
    if not st then return end
    FC:PlayerMove(st.axis, st.layer, st.q, "help")
end

---------------------------------------------------------------- texts
local function ColorName(c)
    return (c and L.COLOR_NAMES[c]) or "?"
end
T.ColorName = ColorName

function T:FaceColor(face)
    if self.col and self.col[face] then return self.col[face] end
    return Cube.FACE_COLOR[face]
end

-- Human description of a move, relative to the current view.
function T:Describe(st)
    local n = FC:Current().cube.n
    local name = Cube.MoveName(n, st.axis, st.layer, st.q)
    local inv = FC.Render and FC.Render:InverseViewMap() or {}
    local pre, face, suf = name:match("^(%d*)([UDFBRL])(.*)$")
    if not face then return name, "" end
    local viewFace = inv[face] or face
    name = pre .. viewFace .. suf
    local dir = (suf == "2" and L.DIR_HALF) or (suf == "'" and L.DIR_CCW) or L.DIR_CW
    local words = L.FACE_WORDS[viewFace] or ""
    if pre ~= "" then words = string.format(L.LAYER_WORDS, tonumber(pre), words) end
    local key = FC.FACE_KEY and FC.FACE_KEY[viewFace]
    local keyText = ""
    if key then
        local times = (suf == "2") and "2x " or ""
        local depth = (pre ~= "") and (pre .. ", ") or ""
        keyText = "  |cffffd100[" .. L.TUT_KEY .. ": " .. depth .. times .. ((suf == "'") and "Shift+" or "") .. key .. "]|r"
    end
    return name, words .. ", " .. dir .. keyText
end

local ORDERS = {
    ["2"] = { 2, 6, 7 },
    ["3beginner"] = { 1, 2, 3, 4, 5, 6, 7 },
    ["3speed"] = { 1, 11, 12, 13, 14, 15 },
    ["4beginner"] = { 20, 21, 22, 23, 1, 2, 3, 24, 4, 25, 5, 6, 7 },
    ["4speed"] = { 20, 21, 22, 23, 1, 11, 24, 12, 13, 25, 14, 15 },
}

function T:StageInfo()
    local st = self:Current()
    if not st then return nil end
    local stage = st.meta.stage
    local n = FC:Current().cube.n
    local is2 = n == 2
    local title = (is2 and L.STAGE_NAMES_2[stage]) or L.STAGE_NAMES[stage] or ""
    local text = (is2 and L.STAGE_TEXT_2[stage]) or L.STAGE_TEXT[stage] or ""
    local dName, uName = ColorName(self:FaceColor("D")), ColorName(self:FaceColor("U"))
    title = title:gsub("{D}", dName):gsub("{U}", uName)
    text = text:gsub("{D}", dName):gsub("{U}", uName)
    local order = ORDERS[is2 and "2" or (n .. self:Method())] or ORDERS["3beginner"]
    local idx = 1
    for i, s in ipairs(order) do if s == stage then idx = i end end
    return stage, title, text, idx, #order
end

function T:PatternInfo()
    local st = self:Current()
    if not st then return nil end
    local m = st.meta
    local alg = Solver.ALGS[m.alg] or {}
    local frontColor = ColorName(self:FaceColor(m.front or "F"))
    local seq = alg.seq
    if m.seqText then
        -- absolute moves (4x4): show them relative to the current view
        local inv = FC.Render and FC.Render:InverseViewMap() or {}
        local parts = {}
        for t in m.seqText:gmatch("%S+") do
            local pre, f, suf = t:match("^(%d*)([UDFBRL])(.*)$")
            parts[#parts + 1] = f and (pre .. (inv[f] or f) .. suf) or t
        end
        seq = table.concat(parts, " ")
        m.absolute = true
    end
    if m.alg == "auf" then seq = L.AUF_SEQ end
    if m.alg == "f2l" then seq = L.F2L_SEQ end
    if m.alg == "cross" then
        local side = m.note or m.front
        seq = string.format(L.TUT_CROSS_EDGE, ColorName(self:FaceColor("D")), ColorName(self:FaceColor(side)))
    end
    return L.ALG_NAMES[m.alg] or "", seq or "", frontColor, m.algPos or 1, m.algLen or 1
end

function T:Remaining()
    if not self.plan then return 0 end
    return #self.plan - self.pos + 1
end
