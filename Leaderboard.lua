-- ForeverCube - social leaderboard (guild + mutual character friends).
-- Uses hidden addon messages only (no chat), modelled on ForeverBlocks.
-- Message: "<Q|S>|1|t2|t3|...|t10" with best times in tenths of a second (0 = none).
local FC = ForeverCube
local L = FC.L
local PREFIX = "FCUBE_LB1"
local SIZES = { 2, 3, 4, 5, 6, 7, 8, 9, 10 }
local MAX_TENTHS = 36000000 -- 1000 hours

local function secret(v) return issecretvalue and issecretvalue(v) end
local function plain(v) return not secret(v) and type(v) == "string" and v ~= "" end
local function clock() return GetTime() end
local function guilded() return IsInGuild and IsInGuild() end

local function realm()
    local r
    if UnitFullName then local _, a = UnitFullName("player"); if plain(a) then r = a end end
    r = r or (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName())
    return plain(r) and r:gsub("%s", "") or nil
end

local function identity(name, home)
    if not plain(name) or #name > 128 or name:find("[%c|]") then return nil end
    local char, server = name:match("^([^-]+)%-(.+)$")
    char = char or name
    server = server or home or realm()
    if not plain(server) then return nil end
    server = server:gsub("%s", "")
    return (char .. "-" .. server):lower(), char
end

local function selfIdentity()
    local n, r
    if UnitFullName then n, r = UnitFullName("player") end
    if not plain(n) and UnitName then n, r = UnitName("player") end
    return identity(n, plain(r) and r or nil)
end

local function tenths(v)
    v = tonumber(v)
    if not v or v ~= v or v < 0 or v > MAX_TENTHS or v ~= math.floor(v) then return nil end
    return v
end

local S = { friends = {}, guild = {}, queue = {}, replies = {}, nextSend = 0, lastSync = -1000, lastGuildReply = -1000 }
FC.social = S

local function redraw()
    if FC.RefreshLeaderboard then FC:RefreshLeaderboard() end
end

local function ownTimes()
    local out = {}
    for _, n in ipairs(SIZES) do
        local b = FC.db and FC.db.best[n]
        out[n] = (b and b.time) and math.floor(b.time * 10 + 0.5) or 0
    end
    return out
end

function FC:RefreshSocialRosters()
    local friends, guild = {}, {}
    local count = C_FriendList and C_FriendList.GetNumFriends or GetNumFriends
    if count then
        local ok, n = pcall(count)
        if ok and not secret(n) and type(n) == "number" then
            for i = 1, math.min(n, 100) do
                local name, online
                if C_FriendList and C_FriendList.GetFriendInfoByIndex then
                    local success, info = pcall(C_FriendList.GetFriendInfoByIndex, i)
                    if success and type(info) == "table" then name, online = info.name, info.connected end
                elseif GetFriendInfo then
                    local success, a, _, _, _, e = pcall(GetFriendInfo, i)
                    if success then name, online = a, e end
                end
                local k, display = identity(name)
                if k then friends[k] = { name = display, online = not secret(online) and online == true, target = name } end
            end
        end
    end
    if guilded() and GetNumGuildMembers and GetGuildRosterInfo then
        local ok, n = pcall(GetNumGuildMembers)
        if ok and not secret(n) and type(n) == "number" then
            for i = 1, math.min(n, 1000) do
                local success, name = pcall(GetGuildRosterInfo, i)
                local k, display
                if success then k, display = identity(name) end
                if k then guild[k] = { name = display } end
            end
        end
    end
    S.friends, S.guild = friends, guild
end

local function enqueue(channel, target, kind, delay)
    if not S.enabled then return end
    local key = channel .. ":" .. (target or "")
    local due = clock() + (delay or 0)
    local e = S.queue[key]
    if e then
        if kind == "Q" then e.kind = "Q" end
        e.due = math.min(e.due, due)
        return
    end
    S.queue[key] = { channel = channel, target = target, kind = kind, due = due }
end

local function broadcast(kind)
    if guilded() then enqueue("GUILD", nil, kind, 0) end
    local own = selfIdentity()
    for key, f in pairs(S.friends) do
        if key ~= own and f.online then enqueue("WHISPER", f.target, kind, 0) end
    end
end

function FC:RequestLeaderboardSync()
    if not S.enabled then return end
    local g = C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster
    if guilded() and g then pcall(g) end
    local sf = C_FriendList and C_FriendList.ShowFriends or ShowFriends
    if sf then pcall(sf) end
    self:RefreshSocialRosters()
    if clock() - S.lastSync >= 20 then
        S.lastSync = clock()
        broadcast("Q")
    end
    redraw()
end

function FC:LeaderboardRecordChanged()
    if S.enabled and not S.recordAt then S.recordAt = clock() + 5 end
    redraw()
end

-- rows for scope ("personal" | "guild" | "friends") and cube size
function FC:GetLeaderboardRows(scope, n)
    local rows = {}
    local own = selfIdentity()
    local mine = ownTimes()[n]
    if mine and mine > 0 then rows[1] = { key = own, name = L.YOU, t = mine, own = true } end
    local members = (scope == "guild" and S.guild) or (scope == "friends" and S.friends)
    if members and self.db and self.db.social then
        for key, m in pairs(members) do
            if key ~= own then
                local p = self.db.social.peers[key]
                local t = type(p) == "table" and tenths(p[n])
                if t and t > 0 then rows[#rows + 1] = { key = key, name = m.name, t = t } end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.t ~= b.t then return a.t < b.t end
        return (a.key or "") < (b.key or "")
    end)
    for i, r in ipairs(rows) do
        r.rank = (i > 1 and r.t == rows[i - 1].t) and rows[i - 1].rank or i
    end
    return rows
end

local function cache(key, list)
    local peers = FC.db.social.peers
    local p = type(peers[key]) == "table" and peers[key] or {}
    for i, n in ipairs(SIZES) do
        local t = list[i]
        if t and t > 0 and (not p[n] or p[n] <= 0 or t < p[n]) then p[n] = t end
    end
    p.seen = (GetServerTime and GetServerTime()) or (time and time()) or 0
    peers[key] = p
    local count = 0
    for _ in pairs(peers) do count = count + 1 end
    if count > 2000 then
        local oldest, stamp
        for k, v in pairs(peers) do
            if not S.guild[k] and not S.friends[k] then
                local t = type(v) == "table" and tonumber(v.seen) or 0
                if not stamp or t < stamp then oldest, stamp = k, t end
            end
        end
        if oldest then peers[oldest] = nil end
    end
end

function FC:ReceiveLeaderboardMessage(prefix, msg, channel, sender)
    if not S.enabled or not plain(prefix) or prefix ~= PREFIX or not plain(channel) or not plain(msg)
        or #msg > 200 or not plain(sender) then return end
    if channel ~= "GUILD" and channel ~= "WHISPER" then return end
    local key = identity(sender)
    if not key or key == selfIdentity() then return end
    if channel == "GUILD" then
        if not guilded() then return end
    elseif not S.friends[key] then
        return -- mutual character friends only
    end
    local kind, rest = msg:match("^([QS])|1|([%d|]+)$")
    if not kind then return end
    local list = {}
    for v in rest:gmatch("%d+") do
        local t = tenths(v)
        if not t then return end
        list[#list + 1] = t
    end
    if #list ~= #SIZES then return end
    cache(key, list)
    if kind == "Q" then
        local now = clock()
        if channel == "GUILD" then
            if now - S.lastGuildReply >= 12 then
                S.lastGuildReply = now
                enqueue("GUILD", nil, "S", 1 + math.random() * 4)
            end
        elseif now - (S.replies[key] or -1000) >= 20 then
            S.replies[key] = now
            enqueue("WHISPER", sender, "S", 0.3)
        end
    end
    redraw()
end

local function initialize()
    if not FC.db then return end
    if type(FC.db.social) ~= "table" then FC.db.social = {} end
    if type(FC.db.social.peers) ~= "table" then FC.db.social.peers = {} end
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    S.send = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    if register and S.send then
        local ok, res = pcall(register, PREFIX)
        S.enabled = ok and res ~= false
    end
    FC:RefreshSocialRosters()
    S.syncAt = clock() + 4 + math.random() * 4
end

if CreateFrame then
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_ADDON", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "FRIENDLIST_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event, ...)
        if event == "PLAYER_LOGIN" then
            initialize()
        elseif event == "CHAT_MSG_ADDON" then
            FC:ReceiveLeaderboardMessage(...)
        elseif FC.db then
            FC:RefreshSocialRosters()
            if S.enabled and clock() - S.lastSync >= 30 then S.syncAt = clock() + 2 end
            redraw()
        end
    end)
    local acc = 0
    ev:SetScript("OnUpdate", function(_, elapsed)
        if not S.enabled then return end
        acc = acc + elapsed
        if acc < 0.25 then return end
        acc = 0
        local now = clock()
        if S.syncAt and now >= S.syncAt then S.syncAt = nil; FC:RequestLeaderboardSync() end
        if S.recordAt and now >= S.recordAt then S.recordAt = nil; broadcast("S") end
        if now < S.nextSend then return end
        if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
            local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
            if not ok or secret(locked) or locked then return end
        end
        local chosen, job
        for k, item in pairs(S.queue) do
            if item.due <= now and (not job or item.due < job.due) then chosen, job = k, item end
        end
        if not job then return end
        S.queue[chosen] = nil
        S.nextSend = now + 1.1
        local k = job.target and identity(job.target)
        if (job.channel == "GUILD" and not guilded()) or (job.channel == "WHISPER" and not S.friends[k]) then return end
        local t = ownTimes()
        local parts = {}
        for i, n in ipairs(SIZES) do parts[i] = string.format("%d", t[n] or 0) end
        local message = job.kind .. "|1|" .. table.concat(parts, "|")
        if job.target then pcall(S.send, PREFIX, message, job.channel, job.target)
        else pcall(S.send, PREFIX, message, job.channel) end
    end)
end

---------------------------------------------------------------- window
local VISIBLE = 10

function FC:ToggleLeaderboard()
    if not self.frame then return end
    if not self.lbFrame then self:CreateLeaderboard() end
    if not self.frame:IsShown() then self.frame:Show() end
    if self.lbFrame:IsShown() then
        self.lbFrame:Hide()
    else
        self.lbFrame.size = self.db.size
        self.lbFrame:Show()
        self:RequestLeaderboardSync()
        self:RefreshLeaderboard()
    end
end

function FC:CreateLeaderboard()
    local f = CreateFrame("Frame", nil, self.frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(420, 420)
    f:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    f:SetFrameLevel(self.frame:GetFrameLevel() + 40)
    f:EnableMouse(true)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
    end
    f:Hide()
    self.lbFrame = f
    f.scope = "guild"
    f.size = self.db.size

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", f, "TOP", 0, -20)
    title:SetText(L.LEADERBOARD)
    f.title = title

    local function Btn(text, w, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(w, 22)
        b:SetText(text)
        b:SetScript("OnClick", function() FC:Sound("click"); onClick() end)
        return b
    end
    f.scopeButtons = {}
    local scopes = { { "guild", L.LB_GUILD }, { "friends", L.LB_FRIENDS }, { "personal", L.LB_PERSONAL } }
    for i, sc in ipairs(scopes) do
        local b = Btn(sc[2], 110, function() f.scope = sc[1]; FC:RefreshLeaderboard() end)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 26 + (i - 1) * 124, -48)
        f.scopeButtons[sc[1]] = b
    end
    local minus = Btn("<", 28, function() f.size = math.max(2, f.size - 1); FC:RefreshLeaderboard() end)
    minus:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -78)
    local sizeText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    sizeText:SetPoint("LEFT", minus, "RIGHT", 10, 0)
    sizeText:SetWidth(70)
    f.sizeText = sizeText
    local plus = Btn(">", 28, function() f.size = math.min(10, f.size + 1); FC:RefreshLeaderboard() end)
    plus:SetPoint("LEFT", sizeText, "RIGHT", 10, 0)

    f.rows = {}
    for i = 1, VISIBLE do
        local y = -116 - (i - 1) * 22
        local rank = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        rank:SetPoint("TOPLEFT", f, "TOPLEFT", 30, y)
        rank:SetWidth(30); rank:SetJustifyH("LEFT")
        local name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        name:SetPoint("TOPLEFT", f, "TOPLEFT", 66, y)
        name:SetWidth(220); name:SetJustifyH("LEFT")
        local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, y)
        t:SetWidth(90); t:SetJustifyH("RIGHT")
        f.rows[i] = { rank = rank, name = name, t = t }
    end
    local empty = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOP", f, "TOP", 0, -150)
    empty:SetWidth(340)
    empty:SetText(L.LB_EMPTY)
    f.empty = empty
    local note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("BOTTOM", f, "BOTTOM", 0, 48)
    note:SetWidth(360)
    note:SetText(L.LB_NOTE)
    local refresh = Btn(L.LB_REFRESH, 120, function() S.lastSync = -1000; FC:RequestLeaderboardSync() end)
    refresh:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 26, 18)
    local close = Btn(L.LB_CLOSE, 120, function() f:Hide() end)
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 18)
end

function FC:RefreshLeaderboard()
    local f = self.lbFrame
    if not f or not f:IsShown() then return end
    for sc, b in pairs(f.scopeButtons) do
        if f.scope == sc then b:LockHighlight() else b:UnlockHighlight() end
    end
    f.sizeText:SetText(f.size .. "x" .. f.size)
    local rows = self:GetLeaderboardRows(f.scope, f.size)
    for i = 1, VISIBLE do
        local r, w = rows[i], f.rows[i]
        if r then
            w.rank:SetText(r.rank .. ".")
            w.name:SetText(r.own and ("|cff40ff40" .. r.name .. "|r") or r.name)
            w.t:SetText(self:FormatTime(r.t / 10))
        else
            w.rank:SetText(""); w.name:SetText(""); w.t:SetText("")
        end
    end
    if #rows == 0 then f.empty:Show() else f.empty:Hide() end
end
