-- ForeverCube - Beginner (layer-by-layer) solver for 3x3 and 2x2.
-- Pure Lua, no WoW API. Produces a list of steps, each one face turn,
-- annotated with the stage and the pattern (algorithm) it belongs to.
--
-- Method (white cross at the bottom, no cube flips):
--   1 white cross        2 white corners (R U R' U')
--   3 middle layer       4 yellow cross (F R U R' U' F')
--   5 yellow edges (Sune) 6 yellow corners positioned (U R U' L' U R' U' L)
--   7 yellow corners turned (R' D' R D)
-- The 2x2 uses stages 2, 6 and 7 with "virtual" centres.

ForeverCube = ForeverCube or {}
local FC = ForeverCube
local Cube = FC.Cube

local S = {}
FC.Solver = S

local SIDES = { "F", "R", "B", "L" }      -- SIDES[k+1] is to the right of SIDES[k]
local SIDE_INDEX = { F = 1, R = 2, B = 3, L = 4 }
local OPP = { U = "D", D = "U", F = "B", B = "F", R = "L", L = "R" }
local FACE_RANK = { U = 1, D = 2, F = 3, B = 4, R = 5, L = 6 }
local NORMAL = {
    U = { 0, 1, 0 }, D = { 0, -1, 0 }, F = { 0, 0, 1 },
    B = { 0, 0, -1 }, R = { 1, 0, 0 }, L = { -1, 0, 0 },
}

S.STAGES = {
    { id = "cross",   name = "Weißes Kreuz" },
    { id = "corners", name = "Weiße Ecken" },
    { id = "middle",  name = "Mittlere Ebene" },
    { id = "ycross",  name = "Gelbes Kreuz" },
    { id = "yedges",  name = "Gelbe Kanten ausrichten" },
    { id = "ycorners", name = "Gelbe Ecken platzieren" },
    { id = "yorient", name = "Gelbe Ecken drehen" },
}

---------------------------------------------------------------- geometry
local KEY = {}
local FACELETS = {}
do
    local c = Cube.New(3)
    for i, s in ipairs(c.stickers) do
        FACELETS[i] = { s[1], s[2], s[3], s[4], s[5], s[6] }
        KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])] = i
    end
end
local NF = #FACELETS -- 54

-- index of the sticker on `onFace` of the piece touching all faces in list
local function Idx(faces, onFace)
    local x, y, z = 0, 0, 0
    for _, f in ipairs(faces) do
        local v = NORMAL[f]
        x, y, z = x + 2 * v[1], y + 2 * v[2], z + 2 * v[3]
    end
    local v = NORMAL[onFace]
    return KEY[Cube.Key(x, y, z, v[1], v[2], v[3])]
end

local CENTER = {}
for f in pairs(NORMAL) do CENTER[f] = Idx({ f }, f) end

local EDGES, CORNERS = {}, {}
do
    local fl = { "U", "D", "F", "B", "R", "L" }
    for i = 1, 6 do
        for j = i + 1, 6 do
            local a, b = fl[i], fl[j]
            if OPP[a] ~= b then
                EDGES[#EDGES + 1] = { faces = { a, b }, idx = { Idx({ a, b }, a), Idx({ a, b }, b) } }
            end
        end
    end
    for _, ud in ipairs({ "U", "D" }) do
        for k = 1, 4 do
            local a, b = SIDES[k], SIDES[k % 4 + 1]
            local faces = { ud, a, b }
            CORNERS[#CORNERS + 1] = { faces = faces, idx = { Idx(faces, ud), Idx(faces, a), Idx(faces, b) } }
        end
    end
end

---------------------------------------------------------------- moves
local TOKENS = {}
local SRC, DEST = {}, {}
do
    for _, f in ipairs({ "U", "D", "F", "B", "R", "L" }) do
        for _, q in ipairs({ 1, -1, 2 }) do
            local tok = f .. ((q == 1 and "") or (q == -1 and "'") or "2")
            TOKENS[#TOKENS + 1] = tok
            local c = Cube.New(3)
            for i, s in ipairs(c.stickers) do s.c = i end
            local axis, layer, quarter = Cube.FaceMove(3, f, 1, q)
            Cube.Turn(c, axis, layer, quarter)
            local src, dest = {}, {}
            for _, s in ipairs(c.stickers) do
                local j = KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])]
                src[j] = s.c
                dest[s.c] = j
            end
            SRC[tok], DEST[tok] = src, dest
        end
    end
end
S.TOKENS = TOKENS

local function Apply(st, tok)
    local src = SRC[tok]
    local out = {}
    for j = 1, NF do out[j] = st[src[j]] end
    return out
end
S.Apply = Apply

local function Parse(seq)
    local list = {}
    for tok in string.gmatch(seq or "", "%S+") do list[#list + 1] = tok end
    return list
end
S.Parse = Parse

-- Rewrite an algorithm written for "front = F" so it is performed with
-- SIDES[k] as the front.
local function Rel(k, seq)
    local map = {
        F = SIDES[(k - 1) % 4 + 1], R = SIDES[k % 4 + 1],
        B = SIDES[(k + 1) % 4 + 1], L = SIDES[(k + 2) % 4 + 1],
        U = "U", D = "D",
    }
    local out = {}
    for _, tok in ipairs(Parse(seq)) do
        out[#out + 1] = map[tok:sub(1, 1)] .. tok:sub(2)
    end
    return out
end
S.Rel = Rel

local function Invert(tok)
    local f, m = tok:sub(1, 1), tok:sub(2)
    if m == "" then return f .. "'" elseif m == "'" then return f end
    return tok
end
S.Invert = Invert

---------------------------------------------------------------- helpers
local function Colors(st)
    local c = {}
    for f, i in pairs(CENTER) do c[f] = st[i] end
    return c
end

local function FindEdge(st, ca, cb)
    for _, e in ipairs(EDGES) do
        local x, y = st[e.idx[1]], st[e.idx[2]]
        if (x == ca and y == cb) or (x == cb and y == ca) then return e end
    end
end

local function FindCorner(st, c1, c2, c3)
    for _, e in ipairs(CORNERS) do
        local a, b, c = st[e.idx[1]], st[e.idx[2]], st[e.idx[3]]
        local hit1 = (a == c1 or b == c1 or c == c1)
        local hit2 = (a == c2 or b == c2 or c == c2)
        local hit3 = (a == c3 or b == c3 or c == c3)
        if hit1 and hit2 and hit3 then return e end
    end
end

local function Has(list, v)
    for _, x in ipairs(list) do if x == v then return true end end
    return false
end

-- slot index k for the pair of adjacent sides (a, b): SIDES[k], SIDES[k+1]
local function SlotOf(a, b)
    local ka, kb = SIDE_INDEX[a], SIDE_INDEX[b]
    if kb == ka % 4 + 1 then return ka end
    return kb
end

local function SidesOf(e)
    local out = {}
    for _, f in ipairs(e.faces) do if SIDE_INDEX[f] then out[#out + 1] = f end end
    return out[1], out[2]
end

local function EdgeSolved(st, col, a, b)
    return st[Idx({ a, b }, a)] == col[a] and st[Idx({ a, b }, b)] == col[b]
end

local function CornerSolved(st, col, ud, k)
    local a, b = SIDES[k], SIDES[k % 4 + 1]
    local f = { ud, a, b }
    return st[Idx(f, ud)] == col[ud] and st[Idx(f, a)] == col[a] and st[Idx(f, b)] == col[b]
end

---------------------------------------------------------------- run context
local Run = {}
Run.__index = Run

local function NewRun(st, is2)
    local r = setmetatable({ st = st, steps = {}, is2 = is2 }, Run)
    r.col = Colors(st)
    return r
end

-- Apply a token list, recording the meta data for every single turn.
function Run:Do(tokens, stage, alg, front, note)
    if type(tokens) == "string" then tokens = Parse(tokens) end
    for i, tok in ipairs(tokens) do
        self.st = Apply(self.st, tok)
        self.steps[#self.steps + 1] = {
            tok = tok, stage = stage, alg = alg, front = front, note = note,
            algPos = i, algLen = #tokens,
        }
    end
end

local function Seq(...)
    local out = {}
    for _, part in ipairs({ ... }) do
        if type(part) == "string" then part = Parse(part) end
        for _, t in ipairs(part) do out[#out + 1] = t end
    end
    return out
end

local function Try(st, tokens)
    for _, tok in ipairs(tokens) do st = Apply(st, tok) end
    return st
end

local U_PRE = { {}, { "U" }, { "U2" }, { "U'" } }

---------------------------------------------------------------- stage 1: cross
local CROSS_DIST = {}
do
    -- distance of the white sticker of an edge from its target facelet
    for k = 1, 4 do
        local target = Idx({ "D", SIDES[k] }, "D")
        local dist = { [target] = 0 }
        local queue, head = { target }, 1
        while queue[head] do
            local cur = queue[head]; head = head + 1
            for _, tok in ipairs(TOKENS) do
                local nxt = DEST[tok][cur]
                if dist[nxt] == nil then
                    dist[nxt] = dist[cur] + 1
                    queue[#queue + 1] = nxt
                end
            end
        end
        CROSS_DIST[k] = dist
    end
end

local PARTNER = {}
for _, e in ipairs(EDGES) do
    PARTNER[e.idx[1]] = e.idx[2]
    PARTNER[e.idx[2]] = e.idx[1]
end

local function LocateWhite(st, cD, cS)
    for a, b in pairs(PARTNER) do
        if st[a] == cD and st[b] == cS then return a end
    end
end

local function CrossSearch(st, targets, col, depth, lastFace, path, budget)
    budget.n = budget.n + 1
    if budget.n > budget.max then return false end
    local h = 0
    for _, k in ipairs(targets) do
        local d = CROSS_DIST[k][LocateWhite(st, col.D, col[SIDES[k]])] or 9
        if d > h then h = d end
    end
    if h == 0 then return true end
    if h > depth then return false end
    for _, tok in ipairs(TOKENS) do
        local f = tok:sub(1, 1)
        if f ~= lastFace and not (lastFace and OPP[f] == lastFace and FACE_RANK[f] < FACE_RANK[lastFace]) then
            path[#path + 1] = tok
            if CrossSearch(Apply(st, tok), targets, col, depth - 1, f, path, budget) then return true end
            path[#path] = nil
        end
    end
    return false
end

function Run:Cross()
    local col = self.col
    local done = {}
    for _ = 1, 4 do
        -- next edge: the one closest to its place
        local best, bestD
        for k = 1, 4 do
            if not Has(done, k) then
                local d = CROSS_DIST[k][LocateWhite(self.st, col.D, col[SIDES[k]])] or 9
                if not bestD or d < bestD then best, bestD = k, d end
            end
        end
        local targets = { best }
        for _, k in ipairs(done) do targets[#targets + 1] = k end
        local path = {}
        local found = false
        for depth = 0, 8 do
            local budget = { n = 0, max = 400000 }
            if CrossSearch(self.st, targets, col, depth, nil, path, budget) then found = true break end
            path = {}
        end
        if not found then return false end
        self:Do(path, 1, "cross", SIDES[best], SIDES[best])
        done[#done + 1] = best
    end
    return true
end

---------------------------------------------------------------- stage 2: white corners
-- corner above its slot (front-right, top layer): shortest insertion per case
local CORNER_ALGS = {
    { alg = "R U R'", name = "cornerR" },            -- white sticker faces right
    { alg = "F' U' F", name = "cornerF" },           -- white sticker faces front
    { alg = "R U2 R' U' R U R'", name = "cornerU" }, -- white sticker faces up
}
local LIFT = "R U R'"

function Run:BottomIntact(st)
    local col = self.col
    if not self.is2 then
        for k = 1, 4 do
            if not EdgeSolved(st, col, "D", SIDES[k]) then return false end
        end
    end
    for _, k in ipairs(self.doneCorners) do
        if not CornerSolved(st, col, "D", k) then return false end
    end
    return true
end

function Run:Corners()
    local col = self.col
    self.doneCorners = {}
    for k = 1, 4 do
        if CornerSolved(self.st, col, "D", k) then self.doneCorners[#self.doneCorners + 1] = k end
    end
    for _ = 1, 16 do
        if #self.doneCorners == 4 then return true end
        local best
        for k = 1, 4 do
            if not Has(self.doneCorners, k) then
                for _, pre in ipairs(U_PRE) do
                    for _, c in ipairs(CORNER_ALGS) do
                        local seq = Seq(pre, Rel(k, c.alg))
                        if not best or #seq < best.len then
                            local st2 = Try(self.st, seq)
                            if CornerSolved(st2, col, "D", k) and self:BottomIntact(st2) then
                                best = { k = k, pre = pre, c = c, len = #seq }
                            end
                        end
                    end
                end
            end
        end
        if best then
            if #best.pre > 0 then self:Do(best.pre, 2, "auf", SIDES[best.k], "align") end
            self:Do(Rel(best.k, best.c.alg), 2, best.c.name, SIDES[best.k], "insert")
            self.doneCorners[#self.doneCorners + 1] = best.k
            for k = 1, 4 do
                if not Has(self.doneCorners, k) and CornerSolved(self.st, col, "D", k) then
                    self.doneCorners[#self.doneCorners + 1] = k
                end
            end
        else
            -- a wrong / twisted corner sits in an unsolved bottom slot: lift it up
            local lifted = false
            for k = 1, 4 do
                if not Has(self.doneCorners, k) then
                    local e = FindCorner(self.st, col.D, col[SIDES[k]], col[SIDES[k % 4 + 1]])
                    -- prefer lifting the slot that holds a wrong piece
                    local st2 = Try(self.st, Rel(k, LIFT))
                    if self:BottomIntact(st2) then
                        self:Do(Rel(k, LIFT), 2, "lift", SIDES[k], "lift")
                        lifted = true
                        break
                    end
                    local _ = e
                end
            end
            if not lifted then return false end
        end
    end
    return #self.doneCorners == 4
end

---------------------------------------------------------------- stage 3: middle layer
local RIGHT_INSERT = "U R U' R' U' F' U F"
local LEFT_INSERT = "U' L' U L U F U' F'"

function Run:F2LSolvedUpTo(slots, st)
    st = st or self.st
    local col = self.col
    for k = 1, 4 do
        if not CornerSolved(st, col, "D", k) then return false end
        if not EdgeSolved(st, col, "D", SIDES[k]) then return false end
    end
    for _, k in ipairs(slots) do
        if not EdgeSolved(st, col, SIDES[k], SIDES[k % 4 + 1]) then return false end
    end
    return true
end

function Run:Middle()
    local col = self.col
    local solved = {}
    for k = 1, 4 do
        if EdgeSolved(self.st, col, SIDES[k], SIDES[k % 4 + 1]) then solved[#solved + 1] = k end
    end
    for _ = 1, 12 do
        if #solved == 4 then return true end
        local best
        for k = 1, 4 do
            if not Has(solved, k) then
                local need = { k }
                for _, x in ipairs(solved) do need[#need + 1] = x end
                for _, pre in ipairs(U_PRE) do
                    for _, opt in ipairs({ { k, RIGHT_INSERT, "right" }, { k % 4 + 1, LEFT_INSERT, "left" } }) do
                        local seq = Seq(pre, Rel(opt[1], opt[2]))
                        if not best or #seq < best.len then
                            if self:F2LSolvedUpTo(need, Try(self.st, seq)) then
                                best = { k = k, pre = pre, opt = opt, len = #seq }
                            end
                        end
                    end
                end
            end
        end
        if best then
            local opt = best.opt
            if #best.pre > 0 then self:Do(best.pre, 3, "auf", SIDES[opt[1]], "align") end
            self:Do(Rel(opt[1], opt[2]), 3, opt[3], SIDES[opt[1]], "insert")
            solved[#solved + 1] = best.k
            for k = 1, 4 do
                if not Has(solved, k) and EdgeSolved(self.st, col, SIDES[k], SIDES[k % 4 + 1]) then
                    solved[#solved + 1] = k
                end
            end
        else
            -- every missing edge is stuck in the middle layer: kick one out
            local kicked = false
            for k = 1, 4 do
                if not Has(solved, k) then
                    self:Do(Rel(k, RIGHT_INSERT), 3, "right", SIDES[k], "extract")
                    kicked = true
                    break
                end
            end
            if not kicked then return false end
        end
    end
    return #solved == 4
end

---------------------------------------------------------------- block search helper
-- Find the shortest list of blocks (each block = optional U pre-turn + algorithm)
-- that reaches goal(st). Returns a list of {pre, alg, front}.
local function BlockSearch(st, goal, algs, maxDepth, allowPre)
    if goal(st) then return {} end
    local pres = allowPre and U_PRE or { {} }
    local function rec(s, depth, chain)
        if depth == 0 then return nil end
        for _, pre in ipairs(pres) do
            for _, alg in ipairs(algs) do
                local s2 = Try(Try(s, pre), alg.tokens)
                chain[#chain + 1] = { pre = pre, alg = alg }
                if goal(s2) then return chain end
                local r = rec(s2, depth - 1, chain)
                if r then return r end
                chain[#chain] = nil
            end
        end
        return nil
    end
    for d = 1, maxDepth do
        local r = rec(st, d, {})
        if r then return r end
    end
    return nil
end

---------------------------------------------------------------- stage 4: yellow cross
local YCROSS = "F R U R' U' F'"
local YCROSS_L = "F U R U' R' F'"

function Run:YellowCross()
    local col = self.col
    local function goal(st)
        for k = 1, 4 do
            if st[Idx({ "U", SIDES[k] }, "U")] ~= col.U then return false end
        end
        return true
    end
    local chain = BlockSearch(self.st, goal, {
        { tokens = Parse(YCROSS), name = "ycross" },
        { tokens = Parse(YCROSS_L), name = "ycrossL" },
    }, 3, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 4, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 4, blk.alg.name, "F", "apply")
    end
    return true
end

---------------------------------------------------------------- stage 5: yellow edges
local SUNE = "R U R' U R U2 R'"
local ANTISUNE = "R U2 R' U' R U' R'"

local function EdgesMatchAfterAUF(st, col)
    for _, pre in ipairs(U_PRE) do
        local s2 = Try(st, pre)
        local ok = true
        for k = 1, 4 do
            if not EdgeSolved(s2, col, "U", SIDES[k]) then ok = false break end
        end
        if ok then return pre end
    end
    return nil
end

function Run:YellowEdges()
    local col = self.col
    local chain = BlockSearch(self.st, function(st) return EdgesMatchAfterAUF(st, col) ~= nil end, {
        { tokens = Parse(SUNE), name = "sune" },
        { tokens = Parse(ANTISUNE), name = "antisune" },
    }, 3, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 5, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 5, blk.alg.name, "F", "apply")
    end
    local pre = EdgesMatchAfterAUF(self.st, col)
    if not pre then return false end
    if #pre > 0 then self:Do(pre, 5, "auf", "F", "align") end
    return true
end

---------------------------------------------------------------- stage 6: corner positions
local NIKLAS = "U R U' L' U R' U' L"

local function CornerPlaced(st, col, k)
    local a, b = SIDES[k], SIDES[k % 4 + 1]
    local e
    for _, c in ipairs(CORNERS) do
        if c.faces[1] == "U" and c.faces[2] == a and c.faces[3] == b then e = c break end
    end
    local want = { col.U, col[a], col[b] }
    for _, i in ipairs(e.idx) do
        if not Has(want, st[i]) then return false end
    end
    return true
end

function Run:YellowCornersPlace()
    local col = self.col
    local function goal(st)
        for k = 1, 4 do if not CornerPlaced(st, col, k) then return false end end
        return true
    end
    local algs = {}
    for k = 1, 4 do
        algs[#algs + 1] = { tokens = Rel(k, NIKLAS), name = "niklas", front = SIDES[k] }
    end
    local chain
    if self.is2 then
        -- no edges on a 2x2: an extra U turn may be needed first
        for _, pre in ipairs(U_PRE) do
            local st2 = Try(self.st, pre)
            local c = BlockSearch(st2, goal, algs, 2, false)
            if c then
                if #pre > 0 then self:Do(pre, 6, "auf", "F", "align") end
                chain = c
                break
            end
        end
    else
        chain = BlockSearch(self.st, goal, algs, 3, false)
    end
    if not chain then return false end
    for _, blk in ipairs(chain) do
        self:Do(blk.alg.tokens, 6, "niklas", blk.alg.front, "apply")
    end
    return true
end

---------------------------------------------------------------- stage 7: corner orientation
local TWIST = "R' D' R D"
local TWIST_BACK = "D' R' D R"

function Run:YellowCornersOrient()
    local col = self.col
    local ufr = Idx({ "U", "F", "R" }, "U")
    local function TopOriented(st)
        for k = 1, 4 do
            if st[Idx({ "U", SIDES[k], SIDES[k % 4 + 1] }, "U")] ~= col.U then return false end
        end
        return true
    end
    for _ = 1, 4 do
        if TopOriented(self.st) then break end
        -- bring the next unturned corner to front-right with as few U turns as possible
        if self.st[ufr] == col.U then
            for _, pre in ipairs(U_PRE) do
                if #pre > 0 and Try(self.st, pre)[ufr] ~= col.U then
                    self:Do(pre, 7, "next", "F", "next")
                    break
                end
            end
        end
        -- twice R' D' R D, or twice the reverse (same result as four times)
        local two = Try(self.st, Seq(TWIST, TWIST))
        if two[ufr] == col.U then
            self:Do(Seq(TWIST, TWIST), 7, "twist", "F", "twist")
        else
            self:Do(Seq(TWIST_BACK, TWIST_BACK), 7, "twistBack", "F", "twist")
        end
        if self.st[ufr] ~= col.U then return false end
    end
    for _, pre in ipairs(U_PRE) do
        local st2 = Try(self.st, pre)
        local ok = true
        for k = 1, 4 do
            if not CornerSolved(st2, col, "U", k) then ok = false break end
        end
        if ok then
            if #pre > 0 then self:Do(pre, 7, "auf", "F", "align") end
            return true
        end
    end
    return false
end

---------------------------------------------------------------- simplification
-- Merge consecutive turns of the same face (U U -> U2, U U' -> nothing).
-- The merged turn keeps the description of the first one.
local function Merge(steps)
    local QV = { [""] = 1, ["'"] = 3, ["2"] = 2 }
    local VQ = { [1] = "", [2] = "2", [3] = "'" }
    local list = steps
    local changed = true
    while changed do
        changed = false
        local out = {}
        for _, s in ipairs(list) do
            local last = out[#out]
            if last and last.tok:sub(1, 1) == s.tok:sub(1, 1) then
                local v = (QV[last.tok:sub(2)] + QV[s.tok:sub(2)]) % 4
                if v == 0 then out[#out] = nil else last.tok = last.tok:sub(1, 1) .. VQ[v] end
                changed = true
            else
                local copy = {}
                for k2, v2 in pairs(s) do copy[k2] = v2 end
                out[#out + 1] = copy
            end
        end
        list = out
    end
    return list
end

---------------------------------------------------------------- public API
-- Build a 54 facelet colour array from a cube model (n = 3 or n = 2).
function S.FaceletsFromCube(cube)
    local st = {}
    if cube.n == 3 then
        for _, s in ipairs(cube.stickers) do
            st[KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])]] = s.c
        end
        return st
    elseif cube.n == 2 then
        -- virtual centres derived from the piece in the DBL corner
        local faceColor = {}
        for _, s in ipairs(cube.stickers) do
            if s[1] == -1 and s[2] == -1 and s[3] == -1 then
                faceColor[Cube.FaceOf(s[4], s[5], s[6])] = s.c
            end
        end
        faceColor.U = Cube.OPPOSITE_COLOR[faceColor.D]
        faceColor.R = Cube.OPPOSITE_COLOR[faceColor.L]
        faceColor.F = Cube.OPPOSITE_COLOR[faceColor.B]
        for i, f in ipairs(FACELETS) do
            st[i] = faceColor[Cube.FaceOf(f[4], f[5], f[6])]
        end
        for _, s in ipairs(cube.stickers) do
            local i = KEY[Cube.Key(s[1] * 2, s[2] * 2, s[3] * 2, s[4], s[5], s[6])]
            st[i] = s.c
        end
        return st
    end
end

function S.IsSolvedFacelets(st)
    for f, i in pairs(CENTER) do
        local c = st[i]
        for j, fl in ipairs(FACELETS) do
            if Cube.FaceOf(fl[4], fl[5], fl[6]) == f and st[j] ~= c then return false end
        end
    end
    return true
end

---------------------------------------------------------------- speed method
-- Cross, F2L (corner + edge pair at once, found by search), 2-look OLL, 2-look PLL.
local F2L_MOVES = {}
for _, tok in ipairs(TOKENS) do
    if tok:sub(1, 1) ~= "D" then F2L_MOVES[#F2L_MOVES + 1] = tok end
end

local PAIR_DIST, CROSS_DIST15 = {}, {}
do
    for k = 1, 4 do
        local a, b = SIDES[k], SIDES[k % 4 + 1]
        local tc, te = Idx({ "D", a, b }, "D"), Idx({ a, b }, a)
        local dist = { [tc * 64 + te] = 0 }
        local queue, head = { { tc, te } }, 1
        while queue[head] do
            local c, e = queue[head][1], queue[head][2]
            local d = dist[c * 64 + e]
            head = head + 1
            for _, tok in ipairs(F2L_MOVES) do
                local nc, ne = DEST[tok][c], DEST[tok][e]
                local key = nc * 64 + ne
                if dist[key] == nil then
                    dist[key] = d + 1
                    queue[#queue + 1] = { nc, ne }
                end
            end
        end
        PAIR_DIST[k] = dist
        local t = Idx({ "D", SIDES[k] }, "D")
        local cd = { [t] = 0 }
        local q2, h2 = { t }, 1
        while q2[h2] do
            local cur = q2[h2]; h2 = h2 + 1
            for _, tok in ipairs(F2L_MOVES) do
                local nx = DEST[tok][cur]
                if cd[nx] == nil then cd[nx] = cd[cur] + 1; q2[#q2 + 1] = nx end
            end
        end
        CROSS_DIST15[k] = cd
    end
end

local function StickerOf(st, piece, color)
    for _, i in ipairs(piece.idx) do
        if st[i] == color then return i end
    end
end

function Run:F2L()
    local col = self.col
    local function pairSolved(k)
        local a, b = SIDES[k], SIDES[k % 4 + 1]
        return CornerSolved(self.st, col, "D", k) and EdgeSolved(self.st, col, a, b)
    end
    local done = {}
    for k = 1, 4 do if pairSolved(k) then done[#done + 1] = k end end
    local guard = 0
    while #done < 4 do
        guard = guard + 1
        if guard > 8 then return false end
        -- tracked stickers: 4 cross edges, then (corner, edge) of solved pairs and the target
        local found
        for depth = 0, 10 do
            for k = 1, 4 do
                if not Has(done, k) then
                    local track, kinds = {}, {}
                    for c = 1, 4 do
                        local e = FindEdge(self.st, col.D, col[SIDES[c]])
                        track[#track + 1] = StickerOf(self.st, e, col.D)
                        kinds[#kinds + 1] = { "x", c }
                    end
                    local pairs_ = {}
                    for _, j in ipairs(done) do pairs_[#pairs_ + 1] = j end
                    pairs_[#pairs_ + 1] = k
                    for _, j in ipairs(pairs_) do
                        local a, b = SIDES[j], SIDES[j % 4 + 1]
                        local cp = FindCorner(self.st, col.D, col[a], col[b])
                        local ep = FindEdge(self.st, col[a], col[b])
                        track[#track + 1] = StickerOf(self.st, cp, col.D)
                        track[#track + 1] = StickerOf(self.st, ep, col[a])
                        kinds[#kinds + 1] = { "p", j }
                    end
                    local nCross = 4
                    local path = {}
                    local nodes = 0
                    local function h(tr)
                        local m = 0
                        for c = 1, nCross do
                            local d = CROSS_DIST15[c][tr[c]] or 20
                            if d > m then m = d end
                        end
                        local idx = nCross + 1
                        for pi = nCross + 1, #kinds do
                            local j = kinds[pi][2]
                            local d = PAIR_DIST[j][tr[idx] * 64 + tr[idx + 1]] or 20
                            if d > m then m = d end
                            idx = idx + 2
                        end
                        return m
                    end
                    local function dfs(tr, d, last)
                        nodes = nodes + 1
                        if nodes > 25000 then return false end
                        if S.yield and nodes % 500 == 0 then S.yield() end
                        local hv = h(tr)
                        if hv == 0 then return true end
                        if hv > d then return false end
                        for _, tok in ipairs(F2L_MOVES) do
                            local f = tok:sub(1, 1)
                            if f ~= last and not (last and OPP[f] == last and FACE_RANK[f] < FACE_RANK[last]) then
                                local dt = DEST[tok]
                                local nt = {}
                                for i = 1, #tr do nt[i] = dt[tr[i]] end
                                path[#path + 1] = tok
                                if dfs(nt, d - 1, f) then return true end
                                path[#path] = nil
                            end
                        end
                        return false
                    end
                    if dfs(track, depth, nil) then
                        found = { k = k, path = path }
                        break
                    end
                end
            end
            if found then break end
        end
        if not found then
            -- fallback: finish the remaining pairs with the beginner patterns
            if not self:Corners() then return false end
            if not self:Middle() then return false end
            for _, st in ipairs(self.steps) do
                if st.stage == 2 or st.stage == 3 then st.stage = 11 end
            end
            return true
        end
        self:Do(found.path, 11, "f2l", SIDES[found.k], SIDES[found.k])
        done = {}
        for k = 1, 4 do if pairSolved(k) then done[#done + 1] = k end end
    end
    return true
end

local OLL_EDGE_ALGS = {
    { tokens = Parse(YCROSS), name = "ycross" },
    { tokens = Parse(YCROSS_L), name = "ycrossL" },
}
function Run:OLLEdges()
    local col = self.col
    local chain = BlockSearch(self.st, function(st)
        for k = 1, 4 do if st[Idx({ "U", SIDES[k] }, "U")] ~= col.U then return false end end
        return true
    end, OLL_EDGE_ALGS, 2, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 12, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 12, blk.alg.name, "F", "apply")
    end
    return true
end

local OCLL = {
    { seq = SUNE, name = "sune" }, { seq = ANTISUNE, name = "antisune" },
    { seq = "R U R' U R U' R' U R U2 R'", name = "ocllH" },
    { seq = "R U2 R2 U' R2 U' R2 U2 R", name = "ocllPi" },
    { seq = "R2 D R' U2 R D' R' U2 R'", name = "ocllU" },
    { seq = "F R' F' L F R F' L'", name = "ocllT" },
    { seq = "F' L F R' F' L' F R", name = "ocllL" },
}
local OCLL_ALGS = {}
for _, o in ipairs(OCLL) do OCLL_ALGS[#OCLL_ALGS + 1] = { tokens = Parse(o.seq), name = o.name } end

function Run:F2LIntact(st)
    return self:F2LSolvedUpTo({ 1, 2, 3, 4 }, st)
end

function Run:OLLCorners()
    local col = self.col
    local chain = BlockSearch(self.st, function(st)
        for k = 1, 4 do
            if st[Idx({ "U", SIDES[k] }, "U")] ~= col.U then return false end
            if st[Idx({ "U", SIDES[k], SIDES[k % 4 + 1] }, "U")] ~= col.U then return false end
        end
        return self:F2LIntact(st)
    end, OCLL_ALGS, 2, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 13, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 13, blk.alg.name, "F", "apply")
    end
    return true
end

local TPERM = "R U R' U' R' F R2 U' R' U' R U R' F'"
local YPERM = "F R U' R' U' R U R' F' R U R' U' R' F R F'"
local UAPERM = "R U' R U R U R U' R' U' R2"
local UBPERM = "R2 U R U R' U' R' U' R' U R'"
local HPERM = "R2 U2 R U2 R2 U2 R2 U2 R U2 R2"

local function TopCornersSolvedAfterAUF(st, col)
    for _, pre in ipairs(U_PRE) do
        local s2 = Try(st, pre)
        local ok = true
        for k = 1, 4 do if not CornerSolved(s2, col, "U", k) then ok = false break end end
        if ok then return pre end
    end
end

function Run:PLLCorners()
    local col = self.col
    local chain = BlockSearch(self.st, function(st)
        return TopCornersSolvedAfterAUF(st, col) ~= nil and self:F2LIntact(st)
    end, { { tokens = Parse(TPERM), name = "tperm" }, { tokens = Parse(YPERM), name = "yperm" } }, 2, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 14, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 14, blk.alg.name, "F", "apply")
    end
    return true
end

function Run:PLLEdges()
    local col = self.col
    local function solved(st)
        for _, pre in ipairs(U_PRE) do
            local s2 = Try(st, pre)
            local ok = true
            for k = 1, 4 do
                if not CornerSolved(s2, col, "U", k) or not EdgeSolved(s2, col, "U", SIDES[k]) then ok = false break end
            end
            if ok then return pre end
        end
    end
    local chain = BlockSearch(self.st, function(st) return solved(st) ~= nil and self:F2LIntact(st) end, {
        { tokens = Parse(UAPERM), name = "uaperm" }, { tokens = Parse(UBPERM), name = "ubperm" },
        { tokens = Parse(HPERM), name = "hperm" },
    }, 2, true)
    if not chain then return false end
    for _, blk in ipairs(chain) do
        if #blk.pre > 0 then self:Do(blk.pre, 15, "auf", "F", "align") end
        self:Do(blk.alg.tokens, 15, blk.alg.name, "F", "apply")
    end
    local pre = solved(self.st)
    if not pre then return false end
    if #pre > 0 then self:Do(pre, 15, "auf", "F", "align") end
    return true
end

-- stage order per method
S.ORDER = {
    beginner = { "Cross", "Corners", "Middle", "YellowCross", "YellowEdges", "YellowCornersPlace", "YellowCornersOrient" },
    speed = { "Cross", "F2L", "OLLEdges", "OLLCorners", "PLLCorners", "PLLEdges" },
    two = { "Corners", "YellowCornersPlace", "YellowCornersOrient" },
}

-- internals for the 4x4 solver
S.NewRun = NewRun
S.Merge = Merge
S.Internal = {
    Idx = Idx, EDGES = EDGES, CORNERS = CORNERS, CornerSolved = CornerSolved, EdgeSolved = EdgeSolved,
    KEY = KEY, FACELETS = FACELETS, U_PRE = U_PRE, Try = Try, CENTER = CENTER,
}

-- Solve. Returns steps (list) or nil, err. method: "beginner" (default) or "speed".
function S.Solve(st, is2, method)
    local r = NewRun(st, is2)
    local order = is2 and S.ORDER.two or S.ORDER[method or "beginner"] or S.ORDER.beginner
    for _, name in ipairs(order) do
        -- no pcall here: the tutorial runs the solver in a coroutine (errors are caught there)
        if not r[name](r) then return nil, "solver failed in " .. name end
    end
    if is2 then
        -- only corners exist on a 2x2 (virtual edges are ignored)
        for k = 1, 4 do
            if not CornerSolved(r.st, r.col, "U", k) or not CornerSolved(r.st, r.col, "D", k) then
                return nil, "solver failed: corners"
            end
        end
    elseif not S.IsSolvedFacelets(r.st) then
        return nil, "solver failed: not solved"
    end
    return Merge(r.steps), r.col
end

function S.SolveCube(cube, method)
    if cube.n == 4 and FC.Solver4 then return FC.Solver4.Solve(cube, method) end
    if cube.n ~= 3 and cube.n ~= 2 then return nil, "size" end
    return S.Solve(S.FaceletsFromCube(cube), cube.n == 2, method)
end

S.SIDES = SIDES
S.ALGS = {
    cornerR = { seq = "R U R'" }, cornerF = { seq = "F' U' F" }, cornerU = { seq = "R U2 R' U' R U R'" },
    lift = { seq = "R U R'" },
    right = { seq = RIGHT_INSERT }, left = { seq = LEFT_INSERT },
    ycross = { seq = YCROSS }, ycrossL = { seq = YCROSS_L },
    sune = { seq = SUNE }, antisune = { seq = ANTISUNE },
    niklas = { seq = NIKLAS },
    twist = { seq = TWIST .. "  x2" }, twistBack = { seq = TWIST_BACK .. "  x2" },
    auf = { seq = nil }, next = { seq = "U" }, cross = { seq = nil }, f2l = { seq = nil },
    ocllH = { seq = "R U R' U R U' R' U R U2 R'" }, ocllPi = { seq = "R U2 R2 U' R2 U' R2 U2 R" },
    ocllU = { seq = "R2 D R' U2 R D' R' U2 R'" }, ocllT = { seq = "F R' F' L F R F' L'" },
    ocllL = { seq = "F' L F R' F' L' F R" },
    tperm = { seq = TPERM }, yperm = { seq = YPERM }, uaperm = { seq = UAPERM }, ubperm = { seq = UBPERM },
    hperm = { seq = HPERM },
}
