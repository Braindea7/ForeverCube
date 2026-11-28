local FC = ForeverCube
local Cube = FC.Cube
local out = {}
local function log(s) out[#out+1] = s end
local function tick(n, dt) for i = 1, (n or 1) do MOCK.time = MOCK.time + (dt or 0.05); FC.frame:Fire("OnUpdate", dt or 0.05) end end
local function waitPlan() local f = 0; while FC.Tutorial.job and f < 2000 do tick(1, 0.016); f = f + 1 end; return f end
FireEvent("ADDON_LOADED", "ForeverCube")
FireEvent("PLAYER_LOGIN")
FC:Toggle(); tick(2)

-- options window
FC:ToggleOptions(); tick(1)
assert(FC.optFrame:IsShown())
log("options toggles: " .. FC.optFrame.toggles[1]:GetText() .. " | " .. FC.optFrame.toggles[4]:GetText())
FC.optFrame.speedButtons[3]:Fire("OnClick", "LeftButton")
FC.optFrame.bookButtons[4]:Fire("OnClick", "LeftButton")
log("speed=" .. FC.db.speed .. " bookSpeed=" .. FC.db.bookSpeed)
-- rebind "right face" from D to K
local rIndex
for i, a in ipairs(FC.KEY_ACTIONS) do if a.id == "faceR" then rIndex = i end end
FC.optFrame.keyButtons[rIndex]:Fire("OnClick", "LeftButton")
log("capture=" .. tostring(FC.capture) .. " label=" .. FC.optFrame.keyButtons[rIndex]:GetText())
FC.frame:Fire("OnKeyDown", "LSHIFT") -- ignored
FC.frame:Fire("OnKeyDown", "K")
log("faceR key=" .. FC.db.keys.faceR .. " FACE_KEY.R=" .. FC.FACE_KEY.R .. " capture=" .. tostring(FC.capture))
local m0 = FC:Current().cube.moves
FC.optFrame:Hide()
FC.frame:Fire("OnKeyDown", "K"); tick(10)
FC.frame:Fire("OnKeyDown", "D"); tick(10)
log("K turned=" .. (FC:Current().cube.moves - m0) .. " (D now unbound, total should be 1)")
-- binding a key already used moves it
FC:SetKey("faceL", "K")
log("after giving K to left: faceR='" .. FC.db.keys.faceR .. "' faceL=" .. FC.db.keys.faceL)
FC:ResetKeys()
log("reset: faceR=" .. FC.db.keys.faceR .. " hint=" .. FC.keysHint:GetText())
-- scale slider
FC:ToggleOptions(); FC.optFrame.slider:Fire("OnValueChanged", 1.25); FC.optFrame.slider:Fire("OnMouseUp")
log("scale=" .. FC.db.scale)
FC.frame:Fire("OnKeyDown", "ESCAPE"); assert(not FC.optFrame:IsShown(), "esc closes options")
FC:SetScale(1)

-- move book uses bookSpeed
FC.session[3] = { cube = Cube.New(3), elapsed = 0, solved = false, assisted = false }
FC:SetSize(3)
FC:PlayBookEntry(1, false); tick(1, 0.01)
log("book anim dur=" .. tostring(FC.Render.anim and FC.Render.anim.dur))
tick(60)
FC:Scramble(); FC:PlayerMove(2, 2, 1, "key")
log("normal anim dur=" .. tostring(FC.Render.anim and FC.Render.anim.dur))
tick(20)

-- depth is one-shot
FC:SetSize(4); FC.frame:Fire("OnKeyDown", "2"); FC.frame:Fire("OnKeyDown", "D"); tick(10)
local last = FC:Current().cube.history[#FC:Current().cube.history]
log("4x4 '2' then D -> layer " .. last[2] .. ", depth afterwards " .. FC.depth)

-- runes on 3x3 and 4x4 centres
FC:SetSize(3); tick(2)
local runes = 0 for _, t in pairs(FC.Render.runes) do if t._shown then runes = runes + 1 end end
log("visible runes 3x3 bird: " .. runes)
FC:SetSize(4); tick(2)
runes = 0 for _, t in pairs(FC.Render.runes) do if t._shown then runes = runes + 1 end end
log("visible runes 4x4 bird: " .. runes)

-- speed tutorial 3x3
for _, n in ipairs({ 3, 2 }) do
  FC:SetSize(n); FC:Scramble()
  FC.Tutorial:SetMode("speed"); local frames = waitPlan(); FC:RefreshUI()
  local plen = #FC.Tutorial.plan
  log(n .. "x" .. n .. " speed plan=" .. plen .. " frames=" .. frames .. " stage: " .. tostring(FC.tutStage:GetText()) .. " msg=" .. tostring(FC.tutMsg:GetText()))
  local guard = 0
  while FC.Tutorial:Current() and guard < 400 do FC.Tutorial:DoNext(); tick(3); waitPlan(); guard = guard + 1 end
  assert(Cube.IsSolved(FC:Current().cube), "speed solved " .. n)
end

-- 4x4 tutorial (beginner + advanced text + speed), with a wrong move and half-turn label
for _, mode in ipairs({ "beginner", "speed" }) do
  FC:SetSize(4); FC:Scramble()
  FC.Tutorial:SetMode(mode); local frames = waitPlan(); FC:RefreshUI()
  assert(FC.Tutorial.plan, "4x4 plan " .. mode)
  local plen = #FC.Tutorial.plan
  log("4x4 " .. mode .. " plan=" .. plen .. " frames=" .. frames .. " | " .. tostring(FC.tutStage:GetText()) .. " | " .. tostring(FC.tutNext:GetText()) .. " " .. tostring(FC.tutNextDesc:GetText()))
  local cur = FC.Tutorial:Current()
  FC:PlayerMove(cur.axis % 3 + 1, 3, 1, "key"); tick(10)
  assert(FC.Tutorial:Current().undo, "undo inserted 4x4")
  local seen, halfLabel = {}, false
  local guard = 0
  while FC.Tutorial:Current() and guard < 900 do
    local c = FC.Tutorial:Current()
    seen[c.meta.stage] = true
    if (c.q == 2) and not halfLabel then
      tick(1)
      for _, fs in pairs(FC.Render.labels or {}) do if fs._shown and fs:GetText() == "2x" then halfLabel = true end end
    end
    if guard == 40 then FC.Tutorial.mode = "advanced"; FC:RefreshUI(); log("  advanced view: " .. tostring(FC.tutStage:GetText()) .. " | " .. tostring(FC.tutPattern:GetText())); FC.Tutorial.mode = mode end
    FC.Tutorial:DoNext(); tick(3, 0.1); waitPlan()
    guard = guard + 1
  end
  local st = {}
  for k in pairs(seen) do st[#st+1] = k end
  table.sort(st)
  log("  solved=" .. tostring(Cube.IsSolved(FC:Current().cube)) .. " steps=" .. guard .. " stages=" .. table.concat(st, ",") .. " halfLabel=" .. tostring(halfLabel))
  assert(Cube.IsSolved(FC:Current().cube))
end
FC:SetSize(5); FC:RefreshUI(); log("5x5: " .. tostring(FC.tutText:GetText()))
log("badOffsets=" .. MOCK.badOffsets)
return table.concat(out, "\n")
