--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local AutoAimController = require(controllersFolder:WaitForChild("AutoAimController") :: ModuleScript)

local CombatController = {}

local localPlayer = Players.LocalPlayer
local combatActionRemote: RemoteEvent
local combatEffectRemote: RemoteEvent

local faceRecoverConn: RBXScriptConnection? = nil

local GUN_ANIM_TIME = 0.55 -- phải khớp thời lượng G_Shot
local GUN_FIRE_AT = 0.24 -- tiến độ (0..1) khi cánh tay gióng xong và nổ súng
local gunFirePending = false
local gunAnimDur = GUN_ANIM_TIME
local GUN_TURN_SPEED = math.rad(900) -- tốc độ thân xoay bù khi tay chạm giới hạn khớp
local GUN_LIMIT_LEFT = math.rad(45) -- tay chéo qua ngực tối đa
local GUN_LIMIT_RIGHT = math.rad(100) -- tay ra ngoài/ra sau tối đa

-- Góc thân cần xoay (rad, + = quay phải) để cánh tay súng với tới hướng aimDir mà không vượt giới hạn khớp vai
local function gunTurnNeeded(aimDir: Vector3, hand: string?): number
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return 0
	end
	local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
	local fwd = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if flat.Magnitude < 0.05 or fwd.Magnitude < 0.05 then
		return 0
	end
	local phi = math.atan2(flat.Unit:Dot(root.CFrame.RightVector), flat.Unit:Dot(fwd.Unit))
	if hand == "L" then
		return phi - math.clamp(phi, -GUN_LIMIT_RIGHT, GUN_LIMIT_LEFT)
	end
	return phi - math.clamp(phi, -GUN_LIMIT_LEFT, GUN_LIMIT_RIGHT)
end

-- Xoay thân một góc delta (rad, + = quay phải) trong duration giây rồi đứng yên
local function turnBodyBy(delta: number, duration: number): ()
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not root or not root:IsA("BasePart") or math.abs(delta) < math.rad(1) then
		return
	end
	if faceRecoverConn then
		faceRecoverConn:Disconnect()
		faceRecoverConn = nil
	end
	if humanoid then
		humanoid.AutoRotate = false
	end
	local startRot = root.CFrame.Rotation
	local elapsed = 0
	faceRecoverConn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		local a = math.clamp(elapsed / math.max(duration, 0.01), 0, 1)
		if root.Parent then
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, -delta * a, 0) * startRot
		end
		if a >= 1 or not root.Parent then
			if humanoid and humanoid.Parent then
				humanoid.AutoRotate = true
			end
			if faceRecoverConn then
				faceRecoverConn:Disconnect()
				faceRecoverConn = nil
			end
		end
	end)
end

local function faceAimLocally(aimDir: Vector3): ()
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not root or not root:IsA("BasePart") then
		return
	end

	local flatAim = Vector3.new(aimDir.X, 0, aimDir.Z)
	if flatAim.Magnitude < 0.05 then
		return
	end
	local targetDir = flatAim.Unit

	if faceRecoverConn then
		faceRecoverConn:Disconnect()
		faceRecoverConn = nil
	end

	if humanoid then
		humanoid.AutoRotate = false
	end

	AnimationController.PlayAction(character, "DirectionRecover", 0.62)

	local elapsed = 0
	local duration = 0.14
	faceRecoverConn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		if not root.Parent or elapsed >= duration then
			if root.Parent then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + targetDir)
			end
			if humanoid and humanoid.Parent then
				humanoid.AutoRotate = true
			end
			if faceRecoverConn then
				faceRecoverConn:Disconnect()
				faceRecoverConn = nil
			end
			return
		end

		local curLook = root.CFrame.LookVector
		local curFlat = Vector3.new(curLook.X, 0, curLook.Z)
		if curFlat.Magnitude > 0.05 then
			local alpha = 1 - math.exp(-24 * dt)
			local blended = curFlat.Unit:Lerp(targetDir, alpha)
			if blended.Magnitude > 0.05 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + blended.Unit)
			end
		else
			root.CFrame = CFrame.lookAt(root.Position, root.Position + targetDir)
		end
	end)
end

local function triggerAction(actionKey: string): ()
	-- Tự ngắm: M1/chiêu quay về mục tiêu gần nhất / giao tranh nhiều nhất (khóa O thì giữ nguyên hướng camera)
	local camAim = CameraController.GetAimDirection()
	local aimDir = if actionKey == "Dash" or actionKey == "Shift" then camAim else AutoAimController.Resolve(camAim)
	local autoAimed = aimDir ~= camAim
	if actionKey == "M1" then
		-- Tay súng: gióng tay theo crosshair trước, khớp vai giới hạn (45° trái / 100° phải) nên phần vượt thì thân xoay bù;
		-- tới CUỐI đoạn gióng mới nổ súng, đạn đi theo hướng KHẨU SÚNG
		local ch = localPlayer.Character
		-- Hai tay hai súng: server quyết định tay kế tiếp (attr GsNextHand), hết đạn tay đó thì đổi tay
		local hand = "R"
		if ch then
			hand = if ch:GetAttribute("GsNextHand") == "L" then "L" else "R"
			if (ch:GetAttribute("GsAmmo" .. hand) or 6) <= 0 then
				hand = if hand == "L" then "R" else "L"
			end
		end
		local armName = if hand == "L" then "Left Arm" else "Right Arm"
		local shotName = if hand == "L" then "G_ShotL" else "G_Shot"
		local arm = if ch then ch:FindFirstChild(armName) else nil
		if ch and arm and arm:IsA("BasePart") and ch:GetAttribute("ClassId") == "Gunslinger" and ch:GetAttribute("GsJudgeMode") ~= true then
			if gunFirePending then
				return
			end
			gunFirePending = true
			local delta = gunTurnNeeded(if autoAimed then aimDir else (AnimationController.GetGunAimDir(ch, hand) or aimDir), hand)
			local turnTime = math.abs(delta) / GUN_TURN_SPEED
			local prog = AnimationController.GetActionProgress(ch, shotName)
			local waitTime: number
			if prog == nil or prog > 0.5 then
				gunAnimDur = math.max(GUN_ANIM_TIME, (turnTime + 0.04) / GUN_FIRE_AT)
				AnimationController.PlayAction(ch, shotName, gunAnimDur)
				waitTime = GUN_FIRE_AT * gunAnimDur
			else
				waitTime = math.max((GUN_FIRE_AT - prog) * gunAnimDur, turnTime + 0.04)
			end
			turnBodyBy(delta, turnTime)
			task.delay(waitTime, function()
				gunFirePending = false
				local curChar = localPlayer.Character
				local curArm = if curChar then curChar:FindFirstChild(armName) else nil
				if curChar ~= ch or not curArm or not curArm:IsA("BasePart") then
					return
				end
				local liveAim = AutoAimController.Resolve(CameraController.GetAimDirection())
				local gunDir = -curArm.CFrame.UpVector
				local muzzle = (curArm.CFrame * CFrame.new(0, -2.05, -0.06)).Position
				HudController.TriggerCrosshairBloom(7)
				combatActionRemote:FireServer({ Action = "M1", AimDir = liveAim, GunDir = gunDir, Muzzle = muzzle, Hand = hand })
			end)
			return
		end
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
			if typeof(data.Target) == "Instance" and data.Target:IsA("Model") then
				AutoAimController.RecordHit(data.Target)
			end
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
	AutoAimController.Init()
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
