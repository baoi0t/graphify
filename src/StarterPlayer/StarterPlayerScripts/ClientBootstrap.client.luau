--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
assert(localPlayer, "[CLIENT] [ERROR] Không tìm thấy LocalPlayer")

local controllersFolder = script.Parent:WaitForChild("Controllers")
local CombatController = require(controllersFolder:WaitForChild("CombatController") :: ModuleScript)
local InventoryController = require(controllersFolder:WaitForChild("InventoryController") :: ModuleScript)
local LockOnController = require(controllersFolder:WaitForChild("LockOnController") :: ModuleScript)

local sharedFolder = ReplicatedStorage:WaitForChild("Shared", 10)
assert(sharedFolder, "[CLIENT] [ERROR] Không tìm thấy thư mục ReplicatedStorage.Shared")

local configFolder = sharedFolder:WaitForChild("Config", 10)
assert(configFolder, "[CLIENT] [ERROR] Không tìm thấy thư mục Shared.Config")

local gameConfigModule = configFolder:WaitForChild("GameConfig", 10)
assert(gameConfigModule and gameConfigModule:IsA("ModuleScript"), "[CLIENT] [ERROR] GameConfig không tồn tại hoặc không phải ModuleScript")

local success, GameConfig = pcall(require, gameConfigModule)
assert(success and type(GameConfig) == "table", "[CLIENT] [ERROR] Lỗi nạp GameConfig: " .. tostring(GameConfig))

local function debugLog(message: string): ()
	if GameConfig.DebugMode then
		print(string.format("[CLIENT] %s", message))
	end
end

local function init(): ()
	CombatController.Init()
	InventoryController.Init()
	LockOnController.Init()
	debugLog(string.format("Khởi tạo %s v%s thành công.", GameConfig.GameName, GameConfig.Version))
	debugLog(string.format("Người chơi hiện tại: %s (UserId: %d)", localPlayer.Name, localPlayer.UserId))
end

init()