-- corrupted SavedVariables must not break loading
ForeverCubeDB = {
  size = "x", view = 7, speed = 0/0, scale = math.huge, point = "EVIL", x = 1e300, y = "a",
  minimap = { angle = "z" }, best = { [3] = { time = "fast" }, [4] = { time = 12.5, moves = 40 }, foo = 1 },
  keys = { faceU = "|cffff0000X", faceD = 5, faceL = "K" }, social = "bad",
}
FireEvent("ADDON_LOADED", "ForeverCube"); FireEvent("PLAYER_LOGIN")
local db = ForeverCube.db
ForeverCube:Toggle()
for i = 1, 3 do ForeverCube.frame:Fire("OnUpdate", 0.05) end
local best = {}
for k, v in pairs(db.best) do best[#best+1] = tostring(k) .. "=" .. tostring(v.time) end
return string.format("size=%s view=%s speed=%s scale=%s point=%s x=%s y=%s best=%s keys U=%s D=%s L=%s social=%s",
  db.size, db.view, db.speed, db.scale, db.point, db.x, db.y, table.concat(best, ","), db.keys.faceU, db.keys.faceD, db.keys.faceL, tostring(type(db.social)))
