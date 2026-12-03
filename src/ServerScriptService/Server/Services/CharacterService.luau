--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)
local AlienMorph = require(ReplicatedStorage.Shared.Modules.AlienMorph)

local CharacterService = {}

local function getCharacterTemplate(classId: string): Model
	local assets = ServerStorage:WaitForChild("Assets", 10)
	assert(assets, "[CharacterService] Không tìm thấy ServerStorage.Assets")

	local charsFolder = assets:WaitForChild("Characters", 10)
	assert(charsFolder, "[CharacterService] Không tìm thấy ServerStorage.Assets.Characters")

	local template = charsFolder:FindFirstChild(classId) or charsFolder:FindFirstChild("Brawler")
	assert(template and template:IsA("Model"), "[CharacterService] Không tìm thấy mẫu nhân vật: " .. classId)
	return template
end

local function getSpawnCFrame(): CFrame
	local spawnLoc = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnLoc then
		local pos = spawnLoc.Position + Vector3.new(0, 4, 0)
		return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
	end
	return CFrame.new(0, 5, 0)
end

function CharacterService.SpawnCustomCharacter(player: Player, classIdOverride: string?): Model?
	if not player.Parent then
		return nil
	end

	local classId = classIdOverride or (player:GetAttribute("SelectedCharacter") :: string?) or BrawlerConfig.ClassId
	player:SetAttribute("SelectedCharacter", classId)

	local oldChar = player.Character
	if oldChar and oldChar.Parent then
		oldChar:Destroy()
	end

	local clone: Model
	local maxHealth = BrawlerConfig.MaxHealth
	local walkSpeed = BrawlerConfig.BaseWalkSpeed
	local jumpPower = BrawlerConfig.JumpPower
	if classId == OmniConfig.ClassId then
		-- Người Hóa Thân: dựng rig bằng code, bắt đầu ở dạng người
		clone = AlienMorph.BuildRig(player.Name)
		AlienMorph.Apply(clone, OmniConfig.Human, false)
		maxHealth = OmniConfig.BaseForm.MaxHealth
		walkSpeed = OmniConfig.BaseForm.WalkSpeed
		jumpPower = OmniConfig.BaseForm.JumpPower
		local omniService = require(script.Parent.OmniService)
		omniService.ResetPlayer(player)
	elseif classId == PhantomConfig.ClassId then
		-- Bóng Ma Ám Sát: dựng rig bằng code (mũ trùm, khăn che mặt, hai dao găm)
		clone = AlienMorph.BuildRig(player.Name)
		AlienMorph.Apply(clone, PhantomConfig.Look, false)
		maxHealth = PhantomConfig.MaxHealth
		walkSpeed = PhantomConfig.WalkSpeed
		jumpPower = PhantomConfig.JumpPower
		local ok, omniService = pcall(require, script.Parent.OmniService)
		if ok then
			omniService.ResetPlayer(player)
		end
	elseif classId == ChronoConfig.ClassId then
		-- Hộ Vệ Thời Gian: dựng rig bằng code (áo khoác trắng, tóc bạc, huy hiệu đồng hồ)
		clone = AlienMorph.BuildRig(player.Name)
		AlienMorph.Apply(clone, ChronoConfig.Look, false)
		maxHealth = ChronoConfig.MaxHealth
		walkSpeed = ChronoConfig.WalkSpeed
		jumpPower = ChronoConfig.JumpPower
		local ok, omniService = pcall(require, script.Parent.OmniService)
		if ok then
			omniService.ResetPlayer(player)
		end
	elseif classId == GunslingerConfig.ClassId then
		-- Tay Súng Cao Bồi: dựng rig bằng code (nón, poncho, súng lục...)
		clone = AlienMorph.BuildRig(player.Name)
		AlienMorph.Apply(clone, GunslingerConfig.Look, false)
		maxHealth = GunslingerConfig.MaxHealth
		walkSpeed = GunslingerConfig.WalkSpeed
		jumpPower = GunslingerConfig.JumpPower
		local ok, omniService = pcall(require, script.Parent.OmniService)
		if ok then
			omniService.ResetPlayer(player)
		end
	else
		local template = getCharacterTemplate(classId)
		clone = template:Clone()
		clone.Name = player.Name
		local ok, omniService = pcall(require, script.Parent.OmniService)
		if ok then
			omniService.ResetPlayer(player)
		end
	end

	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	assert(humanoid, "[CharacterService] Mẫu nhân vật thiếu Humanoid: " .. classId)

	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth
	humanoid.WalkSpeed = walkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = jumpPower

	clone:SetAttribute("ClassId", classId)
	clone:SetAttribute("ComboStep", 0)
	clone:SetAttribute("LastAttackTime", 0)
	clone:SetAttribute("ActionLockUntil", 0)
	clone:SetAttribute("StunnedUntil", 0)
	clone:SetAttribute("IsInvulnerable", false)
	clone:SetAttribute("OverdriveUntil", 0)

	clone:PivotTo(getSpawnCFrame())
	player.Character = clone
	clone.Parent = Workspace
	local okMana, manaService = pcall(require, script.Parent.ManaService)
	if okMana then
		manaService.Reset(player)
	end

	-- Đảm bảo HumanoidRootPart được sở hữu mạng mượt mà hoặc theo Roblox chuẩn
	local root = clone:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(player)
		end)
	end

	humanoid.Died:Connect(function()
		task.delay(2.5, function()
			if player.Parent and player.Character == clone then
				CharacterService.SpawnCustomCharacter(player, classId)
			end
		end)
	end)

	return clone
end

function CharacterService.SetupBrawlerCharacter(_player: Player, character: Model): ()
	-- Hàm tương thích ngược nếu nhân vật đã tồn tại sẵn
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.MaxHealth = BrawlerConfig.MaxHealth
	humanoid.Health = BrawlerConfig.MaxHealth
	humanoid.WalkSpeed = BrawlerConfig.BaseWalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = BrawlerConfig.JumpPower
end

function CharacterService.Init(): ()
	Players.CharacterAutoLoads = false
end

return CharacterService

