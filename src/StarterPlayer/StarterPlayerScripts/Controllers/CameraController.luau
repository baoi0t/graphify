--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LockOnController = require(script.Parent:WaitForChild("LockOnController"))

local CameraController = {}

local localPlayer = Players.LocalPlayer
local yaw = 0
local pitch = math.rad(-14)
local distance = 13
local targetDistance = 13

local baseFov = 70
local fovSpringOffset = 0
local fovSpringTarget = 0
local distSpringOffset = 0
local distSpringTarget = 0
local shakeTrauma = 0

-- Camera motion springs cho di chuyển & tung chiêu
local bobPhase = 0
local currentBobWeight = 0
local currentStrafeRoll = 0
local wasAirborne = false
local lastVerticalVel = 0

local posSpringOffset = Vector3.zero
local posSpringTarget = Vector3.zero
local rotSpringOffset = Vector3.zero -- (pitch, yaw, roll) in radians
local rotSpringTarget = Vector3.zero
local motionResetAt = 0

local lockWantDist: number? = nil -- khoảng cách camera mong muốn khi đang khóa mục tiêu
local isCursorLocked = true
local isRightMouseDown = false
local smoothedPivotPos: Vector3? = nil
local targetHoverCallback: ((boolean) -> ())? = nil
local cursorStateCallback: ((boolean) -> ())? = nil

local SENSITIVITY = 0.0042
local MIN_PITCH = math.rad(-58)
local MAX_PITCH = math.rad(42)
local MIN_DIST = 8.0
local MAX_DIST = 20.0
local SHOULDER_OFFSET = Vector3.new(2.0, 1.85, 0)

local function applyMouseLock(): ()
	if isCursorLocked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
	if cursorStateCallback then
		cursorStateCallback(isCursorLocked)
	end
end

function CameraController.AddShake(amount: number): ()
	shakeTrauma = math.min(1.0, shakeTrauma + amount)
end

function CameraController.PulseFov(extraFov: number, duration: number): ()
	fovSpringTarget = extraFov
	motionResetAt = math.max(motionResetAt, os.clock() + duration)
end

function CameraController.TriggerSkillCamera(skillEvent: string): ()
	local now = os.clock()
	if skillEvent == "M1_1" then
		posSpringTarget = Vector3.new(-0.28, -0.06, -0.25)
		rotSpringTarget = Vector3.new(math.rad(-0.8), math.rad(0.9), math.rad(-1.4))
		fovSpringTarget = 2.0
		motionResetAt = now + 0.14
	elseif skillEvent == "M1_2" then
		posSpringTarget = Vector3.new(0.28, -0.06, -0.25)
		rotSpringTarget = Vector3.new(math.rad(-0.8), math.rad(-0.9), math.rad(1.4))
		fovSpringTarget = 2.2
		motionResetAt = now + 0.14
	elseif skillEvent == "M1_3" then
		posSpringTarget = Vector3.new(0.55, 0.12, -0.15)
		rotSpringTarget = Vector3.new(math.rad(1.2), math.rad(-1.8), math.rad(2.8))
		fovSpringTarget = 4.0
		motionResetAt = now + 0.22
	elseif skillEvent == "M1_4" then
		-- Gồng nhẹ lùi lại rồi lao đấm dứt điểm
		posSpringTarget = Vector3.new(-0.15, -0.1, 0.65)
		rotSpringTarget = Vector3.new(math.rad(-1.2), 0, math.rad(-1.5))
		fovSpringTarget = -3.0
		distSpringTarget = 0.7
		motionResetAt = now + 0.14
		task.delay(0.12, function()
			posSpringTarget = Vector3.new(0.2, 0.05, -0.75)
			rotSpringTarget = Vector3.new(math.rad(1.8), 0, math.rad(2.4))
			fovSpringTarget = 6.5
			distSpringTarget = -0.5
			motionResetAt = os.clock() + 0.22
			CameraController.AddShake(0.32)
		end)
	elseif skillEvent == "Dash" then
		posSpringTarget = Vector3.new(0, -0.18, 1.35)
		rotSpringTarget = Vector3.new(math.rad(-1.5), 0, math.rad(2.2))
		fovSpringTarget = 11.0
		distSpringTarget = 1.4
		motionResetAt = now + 0.24
	elseif skillEvent == "Q" then
		-- Zoom sát vào chuỗi đấm liên hoàn
		posSpringTarget = Vector3.new(0.25, -0.12, -0.4)
		rotSpringTarget = Vector3.new(math.rad(1.0), 0, 0)
		fovSpringTarget = -4.5
		distSpringTarget = -1.6
		motionResetAt = now + 0.78
		for i = 1, 6 do
			task.delay((i - 1) * 0.11, function()
				local sign = if i % 2 == 1 then -1 else 1
				posSpringOffset += Vector3.new(0.16 * sign, 0.05, -0.18)
				rotSpringOffset += Vector3.new(0, math.rad(0.7 * sign), math.rad(1.1 * sign))
				CameraController.AddShake(0.14)
			end)
		end
	elseif skillEvent == "E" then
		-- Hạ thấp người rồi hất camera theo cú đấm Thăng Long
		posSpringTarget = Vector3.new(0, -0.55, 0.4)
		rotSpringTarget = Vector3.new(math.rad(-3.5), 0, 0)
		fovSpringTarget = -2.5
		motionResetAt = now + 0.15
		task.delay(0.12, function()
			posSpringTarget = Vector3.new(0.25, 0.75, -0.45)
			rotSpringTarget = Vector3.new(math.rad(6.5), math.rad(-1.5), math.rad(2.0))
			fovSpringTarget = 8.0
			distSpringTarget = 0.8
			motionResetAt = os.clock() + 0.34
			CameraController.AddShake(0.36)
		end)
	elseif skillEvent == "R" then
		-- Nhảy cao mở rộng góc nhìn trước khi dậm
		posSpringTarget = Vector3.new(0, 0.65, 0.7)
		rotSpringTarget = Vector3.new(math.rad(-4.0), 0, 0)
		fovSpringTarget = 4.5
		distSpringTarget = 1.5
		motionResetAt = now + 0.25
	elseif skillEvent == "R_Impact" then
		-- Rung chấn dậm đất mạnh
		posSpringOffset += Vector3.new(0, -0.75, 0)
		posSpringTarget = Vector3.new(0, -0.28, 0.45)
		rotSpringTarget = Vector3.new(math.rad(3.5), 0, math.rad(2.4))
		fovSpringTarget = 9.0
		distSpringTarget = 1.2
		motionResetAt = now + 0.28
		CameraController.AddShake(0.75)
	elseif skillEvent == "F" then
		-- Tụ khí kéo camera sát vào nhân vật rồi bung nổ
		posSpringTarget = Vector3.new(0.35, -0.25, 0)
		rotSpringTarget = Vector3.new(math.rad(-2.5), 0, 0)
		fovSpringTarget = -9.0
		distSpringTarget = -2.6
		motionResetAt = now + 0.28
		CameraController.AddShake(0.24)
		task.delay(0.28, function()
			posSpringOffset += Vector3.new(0, 0.2, 1.2)
			posSpringTarget = Vector3.new(0, 0.3, 1.8)
			rotSpringTarget = Vector3.new(math.rad(3.2), 0, math.rad(-2.6))
			fovSpringTarget = 14.0
			distSpringTarget = 3.2
			motionResetAt = os.clock() + 0.38
			CameraController.AddShake(0.95)
		end)
	elseif skillEvent == "O_Cast" then
		posSpringTarget = Vector3.new(0.2, -0.08, -0.35)
		rotSpringTarget = Vector3.new(math.rad(-1.2), 0, math.rad(-1.2))
		fovSpringTarget = 3.5
		motionResetAt = now + 0.2
	elseif skillEvent == "O_Channel" then
		posSpringTarget = Vector3.new(0.3, -0.1, -0.5)
		fovSpringTarget = -3.0
		distSpringTarget = -1.0
		motionResetAt = now + 1.0
	elseif skillEvent == "O_Beam" then
		posSpringTarget = Vector3.new(0.45, -0.05, -0.6)
		rotSpringTarget = Vector3.new(0, math.rad(-1.0), math.rad(-1.6))
		fovSpringTarget = -4.0
		distSpringTarget = -1.2
		motionResetAt = now + 1.0
	elseif skillEvent == "O_Dash" then
		posSpringTarget = Vector3.new(0, -0.2, 1.5)
		fovSpringTarget = 12.0
		distSpringTarget = 1.6
		motionResetAt = now + 0.3
	elseif skillEvent == "O_Slam" then
		posSpringTarget = Vector3.new(0, 0.5, 0.6)
		fovSpringTarget = 4.0
		distSpringTarget = 1.2
		motionResetAt = now + 0.4
	elseif skillEvent == "O_Nova" or skillEvent == "O_Buff" then
		posSpringTarget = Vector3.new(0.3, -0.2, 0)
		fovSpringTarget = -7.0
		distSpringTarget = -2.2
		motionResetAt = now + 0.45
		task.delay(0.45, function()
			fovSpringTarget = 12.0
			distSpringTarget = 2.6
			motionResetAt = os.clock() + 0.35
			CameraController.AddShake(0.7)
		end)
	elseif skillEvent == "O_Pull" or skillEvent == "O_Summon" then
		posSpringTarget = Vector3.new(0, 0.3, 0.3)
		rotSpringTarget = Vector3.new(math.rad(2.5), 0, 0)
		fovSpringTarget = 5.0
		distSpringTarget = 1.4
		motionResetAt = now + 1.2
	elseif skillEvent == "O_Transform" then
		posSpringTarget = Vector3.new(0, 0.1, -0.6)
		fovSpringTarget = -10.0
		distSpringTarget = -3.0
		motionResetAt = now + 0.4
		CameraController.AddShake(0.2)
		task.delay(0.4, function()
			posSpringTarget = Vector3.new(0, 0.3, 1.8)
			fovSpringTarget = 16.0
			distSpringTarget = 3.2
			motionResetAt = os.clock() + 0.45
			CameraController.AddShake(0.9)
		end)
	elseif skillEvent == "O_Impact" then
		posSpringOffset += Vector3.new(0, -0.4, 0)
		fovSpringTarget = 7.0
		motionResetAt = now + 0.25
		CameraController.AddShake(0.5)
	elseif skillEvent == "HitKick" then
		posSpringOffset += Vector3.new(0, 0, 0.16)
		fovSpringOffset += 2.2
	end
end

function CameraController.GetAimDirection(): Vector3
	-- Đang khóa mục tiêu: hướng ngắm = hướng phẳng từ nhân vật tới mục tiêu
	local lockPos = LockOnController.GetTargetPos()
	local lockChar = localPlayer.Character
	local lockRoot = if lockChar then lockChar:FindFirstChild("HumanoidRootPart") else nil
	if lockPos and lockRoot and lockRoot:IsA("BasePart") then
		local d = Vector3.new(lockPos.X - lockRoot.Position.X, 0, lockPos.Z - lockRoot.Position.Z)
		if d.Magnitude > 0.5 then
			return d.Unit
		end
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return Vector3.new(0, 0, -1)
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

function CameraController.IsCursorLocked(): boolean
	return isCursorLocked
end

function CameraController.SetCursorLocked(locked: boolean): ()
	isCursorLocked = locked
	applyMouseLock()
end

function CameraController.Init(onTargetHoverChanged: ((boolean) -> ())?, onCursorStateChanged: ((boolean) -> ())?): ()
	targetHoverCallback = onTargetHoverChanged
	cursorStateCallback = onCursorStateChanged

	applyMouseLock()

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
			if not UserInputService:GetFocusedTextBox() then
				isCursorLocked = not isCursorLocked
				applyMouseLock()
			end
			return
		end
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.V then
			isCursorLocked = not isCursorLocked
			applyMouseLock()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			isRightMouseDown = true
			if not isCursorLocked then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isRightMouseDown = false
			if not isCursorLocked then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if (isCursorLocked or isRightMouseDown) and not LockOnController.GetTarget() then
				yaw -= input.Delta.X * SENSITIVITY
				pitch = math.clamp(pitch - input.Delta.Y * SENSITIVITY, MIN_PITCH, MAX_PITCH)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not gameProcessed and not LockOnController.GetTarget() then
			targetDistance = math.clamp(targetDistance - input.Position.Z * 1.1, MIN_DIST, MAX_DIST)
		end
	end)

	localPlayer.CharacterAdded:Connect(function()
		smoothedPivotPos = nil
		if isCursorLocked then
			applyMouseLock()
		end
	end)

	RunService:BindToRenderStep("BrawlerActionCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not root or not root:IsA("BasePart") or not humanoid then
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable

		-- Reset target choreography sau khi hết thời gian chiêu
		local now = os.clock()
		if now >= motionResetAt then
			posSpringTarget = Vector3.zero
			rotSpringTarget = Vector3.zero
			fovSpringTarget = 0
			distSpringTarget = 0
		end

		local springAlpha = 1 - math.exp(-15 * dt)
		posSpringOffset = posSpringOffset:Lerp(posSpringTarget, springAlpha)
		rotSpringOffset = rotSpringOffset:Lerp(rotSpringTarget, springAlpha)
		fovSpringOffset += (fovSpringTarget - fovSpringOffset) * springAlpha
		distSpringOffset += (distSpringTarget - distSpringOffset) * springAlpha

		-- Smooth pivot follow + độ trễ quán tính tự nhiên theo chiều dọc
		local desiredPivot = root.Position + Vector3.new(0, 1.5, 0)
		if not smoothedPivotPos then
			smoothedPivotPos = desiredPivot
		else
			local curPivot = smoothedPivotPos :: Vector3
			local hAlpha = 1 - math.exp(-6 * dt) -- mềm kiểu Elden Ring: camera trễ nhẹ phía sau nhân vật
			local vAlpha = 1 - math.exp(-4.5 * dt)
			smoothedPivotPos = Vector3.new(
				curPivot.X + (desiredPivot.X - curPivot.X) * hAlpha,
				curPivot.Y + (desiredPivot.Y - curPivot.Y) * vAlpha,
				curPivot.Z + (desiredPivot.Z - curPivot.Z) * hAlpha
			)
		end

		-- KHÓA MỤC TIÊU: ép yaw/pitch/khoảng cách để người + mục tiêu luôn trong khung
		local lockTarget = LockOnController.GetTarget()
		local lockPos = LockOnController.GetTargetPos()
		local lockedNow = lockTarget ~= nil and lockPos ~= nil
		lockWantDist = nil
		if lockedNow and lockPos then
			local pivot = smoothedPivotPos :: Vector3
			local toTarget = lockPos - pivot
			local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
			local horiz = flat.Magnitude
			if horiz > 1.5 then
				local wantYaw = math.atan2(-flat.X / horiz, -flat.Z / horiz)
				local diff = (wantYaw - yaw + math.pi) % (2 * math.pi) - math.pi
				yaw += diff * (1 - math.exp(-14 * dt))
			end
			local elevation = math.atan2(toTarget.Y, math.max(horiz, 0.1))
			local wantPitch = math.clamp(elevation * 0.5 - math.rad(10), MIN_PITCH, MAX_PITCH)
			pitch += (wantPitch - pitch) * (1 - math.exp(-10 * dt))
			lockWantDist = math.clamp(11.5 + horiz * 0.22, MIN_DIST, MAX_DIST)

			-- Nhân vật luôn quay mặt về mục tiêu (không quay theo hướng di chuyển khi đang khóa)
			if humanoid.Health > 0 and not humanoid.Sit then
				humanoid.AutoRotate = false
				root.AssemblyAngularVelocity = Vector3.zero
				local d = Vector3.new(lockPos.X - root.Position.X, 0, lockPos.Z - root.Position.Z)
				-- Đang di chuyển: thân quay theo hướng đi (camera vẫn khóa mục tiêu); đứng yên: quay mặt về mục tiêu
				local md = humanoid.MoveDirection
				if md.Magnitude > 0.1 then
					d = Vector3.new(md.X, 0, md.Z)
				end
				if d.Magnitude > 0.1 then
					local faceCF = CFrame.lookAt(root.Position, root.Position + d)
					root.CFrame = root.CFrame:Lerp(faceCF, 1 - math.exp(-18 * dt))
				end
			end
		end

		-- Phát hiện tiếp đất sau khi nhảy/rơi để nhún camera chân thật
		local humState = humanoid:GetState()
		local isAirborne = (humState == Enum.HumanoidStateType.Freefall or humState == Enum.HumanoidStateType.Jumping)
		if isAirborne then
			wasAirborne = true
			lastVerticalVel = root.AssemblyLinearVelocity.Y
		elseif wasAirborne then
			wasAirborne = false
			local impactStrength = math.clamp(math.abs(lastVerticalVel) / 65, 0.12, 0.85)
			posSpringOffset += Vector3.new(0, -0.55 * impactStrength, 0)
			rotSpringOffset += Vector3.new(math.rad(-2.8 * impactStrength), 0, 0)
			CameraController.AddShake(0.25 * impactStrength)
		end

		-- Headbob & Nghiêng camera khi di chuyển / chạy / lách ngang
		local flatVel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
		local flatSpeed = flatVel.Magnitude
		local rotCF = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)

		local isMovingOnGround = (not isAirborne) and flatSpeed > 1.2
		local targetBobWeight = if isMovingOnGround then math.clamp(flatSpeed / 18, 0.2, 1.25) else 0
		currentBobWeight += (targetBobWeight - currentBobWeight) * (1 - math.exp(-10 * dt))
		if isMovingOnGround then
			bobPhase += dt * math.clamp(flatSpeed * 0.56, 6.5, 14.5)
		end

		local bobOffset = Vector3.new(
			math.cos(bobPhase * 0.5) * 0.14 * currentBobWeight,
			math.abs(math.sin(bobPhase)) * 0.16 * currentBobWeight,
			0
		)
		local breathOffset = Vector3.new(0, math.sin(now * 2.1) * 0.035 * (1 - math.min(currentBobWeight, 1)), 0)

		local camRightFlat = Vector3.new(rotCF.RightVector.X, 0, rotCF.RightVector.Z)
		local strafeSpeed = if camRightFlat.Magnitude > 0.05 then flatVel:Dot(camRightFlat.Unit) else 0
		local targetStrafeRoll = math.clamp(-strafeSpeed / 22, -1, 1) * math.rad(2.1)
		currentStrafeRoll += (targetStrafeRoll - currentStrafeRoll) * (1 - math.exp(-10 * dt))

		distance += ((lockWantDist or targetDistance) - distance) * (1 - math.exp(-12 * dt))
		local effectiveDist = math.clamp(distance + distSpringOffset, 5.5, 23.0)

		local worldShoulder = (smoothedPivotPos :: Vector3)
			+ rotCF:VectorToWorldSpace(Vector3.new(SHOULDER_OFFSET.X, SHOULDER_OFFSET.Y * 0.45, 0) + bobOffset + breathOffset + posSpringOffset)
		local camOffset = rotCF:VectorToWorldSpace(Vector3.new(0, 0, effectiveDist))
		local desiredCamPos = worldShoulder + camOffset

		-- Raycast chống camera xuyên tường / sàn
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		local excludeList: { Instance } = { character }
		local dummiesFolder = Workspace:FindFirstChild("World") and Workspace.World:FindFirstChild("Dummies")
		if dummiesFolder then
			table.insert(excludeList, dummiesFolder)
		end
		local vfxFolder = Workspace:FindFirstChild("CombatVFX")
		if vfxFolder then
			table.insert(excludeList, vfxFolder)
		end
		rayParams.FilterDescendantsInstances = excludeList

		local camRay = Workspace:Raycast(worldShoulder, desiredCamPos - worldShoulder, rayParams)
		local finalCamPos = if camRay then camRay.Position - (desiredCamPos - worldShoulder).Unit * 0.45 else desiredCamPos

		-- Trauma Camera Shake
		local shakeOffset = Vector3.zero
		local shakeRoll = 0
		if shakeTrauma > 0.001 then
			local shakeMag = shakeTrauma * shakeTrauma
			shakeOffset = Vector3.new(
				math.sin(now * 58) * 0.45 * shakeMag,
				math.cos(now * 67) * 0.45 * shakeMag,
				0
			)
			shakeRoll = math.sin(now * 43) * math.rad(2.2) * shakeMag
			shakeTrauma = math.max(0, shakeTrauma - dt * 2.5)
		end

		local bobRoll = math.cos(bobPhase * 0.5) * math.rad(0.55) * currentBobWeight
		local lookTarget = worldShoulder + rotCF:VectorToWorldSpace(Vector3.new(0, 0, -25))
		camera.CFrame = CFrame.lookAt(finalCamPos + shakeOffset, lookTarget)
			* CFrame.Angles(rotSpringOffset.X, rotSpringOffset.Y, rotSpringOffset.Z + currentStrafeRoll + bobRoll + shakeRoll)

		-- Dynamic FOV theo tốc độ di chuyển, Overdrive và chuyển động chiêu thức
		local speedFov = math.clamp((flatSpeed - 12) * 0.38, 0, 8)
		local overdriveUntil = (character:GetAttribute("OverdriveUntil") :: number?) or 0
		local overdriveFov = if now < overdriveUntil then 5.5 else 0
		local targetFov = math.clamp(baseFov + speedFov + overdriveFov + fovSpringOffset, 56, 95)
		camera.FieldOfView += (targetFov - camera.FieldOfView) * (1 - math.exp(-12 * dt))

		-- Luôn bật AutoRotate để nhân vật xoay theo hướng di chuyển kể cả khi lock con trỏ;
		-- chỉ xoay theo hướng ngắm khi nhấn M1 hoặc tung chiêu
		humanoid.AutoRotate = not lockedNow
		if character:GetAttribute("LockOnActive") ~= lockedNow then
			character:SetAttribute("LockOnActive", lockedNow)
		end

		-- Phát hiện mục tiêu dưới tâm ngắm Crosshair
		if targetHoverCallback then
			local aimParams = RaycastParams.new()
			aimParams.FilterType = Enum.RaycastFilterType.Exclude
			aimParams.FilterDescendantsInstances = if vfxFolder then { character, vfxFolder } else { character }
			local aimHit = Workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 65, aimParams)
			local hovered = false
			local hoveredModel: Model? = nil
			if aimHit and aimHit.Instance then
				local model = aimHit.Instance:FindFirstAncestorOfClass("Model")
				local hum = if model then model:FindFirstChildOfClass("Humanoid") else nil
				if hum and hum.Health > 0 then
					hovered = true
					hoveredModel = model
				end
			end
			targetHoverCallback(hovered)

			-- Chỉ hiện thanh máu/tên enemy khi crosshair chạm hoặc đang trong giao tranh (mất máu)
			local function updateEnemyBillboards(container: Instance)
				for _, child in container:GetChildren() do
					if child:IsA("Model") and child ~= character then
						local hum = child:FindFirstChildOfClass("Humanoid")
						if hum then
							local inCombat = hum.Health > 0 and hum.Health < hum.MaxHealth
							local show = (child == hoveredModel) or inCombat
							for _, desc in child:GetDescendants() do
								if desc:IsA("BillboardGui") then
									desc.Enabled = show
								end
							end
						end
					elseif child:IsA("Folder") and (child.Name == "Dummies" or child.Name == "Enemies" or child.Name == "NPCs") then
						updateEnemyBillboards(child)
					end
				end
			end
			updateEnemyBillboards(Workspace)
		end
	end)
end

return CameraController
