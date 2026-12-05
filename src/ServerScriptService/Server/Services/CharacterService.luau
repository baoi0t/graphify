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

local TweenService = game:GetService("TweenService")

-- Dữ liệu mảnh ghép (Look) theo class; Brawler dùng găng tay riêng (xem attachBrawlerGauntlets)
local function getLookDef(classId: string): any?
	if classId == OmniConfig.ClassId then
		return OmniConfig.Human
	elseif classId == GunslingerConfig.ClassId then
		return GunslingerConfig.Look
	elseif classId == PhantomConfig.ClassId then
		return PhantomConfig.Look
	elseif classId == ChronoConfig.ClassId then
		return ChronoConfig.Look
	end
	return nil
end

local function getClassStats(classId: string): (number, number, number)
	if classId == OmniConfig.ClassId then
		return OmniConfig.BaseForm.MaxHealth, OmniConfig.BaseForm.WalkSpeed, OmniConfig.BaseForm.JumpPower
	elseif classId == GunslingerConfig.ClassId then
		return GunslingerConfig.MaxHealth, GunslingerConfig.WalkSpeed, GunslingerConfig.JumpPower
	elseif classId == PhantomConfig.ClassId then
		return PhantomConfig.MaxHealth, PhantomConfig.WalkSpeed, PhantomConfig.JumpPower
	elseif classId == ChronoConfig.ClassId then
		return ChronoConfig.MaxHealth, ChronoConfig.WalkSpeed, ChronoConfig.JumpPower
	end
	return BrawlerConfig.MaxHealth, BrawlerConfig.BaseWalkSpeed, BrawlerConfig.JumpPower
end

-- Chắp hai găng tay Brawler lên tay avatar thật (bay vào từ khoảng không nếu assemble)
local function attachBrawlerGauntlets(char: Model, assemble: boolean): ()
	local tpl = getCharacterTemplate("Brawler")
	local folder = char:FindFirstChild("AlienDecor")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "AlienDecor"
		folder.Parent = char
	end
	local rng = Random.new()
	for i, side in { "Left", "Right" } do
		local gTpl = tpl:FindFirstChild("BrawlerGauntlet_" .. side)
		local tArm = tpl:FindFirstChild(side .. " Arm")
		local arm = char:FindFirstChild(side .. " Arm")
		if gTpl and gTpl:IsA("Model") and tArm and tArm:IsA("BasePart") and arm and arm:IsA("BasePart") then
			local g = gTpl:Clone()
			local core = g:FindFirstChild("GauntletCore")
			if core and core:IsA("BasePart") then
				local rel = tArm.CFrame:ToObjectSpace(core.CFrame)
				g:PivotTo(arm.CFrame * tArm.CFrame:ToObjectSpace(g:GetPivot()))
				local oldWeld = core:FindFirstChildOfClass("WeldConstraint")
				if oldWeld then
					oldWeld:Destroy()
				end
				local origTrans: { [BasePart]: number } = {}
				for _, p in g:GetDescendants() do
					if p:IsA("BasePart") then
						p.Massless = true
						p.CanCollide = false
						p.CanQuery = false
						origTrans[p] = p.Transparency
					end
				end
				local w = Instance.new("Weld")
				w.Name = "GauntletWeld"
				w.Part0 = arm
				w.Part1 = core
				w.C0 = rel
				if assemble then
					for p in origTrans do
						p.Transparency = 1
					end
					w.C0 = CFrame.new(rng:NextUnitVector() * 18) * rel * CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0)
				end
				g.Parent = folder
				w.Parent = core
				if assemble then
					task.delay(0.15 * i, function()
						if not w.Parent then
							return
						end
						TweenService:Create(w, TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = rel }):Play()
						for p, tr in origTrans do
							TweenService:Create(p, TweenInfo.new(0.4), { Transparency = tr }):Play()
						end
					end)
				end
			else
				g:Destroy()
			end
		end
	end
end

-- Thể trạng (stamina): đọc từ <X>Config.Stamina (Drain = tốn/giây khi chạy, Regen = hồi/giây)
local DEFAULT_STAMINA = { Drain = 22, Regen = 14 }
local function getStamina(classId: string): { Drain: number, Regen: number }
	local cfg
	if classId == OmniConfig.ClassId then
		cfg = OmniConfig
	elseif classId == GunslingerConfig.ClassId then
		cfg = GunslingerConfig
	elseif classId == PhantomConfig.ClassId then
		cfg = PhantomConfig
	elseif classId == ChronoConfig.ClassId then
		cfg = ChronoConfig
	else
		cfg = BrawlerConfig
	end
	return cfg.Stamina or DEFAULT_STAMINA
end

-- Tạo avatar cá nhân (R6 hoặc R15 theo attr AvatarRig của người chơi; mặc định R6) từ HumanoidDescription thật
local function spawnAvatar(player: Player, cf: CFrame): Model?
	local oldChar = player.Character
	if oldChar and oldChar.Parent then
		oldChar:Destroy()
	end
	local rigType = if player:GetAttribute("AvatarRig") == "R15" then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	local okD, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(player.UserId)
	end)
	if not okD or not desc then
		desc = Instance.new("HumanoidDescription")
	end
	local okM, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc :: HumanoidDescription, rigType)
	end)
	if okM and model then
		model.Name = player.Name
		model:PivotTo(cf)
		-- Avatar tự dựng không có script mặc định → chép StarterCharacterScripts (Animate, Crouching...) vào
		local starterScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
		if starterScripts then
			-- Gỡ script mặc định của Roblox (Animate mặc định) để không chạy trùng animation
			for _, child in model:GetChildren() do
				if child:IsA("LuaSourceContainer") and starterScripts:FindFirstChild(child.Name) then
					child:Destroy()
				end
			end
			for _, child in starterScripts:GetChildren() do
				child:Clone().Parent = model
			end
		end
		-- attr BaseWalkSpeed (replicate xuống client) để Crouching tính tốc độ đi/chạy/ngồi theo nhân vật
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			model:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
			hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
				model:SetAttribute("BaseWalkSpeed", hum.WalkSpeed)
			end)
		end
		player.Character = model
		model.Parent = Workspace
		return model
	end
	-- Dự phòng: nạp avatar mặc định của Roblox
	player:LoadCharacter()
	return player.Character
end

local function hookDeath(player: Player, char: Model): ()
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		task.delay(Players.RespawnTime, function()
			if player.Parent and player.Character == char then
				local sel = player:GetAttribute("SelectedCharacter")
				if type(sel) == "string" then
					CharacterService.SpawnCustomCharacter(player, sel, true)
				else
					CharacterService.SpawnDefaultAvatar(player)
				end
			end
		end)
	end)
end

-- Thừa hưởng sức mạnh: GIỮ NGUYÊN avatar thật, chỉ đặt chỉ số/thuộc tính + chắp mảnh ghép + hào quang
function CharacterService.ApplyClass(player: Player, classId: string, assemble: boolean?): Model?
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	player:SetAttribute("SelectedCharacter", classId)

	local maxHealth, walkSpeed, jumpPower = getClassStats(classId)
	humanoid.MaxHealth = maxHealth
	humanoid.Health = maxHealth
	humanoid.WalkSpeed = walkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = jumpPower

	char:SetAttribute("ClassId", classId)
	local staminaProfile = getStamina(classId)
	char:SetAttribute("StaminaDrain", staminaProfile.Drain)
	char:SetAttribute("StaminaRegen", staminaProfile.Regen)
	char:SetAttribute("ComboStep", 0)
	char:SetAttribute("LastAttackTime", 0)
	char:SetAttribute("ActionLockUntil", 0)
	char:SetAttribute("StunnedUntil", 0)
	char:SetAttribute("IsInvulnerable", false)
	char:SetAttribute("OverdriveUntil", 0)

	local okOmni, omniService = pcall(require, script.Parent.OmniService)
	if okOmni then
		omniService.ResetPlayer(player)
	end
	local okMana, manaService = pcall(require, script.Parent.ManaService)
	if okMana then
		manaService.Reset(player)
	end

	local doAssemble = assemble ~= false
	local look = getLookDef(classId)
	if look then
		AlienMorph.ApplyOverlay(char, look, doAssemble)
	else
		AlienMorph.ApplyOverlay(char, { Decor = {} }, doAssemble)
		attachBrawlerGauntlets(char, doAssemble)
	end
	return char
end

-- Chọn nhân vật: dựng lại avatar sạch (tại chỗ đang đứng) rồi chắp mảnh ghép của class lên
function CharacterService.SpawnCustomCharacter(player: Player, classIdOverride: string?, atSpawn: boolean?): Model?
	if not player.Parent then
		return nil
	end
	local classId = classIdOverride or (player:GetAttribute("SelectedCharacter") :: string?) or BrawlerConfig.ClassId

	local cf = getSpawnCFrame()
	if not atSpawn then
		local oldChar = player.Character
		local oldRoot = oldChar and oldChar:FindFirstChild("HumanoidRootPart")
		local oldHum = oldChar and oldChar:FindFirstChildOfClass("Humanoid")
		if oldRoot and oldRoot:IsA("BasePart") and oldHum and oldHum.Health > 0 then
			cf = oldRoot.CFrame + Vector3.new(0, 1, 0)
		end
	end

	local char = spawnAvatar(player, cf)
	if not char then
		return nil
	end
	CharacterService.ApplyClass(player, classId, true)
	hookDeath(player, char)
	return char
end

-- Avatar cá nhân mặc định (chưa chọn nhân vật chiến đấu)
function CharacterService.SpawnDefaultAvatar(player: Player): ()
	if not player.Parent then
		return
	end
	player:SetAttribute("SelectedCharacter", nil)
	local okMana, manaService = pcall(require, script.Parent.ManaService)
	if okMana then
		manaService.Reset(player)
	end
	local char = spawnAvatar(player, getSpawnCFrame())
	if char then
		hookDeath(player, char)
	end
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

