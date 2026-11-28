-- ForeverCube - Cube model
-- Pure Lua (no WoW API) so it can be tested outside the game.
--
-- Coordinates use doubled units so even and odd cubes share one scheme:
-- a cubie centre has coordinates in {-(n-1), -(n-3), ..., n-1}; the cube
-- surface lies at +-n. Every sticker stores its cubie position and its
-- outward normal. A move turns one layer (all stickers with the same
-- coordinate on one axis) by a multiple of 90 degrees. Because the model
-- only ever moves whole layers, the rules of the puzzle cannot be broken.

ForeverCube = ForeverCube or {}
local FC = ForeverCube

local Cube = {}
FC.Cube = Cube

-- axis (1 = x, 2 = y, 3 = z) and sign of each face's outward normal.
-- x points right, y up, z towards the viewer (front).
Cube.FACES = {
    U = { 2, 1 }, D = { 2, -1 },
    F = { 3, 1 }, B = { 3, -1 },
    R = { 1, 1 }, L = { 1, -1 },
}
Cube.FACE_ORDER = { "U", "D", "F", "B", "R", "L" }
-- Solved colour per face (index into the palette). Opposite pairs: 1-2, 3-4, 5-6.
Cube.FACE_COLOR = { U = 1, D = 2, F = 3, B = 4, R = 5, L = 6 }
Cube.OPPOSITE_COLOR = { 2, 1, 4, 3, 6, 5 }

local AXIS_FACE = { { [1] = "R", [-1] = "L" }, { [1] = "U", [-1] = "D" }, { [1] = "F", [-1] = "B" } }
Cube.AXIS_FACE = AXIS_FACE

-- Integer 90 degree rotation (right-hand rule) of a vector around an axis.
local function Rot(x, y, z, axis, q)
    q = q % 4
    for _ = 1, q do
        if axis == 1 then
            y, z = -z, y
        elseif axis == 2 then
            x, z = z, -x
        else
            x, y = -y, x
        end
    end
    return x, y, z
end
Cube.Rot = Rot

function Cube.FaceOf(nx, ny, nz)
    if nx ~= 0 then return AXIS_FACE[1][nx] end
    if ny ~= 0 then return AXIS_FACE[2][ny] end
    return AXIS_FACE[3][nz]
end

function Cube.New(n)
    n = math.max(2, math.min(10, math.floor(tonumber(n) or 3)))
    local cube = { n = n, stickers = {}, moves = 0, history = {} }
    local list = cube.stickers
    for _, face in ipairs(Cube.FACE_ORDER) do
        local axis, sign = Cube.FACES[face][1], Cube.FACES[face][2]
        local color = Cube.FACE_COLOR[face]
        for i = -(n - 1), n - 1, 2 do
            for j = -(n - 1), n - 1, 2 do
                local p = { 0, 0, 0 }
                local nv = { 0, 0, 0 }
                p[axis] = sign * (n - 1)
                nv[axis] = sign
                local a1 = axis % 3 + 1
                local a2 = a1 % 3 + 1
                p[a1] = i
                p[a2] = j
                -- centre stickers carry the face rune (odd: the centre, even >= 4: the inner 2x2)
                local rune = (n % 2 == 1 and i == 0 and j == 0)
                    or (n % 2 == 0 and n >= 4 and math.abs(i) == 1 and math.abs(j) == 1)
                list[#list + 1] = { p[1], p[2], p[3], nv[1], nv[2], nv[3], c = color, id = #list + 1, rune = rune or nil }
            end
        end
    end
    return cube
end

function Cube.Copy(cube)
    local copy = { n = cube.n, stickers = {}, moves = cube.moves or 0, history = {} }
    for i, s in ipairs(cube.stickers) do
        copy.stickers[i] = { s[1], s[2], s[3], s[4], s[5], s[6], c = s.c, id = s.id, rune = s.rune }
    end
    for i, m in ipairs(cube.history or {}) do copy.history[i] = { m[1], m[2], m[3] } end
    return copy
end

-- Turn the layer `layer` (doubled coordinate) around `axis` by q quarter
-- turns (+1 = +90 degrees around the positive axis, -1, or 2).
function Cube.Turn(cube, axis, layer, q)
    local list = cube.stickers
    for i = 1, #list do
        local s = list[i]
        if s[axis] == layer then
            s[1], s[2], s[3] = Rot(s[1], s[2], s[3], axis, q)
            s[4], s[5], s[6] = Rot(s[4], s[5], s[6], axis, q)
        end
    end
end

-- Player move: applied, counted and remembered for undo.
function Cube.ApplyMove(cube, axis, layer, q, noHistory)
    Cube.Turn(cube, axis, layer, q)
    if not noHistory then
        cube.moves = (cube.moves or 0) + 1
        local h = cube.history
        h[#h + 1] = { axis, layer, q }
        if #h > 500 then table.remove(h, 1) end
    end
end

function Cube.IsValidLayer(n, layer)
    return layer >= -(n - 1) and layer <= n - 1 and (layer + n - 1) % 2 == 0
end

-- Face notation -> internal move. depth 1 = outer layer. q: 1 = clockwise
-- (seen from that face), -1 = counter-clockwise, 2 = half turn.
function Cube.FaceMove(n, face, depth, q)
    local f = Cube.FACES[face]
    if not f then return nil end
    depth = math.max(1, math.min(n, depth or 1))
    local axis, sign = f[1], f[2]
    local layer = sign * (n - 1 - 2 * (depth - 1))
    local quarter = (q == 2) and 2 or (-sign * q)
    return axis, layer, quarter
end

function Cube.MoveName(n, axis, layer, quarter)
    local sign = (layer > 0 and 1) or (layer < 0 and -1) or 0
    local suffix
    if sign == 0 then
        -- middle slice of an odd cube (M follows L, E follows D, S follows F)
        local name = ({ "M", "E", "S" })[axis]
        local cw = (axis == 3) and -1 or 1
        if quarter == 2 or quarter == -2 then suffix = "2"
        elseif quarter == cw then suffix = ""
        else suffix = "'" end
        return name .. suffix
    end
    local face = AXIS_FACE[axis][sign]
    local depth = (n - 1 - math.abs(layer)) / 2 + 1
    if quarter == 2 or quarter == -2 then suffix = "2"
    elseif -sign * quarter == 1 then suffix = ""
    else suffix = "'" end
    return ((depth > 1) and tostring(depth) or "") .. face .. suffix
end

function Cube.IsSolved(cube)
    local seen = {}
    for _, s in ipairs(cube.stickers) do
        local k = s[4] * 9 + s[5] * 3 + s[6]
        local c = seen[k]
        if c == nil then
            seen[k] = s.c
        elseif c ~= s.c then
            return false
        end
    end
    return true
end

-- Random legal scramble. For odd cubes the exact middle slices are not used,
-- so the centre pieces keep the standard colour scheme (white bottom,
-- yellow top) which the tutorial relies on.
function Cube.Scramble(cube, count, rng)
    rng = rng or math.random
    local n = cube.n
    -- competition style lengths: 4x4 40, 5x5 60, 6x6 80, 7x7 100 ... 10x10 160
    count = count or ((n == 2 and 12) or (n == 3 and 25) or (20 * (n - 2)))
    local lastAxis, lastLayer
    local done = 0
    while done < count do
        local axis = rng(1, 3)
        local layer = -(n - 1) + 2 * (rng(1, n) - 1)
        local skip = (axis == lastAxis and layer == lastLayer) or (n % 2 == 1 and layer == 0)
        if not skip then
            local q = ({ 1, -1, 2 })[rng(1, 3)]
            Cube.Turn(cube, axis, layer, q)
            lastAxis, lastLayer = axis, layer
            done = done + 1
        end
    end
    cube.moves = 0
    cube.history = {}
    return cube
end

-- Sticker lookup by position and normal.
function Cube.Key(x, y, z, nx, ny, nz)
    return ((((x + 10) * 21 + (y + 10)) * 21 + (z + 10)) * 3 + (nx + 1)) * 9 + (ny + 1) * 3 + (nz + 1)
end

function Cube.BuildIndex(cube)
    local index = {}
    for _, s in ipairs(cube.stickers) do
        index[Cube.Key(s[1], s[2], s[3], s[4], s[5], s[6])] = s
    end
    return index
end
