local FC = ForeverCube
local out = {}
local function log(s) out[#out+1] = s end
local function tick(n) for i = 1, (n or 1) do MOCK.time = MOCK.time + 0.05; FC.frame:Fire("OnUpdate", 0.05) end end
FireEvent("ADDON_LOADED", "ForeverCube"); FireEvent("PLAYER_LOGIN")
FC:Toggle(); tick(2)
log("default captureKeys=" .. tostring(FC.db.captureKeys) .. " kb=" .. tostring(FC.frame._kb) .. " propagate=" .. tostring(FC.frame._prop) .. " special=" .. tostring(UISpecialFrames[1]))
FC:ToggleOptions(); tick(1)
local tb
for _, b in ipairs(FC.optFrame.toggles) do if b.key == "captureKeys" then tb = b end end
log("toggle label: " .. tb:GetText())
tb:Fire("OnClick", "LeftButton")
log("after toggle: captureKeys=" .. tostring(FC.db.captureKeys) .. " kb=" .. tostring(FC.frame._kb) .. " label=" .. tb:GetText())
log("hint: " .. FC.keysHint:GetText())
-- rebinding still works: keyboard is taken for one key press
local idx
for i, a in ipairs(FC.KEY_ACTIONS) do if a.id == "faceU" then idx = i end end
FC.optFrame.keyButtons[idx]:Fire("OnClick", "LeftButton")
log("capturing: kb=" .. tostring(FC.frame._kb))
FC.frame:Fire("OnKeyDown", "J")
log("after bind: faceU=" .. FC.db.keys.faceU .. " kb=" .. tostring(FC.frame._kb))
FC:ResetKeys()
-- hide / show keeps the setting
FC.frame:Hide(); FC.frame:Show(); tick(1)
log("reopen kb=" .. tostring(FC.frame._kb))
-- buttons still turn the cube
local m = FC:Current().cube.moves
FC:FaceTurn("R", false); tick(10)
log("button turn moves +" .. (FC:Current().cube.moves - m))
SlashCmdList.FOREVERCUBE("tastatur")
log("slash -> captureKeys=" .. tostring(FC.db.captureKeys) .. " kb=" .. tostring(FC.frame._kb))
return table.concat(out, "\n")
