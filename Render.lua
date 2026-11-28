-- ForeverCube - renderer.
-- 3D: every sticker is a texture stretched to an arbitrary quad with
-- Texture:SetVertexOffset (painter's algorithm over at most three blocks while
-- a layer turns). Net: flat unfolded cube, used as 2D view and as fallback
-- when the client cannot warp textures.
local FC = ForeverCube
local Cube = FC.Cube

local R = {
    yaw = -0.62, pitch = 0.55, zoom = 1.0, view = "bird",
    can3D = true, dirty = true,
}
FC.Render = R

local WHITE = "Interface\\Buttons\\WHITE8X8"
local sin, cos, abs, sqrt, max, min, floor = math.sin, math.cos, math.abs, math.sqrt, math.max, math.min, math.floor
local HALF_PI = math.pi / 2

-- Jewel palette: citrine, diamond, sapphire, emerald, ruby, amber
R.PALETTE = {
    { 0.98, 0.78, 0.16 },
    { 0.90, 0.92, 0.95 },
    { 0.12, 0.40, 0.90 },
    { 0.08, 0.66, 0.30 },
    { 0.84, 0.10, 0.14 },
    { 1.00, 0.48, 0.06 },
}
R.BODY = { 0.055, 0.047, 0.040 }
-- engraved symbols on the centre stickers: shaped (alpha) raid marker textures,
-- drawn dark so they look cut into the gem
local RAID_ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
R.RUNES = {
    RAID_ICON .. "1", -- yellow: star
    RAID_ICON .. "5", -- white: moon
    RAID_ICON .. "6", -- blue: square
    RAID_ICON .. "4", -- green: triangle
    RAID_ICON .. "7", -- red: cross
    RAID_ICON .. "2", -- orange: circle
}

local function RuneTex(self, i, st)
    local t = self.runes[i]
    if not t then
        t = self.canvas:CreateTexture(nil, "ARTWORK", nil, -5)
        t._sub, t._layer = -5, "ARTWORK"
        if t.SetDesaturated then t:SetDesaturated(true) end
        t:SetBlendMode("BLEND")
        self.runes[i] = t
    end
    if t._rune ~= st.c then
        t:SetTexture(R.RUNES[st.c] or R.RUNES[1])
        t:SetTexCoord(0, 1, 0, 1)
        t._rune = st.c
        local c = R.PALETTE[st.c] or R.PALETTE[1]
        t:SetVertexColor(c[1] * 0.22, c[2] * 0.22, c[3] * 0.22, 0.90)
    end
    return t
end

R.VIEWS = {
    bird = { yaw = -0.62, pitch = 0.55 },
    top = { yaw = 0, pitch = 1.36 },
}

---------------------------------------------------------------- textures
local function NewTex(parent, layer, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(WHITE)
    t._sub = sub or 0
    t._layer = layer or "ARTWORK"
    return t
end

local function SetSub(t, layer, sub)
    if t._sub ~= sub or t._layer ~= layer then
        t:SetDrawLayer(layer, sub)
        t._sub, t._layer = sub, layer
    end
end

-- Stretch tex over a quad given in canvas coordinates (origin bottom left):
-- bottom-left, bottom-right, top-left, top-right.
local function Quad(tex, anchor, x1, y1, x2, y2, x3, y3, x4, y4)
    local x0, xm = min(x1, x2, x3, x4), max(x1, x2, x3, x4)
    local y0, ym = min(y1, y2, y3, y4), max(y1, y2, y3, y4)
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", x0, y0)
    tex:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT", xm, ym)
    if R.can3D then
        tex:SetVertexOffset(1, x3 - x0, y3 - ym)
        tex:SetVertexOffset(2, x1 - x0, y1 - y0)
        tex:SetVertexOffset(3, x4 - xm, y4 - ym)
        tex:SetVertexOffset(4, x2 - xm, y2 - y0)
    end
    tex:Show()
end

local function Rect(tex, anchor, x0, y0, x1, y1)
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", x0, y0)
    tex:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT", x1, y1)
    if R.can3D then
        for i = 1, 4 do tex:SetVertexOffset(i, 0, 0) end
    end
    tex:Show()
end

local function Pool(list, parent, layer, sub, i)
    local t = list[i]
    if not t then
        t = NewTex(parent, layer, sub)
        list[i] = t
    end
    return t
end

function R:Init(canvas)
    self.canvas = canvas
    self.stickerBase, self.stickerGem, self.stickerShine = {}, {}, {}
    self.body, self.hl, self.arrows, self.runes = {}, {}, {}, {}
    local probe = canvas:CreateTexture(nil, "BACKGROUND")
    self.can3D = probe.SetVertexOffset ~= nil
    probe:Hide()
    self.hit = {}
    self:SetView(FC.db and FC.db.view or "bird")
end

function R:SetView(view)
    if view ~= "net" and not self.can3D then view = "net" end
    self.view = view
    local v = self.VIEWS[view]
    if v then
        self.yaw, self.pitch = v.yaw, v.pitch
    end
    self.dirty = true
end

function R:Orbit(dyaw, dpitch)
    if self.view == "net" then return end
    self.yaw = self.yaw + dyaw
    self.pitch = max(-HALF_PI + 0.01, min(HALF_PI - 0.01, self.pitch + dpitch))
    self.dirty = true
end

function R:Zoom(delta)
    self.zoom = max(0.55, min(1.8, self.zoom * (delta > 0 and 1.1 or 1 / 1.1)))
    self.dirty = true
end

---------------------------------------------------------------- turn animation
function R:StartTurn(axis, layer, q, speed)
    speed = speed or (FC.db and FC.db.speed) or 0.22
    self.anim = { axis = axis, layer = layer, q = q, t = 0, dur = speed * ((q == 2 or q == -2) and 1.5 or 1) }
    self.dirty = true
end

function R:StopTurn()
    if self.anim then
        self.anim = nil
        self.dirty = true
    end
end

function R:IsBusy()
    return false -- a new turn simply snaps the running animation
end

function R:OnUpdate(elapsed)
    local a = self.anim
    if a then
        a.t = a.t + elapsed
        if a.t >= a.dur then
            self.anim = nil
            if FC.OnTurnFinished then FC:OnTurnFinished() end
        end
        self.dirty = true
    end
    if self.dirty then
        self.dirty = false
        self:Draw()
    end
    if self.hlCount and self.hlCount > 0 then
        self.pulse = (self.pulse or 0) + elapsed
        local alpha = 0.30 + 0.22 * sin(self.pulse * 5)
        for i = 1, self.hlCount do self.hl[i]:SetAlpha(alpha) end
    end
end

---------------------------------------------------------------- camera
local cyw, syw, cpt, spt, DIST, SC, OX, OY = 1, 0, 1, 0, 30, 10, 0, 0
local EX, EY, EZ = 0, 0, 30 -- eye in world space

local function Project(x, y, z)
    local x1 = x * cyw + z * syw
    local z1 = -x * syw + z * cyw
    local y2 = y * cpt - z1 * spt
    local z2 = y * spt + z1 * cpt
    local f = DIST / (DIST - z2)
    return OX + x1 * f * SC, OY + y2 * f * SC
end
R.Project = function(_, x, y, z) return Project(x, y, z) end

local function SetupCamera(self, n)
    local w, h = self.canvas:GetWidth(), self.canvas:GetHeight()
    if not w or w <= 0 then w = 480 end
    if not h or h <= 0 then h = 480 end
    cyw, syw = cos(self.yaw), sin(self.yaw)
    cpt, spt = cos(self.pitch), sin(self.pitch)
    DIST = 9 * n
    SC = min(w, h) * 0.5 * 0.78 / (1.75 * n) * self.zoom
    OX, OY = w / 2, h / 2
    -- eye position in world space (inverse rotation of (0, 0, DIST))
    EX = -DIST * cpt * syw
    EY = DIST * spt
    EZ = DIST * cpt * cyw
end

-- rotate (x, y, z) by angle around axis (right-hand rule)
local function RotF(x, y, z, axis, c, s)
    if axis == 1 then
        return x, y * c - z * s, y * s + z * c
    elseif axis == 2 then
        return x * c + z * s, y, -x * s + z * c
    end
    return x * c - y * s, x * s + y * c, z
end

-- tangent unit axes of a face normal
local function Tangents(nx, ny, nz)
    if nx ~= 0 then return 0, 1, 0, 0, 0, 1 end
    if ny ~= 0 then return 0, 0, 1, 1, 0, 0 end
    return 1, 0, 0, 0, 1, 0
end

---------------------------------------------------------------- net layout
-- face -> grid cell, right vector, up vector
local NET = {
    F = { 0, 0, { 1, 0, 0 }, { 0, 1, 0 } },
    R = { 1, 0, { 0, 0, -1 }, { 0, 1, 0 } },
    B = { 2, 0, { -1, 0, 0 }, { 0, 1, 0 } },
    L = { -1, 0, { 0, 0, 1 }, { 0, 1, 0 } },
    U = { 0, 1, { 1, 0, 0 }, { 0, 0, -1 } },
    D = { 0, -1, { 1, 0, 0 }, { 0, 0, 1 } },
}
local NET_GAP = 0.12
local netN, netSC = 3, 10

local function NetSetup(self, n)
    local w, h = self.canvas:GetWidth(), self.canvas:GetHeight()
    if not w or w <= 0 then w = 480 end
    if not h or h <= 0 then h = 480 end
    netN = n
    local unit = 2 * n
    netSC = min(w / (unit * (4 + 3 * NET_GAP) + 8), h / (unit * (3 + 2 * NET_GAP) + 8))
    OX, OY = w / 2, h / 2
end

local function NetPoint(face, x, y, z)
    local f = NET[face]
    local unit = 2 * netN * (1 + NET_GAP)
    local cx = (f[1] - 0.5) * unit
    local cy = f[2] * unit
    local r, u = f[3], f[4]
    local lx = x * r[1] + y * r[2] + z * r[3]
    local ly = x * u[1] + y * u[2] + z * u[3]
    return OX + (cx + lx) * netSC, OY + (cy + ly) * netSC
end
R.NetPoint = function(_, face, x, y, z) return NetPoint(face, x, y, z) end

---------------------------------------------------------------- drawing
local function Shade(c, k)
    return min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k)
end

function R:HideFrom(list, first)
    for i, t in pairs(list) do
        if i >= first then t:Hide() end
    end
end

function R:Draw()
    if not self.canvas or not FC.db then return end
    local s = FC:Current()
    local cube = s.cube
    if self.view == "net" or not self.can3D then
        self:DrawNet(cube)
    else
        self:Draw3D(cube)
    end
    self:DrawHint(cube)
end

function R:Draw3D(cube)
    local n = cube.n
    SetupCamera(self, n)
    local canvas = self.canvas
    local anim = self.anim
    local ax, layer, ca, sa = 0, 0, 1, 0
    if anim then
        ax, layer = anim.axis, anim.layer
        local t = min(1, anim.t / anim.dur)
        local e = 1 - (1 - t) * (1 - t) * (1 - t) -- ease out
        local q = anim.q
        if q == -2 then q = 2 end
        local angle = -q * HALF_PI * (1 - e)
        ca, sa = cos(angle), sin(angle)
    end

    -- blocks: {lo, hi, rotating}; along anim axis (or one block)
    local boxes
    if anim then
        boxes = { { lo = layer - 1, hi = layer + 1, rot = true } }
        if layer - 1 > -n then boxes[#boxes + 1] = { lo = -n, hi = layer - 1 } end
        if layer + 1 < n then boxes[#boxes + 1] = { lo = layer + 1, hi = n } end
        local e = (ax == 1 and EX) or (ax == 2 and EY) or EZ
        for _, b in ipairs(boxes) do
            if e < b.lo then b.d = b.lo - e elseif e > b.hi then b.d = e - b.hi else b.d = -1 end
        end
        table.sort(boxes, function(p, q2) return p.d > q2.d end)
    else
        boxes = { { lo = -n, hi = n } }
        ax = 1
    end
    for r, b in ipairs(boxes) do b.rank = r - 1 end

    -- block bodies
    local bi = 0
    for _, b in ipairs(boxes) do
        local lo = { -n, -n, -n }
        local hi = { n, n, n }
        lo[ax], hi[ax] = b.lo, b.hi
        for a = 1, 3 do
            for sign = -1, 1, 2 do
                local nv = { 0, 0, 0 }
                nv[a] = sign
                local c = { (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2 }
                c[a] = (sign > 0) and hi[a] or lo[a]
                local a1 = a % 3 + 1
                local a2 = a1 % 3 + 1
                local u = { 0, 0, 0 }; u[a1] = (hi[a1] - lo[a1]) / 2
                local v = { 0, 0, 0 }; v[a2] = (hi[a2] - lo[a2]) / 2
                local cx, cy, cz = c[1], c[2], c[3]
                local nx, ny, nz = nv[1], nv[2], nv[3]
                local ux, uy, uz = u[1], u[2], u[3]
                local vx, vy, vz = v[1], v[2], v[3]
                if b.rot then
                    cx, cy, cz = RotF(cx, cy, cz, ax, ca, sa)
                    nx, ny, nz = RotF(nx, ny, nz, ax, ca, sa)
                    ux, uy, uz = RotF(ux, uy, uz, ax, ca, sa)
                    vx, vy, vz = RotF(vx, vy, vz, ax, ca, sa)
                end
                if (EX - cx) * nx + (EY - cy) * ny + (EZ - cz) * nz > 0 then
                    bi = bi + 1
                    local t = Pool(self.body, canvas, "ARTWORK", -8, bi)
                    SetSub(t, "ARTWORK", -8 + 3 * b.rank)
                    t:SetVertexColor(R.BODY[1], R.BODY[2], R.BODY[3], 1)
                    local x1, y1 = Project(cx - ux - vx, cy - uy - vy, cz - uz - vz)
                    local x2, y2 = Project(cx + ux - vx, cy + uy - vy, cz + uz - vz)
                    local x3, y3 = Project(cx + ux + vx, cy + uy + vy, cz + uz + vz)
                    local x4, y4 = Project(cx - ux + vx, cy - uy + vy, cz - uz + vz)
                    Quad(t, canvas, x1, y1, x2, y2, x4, y4, x3, y3)
                end
            end
        end
    end
    self:HideFrom(self.body, bi + 1)

    -- stickers
    local rankOf = {}
    for _, b in ipairs(boxes) do
        if b.rot then rankOf.rot = b.rank
        elseif b.lo < layer then rankOf.lo = b.rank
        else rankOf.hi = b.rank end
    end
    if not anim then rankOf.lo, rankOf.hi = 0, 0 end

    local hit = self.hit
    local pal = R.PALETTE
    local list = cube.stickers
    local SB, SG, SS = 0.90, 0.74, 0.22
    for i = 1, #list do
        local st = list[i]
        local base = Pool(self.stickerBase, canvas, "ARTWORK", -7, i)
        local gem = Pool(self.stickerGem, canvas, "ARTWORK", -6, i)
        local shine = Pool(self.stickerShine, canvas, "ARTWORK", -5, i)
        local rot = anim and st[ax] == layer
        local rank = rot and rankOf.rot or ((not anim or st[ax] < layer) and rankOf.lo or rankOf.hi)
        local nx, ny, nz = st[4], st[5], st[6]
        local cx, cy, cz = st[1] + nx, st[2] + ny, st[3] + nz
        local ux, uy, uz, vx, vy, vz = Tangents(nx, ny, nz)
        if rot then
            cx, cy, cz = RotF(cx, cy, cz, ax, ca, sa)
            nx, ny, nz = RotF(nx, ny, nz, ax, ca, sa)
            ux, uy, uz = RotF(ux, uy, uz, ax, ca, sa)
            vx, vy, vz = RotF(vx, vy, vz, ax, ca, sa)
        end
        local h = hit[i]
        if not h then h = {}; hit[i] = h end
        if (EX - cx) * nx + (EY - cy) * ny + (EZ - cz) * nz > 0 then
            -- lift the sticker a hair above the body to avoid seams
            cx, cy, cz = cx + nx * 0.01, cy + ny * 0.01, cz + nz * 0.01
            local col = pal[st.c] or pal[1]
            SetSub(base, "ARTWORK", -7 + 3 * rank)
            SetSub(gem, "ARTWORK", -6 + 3 * rank)
            SetSub(shine, "ARTWORK", -5 + 3 * rank)
            base:SetVertexColor(Shade(col, 0.55))
            gem:SetVertexColor(col[1], col[2], col[3], 1)
            shine:SetVertexColor(1, 1, 1, 0.22)
            local k = SB
            local x1, y1 = Project(cx - (ux + vx) * k, cy - (uy + vy) * k, cz - (uz + vz) * k)
            local x2, y2 = Project(cx + (ux - vx) * k, cy + (uy - vy) * k, cz + (uz - vz) * k)
            local x3, y3 = Project(cx + (ux + vx) * k, cy + (uy + vy) * k, cz + (uz + vz) * k)
            local x4, y4 = Project(cx + (-ux + vx) * k, cy + (-uy + vy) * k, cz + (-uz + vz) * k)
            Quad(base, canvas, x1, y1, x2, y2, x4, y4, x3, y3)
            h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8] = x1, y1, x2, y2, x3, y3, x4, y4
            h.vis = not anim
            k = SG
            local g1x, g1y = Project(cx - (ux + vx) * k, cy - (uy + vy) * k, cz - (uz + vz) * k)
            local g2x, g2y = Project(cx + (ux - vx) * k, cy + (uy - vy) * k, cz + (uz - vz) * k)
            local g3x, g3y = Project(cx + (ux + vx) * k, cy + (uy + vy) * k, cz + (uz + vz) * k)
            local g4x, g4y = Project(cx + (-ux + vx) * k, cy + (-uy + vy) * k, cz + (-uz + vz) * k)
            Quad(gem, canvas, g1x, g1y, g2x, g2y, g4x, g4y, g3x, g3y)
            -- small shine in one corner of the gem
            local ox, oy, oz = cx + (-ux + vx) * 0.40, cy + (-uy + vy) * 0.40, cz + (-uz + vz) * 0.40
            k = SS
            local s1x, s1y = Project(ox - (ux + vx) * k, oy - (uy + vy) * k, oz - (uz + vz) * k)
            local s2x, s2y = Project(ox + (ux - vx) * k, oy + (uy - vy) * k, oz + (uz - vz) * k)
            local s3x, s3y = Project(ox + (ux + vx) * k, oy + (uy + vy) * k, oz + (uz + vz) * k)
            local s4x, s4y = Project(ox + (-ux + vx) * k, oy + (-uy + vy) * k, oz + (-uz + vz) * k)
            Quad(shine, canvas, s1x, s1y, s2x, s2y, s4x, s4y, s3x, s3y)
            if st.rune then
                local rt = RuneTex(self, i, st)
                SetSub(rt, "ARTWORK", -5 + 3 * rank)
                k = 0.56
                local r1x, r1y = Project(cx - (ux + vx) * k, cy - (uy + vy) * k, cz - (uz + vz) * k)
                local r2x, r2y = Project(cx + (ux - vx) * k, cy + (uy - vy) * k, cz + (uz - vz) * k)
                local r3x, r3y = Project(cx + (ux + vx) * k, cy + (uy + vy) * k, cz + (uz + vz) * k)
                local r4x, r4y = Project(cx + (-ux + vx) * k, cy + (-uy + vy) * k, cz + (-uz + vz) * k)
                Quad(rt, canvas, r1x, r1y, r2x, r2y, r4x, r4y, r3x, r3y)
            elseif self.runes[i] then
                self.runes[i]:Hide()
            end
        else
            base:Hide(); gem:Hide(); shine:Hide()
            if self.runes[i] then self.runes[i]:Hide() end
            h.vis = false
        end
    end
    self:HideFrom(self.stickerBase, #list + 1)
    self:HideFrom(self.stickerGem, #list + 1)
    self:HideFrom(self.stickerShine, #list + 1)
    self:HideFrom(self.runes, #list + 1)
end

function R:DrawNet(cube)
    local n = cube.n
    NetSetup(self, n)
    local canvas = self.canvas
    local bi = 0
    for face in pairs(NET) do
        bi = bi + 1
        local t = Pool(self.body, canvas, "ARTWORK", -8, bi)
        SetSub(t, "ARTWORK", -8)
        t:SetVertexColor(R.BODY[1], R.BODY[2], R.BODY[3], 1)
        local v = Cube.FACES[face]
        local c = { 0, 0, 0 }
        c[v[1]] = v[2] * n
        local x0, y0 = NetPoint(face, c[1], c[2], c[3])
        local half = n * netSC + 2
        Rect(t, canvas, x0 - half, y0 - half, x0 + half, y0 + half)
    end
    self:HideFrom(self.body, bi + 1)
    local hit = self.hit
    local pal = R.PALETTE
    local list = cube.stickers
    for i = 1, #list do
        local st = list[i]
        local base = Pool(self.stickerBase, canvas, "ARTWORK", -7, i)
        local gem = Pool(self.stickerGem, canvas, "ARTWORK", -6, i)
        local shine = Pool(self.stickerShine, canvas, "ARTWORK", -5, i)
        SetSub(base, "ARTWORK", -7); SetSub(gem, "ARTWORK", -6); SetSub(shine, "ARTWORK", -5)
        local face = Cube.FaceOf(st[4], st[5], st[6])
        local x, y = NetPoint(face, st[1] + st[4], st[2] + st[5], st[3] + st[6])
        local col = pal[st.c] or pal[1]
        local hb = 0.90 * netSC
        local hg = 0.74 * netSC
        base:SetVertexColor(Shade(col, 0.55))
        gem:SetVertexColor(col[1], col[2], col[3], 1)
        shine:SetVertexColor(1, 1, 1, 0.22)
        Rect(base, canvas, x - hb, y - hb, x + hb, y + hb)
        Rect(gem, canvas, x - hg, y - hg, x + hg, y + hg)
        local sx, sy, hs = x - 0.40 * netSC, y + 0.40 * netSC, 0.22 * netSC
        Rect(shine, canvas, sx - hs, sy - hs, sx + hs, sy + hs)
        if st.rune then
            local rt = RuneTex(self, i, st)
            SetSub(rt, "ARTWORK", -5)
            local hr = 0.56 * netSC
            Rect(rt, canvas, x - hr, y - hr, x + hr, y + hr)
        elseif self.runes[i] then
            self.runes[i]:Hide()
        end
        local h = hit[i]
        if not h then h = {}; hit[i] = h end
        h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8] = x - hb, y - hb, x + hb, y - hb, x + hb, y + hb, x - hb, y + hb
        h.vis = true
    end
    self:HideFrom(self.stickerBase, #list + 1)
    self:HideFrom(self.stickerGem, #list + 1)
    self:HideFrom(self.stickerShine, #list + 1)
    self:HideFrom(self.runes, #list + 1)
end

---------------------------------------------------------------- hint (tutorial)
function R:SetHint(move)
    self.hint = move
    self.dirty = true
end

-- screen position of a world point lying on the face with outward normal m
function R:PointOn(face, x, y, z)
    if self.view == "net" or not self.can3D then return NetPoint(face, x, y, z) end
    return Project(x, y, z)
end

function R:DrawHint(cube)
    local hcount, acount = 0, 0
    self.labelCount = 0
    local move = self.hint
    local canvas = self.canvas
    if move and not self.anim then
        local n = cube.n
        local ax, layer, q = move.axis, move.layer, move.q
        -- highlight the stickers of the layer
        for i, st in ipairs(cube.stickers) do
            local h = self.hit[i]
            if st[ax] == layer and h and h.vis then
                hcount = hcount + 1
                local t = Pool(self.hl, canvas, "OVERLAY", 0, hcount)
                t:SetBlendMode("ADD")
                t:SetVertexColor(1.0, 0.80, 0.25, 1)
                if self.view == "net" or not self.can3D then
                    Rect(t, canvas, h[1], h[2], h[5], h[6])
                else
                    Quad(t, canvas, h[1], h[2], h[3], h[4], h[7], h[8], h[5], h[6])
                end
            end
        end
        -- arrows on the visible faces that cut through the layer
        local half = (q == 2 or q == -2)
        local qs = half and 1 or q
        for _, face in ipairs(Cube.FACE_ORDER) do
            local fa, fs = Cube.FACES[face][1], Cube.FACES[face][2]
            if fa ~= ax then
                local m = { 0, 0, 0 }; m[fa] = fs
                local visible = true
                if not (self.view == "net" or not self.can3D) then
                    visible = (EX - m[1] * n) * m[1] + (EY - m[2] * n) * m[2] + (EZ - m[3] * n) * m[3] > 0
                end
                if visible then
                    -- direction of motion on this face: e_axis x m
                    local e = { 0, 0, 0 }; e[ax] = 1
                    local t = {
                        (e[2] * m[3] - e[3] * m[2]) * qs,
                        (e[3] * m[1] - e[1] * m[3]) * qs,
                        (e[1] * m[2] - e[2] * m[1]) * qs,
                    }
                    local base = { m[1] * (n + 0.05), m[2] * (n + 0.05), m[3] * (n + 0.05) }
                    base[ax] = layer
                    acount = self:DrawArrow(face, base, t, e, n, acount, half)
                end
            end
        end
    end
    self.hlCount = hcount
    self:HideFrom(self.hl, hcount + 1)
    self:HideFrom(self.arrows, acount + 1)
    self.labels = self.labels or {}
    self:HideFrom(self.labels, self.labelCount + 1)
end

function R:DrawArrow(face, b, t, e, n, count, half)
    local canvas = self.canvas
    local function P(s, w)
        return self:PointOn(face, b[1] + t[1] * s + e[1] * w, b[2] + t[2] * s + e[2] * w, b[3] + t[3] * s + e[3] * w)
    end
    local s0, s1, s2 = -0.78 * n, 0.30 * n, 0.88 * n
    local parts = {
        -- outline, then gold
        { 0.46, 1.05, 0, 0, 0, 0.85 },
        { 0.30, 0.85, 1, 0.82, 0.10, 1 },
    }
    for _, p in ipairs(parts) do
        local w, hw = p[1], p[2]
        local grow = (p[1] > 0.3) and 0.12 * n or 0
        -- shaft
        count = count + 1
        local sh = Pool(self.arrows, canvas, "OVERLAY", 1, count)
        SetSub(sh, "OVERLAY", (p[3] == 0) and 1 or 2)
        sh:SetBlendMode("BLEND")
        sh:SetVertexColor(p[3], p[4], p[5], p[6])
        local x1, y1 = P(s0 - grow, -w)
        local x2, y2 = P(s1, -w)
        local x3, y3 = P(s0 - grow, w)
        local x4, y4 = P(s1, w)
        Quad(sh, canvas, x1, y1, x2, y2, x3, y3, x4, y4)
        -- head (a quad with two equal corners = triangle)
        count = count + 1
        local hd = Pool(self.arrows, canvas, "OVERLAY", 1, count)
        SetSub(hd, "OVERLAY", (p[3] == 0) and 1 or 2)
        hd:SetBlendMode("BLEND")
        hd:SetVertexColor(p[3], p[4], p[5], p[6])
        local tip = s2 + grow * 0.8
        local hx1, hy1 = P(s1 - grow * 0.5, -hw)
        local hx2, hy2 = P(s1 - grow * 0.5, hw)
        local hx3, hy3 = P(tip, 0)
        Quad(hd, canvas, hx1, hy1, hx2, hy2, hx3, hy3, hx3, hy3)
        if half then
            -- half turn: second arrow head behind the first
            count = count + 1
            local h2 = Pool(self.arrows, canvas, "OVERLAY", 1, count)
            SetSub(h2, "OVERLAY", (p[3] == 0) and 1 or 2)
            h2:SetBlendMode("BLEND")
            h2:SetVertexColor(p[3], p[4], p[5], p[6])
            local back = 0.26 * n
            local gx1, gy1 = P(s1 - back - grow * 0.5, -hw)
            local gx2, gy2 = P(s1 - back - grow * 0.5, hw)
            local gx3, gy3 = P(tip - back, 0)
            Quad(h2, canvas, gx1, gy1, gx2, gy2, gx3, gy3, gx3, gy3)
        end
    end
    if half then
        self.labels = self.labels or {}
        self.labelCount = (self.labelCount or 0) + 1
        local fs = self.labels[self.labelCount]
        if not fs then
            fs = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
            fs:SetTextColor(1, 0.82, 0.1)
            self.labels[self.labelCount] = fs
        end
        local lx, ly = P(s2 + 0.10 * n, 1.6)
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", canvas, "BOTTOMLEFT", lx, ly)
        fs:SetText("2x")
        fs:Show()
    end
    return count
end

---------------------------------------------------------------- picking
local function Cross2(ax, ay, bx, by, px, py)
    return (bx - ax) * (py - ay) - (by - ay) * (px - ax)
end

function R:Pick(x, y)
    local s = FC:Current()
    local list = s.cube.stickers
    for i = 1, #list do
        local h = self.hit[i]
        if h and h.vis then
            local c1 = Cross2(h[1], h[2], h[3], h[4], x, y)
            local c2 = Cross2(h[3], h[4], h[5], h[6], x, y)
            local c3 = Cross2(h[5], h[6], h[7], h[8], x, y)
            local c4 = Cross2(h[7], h[8], h[1], h[2], x, y)
            if (c1 >= 0 and c2 >= 0 and c3 >= 0 and c4 >= 0) or (c1 <= 0 and c2 <= 0 and c3 <= 0 and c4 <= 0) then
                return i, list[i]
            end
        end
    end
end

-- Turn the layer that a drag (dx, dy in screen space) on sticker st implies.
-- Returns axis, layer, q or nil.
function R:DragMove(st, dx, dy)
    local len = sqrt(dx * dx + dy * dy)
    if len < 1 then return end
    dx, dy = dx / len, dy / len
    local nx, ny, nz = st[4], st[5], st[6]
    local face = Cube.FaceOf(nx, ny, nz)
    local cx, cy, cz = st[1] + nx, st[2] + ny, st[3] + nz
    local ux, uy, uz, vx, vy, vz = Tangents(nx, ny, nz)
    local px, py = self:PointOn(face, cx, cy, cz)
    local best, bestDot, bestT
    for _, t in ipairs({ { ux, uy, uz }, { vx, vy, vz } }) do
        local qx, qy = self:PointOn(face, cx + t[1], cy + t[2], cz + t[3])
        local sx, sy = qx - px, qy - py
        local sl = sqrt(sx * sx + sy * sy)
        if sl > 0.001 then
            local d = (sx * dx + sy * dy) / sl
            if not bestDot or abs(d) > abs(bestDot) then best, bestDot, bestT = t, d, t end
        end
    end
    if not best then return end
    local sign = bestDot >= 0 and 1 or -1
    local tx, ty, tz = bestT[1] * sign, bestT[2] * sign, bestT[3] * sign
    -- rotation axis a = n x t; a positive turn around a moves the sticker along t
    local axv = { ny * tz - nz * ty, nz * tx - nx * tz, nx * ty - ny * tx }
    for k = 1, 3 do
        if axv[k] ~= 0 then
            local q = axv[k] > 0 and 1 or -1
            return k, st[k], q
        end
    end
end

---------------------------------------------------------------- view-relative faces
local SIDES = { "F", "R", "B", "L" }
-- returns map viewFace -> modelFace for the current camera yaw
function R:ViewMap()
    local map = { U = "U", D = "D", F = "F", R = "R", B = "B", L = "L" }
    if self.view == "net" then return map end
    local c, s = cos(self.yaw), sin(self.yaw)
    -- camera z of side normals after the yaw rotation
    local z = { c, -s, -c, s } -- F, R, B, L
    local k, bz = 1, z[1]
    for i = 2, 4 do if z[i] > bz then k, bz = i, z[i] end end
    map.F = SIDES[k]
    map.R = SIDES[k % 4 + 1]
    map.B = SIDES[(k + 1) % 4 + 1]
    map.L = SIDES[(k + 2) % 4 + 1]
    return map
end

function R:InverseViewMap()
    local inv = {}
    for v, m in pairs(self:ViewMap()) do inv[m] = v end
    return inv
end
