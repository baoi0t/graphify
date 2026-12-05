--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local controllersFolder = script.Parent
local AnimationController = require(controllersFolder:WaitForChild("AnimationController") :: ModuleScript)
local CameraController = require(controllersFolder:WaitForChild("CameraController") :: ModuleScript)
local HudController = require(controllersFolder:WaitForChild("HudController") :: ModuleScript)
local OmniController = require(controllersFolder:WaitForChild("OmniController") :: ModuleScript)
local SelectController = require(controllersFolder:WaitForChild("SelectController") :: ModuleScript)
local GunslingerController = require(controllersFolder:WaitForChild("GunslingerController") :: ModuleScript)
local ShopController = require(controllersFolder:WaitForChild("ShopController") :: ModuleScript)
local VfxController = require(controllersFolder:WaitForChild("VfxController") :: ModuleScript)

local CombatController = {}

local localPlayer = Players.LocalPlayer
local combatActionRemote: RemoteEvent
local combatEffectRemote: RemoteEvent

local function faceAimLocally(aimDir: Vector3): ()
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + aimDir)
	end
end

local function triggerAction(actionKey: string): ()
	local aimDir = CameraController.GetAimDirection()
	if actionKey == "M1" then
		faceAimLocally(aimDir)
		HudController.TriggerCrosshairBloom(7)
		local m1Payload: any = { Action = "M1", AimDir = aimDir }
		local m1Char = localPlayer.Character
		if m1Char and m1Char:GetAttribute("ClassId") == "Gunslinger" then
			-- Súng bắn theo hướng KHẨU SÚNG (tay chĩa tới điểm crosshair), không bắn thẳng theo crosshair
			local muzzle, gunDir = AnimationController.GetGunAim(m1Char)
			if muzzle and gunDir then
				m1Payload.Muzzle = muzzle
				m1Payload.GunDir = gunDir
			end
		end
		combatActionRemote:FireServer(m1Payload)
	elseif actionKey == "Dash" or actionKey == "Shift" then
		local moveDir = Vector3.zero
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
			moveDir = humanoid.MoveDirection
		else
			moveDir = aimDir
		end
		HudController.TriggerCrosshairBloom(10)
		combatActionRemote:FireServer({ Action = "Dash", MoveDir = moveDir })
	elseif actionKey == "Guard" then
		local moveDir = Vector3.zero
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
			moveDir = humanoid.MoveDirection
		end
		HudController.TriggerCrosshairBloom(8)
		combatActionRemote:FireServer({ Action = "Guard", MoveDir = moveDir })
	elseif actionKey == "Q" or actionKey == "E" or actionKey == "R" or actionKey == "F" then
		faceAimLocally(aimDir)
		HudController.TriggerCrosshairBloom(9)
		combatActionRemote:FireServer({ Action = "Skill", SkillKey = actionKey, AimDir = aimDir })
	end
end

local function onInputBegan(input: InputObject, gameProcessed: boolean): ()
	if gameProcessed then
		return
	end
	-- Menu chọn nhân vật / bánh xe alien đang mở: không kích hoạt chiêu thức
	if SelectController.IsOpen() or OmniController.IsWheelOpen() then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if CameraController.IsCursorLocked() and not ShopController.IsOpen() then
			triggerAction("M1")
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if CameraController.IsCursorLocked() and not ShopController.IsOpen() then
			triggerAction("Guard")
		end
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		triggerAction("Dash")
	elseif input.KeyCode == Enum.KeyCode.Q then
		triggerAction("Q")
	elseif input.KeyCode == Enum.KeyCode.E then
		triggerAction("E")
	elseif input.KeyCode == Enum.KeyCode.R then
		triggerAction("R")
	elseif input.KeyCode == Enum.KeyCode.F then
		triggerAction("F")
	end
end

-- Hiệu ứng chuột phải: Parry = quả cầu khiên nở ra quanh người, Evade = vòng sóng + vệt ở chỗ cũ
local function playGuardVfx(data: any): ()
	local character = data.Character
	if typeof(character) ~= "Instance" or not character:IsA("Model") then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local color: Color3 = if typeof(data.Color) == "Color3" then data.Color else Color3.new(1, 1, 1)
	local isParry = data.Kind == "Parry"
	local life = math.clamp(tonumber(data.Duration) or 0.4, 0.2, 1.0)

	local part = Instance.new("Part")
	part.Name = "GuardVfx"
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 0.55
	part.Size = if isParry then Vector3.new(4, 4, 4) else Vector3.new(2, 2, 2)
	part.CFrame = if isParry then root.CFrame else CFrame.new(data.Origin or root.Position)
	part.Parent = workspace

	local goal = if isParry then Vector3.new(7.5, 7.5, 7.5) else Vector3.new(6, 0.4, 6)
	local tween = TweenService:Create(part, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = goal,
		Transparency = 1,
	})
	tween:Play()
	if isParry then
		local conn
		conn = game:GetService("RunService").RenderStepped:Connect(function()
			if not part.Parent or not root.Parent then
				conn:Disconnect()
				return
			end
			part.CFrame = root.CFrame
		end)
	end
	task.delay(life + 0.1, function()
		part:Destroy()
	end)
end

local function onCombatEffect(data: any): ()
	if type(data) ~= "table" then
		return
	end

	if data.Type == "Cooldown" then
		HudController.SetCooldown(data.Key, data.Duration or 0)
	elseif data.Type == "OverdriveState" then
		HudController.SetOverdrive(data.Active == true, data.Duration or 0)
	elseif data.Type == "GuardVfx" then
		playGuardVfx(data)
	elseif data.Type == "OmniToast" then
		OmniController.OnToast(data)
	elseif data.Type == "OmniState" then
		OmniController.OnState(data)
	else
		if data.Type == "HitImpact" and data.Attacker == localPlayer then
			HudController.TriggerHitmarker(data.IsHeavy == true)
		end
		VfxController.HandleEffect(data)
	end
end

function CombatController.Init(): ()
	local remoteFolder = ReplicatedStorage:WaitForChild("Remote", 10)
	assert(remoteFolder, "[CombatController] Không tìm thấy ReplicatedStorage.Remote")

	local actionObj = remoteFolder:WaitForChild("CombatAction", 10)
	local effectObj = remoteFolder:WaitForChild("CombatEffect", 10)
	assert(actionObj and actionObj:IsA("RemoteEvent"), "[CombatController] Thiếu RemoteEvent CombatAction")
	assert(effectObj and effectObj:IsA("RemoteEvent"), "[CombatController] Thiếu RemoteEvent CombatEffect")

	combatActionRemote = actionObj
	combatEffectRemote = effectObj

	AnimationController.Init()
	HudController.Init(triggerAction, function()
		ShopController.Toggle()
	end)
	ShopController.Init(function(gold: number, items: { string }, stats: any)
		HudController.UpdateLoadout(gold, items, stats)
	end)
	CameraController.Init(function(hovered: boolean)
		HudController.SetTargetHovered(hovered)
	end, function(locked: boolean)
		HudController.SetCursorLocked(locked)
	end)
	-- Nhân vật thứ hai (Người Hóa Thân Prism): menu chọn nhân vật [M] và Đồng Hồ Prism [T]
	SelectController.Init(function(classId: string)
		combatActionRemote:FireServer({ Action = "SelectCharacter", ClassId = classId })
	end)
	OmniController.Init(function(payload: any)
		combatActionRemote:FireServer(payload)
	end)
	-- Nhân vật thứ ba (Tay Súng Cao Bồi): gửi hướng tâm ngắm khi ở chế độ ngắm F
	GunslingerController.Init(function(payload: any)
		combatActionRemote:FireServer(payload)
	end)
	UserInputService.InputBegan:Connect(onInputBegan)
	combatEffectRemote.OnClientEvent:Connect(onCombatEffect)
end

return CombatController
