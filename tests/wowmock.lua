-- minimal WoW API mock
local frames = {}
MOCK = { frames = frames, time = 0, cursor = {0,0}, shift = false, combat = false, sent = {}, texCount = 0, badOffsets = 0, played = 0 }
local function noop() end
local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k)
  if v then return v end
  if type(k) ~= "string" or k:sub(1, 1) == "_" or k:sub(1, 1):lower() == k:sub(1, 1) then return nil end
  return noop
end
local function new(kind, parent)
  return setmetatable({ _kind = kind, _scripts = {}, _shown = true, _parent = parent, _w = 0, _h = 0, _events = {} }, Obj)
end
function Obj:SetScript(name, fn) self._scripts[name] = fn end
function Obj:HookScript(name, fn) self._scripts[name] = fn end
function Obj:GetScript(name) return self._scripts[name] end
function Obj:Fire(name, ...) local f = self._scripts[name]; if f then return f(self, ...) end end
function Obj:SetSize(w, h) self._w, self._h = w, h end
function Obj:SetWidth(w) self._w = w end
function Obj:SetHeight(h) self._h = h end
function Obj:GetWidth() return self._w end
function Obj:GetHeight() return self._h end
function Obj:Show() local was = self._shown; self._shown = true; if not was then self:Fire("OnShow") end end
function Obj:Hide() local was = self._shown; self._shown = false; if was then self:Fire("OnHide") end end
function Obj:IsShown() return self._shown end
function Obj:IsVisible() return self._shown end
function Obj:CreateTexture() MOCK.texCount = MOCK.texCount + 1; return new("Texture", self) end
function Obj:CreateFontString() return new("FontString", self) end
function Obj:SetText(t) self._text = t end
function Obj:GetText() return self._text end
function Obj:GetFontString() if not self._fs then self._fs = new("FontString", self) end return self._fs end
function Obj:GetCenter() return 500, 400 end
function Obj:GetLeft() return 100 end
function Obj:GetBottom() return 100 end
function Obj:GetEffectiveScale() return 1 end
function Obj:GetScale() return 1 end
function Obj:GetFrameLevel() return 5 end
function Obj:EnableKeyboard(on) self._kb = on end
function Obj:SetPropagateKeyboardInput(on) self._prop = on end
function Obj:RegisterEvent(e) self._events[e] = true end
function Obj:SetVertexOffset(i, x, y)
  if x ~= x or y ~= y or math.abs(x) > 5000 or math.abs(y) > 5000 then MOCK.badOffsets = MOCK.badOffsets + 1 end
end
function Obj:SetDrawLayer(layer, sub) assert(sub >= -8 and sub <= 7, "sublevel out of range " .. tostring(sub)) self._sub = sub end
function Obj:SetPoint(p, rel, rp, x, y)
  if type(x) == "number" and (x ~= x) then MOCK.badOffsets = MOCK.badOffsets + 1 end
end
function CreateFrame(kind, name, parent, template)
  local f = new(kind, parent)
  f._name = name
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
UIParent = new("Frame"); Minimap = new("Frame"); Minimap._w, Minimap._h = 140, 140
GameTooltip = new("Frame")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) MOCK.lastPrint = m end }
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
function PlaySound(k, ch) MOCK.played = MOCK.played + 1; MOCK.lastChannel = ch end
function GetTime() return MOCK.time end
function GetCursorPosition() return MOCK.cursor[1], MOCK.cursor[2] end
function GetLocale() return MOCK.locale or "deDE" end
function InCombatLockdown() return MOCK.combat end
function IsShiftKeyDown() return MOCK.shift end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function IsInGuild() return true end
function GetNumGuildMembers() return 2 end
function GetGuildRosterInfo(i) return ({ "Testa-Realm", "Testb-Realm" })[i] end
function UnitFullName() return "Me", "Realm" end
function GetServerTime() return 1000 end
function debugprofilestop() return os.clock() * 1000 end
C_FriendList = { GetNumFriends = function() return 1 end, GetFriendInfoByIndex = function() return { name = "Friendo-Realm", connected = true } end, ShowFriends = noop }
C_GuildInfo = { GuildRoster = noop }
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function(p, m, c, t) table.insert(MOCK.sent, { p, m, c, t }) return 0 end }
SlashCmdList = {}
UISpecialFrames = {}
BackdropTemplateMixin = {}
function FireEvent(event, ...)
  for _, f in ipairs(frames) do
    if f._events[event] then f:Fire("OnEvent", event, ...) end
  end
end
