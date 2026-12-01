local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local file = fs.isFile("game.rbxl") and "game.rbxl" or "game.rbxlx"
if not fs.isFile(file) then error("Khong tim thay game.rbxl hoac game.rbxlx") end
local game = roblox.deserializePlace(fs.readFile(file))
if fs.isDir("src") then fs.removeDir("src") end
fs.writeDir("src")
local function dump(inst, path)
  for _, child in ipairs(inst:GetChildren()) do
    local safe = child.Name:gsub("[^%w_%-]", "_")
    local ext = child.ClassName == "Script" and ".server.luau" or child.ClassName == "LocalScript" and ".client.luau" or child.ClassName == "ModuleScript" and ".luau" or nil
    if ext then fs.writeFile(path .. "/" .. safe .. ext, child.Source) end
    if #child:GetChildren() > 0 then
      fs.writeDir(path .. "/" .. safe)
      dump(child, path .. "/" .. safe)
    end
  end
end
for _, svc in ipairs({"ServerScriptService", "ReplicatedStorage", "StarterPlayer", "StarterGui", "Workspace"}) do
  local ok, s = pcall(function() return game:GetService(svc) end)
  if ok and s then fs.writeDir("src/" .. svc) dump(s, "src/" .. svc) end
end
