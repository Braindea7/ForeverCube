-- ForeverCube - 4x4 tutorial solver (reduction method).
--   1 centres (bottom, top, sides)   2 pair the edges (slice - flip - slice)
--   3 solve like a 3x3 (beginner or speed method) with the two 4x4 parities:
--     OLL parity (one flipped edge) and PLL parity (two swapped edges).
-- The same ideas work on every bigger cube.
ForeverCube = ForeverCube or {}
local FC = ForeverCube
local Cube, S = FC.Cube, FC.Solver

local S4 = {}
FC.Solver4 = S4
local N = 4

local NORMAL = {
    U = { 0, 1, 0 }, D = { 0, -1, 0 }, F = { 0, 0, 1 },
    B = { 0, 0, -1 }, R = { 1, 0, 0 }, L = { -1, 0, 0 },
}
local OPP = { U = "D", D = "U", F = "B", B = "F", R = "L", L = "R" }
local SIDES = { "F", "R", "B", "L" }

---------------------------------------------------------------- facelets + moves
local KEY, NF = {}, 0
do
    local c = Cube.New(N)
    for i, s in ipairs(c.stickers) do
        KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])] = i
        NF = i
    end
end

local function K(x, y, z, face)
    local n = NORMAL[face]
    return KEY[Cube.Key(x, y, z, n[1], n[2], n[3])]
end

local MOVES = {} -- name -> { axis, layer, q, src }
do
    for axis = 1, 3 do
        for layer = -3, 3, 2 do
            for _, q in ipairs({ 1, -1, 2 }) do
                local name = Cube.MoveName(N, axis, layer, q)
                local c = Cube.New(N)
                for i, s in ipairs(c.stickers) do s.c = i end
                Cube.Turn(c, axis, layer, q)
                local src = {}
                for _, s in ipairs(c.stickers) do
                    src[KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])]] = s.c
                end
                MOVES[name] = { axis, layer, q, src }
            end
        end
    end
end
S4.MOVES = MOVES

local function Apply(st, name)
    local src = MOVES[name][4]
    local out = {}
    for j = 1, NF do out[j] = st[src[j]] end
    return out
end

local function Parse(seq)
    local out = {}
    for t in string.gmatch(seq or "", "%S+") do
        assert(MOVES[t], "unknown 4x4 move " .. t)
        out[#out + 1] = t
    end
    return out
end
S4.Parse = Parse

local function Try(st, list)
    for _, t in ipairs(list) do st = Apply(st, t) end
    return st
end

local function Cat(...)
    local out = {}
    for _, l in ipairs({ ... }) do
        if type(l) == "string" then l = Parse(l) end
        for _, t in ipairs(l) do out[#out + 1] = t end
    end
    return out
end

local function FaceTok(face, q)
    return face .. ((q == 1 and "") or (q == -1 and "'") or "2")
end
local POWERS = { {}, nil, nil, nil }
local function FacePowers(face)
    return { {}, { FaceTok(face, 1) }, { FaceTok(face, 2) }, { FaceTok(face, -1) } }
end

---------------------------------------------------------------- geometry
-- centre stickers of a face
local CENTERS = {}
-- edge slots: { a, b, w = { {ia, ib}, {ia, ib} } }
local SLOTS = {}
do
    for face, n in pairs(NORMAL) do
        local list = {}
        local axis = (n[1] ~= 0 and 1) or (n[2] ~= 0 and 2) or 3
        local a1, a2 = axis % 3 + 1, (axis + 1) % 3 + 1
        for _, u in ipairs({ -1, 1 }) do
            for _, v in ipairs({ -1, 1 }) do
                local p = { n[1] * 3, n[2] * 3, n[3] * 3 }
                p[a1], p[a2] = u, v
                list[#list + 1] = K(p[1], p[2], p[3], face)
            end
        end
        CENTERS[face] = list
    end
    local fl = { "U", "D", "F", "B", "R", "L" }
    for i = 1, 6 do
        for j = i + 1, 6 do
            local a, b = fl[i], fl[j]
            if OPP[a] ~= b then
                local na, nb = NORMAL[a], NORMAL[b]
                local p = { 3 * (na[1] + nb[1]), 3 * (na[2] + nb[2]), 3 * (na[3] + nb[3]) }
                local free
                for ax = 1, 3 do if p[ax] == 0 then free = ax end end
                local w = {}
                for _, t in ipairs({ -1, 1 }) do
                    local q = { p[1], p[2], p[3] }
                    q[free] = t
                    w[#w + 1] = { K(q[1], q[2], q[3], a), K(q[1], q[2], q[3], b) }
                end
                SLOTS[#SLOTS + 1] = { a = a, b = b, w = w }
            end
        end
    end
end

local function CenterCount(st, face, color)
    local c = 0
    for _, i in ipairs(CENTERS[face]) do if st[i] == color then c = c + 1 end end
    return c
end

local function Paired(st, slot)
    local w1, w2 = slot.w[1], slot.w[2]
    return st[w1[1]] == st[w2[1]] and st[w1[2]] == st[w2[2]]
end

local function PairedCount(st)
    local c = 0
    for _, sl in ipairs(SLOTS) do if Paired(st, sl) then c = c + 1 end end
    return c
end

---------------------------------------------------------------- run helper
local Run = {}
Run.__index = Run

function Run:Do(list, stage, alg, front, seqText)
    if type(list) == "string" then list = Parse(list) end
    for i, t in ipairs(list) do
        self.st = Apply(self.st, t)
        local m = MOVES[t]
        self.steps[#self.steps + 1] = {
            tok = t, axis = m[1], layer = m[2], q = m[3],
            stage = stage, alg = alg, front = front or "F", seqText = seqText,
            algPos = i, algLen = #list,
        }
    end
end

function Run:CentersDone(list)
    for _, f in ipairs(list) do
        if CenterCount(self.st, f, self.target[f]) < 4 then return false end
    end
    return true
end

local function CentersIntact(st, target, faces)
    for _, f in ipairs(faces) do
        if CenterCount(st, f, target[f]) < 4 then return false end
    end
    return true
end

-- slice through faces T and S that moves S's stickers onto T
local function SliceCandidates(T, Sf)
    local out = {}
    local nt, ns = NORMAL[T], NORMAL[Sf]
    if OPP[T] == Sf then
        local tAxis = (nt[1] ~= 0 and 1) or (nt[2] ~= 0 and 2) or 3
        for axis = 1, 3 do
            if axis ~= tAxis then
                for _, layer in ipairs({ -1, 1 }) do out[#out + 1] = { axis, layer, 2 } end
            end
        end
    else
        local axis
        for ax = 1, 3 do if nt[ax] == 0 and ns[ax] == 0 then axis = ax end end
        for _, q in ipairs({ 1, -1 }) do
            local x, y, z = Cube.Rot(ns[1], ns[2], ns[3], axis, q)
            if x == nt[1] and y == nt[2] and z == nt[3] then
                for _, layer in ipairs({ -1, 1 }) do out[#out + 1] = { axis, layer, q } end
            end
        end
    end
    return out
end

function Run:BuildCenter(T, stage, completed)
    local color = self.target[T]
    local guard = 0
    while CenterCount(self.st, T, color) < 4 do
        guard = guard + 1
        if guard > 12 then return false end
        local have = CenterCount(self.st, T, color)
        local best
        for _, Sf in ipairs({ "U", "D", "F", "B", "R", "L" }) do
            local isDone = false
            for _, f in ipairs(completed) do if f == Sf then isDone = true end end
            if S4.yield then S4.yield() end
            if Sf ~= T and not isDone and CenterCount(self.st, Sf, color) > 0 then
                for _, sl in ipairs(SliceCandidates(T, Sf)) do
                    local sName = Cube.MoveName(N, sl[1], sl[2], sl[3])
                    local qi = (sl[3] == 2) and 2 or -sl[3]
                    local sBack = Cube.MoveName(N, sl[1], sl[2], qi)
                    for _, tp in ipairs(FacePowers(T)) do
                        for _, sp in ipairs(FacePowers(Sf)) do
                            local len0 = #tp + #sp + 3
                            if not best or len0 < best.len then
                                local pre = Try(self.st, Cat(tp, sp))
                                for _, tz in ipairs({ 1, -1, 2 }) do
                                    local tail = { sName, FaceTok(T, tz), sBack }
                                    local st2 = Try(pre, tail)
                                    if CenterCount(st2, T, color) > have and CentersIntact(st2, self.target, completed) then
                                        best = { list = Cat(tp, sp, tail), len = len0, tail = tail }
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        if not best then return false end
        self:Do(best.list, stage, "center", T, table.concat(best.tail, " "))
    end
    return true
end

---------------------------------------------------------------- edges
-- rewrite a sequence written for front = F so that SIDES[k] is the front
local function Rel4(k, seq)
    local map = {
        F = SIDES[(k - 1) % 4 + 1], R = SIDES[k % 4 + 1],
        B = SIDES[(k + 1) % 4 + 1], L = SIDES[(k + 2) % 4 + 1], U = "U", D = "D",
    }
    local out = {}
    for t in string.gmatch(seq, "%S+") do
        local pre, face, suf = t:match("^(%d*)([UDFBRL])(.*)$")
        out[#out + 1] = pre .. map[face] .. suf
    end
    return table.concat(out, " ")
end

local FLIPS = { "R U R' F R' F' R", "L' U' L F' L F L'" }
local PAIR_MACROS = {}
for k = 1, 4 do
    for _, slice in ipairs({ "2U", "2D" }) do
        for _, dir in ipairs({ "", "'" }) do
            local back = (dir == "") and "'" or ""
            for _, flip in ipairs(FLIPS) do
                PAIR_MACROS[#PAIR_MACROS + 1] = slice .. dir .. " " .. Rel4(k, flip) .. " " .. slice .. back
            end
        end
    end
end
for i, m in ipairs(PAIR_MACROS) do PAIR_MACROS[i] = { text = m, list = nil } end

-- Wing 3-cycles: inner slice, A B A', slice back, A B' A'  (commutators).
-- They only move three edge wings; centres and corners stay. Built once on demand.
local COMMS
local function InvTok(t)
    local pre, f, suf = t:match("^(%d*)([UDFBRL])(.*)$")
    if suf == "" then return pre .. f .. "'" elseif suf == "'" then return pre .. f end
    return t
end
local function BuildComms()
    if COMMS then return COMMS end
    COMMS = {}
    local faces = { "U", "D", "F", "B", "R", "L" }
    for _, sl in ipairs({ "2R", "2L", "2U", "2D", "2F", "2B" }) do
        for _, sq in ipairs({ "", "'" }) do
            for _, A in ipairs(faces) do
                if S4.yield then S4.yield() end
                for _, B in ipairs(faces) do
                    if A ~= B and OPP[A] ~= B then
                        for _, a in ipairs({ "", "'" }) do
                            for _, b in ipairs({ "", "'", "2" }) do
                                local list = { sl .. sq, A .. a, B .. b, InvTok(A .. a), InvTok(sl .. sq),
                                    A .. a, InvTok(B .. b), InvTok(A .. a) }
                                -- keep only true 3-cycles of wings (checked on a solved cube)
                                local c = Cube.New(N)
                                for _, t in ipairs(list) do local m = MOVES[t]; Cube.Turn(c, m[1], m[2], m[3]) end
                                local bad, other = 0, 0
                                for _, s in ipairs(c.stickers) do
                                    if s.c ~= Cube.FACE_COLOR[Cube.FaceOf(s[4], s[5], s[6])] then
                                        local big = (math.abs(s[1]) == 3 and 1 or 0) + (math.abs(s[2]) == 3 and 1 or 0)
                                            + (math.abs(s[3]) == 3 and 1 or 0)
                                        if big == 2 then bad = bad + 1 else other = other + 1 end
                                    end
                                end
                                if other == 0 and bad == 6 then
                                    COMMS[#COMMS + 1] = { text = table.concat(list, " "), list = list }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return COMMS
end
local OUTER = {}
for _, f in ipairs({ "U", "D", "F", "B", "R", "L" }) do
    for _, q in ipairs({ 1, -1, 2 }) do OUTER[#OUTER + 1] = FaceTok(f, q) end
end
S4.OLL_PARITY = "2R2 B2 U2 2L U2 2R' U2 2R U2 F2 2R F2 2L' B2 2R2"
S4.PLL_PARITY = "2R2 U2 2R2 U2 2U2 2R2 U2 2U2"

local function Setups(depth)
    if depth == 0 then return { {} } end
    local out = {}
    if depth == 1 then
        for _, a in ipairs(OUTER) do out[#out + 1] = { a } end
    else
        for _, a in ipairs(OUTER) do
            for _, b in ipairs(OUTER) do
                if a:sub(1, 1) ~= b:sub(1, 1) then out[#out + 1] = { a, b } end
            end
        end
    end
    return out
end

---------------------------------------------------------------- last edges: targeted wing cycles
-- wing positions: each of the 24 wing slots, identified through its stickers
local WING_POS, POS_STICKERS = {}, {}
for _, sl in ipairs(SLOTS) do
    for _, w in ipairs(sl.w) do
        POS_STICKERS[#POS_STICKERS + 1] = w
        WING_POS[w[1]] = #POS_STICKERS
        WING_POS[w[2]] = #POS_STICKERS
    end
end
local DEST4 = {}
local function Dest(name)
    local d = DEST4[name]
    if not d then
        d = {}
        local src = MOVES[name][4]
        for j = 1, NF do d[src[j]] = j end
        DEST4[name] = d
    end
    return d
end
local function MovePos(p, list)
    local f = POS_STICKERS[p][1]
    for _, t in ipairs(list) do f = Dest(t)[f] end
    return WING_POS[f]
end
local function InvList(list)
    local out = {}
    for i = #list, 1, -1 do out[#out + 1] = InvTok(list[i]) end
    return out
end
local function CycleKey(a, b, c)
    if b < a and b < c then a, b, c = b, c, a elseif c < a and c < b then a, b, c = c, a, b end
    return a * 10000 + b * 100 + c
end
local COMM_BY_CYCLE
local function CommTable()
    if COMM_BY_CYCLE then return COMM_BY_CYCLE end
    COMM_BY_CYCLE = {}
    for _, cm in ipairs(BuildComms()) do
        local moved = {}
        for p = 1, #POS_STICKERS do
            local q = MovePos(p, cm.list)
            if q ~= p then moved[#moved + 1] = { p, q } end
        end
        if #moved == 3 then
            local nxt = {}
            for _, m in ipairs(moved) do nxt[m[1]] = m[2] end
            local a = moved[1][1]
            local b = nxt[a]
            local c = nxt[b]
            local key = CycleKey(a, b, c)
            if not COMM_BY_CYCLE[key] then COMM_BY_CYCLE[key] = cm end
        end
    end
    return COMM_BY_CYCLE
end

-- moves that send the content of wing p to q, q to r and r to p (or nil)
local function CycleMoves(p, q, r)
    local tbl = CommTable()
    for depth = 0, 2 do
        for _, setup in ipairs(Setups(depth)) do
            local cm = tbl[CycleKey(MovePos(p, setup), MovePos(q, setup), MovePos(r, setup))]
            if cm then return Cat(setup, cm.list, InvList(setup)), cm.text end
        end
    end
end

function Run:UnpairedWings()
    local list = {}
    for _, sl in ipairs(SLOTS) do
        if not Paired(self.st, sl) then
            for _, w in ipairs(sl.w) do list[#list + 1] = WING_POS[w[1]] end
        end
    end
    return list
end

-- one or two wing 3-cycles that raise the number of paired edges
function Run:FinishWings()
    local have = PairedCount(self.st)
    local U = self:UnpairedWings()
    if #U > 6 then return false end
    local cycles = {}
    for i = 1, #U do
        for j = 1, #U do
            for k = 1, #U do
                if i ~= j and j ~= k and i ~= k and U[i] < U[j] and U[i] < U[k] then
                    local moves, text = CycleMoves(U[i], U[j], U[k])
                    if moves then cycles[#cycles + 1] = { moves = moves, text = text } end
                end
            end
        end
    end
    for _, c1 in ipairs(cycles) do
        local st1 = Try(self.st, c1.moves)
        if PairedCount(st1) > have then
            self:Do(c1.moves, 23, "wingCycle", "F", c1.text)
            return true
        end
    end
    for _, c1 in ipairs(cycles) do
        local st1 = Try(self.st, c1.moves)
        for _, c2 in ipairs(cycles) do
            if PairedCount(Try(st1, c2.moves)) > have then
                self:Do(c1.moves, 23, "wingCycle", "F", c1.text)
                self:Do(c2.moves, 23, "wingCycle", "F", c2.text)
                return true
            end
        end
    end
    return false
end

-- edge parity on an unpaired edge: bring it to the front-top, swap its wings, bring it back
function Run:ParityOnUnpaired()
    local uf
    for _, sl in ipairs(SLOTS) do
        if (sl.a == "U" and sl.b == "F") or (sl.a == "F" and sl.b == "U") then uf = sl end
    end
    for depth = 0, 2 do
        for _, setup in ipairs(Setups(depth)) do
            if not Paired(Try(self.st, setup), uf) then
                local list = Cat(setup, S4.OLL_PARITY, InvList(setup))
                self:Do(list, 23, "edgeFlip", "F", S4.OLL_PARITY)
                return true
            end
        end
    end
    return false
end

function Run:PairEdges()
    local all = { "U", "D", "F", "B", "R", "L" }
    local guard = 0
    while PairedCount(self.st) < 12 do
        guard = guard + 1
        if guard > 30 then return false end
        local have = PairedCount(self.st)
        local found
        for depth = 0, 2 do
            for _, setup in ipairs(Setups(depth)) do
                local pre = Try(self.st, setup)
                for _, macro in ipairs(PAIR_MACROS) do
                    macro.list = macro.list or Parse(macro.text)
                    local st2 = Try(pre, macro.list)
                    if PairedCount(st2) > have and CentersIntact(st2, self.target, all) then
                        found = { setup = setup, macro = macro.text, list = macro.list }
                        break
                    end
                end
                if found then break end
                if depth <= 1 then
                    for _, cm in ipairs(BuildComms()) do
                        local st2 = Try(pre, cm.list)
                        if PairedCount(st2) > have then
                            found = { setup = setup, macro = cm.text, list = cm.list, comm = true }
                            break
                        end
                    end
                    if found then break end
                end
                if have >= 10 then
                    -- odd wing swap (edge parity): fix it at the front of the top layer
                    local st2 = Try(pre, Parse(S4.OLL_PARITY))
                    if PairedCount(st2) > have and CentersIntact(st2, self.target, all) then
                        found = { setup = setup, macro = S4.OLL_PARITY, list = Parse(S4.OLL_PARITY), flip = true }
                        break
                    end
                end
                if S4.yield then S4.yield() end
            end
            if found then break end
        end
        if found then
            if #found.setup > 0 then self:Do(found.setup, 23, "edgeSetup", "F") end
            self:Do(found.list, 23, (found.flip and "edgeFlip") or (found.comm and "wingCycle") or "pairEdge", "F", found.macro)
        elseif not self:FinishWings() then
            -- the wings are in an odd order: swap the wings of one unpaired edge first
            self.parityUsed = (self.parityUsed or 0) + 1
            if self.parityUsed > 2 or not self:ParityOnUnpaired() then return false end
            if not self:FinishWings() and PairedCount(self.st) < 12 then
                -- continue the normal loop; it may pair the rest now
            end
        end
    end
    return true
end

---------------------------------------------------------------- reduction to 3x3
local I3 = S.Internal
local function Reduce(st)
    local st3 = {}
    for i, f in ipairs(I3.FACELETS) do
        local p = { f[1], f[2], f[3] }
        for ax = 1, 3 do
            if p[ax] == 2 then p[ax] = 3 elseif p[ax] == -2 then p[ax] = -3 else p[ax] = -1 end
        end
        local face = Cube.FaceOf(f[4], f[5], f[6])
        st3[i] = st[K(p[1], p[2], p[3], face)]
    end
    return st3
end
S4.Reduce = Reduce

-- parity helpers on the reduced cube (only the top layer is unsolved)
local function PermParity(perm)
    local seen, parity = {}, 0
    for i = 1, #perm do
        if not seen[i] then
            local len, j = 0, i
            while not seen[j] do seen[j] = true; j = perm[j]; len = len + 1 end
            parity = parity + (len - 1)
        end
    end
    return parity % 2
end

local function TopEdgeFlipOdd(st3, col)
    local bad = 0
    for k = 1, 4 do
        if st3[I3.Idx({ "U", SIDES[k] }, "U")] ~= col.U then bad = bad + 1 end
    end
    return bad % 2 == 1
end

local function TopPermMismatch(st3, col)
    local cperm, eperm = {}, {}
    for k = 1, 4 do
        local a, b = SIDES[k], SIDES[k % 4 + 1]
        -- corner in slot k: find which slot its colours belong to
        local cs = { st3[I3.Idx({ "U", a, b }, "U")], st3[I3.Idx({ "U", a, b }, a)], st3[I3.Idx({ "U", a, b }, b)] }
        for j = 1, 4 do
            local ja, jb = SIDES[j], SIDES[j % 4 + 1]
            local want = { [col.U] = true, [col[ja]] = true, [col[jb]] = true }
            if want[cs[1]] and want[cs[2]] and want[cs[3]] then cperm[k] = j end
        end
        local side = st3[I3.Idx({ "U", a }, a)]
        local other = st3[I3.Idx({ "U", a }, "U")]
        for j = 1, 4 do
            if side == col[SIDES[j]] or other == col[SIDES[j]] then eperm[k] = j end
        end
    end
    for k = 1, 4 do if not cperm[k] or not eperm[k] then return false end end
    return PermParity(cperm) ~= PermParity(eperm)
end

---------------------------------------------------------------- main
local function ChooseTargets(st)
    -- bottom white, top yellow, sides in the scheme order, rotated to fit best
    local cyc = { 3, 5, 4, 6 }
    local best, bestScore
    for r = 0, 3 do
        local t = { D = 2, U = 1 }
        local score = 0
        for k = 1, 4 do
            t[SIDES[k]] = cyc[(k - 1 + r) % 4 + 1]
            score = score + CenterCount(st, SIDES[k], t[SIDES[k]])
        end
        if not bestScore or score > bestScore then best, bestScore = t, score end
    end
    return best
end

function S4.Solve(cube, method)
    local st = {}
    for _, s in ipairs(cube.stickers) do
        st[KEY[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])]] = s.c
    end
    local r = setmetatable({ st = st, steps = {} }, Run)
    r.target = ChooseTargets(st)
    -- 1 centres
    local order = { { "D", 20 }, { "U", 21 }, { "F", 22 }, { "R", 22 }, { "B", 22 } }
    local completed = {}
    for _, o in ipairs(order) do
        if not r:BuildCenter(o[1], o[2], completed) then return nil, "centers " .. o[1] end
        completed[#completed + 1] = o[1]
    end
    if not r:CentersDone({ "U", "D", "F", "B", "R", "L" }) then return nil, "centers" end
    -- 2 edges
    if not r:PairEdges() then return nil, "edges" end
    -- 3 like a 3x3
    method = (method == "speed") and "speed" or "beginner"
    local names = S.ORDER[method]
    local run3 = S.NewRun(Reduce(r.st), false)
    local col = run3.col
    for _, name in ipairs(names) do
        run3.st = Reduce(r.st)
        if (method == "beginner" and name == "YellowCross") or (method == "speed" and name == "OLLEdges") then
            if TopEdgeFlipOdd(run3.st, col) then
                r:Do(S4.OLL_PARITY, 24, "ollParity", "F", S4.OLL_PARITY)
                run3.st = Reduce(r.st)
            end
        end
        if (method == "beginner" and name == "YellowEdges") or (method == "speed" and name == "PLLCorners") then
            if TopPermMismatch(run3.st, col) then
                r:Do(S4.PLL_PARITY, 25, "pllParity", "F", S4.PLL_PARITY)
                run3.st = Reduce(r.st)
            end
        end
        run3.steps = {}
        if not run3[name](run3) then return nil, "3x3 " .. name end
        for _, st3 in ipairs(run3.steps) do
            local f, m = st3.tok:sub(1, 1), st3.tok:sub(2)
            r.st = Apply(r.st, st3.tok)
            local mv = MOVES[st3.tok]
            local step = {}
            for k2, v2 in pairs(st3) do step[k2] = v2 end
            step.axis, step.layer, step.q = mv[1], mv[2], mv[3]
            local _ = f .. m
            r.steps[#r.steps + 1] = step
        end
    end
    -- verify on the real model
    local check = Cube.Copy(cube)
    for _, s in ipairs(r.steps) do Cube.Turn(check, s.axis, s.layer, s.q) end
    if not Cube.IsSolved(check) then return nil, "not solved" end
    return S4.Merge(r.steps), col
end

-- merge consecutive turns of the same layer
function S4.Merge(steps)
    local out = {}
    for _, s in ipairs(steps) do
        local last = out[#out]
        if last and last.axis == s.axis and last.layer == s.layer then
            local v = ((last.q % 4) + (s.q % 4)) % 4
            if v == 0 then
                out[#out] = nil
            else
                last.q = (v == 3) and -1 or v
                last.tok = Cube.MoveName(N, last.axis, last.layer, last.q)
            end
        else
            local copy = {}
            for k2, v2 in pairs(s) do copy[k2] = v2 end
            out[#out + 1] = copy
        end
    end
    return out
end
