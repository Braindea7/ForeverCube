local FC = ForeverCube
local out = {}
local function log(s) out[#out+1] = s end
local function tick(n, dt) for i = 1, (n or 1) do MOCK.time = MOCK.time + (dt or 0.05); FC.frame:Fire("OnUpdate", dt or 0.05) end end
FireEvent("ADDON_LOADED", "ForeverCube")
FireEvent("PLAYER_LOGIN")
assert(FC.frame and FC.db, "ui created")
log("locale title: " .. FC.L.NEW)
log("textures after load: " .. MOCK.texCount)
FC:Toggle()
assert(FC.frame:IsShown())
tick(3)
local before = FC:Current().cube.moves
FC.frame:Fire("OnKeyDown", "D"); tick(10)
MOCK.shift = true; FC.frame:Fire("OnKeyDown", "D"); MOCK.shift = false; tick(10)
assert(FC:Current().cube.moves == before + 2, "keys moved")
FC.frame:Fire("OnKeyDown", "2"); assert(FC.depth == 2)
FC.frame:Fire("OnKeyDown", "W"); tick(10)
FC.frame:Fire("OnKeyDown", "1")
FC.frame:Fire("OnKeyDown", "BACKSPACE"); tick(10)
FC.frame:Fire("OnKeyDown", "LEFT"); tick(2)
log("after keys moves=" .. FC:Current().cube.moves)
local R = FC.Render
tick(1)
local function dragFrom(id, dx, dy)
  local h = R.hit[id]
  local cx = (h[1] + h[3] + h[5] + h[7]) / 4
  local cy = (h[2] + h[4] + h[6] + h[8]) / 4
  MOCK.cursor = { cx + 100, cy + 100 }
  FC.canvas:Fire("OnMouseDown", "LeftButton")
  assert(FC.drag and FC.drag.kind == "turn", "picked sticker")
  MOCK.cursor = { cx + 100 + dx, cy + 100 + dy }
  local m = FC:Current().cube.moves
  tick(1)
  FC.canvas:Fire("OnMouseUp", "LeftButton")
  tick(10)
  return FC:Current().cube.moves - m
end
-- drag semantics: in bird view the centre sticker of the front face (F, z+), dragged right,
-- must turn the middle horizontal layer (axis y) so that the sticker moves right (+x)
FC:SetSize(3); FC:SetView("bird"); tick(2)
local frontCentre
for i, s in ipairs(FC:Current().cube.stickers) do
  if s[6] == 1 and s[1] == 0 and s[2] == 0 then frontCentre = i end
end
local st = FC:Current().cube.stickers[frontCentre]
local ax, layer, q = R:DragMove(st, 30, 0)
log("drag F-centre right -> axis " .. tostring(ax) .. " layer " .. tostring(layer) .. " q " .. tostring(q))
-- rotating +x moving point (0,0,3): about y, positive turn maps z -> x  => q = +1 expected
assert(ax == 2 and layer == 0 and q == 1, "drag semantics")
local ax2, l2, q2 = R:DragMove(st, 0, 30)
log("drag F-centre up -> axis " .. tostring(ax2) .. " q " .. tostring(q2))
assert(ax2 == 1 and q2 == -1, "drag up semantics") -- z -> y is a negative turn about x
log("drag result moves: " .. dragFrom(frontCentre, 30, 0) .. ", " .. dragFrom(frontCentre, 0, -30))
MOCK.cursor = { 105, 105 }
FC.canvas:Fire("OnMouseDown", "LeftButton")
assert(FC.drag.kind == "orbit")
MOCK.cursor = { 145, 125 }; tick(1); FC.canvas:Fire("OnMouseUp")
FC.canvas:Fire("OnMouseWheel", 1); tick(1)
for _, v in ipairs({ "top", "net", "bird" }) do
  FC:SetView(v); tick(2)
  local n = 0 for _, h in ipairs(R.hit) do if h.vis then n = n + 1 end end
  log("view " .. v .. " visible stickers: " .. n)
end
FC:SetView("net"); tick(1)
local fcN = R:DragMove(st, 30, 0)
log("net drag F-centre right axis=" .. tostring(fcN))
log("net drag: " .. dragFrom(frontCentre, 30, 0))
FC:SetView("bird")
for n = 2, 10 do
  FC:SetSize(n); tick(2)
  FC.frame:Fire("OnKeyDown", "Q"); tick(3, 0.02); FC.frame:Fire("OnKeyDown", "E"); tick(10)
  for _, v in ipairs({ "net", "top", "bird" }) do FC:SetView(v); tick(1) end
end
log("textures after all sizes: " .. MOCK.texCount .. " badOffsets=" .. MOCK.badOffsets)
for _, n in ipairs({ 3, 2 }) do
  FC:SetSize(n); FC:Scramble()
  FC.Tutorial:SetMode("beginner"); tick(1)
  assert(FC.Tutorial.plan and #FC.Tutorial.plan > 0, "plan")
  local plen = #FC.Tutorial.plan
  local cur = FC.Tutorial:Current()
  local wrongAxis = cur.axis % 3 + 1
  FC:PlayerMove(wrongAxis, n - 1, 1, "key"); tick(10)
  assert(FC.Tutorial:Current().undo, "undo step inserted")
  FC:RefreshUI()
  log("undo hint: " .. tostring(FC.tutPattern:GetText()) .. " " .. tostring(FC.tutNext:GetText()) .. " " .. tostring(FC.tutNextDesc:GetText()))
  local guard = 0
  while FC.Tutorial:Current() and guard < 600 do
    FC.Tutorial:DoNext(); tick(6)
    guard = guard + 1
  end
  log(n .. "x" .. n .. " tutorial plan=" .. plen .. " steps done=" .. guard .. " solved=" .. tostring(FC.Cube.IsSolved(FC:Current().cube)) .. " banner=" .. tostring(FC.banner:GetText()))
  assert(FC.Cube.IsSolved(FC:Current().cube))
end
FC:Scramble(); FC.Tutorial:SetMode("advanced"); FC:RefreshUI()
log("advanced: " .. tostring(FC.tutStage:GetText()) .. " | " .. tostring(FC.tutPattern:GetText()))
FC.Tutorial:SetMode("beginner"); FC:RefreshUI()
log("beginner next: " .. tostring(FC.tutNext:GetText()) .. " " .. tostring(FC.tutNextDesc:GetText()))
-- follow beginner hints by key presses only for 30 steps (view relative mapping test)
local keyOf = FC.FACE_KEY
local ok = 0
for i = 1, 30 do
  local cur = FC.Tutorial:Current()
  local name = FC.Tutorial:Describe(cur)
  local face = name:match("[UDFBRL]")
  local prime = name:find("'") ~= nil
  local times = name:find("2") and 2 or 1
  for t = 1, times do
    MOCK.shift = prime; FC.frame:Fire("OnKeyDown", keyOf[face]); MOCK.shift = false; tick(6)
  end
  if not FC.Tutorial:Current() or not FC.Tutorial:Current().undo then ok = ok + 1 end
end
log("followed hints by keys: " .. ok .. "/30 (undo count " .. FC.Tutorial.undoCount .. ")")
FC.Render:Orbit(math.rad(100), 0); tick(1)
for i = 1, 10 do
  local cur = FC.Tutorial:Current()
  local name = FC.Tutorial:Describe(cur)
  local face = name:match("[UDFBRL]")
  local prime = name:find("'") ~= nil
  local times = name:find("2") and 2 or 1
  for t = 1, times do
    MOCK.shift = prime; FC.frame:Fire("OnKeyDown", keyOf[face]); MOCK.shift = false; tick(6)
  end
end
log("after rotated view undo count: " .. FC.Tutorial.undoCount)
FC:SetSize(5); FC:RefreshUI()
log("5x5 tutorial: " .. tostring(FC.tutText:GetText()))
FC.Tutorial:SetMode("off")
FC:SetSize(3); FC:Scramble()
local steps = FC.Solver.SolveCube(FC:Current().cube)
for _, s in ipairs(steps) do
  local f, m = s.tok:sub(1,1), s.tok:sub(2)
  local qq0 = (m == "" and 1) or (m == "'" and -1) or 2
  local a, l, qq = FC.Cube.FaceMove(3, f, 1, qq0)
  FC:PlayerMove(a, l, qq, "key"); tick(1, 0.1)
end
log("record: " .. tostring(FC.db.best[3] and FC.db.best[3].time) .. " banner2=" .. tostring(FC.banner2:GetText()))
FC:ToggleLeaderboard(); tick(1)
FC:ReceiveLeaderboardMessage("FCUBE_LB1", "S|1|0|123|0|0|0|0|0|0|0", "GUILD", "Testa-Realm")
FC:ReceiveLeaderboardMessage("FCUBE_LB1", "Q|1|0|99|0|0|0|0|0|0|0", "WHISPER", "Friendo-Realm")
FC:ReceiveLeaderboardMessage("FCUBE_LB1", "Q|1|0|5|0|0|0|0|0|0|0", "WHISPER", "Stranger-Realm")
FC.lbFrame.size = 3; FC.lbFrame.scope = "guild"; FC:RefreshLeaderboard()
local rows = FC:GetLeaderboardRows("guild", 3)
log("guild rows: " .. #rows .. " first=" .. rows[1].name .. " " .. rows[1].t)
log("friends rows: " .. #FC:GetLeaderboardRows("friends", 3) .. ", stranger ignored: " .. tostring(FC.db.social.peers["stranger-realm"] == nil))
for i = 1, 40 do MOCK.time = MOCK.time + 0.3; for _, f in ipairs(MOCK.frames) do if f._scripts.OnUpdate and f ~= FC.frame and f._events.CHAT_MSG_ADDON then f:Fire("OnUpdate", 0.3) end end end
log("addon messages sent: " .. #MOCK.sent .. " e.g. " .. tostring(MOCK.sent[1] and MOCK.sent[1][2]))
FC.frame:Fire("OnKeyDown", "ESCAPE"); assert(not FC.lbFrame:IsShown())
FC.frame:Fire("OnKeyDown", "ESCAPE"); assert(not FC.frame:IsShown())
FC:Toggle(); FireEvent("PLAYER_REGEN_DISABLED"); assert(not FC.frame:IsShown()); FireEvent("PLAYER_REGEN_ENABLED"); assert(FC.frame:IsShown())
SlashCmdList.FOREVERCUBE("size 4"); assert(FC.db.size == 4)
SlashCmdList.FOREVERCUBE("view netz"); assert(FC.db.view == "net")
SlashCmdList.FOREVERCUBE("sound"); log("sound=" .. tostring(FC.db.sound) .. " mute label=" .. tostring(FC.muteButton:GetText()))
SlashCmdList.FOREVERCUBE("help")
log("sounds played: " .. MOCK.played)
return table.concat(out, "\n")
