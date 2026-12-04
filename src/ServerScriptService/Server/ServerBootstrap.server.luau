--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local servicesFolder = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local CharacterService = require(servicesFolder:WaitForChild("CharacterService") :: ModuleScript)
local DummyService = require(servicesFolder:WaitForChild("DummyService") :: ModuleScript)
local ShopService = require(servicesFolder:WaitForChild("ShopService") :: ModuleScript)
local CombatService = require(servicesFolder:WaitForChild("CombatService") :: ModuleScript)

local sharedFolder = ReplicatedStorage:WaitForChild("Shared", 10)
assert(sharedFolder, "[SERVER] [ERROR] Không tìm thấy thư mục ReplicatedStorage.Shared")

local configFolder = sharedFolder:WaitForChild("Config", 10)
assert(configFolder, "[SERVER] [ERROR] Không tìm thấy thư mục Shared.Config")

local gameConfigModule = configFolder:WaitForChild("GameConfig", 10)
assert(gameConfigModule and gameConfigModule:IsA("ModuleScript"), "[SERVER] [ERROR] GameConfig không tồn tại hoặc không phải ModuleScript")

local success, GameConfig = pcall(require, gameConfigModule)
assert(success and type(GameConfig) == "table", "[SERVER] [ERROR] Lỗi nạp GameConfig: " .. tostring(GameConfig))

local function debugLog(message: string): ()
	if GameConfig.DebugMode then
		print(string.format("[SERVER] %s", message))
	end
end

local function onCharacterAdded(player: Player, character: Model): ()
	local classId = character:GetAttribute("ClassId")
	if classId == nil then
		debugLog(string.format("Avatar mặc định của %s đã spawn (chưa chọn nhân vật).", player.Name))
		ShopService.SyncPlayer(player)
		return
	end
	debugLog(string.format("Nhân vật riêng (%s) của %s đã spawn.", tostring(classId), player.Name))
	ShopService.ApplyStatsToCharacter(player, character)
	ShopService.SyncPlayer(player)
end

local function onPlayerAdded(player: Player): ()
	debugLog(string.format("Người chơi tham gia: %s (UserId: %d)", player.Name, player.UserId))

	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)

	CharacterService.SpawnDefaultAvatar(player)
	ShopService.SyncPlayer(player)
end

local function init(): ()
	CharacterService.Init()
	DummyService.Init()
	ShopService.Init()
	CombatService.Init()
	debugLog(string.format("Khởi tạo %s v%s thành công.", GameConfig.GameName, GameConfig.Version))

	-- Quét các người chơi đã vào server trước khi script này chạy xong
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
end

init()