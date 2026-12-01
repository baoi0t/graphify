--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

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
		combatActionRemote:FireServer({ Action = "M1", AimDir = aimDir })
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

local function onCombatEffect(data: any): ()
	if type(data) ~= "table" then
		return
	end

	if data.Type == "Cooldown" then
		HudController.SetCooldown(data.Key, data.Duration or 0)
	elseif data.Type == "OverdriveState" then
		HudController.SetOverdrive(data.Active == true, data.Duration or 0)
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
