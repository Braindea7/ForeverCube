local FC = ForeverCube
local Cube = FC.Cube
local out = {}
local function log(s) out[#out+1] = s end
local function tick(n, dt) for i = 1, (n or 1) do MOCK.time = MOCK.time + (dt or 0.05); FC.frame:Fire("OnUpdate", dt or 0.05) end end
FireEvent("ADDON_LOADED", "ForeverCube")
FireEvent("PLAYER_LOGIN")
FC:Toggle(); tick(2)

-- pure check of move book sequences on a model cube
local function apply(c, seq, times)
  for _ = 1, times or 1 do
    for t in seq:gmatch("%S+") do
      local f, m = t:sub(1,1), t:sub(2)
      local q = (m == "" and 1) or (m == "'" and -1) or 2
      local a, l, qq = Cube.FaceMove(c.n, f, 1, q)
      Cube.Turn(c, a, l, qq)
    end
  end
end
local function faceStickers(c, face)
  local v = Cube.FACES[face]
  local list = {}
  for _, s in ipairs(c.stickers) do
    local nv = { s[4], s[5], s[6] }
    if nv[v[1]] == v[2] then list[#list+1] = s end
  end
  return list
end
local function order(seq)
  local c = Cube.New(3)
  for k = 1, 12 do apply(c, seq); if Cube.IsSolved(c) then return k end end
  return "?"
end
local E = FC.MOVEBOOK
local function seqOf(name) for _, e in ipairs(E) do if e[3] == name then return e[2] end end end
log("order sexy=" .. order(seqOf("Rechte-Hand-Trick")) .. " sune=" .. order(seqOf("Sune")) .. " niklas=" .. order(seqOf("Ecken tauschen (Niklas)"))
  .. " Uperm=" .. order(seqOf("Drei Kanten tauschen (U-Perm)")) .. " Tperm=" .. order(seqOf("T-Perm")) .. " twist=" .. order(seqOf("Ecke drehen")))
-- U perm / T perm only touch the top layer
local function onlyTop(seq)
  local c = Cube.New(3); apply(c, seq)
  for _, s in ipairs(c.stickers) do
    if s[2] < 2 and s.c ~= Cube.FACE_COLOR[Cube.FaceOf(s[4], s[5], s[6])] then return false end
  end
  return true
end
log("Uperm top-only=" .. tostring(onlyTop(seqOf("Drei Kanten tauschen (U-Perm)"))) .. " Tperm top-only=" .. tostring(onlyTop(seqOf("T-Perm"))) .. " Niklas top-only=" .. tostring(onlyTop(seqOf("Ecken tauschen (Niklas)"))))
-- checkerboard
local c = Cube.New(3); apply(c, seqOf("Schachbrett"))
local okCB = true
for _, face in ipairs(Cube.FACE_ORDER) do
  local fc = Cube.FACE_COLOR[face]
  for _, s in ipairs(faceStickers(c, face)) do
    local par = (math.abs(s[1]) + math.abs(s[2]) + math.abs(s[3]) - 2) / 2 -- 0 centre, 1 edge, 2 corner
    if (par == 1) == (s.c == fc) then okCB = false end
  end
end
log("checkerboard ok=" .. tostring(okCB))
-- dots: centre colour differs from all 8 others, the others share one colour
c = Cube.New(3); apply(c, seqOf("Punkte"))
local okDots = true
for _, face in ipairs(Cube.FACE_ORDER) do
  local centre, ring = nil, {}
  for _, s in ipairs(faceStickers(c, face)) do
    local par = (math.abs(s[1]) + math.abs(s[2]) + math.abs(s[3]) - 2) / 2
    if par == 0 then centre = s.c else ring[s.c] = true end
  end
  local nr = 0 for k in pairs(ring) do nr = nr + 1; if k == centre then okDots = false end end
  if nr ~= 1 then okDots = false end
end
log("dots ok=" .. tostring(okDots))
-- superflip: corners solved, every edge flipped, centres fine
c = Cube.New(3); apply(c, seqOf("Superflip"))
local okSF = true
for _, s in ipairs(c.stickers) do
  local par = (math.abs(s[1]) + math.abs(s[2]) + math.abs(s[3]) - 2) / 2
  local own = s.c == Cube.FACE_COLOR[Cube.FaceOf(s[4], s[5], s[6])]
  if par == 1 and own then okSF = false end
  if par ~= 1 and not own then okSF = false end
end
log("superflip ok=" .. tostring(okSF))
-- cube in cube: each face has exactly two colours, 4 stickers of one forming a 2x2 block in a corner
c = Cube.New(3); apply(c, seqOf("Würfel im Würfel"))
local okCC = true
for _, face in ipairs(Cube.FACE_ORDER) do
  local cnt = {}
  for _, s in ipairs(faceStickers(c, face)) do cnt[s.c] = (cnt[s.c] or 0) + 1 end
  local vals = {}
  for _, v in pairs(cnt) do vals[#vals+1] = v end
  table.sort(vals)
  if not (#vals == 2 and vals[1] == 4 and vals[2] == 5) then okCC = false end
end
log("cube-in-cube ok=" .. tostring(okCC))

-- centre lock
FC:SetSize(3); FC:Scramble(); tick(1)
FC.db.lockCenter = false
local m0 = FC:Current().cube.moves
FC:PlayerMove(1, 0, 1, "mouse"); tick(10)
log("free middle turn moves +" .. (FC:Current().cube.moves - m0))
FC:ToggleCenterLock(); FC:RefreshUI()
m0 = FC:Current().cube.moves
local r = FC:PlayerMove(1, 0, 1, "mouse"); tick(10)
log("locked middle turn returned " .. tostring(r) .. " moves +" .. (FC:Current().cube.moves - m0) .. " flash=" .. tostring(FC.banner2:GetText()) .. " button=" .. tostring(FC.lockButton:GetText()))
FC:SetDepth(2); FC.frame:Fire("OnKeyDown", "D"); tick(10)
log("key depth2 on 3x3 locked moves +" .. (FC:Current().cube.moves - m0))
FC:SetSize(4); FC:RefreshUI(); FC:PlayerMove(1, 1, 1, "key"); tick(10)
log("4x4 inner layer allowed: moves=" .. FC:Current().cube.moves)
FC:SetSize(5); FC:SetDepth(3); FC.frame:Fire("OnKeyDown", "D"); tick(10)
log("5x5 middle locked moves=" .. FC:Current().cube.moves)
FC:ToggleCenterLock()

-- tutorial colour names after a middle turn (centres moved)
FC:SetSize(3); FC:Scramble(); FC:PlayerMove(1, 0, 1, "key"); tick(10)
FC.Tutorial:SetMode("advanced"); FC:RefreshUI()
log("stage after M: " .. tostring(FC.tutStage:GetText()))
FC.Tutorial:SetMode("off")

-- move book playback: on solved cube play checkerboard, then reverse -> solved
FC:SetSize(3); FC:NewSession(3)
local s3 = FC:Current(); for _, s in ipairs(s3.cube.stickers) do end
FC.session[3] = { cube = Cube.New(3), elapsed = 0, solved = false, assisted = false }
FC:ToggleMoveBook(); tick(1)
log("book shown=" .. tostring(FC.bookFrame:IsShown()))
local cbIndex
for i, e in ipairs(E) do if e[3] == "Schachbrett" then cbIndex = i end end
FC:PlayBookEntry(cbIndex, false); tick(80)
log("after checkerboard moves=" .. FC:Current().cube.moves .. " solved=" .. tostring(Cube.IsSolved(FC:Current().cube)))
FC:PlayBookEntry(cbIndex, true); tick(80)
log("after reverse solved=" .. tostring(Cube.IsSolved(FC:Current().cube)) .. " assisted=" .. tostring(FC:Current().assisted))
-- play with rotated view: T perm then reverse -> solved again
FC.Render:Orbit(math.rad(95), 0)
for i, e in ipairs(E) do if e[3] == "T-Perm" then FC:PlayBookEntry(i, false); tick(80); FC:PlayBookEntry(i, true); tick(80) end end
log("T-perm + reverse (rotated view) solved=" .. tostring(Cube.IsSolved(FC:Current().cube)))
-- interrupt sequence with own turn
FC:PlayBookEntry(cbIndex, false); tick(3); FC.frame:Fire("OnKeyDown", "Q"); tick(80)
log("interrupted seq cleared=" .. tostring(FC.seq == nil))
FC.frame:Fire("OnKeyDown", "M"); log("book after M=" .. tostring(FC.bookFrame:IsShown()))

-- tutorial length on 3x3 now
local total, runs = 0, 50
for i = 1, runs do FC:Scramble(); local st = FC.Solver.SolveCube(FC:Current().cube); total = total + #st end
log("avg tutorial length 3x3: " .. (total / runs))
log("sounds played: " .. MOCK.played .. " badOffsets=" .. MOCK.badOffsets)
return table.concat(out, "\n")
