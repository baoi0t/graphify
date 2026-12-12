--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local OmniAnimations = require(script.Parent:WaitForChild("OmniAnimations") :: ModuleScript)
local GunslingerAnimations = require(script.Parent:WaitForChild("GunslingerAnimations") :: ModuleScript)
local PhantomAnimations = require(script.Parent:WaitForChild("PhantomAnimations") :: ModuleScript)
local ChronoAnimations = require(script.Parent:WaitForChild("ChronoAnimations") :: ModuleScript)

local AnimationController = {}

type JointMap = {
	Root: Motor6D?,
	Neck: Motor6D?,
	LeftShoulder: Motor6D?,
	RightShoulder: Motor6D?,
	LeftHip: Motor6D?,
	RightHip: Motor6D?,
}

type ActionState = {
	Name: string,
	StartTime: number,
	Duration: number,
	SideSign: number,
	Intensity: number,
}

type PoseOffsets = {
	Root: CFrame,
	Neck: CFrame,
	LeftShoulder: CFrame,
	RightShoulder: CFrame,
	LeftHip: CFrame,
	RightHip: CFrame,
}

local ZERO_POSE: PoseOffsets = {
	Root = CFrame.new(),
	Neck = CFrame.new(),
	LeftShoulder = CFrame.new(),
	RightShoulder = CFrame.new(),
	LeftHip = CFrame.new(),
	RightHip = CFrame.new(),
}

local localPlayer = Players.LocalPlayer
local activeActions: { [Model]: ActionState } = {}
local baseC0Cache: { [Motor6D]: CFrame } = {}
local cachedJoints: { [Model]: JointMap } = {}
local hitSideFlip: { [Model]: number } = {}

local function getBaseC0(motor: Motor6D?): CFrame
	if not motor then
		return CFrame.new()
	end
	local cached = baseC0Cache[motor]
	if not cached then
		cached = motor.C0
		baseC0Cache[motor] = cached
	end
	return cached
end

local function findMotor(parent: Instance?, motorName: string): Motor6D?
	if not parent then
		return nil
	end
	local m = parent:FindFirstChild(motorName)
	if m and m:IsA("Motor6D") then
		getBaseC0(m)
		return m
	end
	return nil
end

local function getJoints(character: Model): JointMap
	local existing = cachedJoints[character]
	if existing and existing.Root and existing.Root.Parent then
		return existing
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	local joints: JointMap = {
		Root = findMotor(root, "RootJoint"),
		Neck = findMotor(torso, "Neck"),
		LeftShoulder = findMotor(torso, "Left Shoulder"),
		RightShoulder = findMotor(torso, "Right Shoulder"),
		LeftHip = findMotor(torso, "Left Hip"),
		RightHip = findMotor(torso, "Right Hip"),
	}
	cachedJoints[character] = joints
	return joints
end

local function setFistTrails(character: Model, enabled: boolean): ()
	for _, side in { "Right", "Left" } do
		local gauntlet = character:FindFirstChild("BrawlerGauntlet_" .. side)
		if gauntlet then
			local trail = gauntlet:FindFirstChild("FistTrail", true)
			if trail and trail:IsA("Trail") then
				trail.Enabled = enabled
			end
		end
	end
end

local function computeLocomotionPose(character: Model, t: number): PoseOffsets
	local omniPose = OmniAnimations.ComputeLocomotion(character, t)
	if omniPose then
		return omniPose
	end
	local gunPose = GunslingerAnimations.ComputeLocomotion(character, t)
	if gunPose then
		return gunPose
	end
	local chronoPose = ChronoAnimations.ComputeLocomotion(character, t)
	if chronoPose then
		return chronoPose
	end
	local phantomPose = PhantomAnimations.ComputeLocomotion(character, t)
	if phantomPose then
		return phantomPose
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return ZERO_POSE
	end

	local state = humanoid:GetState()
	local flatVel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	local speed = flatVel.Magnitude

	-- Nhảy / Rơi trên không
	if state == Enum.HumanoidStateType.Jumping or (state == Enum.HumanoidStateType.Freefall and root.AssemblyLinearVelocity.Y > 2) then
		return {
			Root = CFrame.new(0, 0.1, 0) * CFrame.Angles(math.rad(-10), 0, 0),
			Neck = CFrame.Angles(math.rad(8), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(45), 0, math.rad(-25)),
			RightShoulder = CFrame.Angles(math.rad(45), 0, math.rad(25)),
			LeftHip = CFrame.Angles(math.rad(-42), 0, 0),
			RightHip = CFrame.Angles(math.rad(22), 0, 0),
		}
	elseif state == Enum.HumanoidStateType.Freefall then
		return {
			Root = CFrame.Angles(math.rad(12), 0, 0),
			Neck = CFrame.Angles(math.rad(-10), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(30), 0, math.rad(-40)),
			RightShoulder = CFrame.Angles(math.rad(30), 0, math.rad(40)),
			LeftHip = CFrame.Angles(math.rad(-20), 0, 0),
			RightHip = CFrame.Angles(math.rad(-35), 0, 0),
		}
	end

	-- Chạy / Di chuyển
	if speed > 1.5 then
		local freq = math.clamp(speed * 0.58, 7, 15)
		local swing = math.sin(t * freq)
		local stride = math.clamp(speed / 18, 0.4, 1.3)
		local bounce = math.abs(math.cos(t * freq)) * 0.18 * stride

		return {
			Root = CFrame.new(0, bounce, 0) * CFrame.Angles(math.rad(18 * stride), math.rad(swing * 12), math.rad(swing * 4)),
			Neck = CFrame.Angles(math.rad(-14 * stride), math.rad(-swing * 9), 0),
			LeftShoulder = CFrame.new(-0.12, 0.06, -0.32 * swing * stride) * CFrame.Angles(math.rad(-swing * 56 * stride + 28), math.rad(swing * 12), math.rad(-18)),
			RightShoulder = CFrame.new(0.12, 0.06, 0.32 * swing * stride) * CFrame.Angles(math.rad(swing * 56 * stride + 28), math.rad(-swing * 12), math.rad(18)),
			LeftHip = CFrame.new(-0.06, 0.14 * math.max(0, swing) * stride, -0.28 * swing * stride) * CFrame.Angles(math.rad(swing * 58 * stride), 0, math.rad(-4)),
			RightHip = CFrame.new(0.06, 0.14 * math.max(0, -swing) * stride, 0.28 * swing * stride) * CFrame.Angles(math.rad(-swing * 58 * stride), 0, math.rad(4)),
		}
	end

	-- Thế thủ Võ Sư (Idle Combat Stance - tách khớp nhẹ kiểu Battlegrounds)
	local breath = math.sin(t * 3.0)
	return {
		Root = CFrame.new(0, breath * 0.06, 0) * CFrame.Angles(math.rad(4), math.rad(-18), 0),
		Neck = CFrame.Angles(math.rad(-4 + breath * 2), math.rad(16), 0),
		LeftShoulder = CFrame.new(0.15, 0.1 + breath * 0.03, -0.32) * CFrame.Angles(math.rad(72 + breath * 4), math.rad(-18), math.rad(-16)),
		RightShoulder = CFrame.new(-0.1, 0.05 + breath * 0.03, 0.22) * CFrame.Angles(math.rad(56 + breath * 4), math.rad(20), math.rad(18)),
		LeftHip = CFrame.new(-0.08, 0.04, -0.15) * CFrame.Angles(math.rad(-10), math.rad(-10), math.rad(-5)),
		RightHip = CFrame.new(0.08, -0.02, 0.15) * CFrame.Angles(math.rad(14), math.rad(10), math.rad(5)),
	}
end

local function computeDummyIdlePose(character: Model, t: number): PoseOffsets
	local isHeavy = ((character:GetAttribute("KnockbackResistance") :: number?) or 0) > 0.3
	local sway = math.sin(t * (if isHeavy then 1.8 else 2.6))
	if isHeavy then
		return {
			Root = CFrame.new(0, sway * 0.03, 0),
			Neck = CFrame.Angles(math.rad(-4 + sway * 1.5), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(18), 0, math.rad(-14)),
			RightShoulder = CFrame.Angles(math.rad(18), 0, math.rad(14)),
			LeftHip = CFrame.Angles(0, 0, math.rad(-4)),
			RightHip = CFrame.Angles(0, 0, math.rad(4)),
		}
	end
	return {
		Root = CFrame.new(0, sway * 0.04, 0) * CFrame.Angles(0, math.rad(sway * 3), 0),
		Neck = CFrame.Angles(math.rad(sway * 2), math.rad(-sway * 3), 0),
		LeftShoulder = CFrame.Angles(math.rad(10 + sway * 3), 0, math.rad(-10)),
		RightShoulder = CFrame.Angles(math.rad(10 - sway * 3), 0, math.rad(10)),
		LeftHip = CFrame.new(),
		RightHip = CFrame.new(),
	}
end

-- Đấm có nhịp: gồng (kéo tay + xoắn ngược) → bật đấm giật cực nhanh → giữ nắm đấm → thu về thế thủ
local function punchSmooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function punchOut(x: number): number
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) ^ 3
end

local function punchPose(isLeft: boolean, p: number, power: number): PoseOffsets
	-- Timeline 24 frame @60fps: lấy đà f0-6 (Quad Out) → đấm f7-10 (Cubic Out) → giữ f11-15 (rung nhẹ) → thu f16-24 (Sine InOut)
	local f = math.clamp(p, 0, 1) * 24
	local windIn = 1 - (1 - math.clamp(f / 6, 0, 1)) ^ 2
	local strike = punchOut((f - 6.5) / 3.5)
	local rec = 0.5 - 0.5 * math.cos(math.pi * math.clamp((f - 15) / 9, 0, 1))
	local w = windIn * (1 - strike) * (1 - rec) -- gồng
	local k = strike * (1 - rec) -- duỗi tay
	local shake = if f >= 10.5 and f <= 15 then math.sin(f * 4.7) * 1.5 * (1 - rec) else 0
	local s = if isLeft then -1 else 1
	local yaw = s * (35 * k - 25 * w) * power + shake
	-- Tay đấm: kéo ra sau khi gồng rồi duỗi thẳng ~90° (R6 không có khuỷu). Tay thủ HẠ xuống/ra ngoài + vung nhẹ ra sau để 2 tay không dính vào nhau
	local punchX = 20 - 60 * w + (68 + 22 * (power - 1)) * k
	local punchZ = 14 * w + 3 * k
	local guardX = 18 + 14 * w - 28 * k
	local guardZ = 24 + 6 * k
	local hip = 20 * s * (k - 0.4 * w) * power
	local punchArm = CFrame.Angles(math.rad(punchX), math.rad(-s * 10 * k), math.rad(s * punchZ))
	local guardArm = CFrame.Angles(math.rad(guardX), 0, math.rad(-s * guardZ))
	return {
		Root = CFrame.new(0, -0.1 * w - 0.05 * k * power, -0.28 * k * power) * CFrame.Angles(math.rad((8 * k * power) - 3 * w), math.rad(yaw), 0),
		Neck = CFrame.Angles(math.rad(-4 * k), math.rad(-yaw * 0.9), 0),
		LeftShoulder = if isLeft then punchArm else guardArm,
		RightShoulder = if isLeft then guardArm else punchArm,
		LeftHip = CFrame.Angles(math.rad(hip), 0, math.rad(-4 * w)),
		RightHip = CFrame.Angles(math.rad(-hip), 0, math.rad(4 * w)),
	}
end

local function computeActionPose(actionName: string, p: number, t: number, sideSign: number, intensity: number): PoseOffsets
	local omniAction = OmniAnimations.ComputeAction(actionName, p, t, sideSign, intensity)
	if omniAction then
		return omniAction
	end
	local gunAction = GunslingerAnimations.ComputeAction(actionName, p, t, sideSign, intensity)
	if gunAction then
		return gunAction
	end
	local chronoAction = ChronoAnimations.ComputeAction(actionName, p, t, sideSign, intensity)
	if chronoAction then
		return chronoAction
	end
	local phantomAction = PhantomAnimations.ComputeAction(actionName, p, t, sideSign, intensity)
	if phantomAction then
		return phantomAction
	end
	if actionName == "DirectionRecover" then
		-- Tác phong quân nhân xoay người tại chỗ: giữ 2 bàn chân trụ/xoay nhẹ rồi đứng thẳng
		local pivot = math.sin(math.clamp(p / 0.72, 0, 1) * math.pi)
		local settle = 1 - math.clamp((p - 0.72) / 0.28, 0, 1)
		local stance = pivot * settle
		return {
			Root = CFrame.new(0, -0.05 * stance, 0) * CFrame.Angles(math.rad(2 * stance), 0, 0),
			Neck = CFrame.Angles(0, math.rad(-4 * stance), 0),
			LeftShoulder = CFrame.Angles(math.rad(-4 * stance), 0, math.rad(-5 * stance)),
			RightShoulder = CFrame.Angles(math.rad(-4 * stance), 0, math.rad(5 * stance)),
			LeftHip = CFrame.Angles(math.rad(6 * stance), math.rad(10 * stance), math.rad(-4 * stance)),
			RightHip = CFrame.Angles(math.rad(-6 * stance), math.rad(-10 * stance), math.rad(4 * stance)),
		}
	end
	-- Phản ứng dính đòn của hình nhân / mục tiêu
	if actionName == "HitLight" then
		local recoil = math.sin(math.clamp(p, 0, 1) * math.pi) * intensity
		local s = sideSign
		return {
			Root = CFrame.new(0, -0.08 * recoil, 0.18 * recoil) * CFrame.Angles(math.rad(-22 * recoil), math.rad(28 * s * recoil), math.rad(10 * s * recoil)),
			Neck = CFrame.Angles(math.rad(-32 * recoil), math.rad(-24 * s * recoil), math.rad(14 * s * recoil)),
			LeftShoulder = CFrame.Angles(math.rad(-28 * recoil), 0, math.rad(-38 * recoil)),
			RightShoulder = CFrame.Angles(math.rad(-28 * recoil), 0, math.rad(38 * recoil)),
			LeftHip = CFrame.Angles(math.rad(16 * recoil), 0, 0),
			RightHip = CFrame.Angles(math.rad(-12 * recoil), 0, 0),
		}
	elseif actionName == "HitHeavy" then
		local snap = math.sin(math.clamp(p * 1.15, 0, 1) * math.pi) * intensity
		local s = sideSign
		return {
			Root = CFrame.new(0, -0.25 * snap, 0.42 * snap) * CFrame.Angles(math.rad(-38 * snap), math.rad(40 * s * snap), math.rad(14 * s * snap)),
			Neck = CFrame.Angles(math.rad(-45 * snap), math.rad(-30 * s * snap), 0),
			LeftShoulder = CFrame.Angles(math.rad(35 * snap), 0, math.rad(-65 * snap)),
			RightShoulder = CFrame.Angles(math.rad(35 * snap), 0, math.rad(65 * snap)),
			LeftHip = CFrame.Angles(math.rad(34 * snap), 0, math.rad(-8 * snap)),
			RightHip = CFrame.Angles(math.rad(22 * snap), 0, math.rad(8 * snap)),
		}
	elseif actionName == "HitLaunch" then
		local arc = math.sin(math.clamp(p, 0, 1) * math.pi) * intensity
		return {
			Root = CFrame.new(0, 0.25 * arc, 0.2 * arc) * CFrame.Angles(math.rad(-48 * arc), math.rad(22 * sideSign * arc), math.rad(16 * sideSign * arc)),
			Neck = CFrame.Angles(math.rad(-38 * arc), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(135 * arc), 0, math.rad(-48 * arc)),
			RightShoulder = CFrame.Angles(math.rad(135 * arc), 0, math.rad(48 * arc)),
			LeftHip = CFrame.Angles(math.rad(-35 * arc), 0, math.rad(-10 * arc)),
			RightHip = CFrame.Angles(math.rad(28 * arc), 0, math.rad(10 * arc)),
		}
	elseif actionName == "HitSlam" then
		local crumple = math.sin(math.clamp(p, 0, 1) * math.pi) * intensity
		return {
			Root = CFrame.new(0, -0.65 * crumple, 0.35 * crumple) * CFrame.Angles(math.rad(46 * crumple), math.rad(32 * sideSign * crumple), math.rad(18 * sideSign * crumple)),
			Neck = CFrame.Angles(math.rad(32 * crumple), math.rad(20 * sideSign * crumple), 0),
			LeftShoulder = CFrame.Angles(math.rad(75 * crumple), 0, math.rad(-58 * crumple)),
			RightShoulder = CFrame.Angles(math.rad(75 * crumple), 0, math.rad(58 * crumple)),
			LeftHip = CFrame.Angles(math.rad(-55 * crumple), 0, math.rad(-12 * crumple)),
			RightHip = CFrame.Angles(math.rad(-42 * crumple), 0, math.rad(12 * crumple)),
		}
	end

	if actionName == "M1_1" then
		return punchPose(true, p, 1)
	elseif actionName == "M1_2" then
		return punchPose(false, p, 1)
	elseif actionName == "M1_4" then
		return punchPose(false, p, 1.35)
	end

	-- p trong khoảng [0, 1]
	local function easeDash(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	if actionName == "Dash" then
		-- Slide: đạp nhẹ 1 chân đầu anim rồi giữ tư thế lao chúi như hình tham chiếu (1 tay sau, 1 tay trước), cuối anim thu về
		local push = math.sin(math.clamp(p / 0.22, 0, 1) * math.pi)
		local k = easeDash(p / 0.18) * (1 - easeDash((p - 0.78) / 0.22))
		return {
			Root = CFrame.new(0, -0.55 * k, 0) * CFrame.Angles(math.rad(62 * k + 6 * push), 0, 0),
			Neck = CFrame.Angles(math.rad(-48 * k), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(55 * k), 0, math.rad(-16 * k)),
			RightShoulder = CFrame.Angles(math.rad(-80 * k), 0, math.rad(8 * k)),
			LeftHip = CFrame.Angles(math.rad(58 * k - 20 * push), 0, math.rad(-4 * k)),
			RightHip = CFrame.Angles(math.rad(-55 * k - 35 * push), 0, math.rad(4 * k)),
		}
	elseif actionName == "DashRoll" then
		-- Lộn thật 1 vòng 360° (Souls): 0-14% ngồi nén lấy đà → 12-80% co người lộn tới → 78-100% tiếp đất ngồi rồi đứng dậy
		local crouchIn = easeDash(p / 0.14)
		local tuck = easeDash((p - 0.06) / 0.14) * (1 - easeDash((p - 0.76) / 0.2))
		local flip = easeDash((p - 0.12) / 0.68)
		local landing = math.sin(math.clamp((p - 0.78) / 0.22, 0, 1) * math.pi)
		local prep = crouchIn * (1 - easeDash((p - 0.14) / 0.1)) -- chỉ có ở pha nén đầu
		local depth = -0.85 * tuck - 0.35 * prep - 0.45 * landing
		return {
			Root = CFrame.new(0, depth, -0.15 * tuck) * CFrame.Angles(math.rad(360 * flip + 14 * prep + 10 * landing), 0, 0),
			Neck = CFrame.Angles(math.rad(55 * tuck - 10 * prep), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(105 * tuck + 25 * prep), 0, math.rad(26 * tuck)),
			RightShoulder = CFrame.Angles(math.rad(105 * tuck + 25 * prep), 0, math.rad(-26 * tuck)),
			LeftHip = CFrame.Angles(math.rad(115 * tuck + 40 * prep + 35 * landing), 0, math.rad(-5 * tuck)),
			RightHip = CFrame.Angles(math.rad(115 * tuck + 40 * prep + 35 * landing), 0, math.rad(5 * tuck)),
		}
	elseif actionName == "DashFlash" then
		-- Chớp: dáng lao thẳng rất ngắn (2-3 frame)
		local s = math.sin(math.clamp(p, 0, 1) * math.pi)
		return {
			Root = CFrame.new(0, -0.4 * s, 0) * CFrame.Angles(math.rad(70 * s), 0, 0),
			Neck = CFrame.Angles(math.rad(-55 * s), 0, 0),
			LeftShoulder = CFrame.Angles(math.rad(-85 * s), 0, math.rad(-6 * s)),
			RightShoulder = CFrame.Angles(math.rad(-85 * s), 0, math.rad(6 * s)),
			LeftHip = CFrame.Angles(math.rad(40 * s), 0, 0),
			RightHip = CFrame.Angles(math.rad(-45 * s), 0, 0),
		}
	elseif actionName == "M1_1" then
		local punch = math.sin(math.clamp(p * 1.4, 0, 1) * math.pi)
		return {
			Root = CFrame.Angles(math.rad(10 * punch), math.rad(-42 * punch), 0),
			Neck = CFrame.Angles(0, math.rad(38 * punch), 0),
			LeftShoulder = CFrame.Angles(math.rad(92 * punch + 30), math.rad(12 * punch), math.rad(-8)),
			RightShoulder = CFrame.Angles(math.rad(32), 0, math.rad(24)),
			LeftHip = CFrame.Angles(math.rad(-18 * punch), 0, 0),
			RightHip = CFrame.Angles(math.rad(22 * punch), 0, 0),
		}
	elseif actionName == "M1_2" then
		local punch = math.sin(math.clamp(p * 1.4, 0, 1) * math.pi)
		return {
			Root = CFrame.Angles(math.rad(12 * punch), math.rad(46 * punch), 0),
			Neck = CFrame.Angles(0, math.rad(-42 * punch), 0),
			LeftShoulder = CFrame.Angles(math.rad(35), 0, math.rad(-24)),
			RightShoulder = CFrame.Angles(math.rad(96 * punch + 30), math.rad(-14 * punch), math.rad(8)),
			LeftHip = CFrame.Angles(math.rad(22 * punch), 0, 0),
			RightHip = CFrame.Angles(math.rad(-18 * punch), 0, 0),
		}
	elseif actionName == "M1_3" then
		-- Đá quét: gồng xoay ngược nhẹ → xoay vào ~60° đá bật chân phải → thu về (KHÔNG xoay 360°)
		local w = easeDash(p / 0.3) * (1 - easeDash((p - 0.3) / 0.1))
		local kick = easeDash((p - 0.28) / 0.14) * (1 - easeDash((p - 0.62) / 0.38))
		local yawDeg = 28 * w - 62 * kick
		return {
			Root = CFrame.new(0, -0.05 * w, -0.2 * kick) * CFrame.Angles(math.rad(-8 * kick + 5 * w), math.rad(yawDeg), math.rad(12 * kick)),
			Neck = CFrame.Angles(0, math.rad(-yawDeg * 0.8), 0),
			LeftShoulder = CFrame.Angles(math.rad(40 + 30 * w - 10 * kick), 0, math.rad(-20 - 50 * kick)),
			RightShoulder = CFrame.Angles(math.rad(15 - 30 * kick), 0, math.rad(35)),
			LeftHip = CFrame.Angles(math.rad(-12 * kick), 0, 0),
			RightHip = CFrame.Angles(math.rad(95 * kick - 15 * w), 0, math.rad(30 * kick)),
		}
	elseif actionName == "M1_4" then
		if p < 0.3 then
			local w = p / 0.3
			return {
				Root = CFrame.Angles(math.rad(-14 * w), math.rad(-52 * w), 0),
				Neck = CFrame.Angles(0, math.rad(44 * w), 0),
				LeftShoulder = CFrame.Angles(math.rad(55), 0, math.rad(-20)),
				RightShoulder = CFrame.Angles(math.rad(-42 * w), 0, math.rad(35)),
				LeftHip = CFrame.Angles(math.rad(-15), 0, 0),
				RightHip = CFrame.Angles(math.rad(18), 0, 0),
			}
		else
			local s = math.sin(math.clamp((p - 0.3) / 0.7, 0, 1) * math.pi)
			return {
				Root = CFrame.new(0, 0, -0.35 * s) * CFrame.Angles(math.rad(24 * s), math.rad(56 * s), 0),
				Neck = CFrame.Angles(math.rad(-15 * s), math.rad(-48 * s), 0),
				LeftShoulder = CFrame.Angles(math.rad(20), 0, math.rad(-35)),
				RightShoulder = CFrame.Angles(math.rad(106 * s + 25), math.rad(-18 * s), math.rad(6)),
				LeftHip = CFrame.Angles(math.rad(28 * s), 0, 0),
				RightHip = CFrame.Angles(math.rad(-26 * s), 0, 0),
			}
		end
	elseif actionName == "Q" then
		local rapid = math.sin(t * 44)
		return {
			Root = CFrame.Angles(math.rad(14), math.rad(rapid * 22), 0),
			Neck = CFrame.Angles(math.rad(-10), math.rad(-rapid * 18), 0),
			LeftShoulder = CFrame.Angles(math.rad(88 + rapid * 42), math.rad(10), math.rad(-12)),
			RightShoulder = CFrame.Angles(math.rad(88 - rapid * 42), math.rad(-10), math.rad(12)),
			LeftHip = CFrame.Angles(math.rad(-16), 0, 0),
			RightHip = CFrame.Angles(math.rad(22), 0, 0),
		}
	elseif actionName == "E" then
		if p < 0.24 then
			local c = p / 0.24
			return {
				Root = CFrame.new(0, -0.55 * c, 0) * CFrame.Angles(math.rad(22 * c), math.rad(-25 * c), 0),
				Neck = CFrame.Angles(math.rad(-15 * c), math.rad(20 * c), 0),
				LeftShoulder = CFrame.Angles(math.rad(40), 0, math.rad(-20)),
				RightShoulder = CFrame.Angles(math.rad(-25 * c), 0, math.rad(25)),
				LeftHip = CFrame.Angles(math.rad(-45 * c), 0, 0),
				RightHip = CFrame.Angles(math.rad(-30 * c), 0, 0),
			}
		else
			local u = math.clamp((p - 0.24) / 0.55, 0, 1)
			return {
				Root = CFrame.new(0, 0.25 * u, 0) * CFrame.Angles(math.rad(-18 * u), math.rad(42 * u), 0),
				Neck = CFrame.Angles(math.rad(20 * u), math.rad(-32 * u), 0),
				LeftShoulder = CFrame.Angles(math.rad(25), 0, math.rad(-35)),
				RightShoulder = CFrame.Angles(math.rad(158 * u), 0, math.rad(14)),
				LeftHip = CFrame.Angles(math.rad(-30 * u), 0, 0),
				RightHip = CFrame.Angles(math.rad(20 * u), 0, 0),
			}
		end
	elseif actionName == "R" then
		if p < 0.42 then
			local rise = p / 0.42
			return {
				Root = CFrame.new(0, 0.4 * rise, 0) * CFrame.Angles(math.rad(-18 * rise), 0, 0),
				Neck = CFrame.Angles(math.rad(12 * rise), 0, 0),
				LeftShoulder = CFrame.Angles(math.rad(125 * rise), 0, math.rad(-28)),
				RightShoulder = CFrame.Angles(math.rad(125 * rise), 0, math.rad(28)),
				LeftHip = CFrame.Angles(math.rad(-55 * rise), 0, 0),
				RightHip = CFrame.Angles(math.rad(-42 * rise), 0, 0),
			}
		else
			local slam = math.clamp((p - 0.42) / 0.35, 0, 1)
			return {
				Root = CFrame.new(0, -0.65 * slam, 0) * CFrame.Angles(math.rad(38 * slam), 0, 0),
				Neck = CFrame.Angles(math.rad(-20 * slam), 0, 0),
				LeftShoulder = CFrame.Angles(math.rad(45), 0, math.rad(-48)),
				RightShoulder = CFrame.Angles(math.rad(45), 0, math.rad(48)),
				LeftHip = CFrame.Angles(math.rad(-38 * slam), 0, 0),
				RightHip = CFrame.Angles(math.rad(55 * slam), 0, 0),
			}
		end
	elseif actionName == "F" then
		if p < 0.45 then
			local charge = p / 0.45
			return {
				Root = CFrame.new(0, -0.3 * charge, 0) * CFrame.Angles(math.rad(16 * charge), 0, 0),
				Neck = CFrame.Angles(math.rad(-15 * charge), 0, 0),
				LeftShoulder = CFrame.Angles(math.rad(68 * charge), math.rad(35 * charge), math.rad(20 * charge)),
				RightShoulder = CFrame.Angles(math.rad(68 * charge), math.rad(-35 * charge), math.rad(-20 * charge)),
				LeftHip = CFrame.Angles(math.rad(-24 * charge), 0, math.rad(-10)),
				RightHip = CFrame.Angles(math.rad(-24 * charge), 0, math.rad(10)),
			}
		else
			local burst = math.clamp((p - 0.45) / 0.35, 0, 1)
			return {
				Root = CFrame.new(0, 0.2 * burst, 0) * CFrame.Angles(math.rad(-22 * burst), 0, 0),
				Neck = CFrame.Angles(math.rad(26 * burst), 0, 0),
				LeftShoulder = CFrame.Angles(math.rad(35), 0, math.rad(-82 * burst)),
				RightShoulder = CFrame.Angles(math.rad(35), 0, math.rad(82 * burst)),
				LeftHip = CFrame.Angles(math.rad(15 * burst), 0, math.rad(-14)),
				RightHip = CFrame.Angles(math.rad(15 * burst), 0, math.rad(14)),
			}
		end
	end

	return ZERO_POSE
end

----------------------------------------------------------------
-- Tách khớp: vai/chân luôn hơi dạng ra để không dính vào thân / dính nhau
----------------------------------------------------------------
local SHOULDER_SPREAD = math.rad(10)
local HIP_SPREAD = math.rad(8)

local function separateLimbs(pose: PoseOffsets, extra: number): PoseOffsets
	local s = SHOULDER_SPREAD
	local h = HIP_SPREAD + math.rad(5) * extra
	return {
		Root = pose.Root,
		Neck = pose.Neck,
		LeftShoulder = pose.LeftShoulder * CFrame.Angles(0, 0, -s),
		RightShoulder = pose.RightShoulder * CFrame.Angles(0, 0, s),
		LeftHip = pose.LeftHip * CFrame.Angles(0, 0, -h),
		RightHip = pose.RightHip * CFrame.Angles(0, 0, h),
	}
end

----------------------------------------------------------------
-- Phủ lên mọi đòn đánh/chiêu (kiểu Battlegrounds): bước chân, lao người, hạ trọng tâm, mở rộng chân khi ra đòn
----------------------------------------------------------------
local function combatOverlay(actionName: string, p: number, pose: PoseOffsets): (PoseOffsets, number)
	if string.sub(actionName, 1, 3) == "Hit" or actionName == "Dash" or string.find(actionName, "Transform") or string.find(actionName, "Morph") or actionName == "G_Shot" or actionName == "G_ShotL" or actionName == "G_Reload" or actionName == "DirectionRecover" then
		return pose, 0
	end
	local b = math.sin(math.clamp(p, 0, 1) * math.pi)
	-- Chân dẫn thay đổi theo số thứ tự đòn: đòn lẻ chân trái dẫn, đòn chẵn chân phải dẫn
	local n = tonumber(string.match(actionName, "(%d+)$")) or 0
	local lead = if n % 2 == 1 then 1 else -1
	local leadX = math.rad(24) * b
	local trailX = math.rad(-14) * b
	return {
		Root = CFrame.new(0, -0.14 * b, -0.22 * b) * CFrame.Angles(math.rad(5 * b), 0, 0) * pose.Root,
		Neck = pose.Neck,
		LeftShoulder = pose.LeftShoulder,
		RightShoulder = pose.RightShoulder,
		LeftHip = pose.LeftHip * CFrame.Angles(if lead == 1 then leadX else trailX, 0, 0),
		RightHip = pose.RightHip * CFrame.Angles(if lead == 1 then trailX else leadX, 0, 0),
	}, b
end

local function applyPose(joints: JointMap, target: PoseOffsets, alpha: number, stanceExtra: number?, aimFn: ((CFrame) -> CFrame?)?): ()
	target = separateLimbs(target, stanceExtra or 0)
	if aimFn then
		local aimed = aimFn(target.RightShoulder)
		if aimed then
			target.RightShoulder = aimed
		end
	end
	if joints.Root then
		joints.Root.C0 = joints.Root.C0:Lerp(getBaseC0(joints.Root) * target.Root, alpha)
	end
	if joints.Neck then
		joints.Neck.C0 = joints.Neck.C0:Lerp(getBaseC0(joints.Neck) * target.Neck, alpha)
	end
	if joints.LeftShoulder then
		joints.LeftShoulder.C0 = joints.LeftShoulder.C0:Lerp(getBaseC0(joints.LeftShoulder) * target.LeftShoulder, alpha)
	end
	if joints.RightShoulder then
		joints.RightShoulder.C0 = joints.RightShoulder.C0:Lerp(getBaseC0(joints.RightShoulder) * target.RightShoulder, alpha)
	end
	if joints.LeftHip then
		joints.LeftHip.C0 = joints.LeftHip.C0:Lerp(getBaseC0(joints.LeftHip) * target.LeftHip, alpha)
	end
	if joints.RightHip then
		joints.RightHip.C0 = joints.RightHip.C0:Lerp(getBaseC0(joints.RightHip) * target.RightHip, alpha)
	end
end

-- Tiến độ (0..1) của hành động đang chạy trên nhân vật; nil nếu không chạy hành động đó
function AnimationController.GetActionProgress(character: Model, actionName: string): number?
	local act = activeActions[character]
	if not act or act.Name ~= actionName then
		return nil
	end
	local p = (os.clock() - act.StartTime) / math.max(act.Duration, 0.05)
	if p >= 1 then
		return nil
	end
	return p
end

function AnimationController.PlayAction(character: Model, actionName: string, duration: number, startOffset: number?): ()
	activeActions[character] = {
		Name = actionName,
		StartTime = os.clock() - (startOffset or 0),
		Duration = duration,
		SideSign = 1,
		Intensity = 1,
	}
	if actionName ~= "Dash" and actionName ~= "DashRoll" and actionName ~= "DashFlash" then
		setFistTrails(character, true)
	end
end

function AnimationController.PlayHitReaction(target: Model, hitType: string, hitDir: Vector3?): ()
	local root = target:FindFirstChild("HumanoidRootPart")
	local side = -(hitSideFlip[target] or 1)
	if root and root:IsA("BasePart") and typeof(hitDir) == "Vector3" then
		local rightDot = root.CFrame.RightVector:Dot(hitDir)
		if math.abs(rightDot) > 0.2 then
			side = if rightDot > 0 then 1 else -1
		end
	end
	hitSideFlip[target] = side

	local resist = (target:GetAttribute("KnockbackResistance") :: number?) or 0
	local intensity = math.clamp(1 - resist * 0.45, 0.55, 1.0)

	local animName = "HitLight"
	local duration = 0.28
	if hitType == "Heavy" then
		animName = "HitHeavy"
		duration = 0.44
	elseif hitType == "Launch" then
		animName = "HitLaunch"
		duration = 0.65
	elseif hitType == "Slam" then
		animName = "HitSlam"
		duration = 0.62
	end

	activeActions[target] = {
		Name = animName,
		StartTime = os.clock(),
		Duration = duration,
		SideSign = side,
		Intensity = intensity,
	}
end

-- Khôi phục C0 các khớp về gốc (animation mặc định Roblox/hệ Animate điều khiển Transform)
local function restoreJoints(joints: JointMap, alpha: number): ()
	for _, key in { "Root", "Neck", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip" } do
		local m = (joints :: any)[key]
		if m then
			m.C0 = m.C0:Lerp(getBaseC0(m), alpha)
		end
	end
end

-- Goc ngang (rad) tu vai sung toi diem dat crosshair; nguoi khac dung attr cuc bo GsAimPitch (dat trong GunslingerVfx.Shot)
local function gunAimPitch(model: Model): number
	if model == Players.LocalPlayer.Character then
		local cam = Workspace.CurrentCamera
		local torso = model:FindFirstChild("Torso")
		if cam and torso and torso:IsA("BasePart") then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ex: { Instance } = { model }
			local vfx = Workspace:FindFirstChild("CombatVFX")
			if vfx then
				table.insert(ex, vfx)
			end
			params.FilterDescendantsInstances = ex
			local look = cam.CFrame.LookVector
			local res = Workspace:Raycast(cam.CFrame.Position, look * 500, params)
			local pt = if res then res.Position else cam.CFrame.Position + look * 500
			local shoulder = torso.CFrame:PointToWorldSpace(Vector3.new(1.5, 0.5, 0))
			local d = pt - shoulder
			if d.Magnitude > 4 then
				return math.asin(math.clamp(d.Unit.Y, -1, 1))
			end
			return math.asin(math.clamp(look.Y, -1, 1))
		end
		return 0
	end
	return (model:GetAttribute("GsAimPitch") :: number?) or 0
end

-- Giới hạn khớp vai súng theo góc ngang so với hướng thân: chéo qua ngực tối đa 45°, ra ngoài/ra sau tối đa 100°
local GUN_YAW_LEFT = math.rad(45)
local GUN_YAW_RIGHT = math.rad(100)

-- Hướng thế giới từ vai súng tới điểm crosshair (local: raycast camera; người khác: attr GsAimDir do server đặt)
local autoAimModule: any = nil
local function getAutoAimPoint(): Vector3?
	if autoAimModule == nil then
		local m = script.Parent:FindFirstChild("AutoAimController")
		if m and m:IsA("ModuleScript") then
			local ok, res = pcall(require, m)
			autoAimModule = if ok then res else false
		else
			autoAimModule = false
		end
	end
	if autoAimModule and autoAimModule.GetAimPoint then
		return autoAimModule.GetAimPoint()
	end
	return nil
end

local function gunAimDir(model: Model, hand: string?): Vector3?
	if model == Players.LocalPlayer.Character then
		local cam = Workspace.CurrentCamera
		local torso = model:FindFirstChild("Torso")
		if not cam or not torso or not torso:IsA("BasePart") then
			return nil
		end
		-- Tự ngắm: gióng tay súng về mục tiêu thay vì crosshair camera
		local autoPt = getAutoAimPoint()
		if autoPt then
			local sh = torso.CFrame:PointToWorldSpace(Vector3.new(if hand == "L" then -1.5 else 1.5, 0.5, 0))
			local ad = autoPt - sh
			if ad.Magnitude > 2 then
				return ad.Unit
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex: { Instance } = { model }
		local vfx = Workspace:FindFirstChild("CombatVFX")
		if vfx then
			table.insert(ex, vfx)
		end
		params.FilterDescendantsInstances = ex
		local look = cam.CFrame.LookVector
		local res = Workspace:Raycast(cam.CFrame.Position, look * 500, params)
		local pt = if res then res.Position else cam.CFrame.Position + look * 500
		local shoulder = torso.CFrame:PointToWorldSpace(Vector3.new(if hand == "L" then -1.5 else 1.5, 0.5, 0))
		local d = pt - shoulder
		if d.Magnitude > 4 then
			return d.Unit
		end
		return look
	end
	local a = model:GetAttribute("GsAimDir")
	if typeof(a) == "Vector3" and a.Magnitude > 0.1 then
		return a.Unit
	end
	return nil
end

-- Dùng cho CombatController: hướng từ vai súng tới điểm crosshair (cùng cách cánh tay góng) để tính góc thân phải xoay bù
function AnimationController.GetGunAimDir(character: Model, hand: string?): Vector3?
	return gunAimDir(character, hand)
end

-- VẬT LÝ KHĂN (Verlet): chuỗi weld DynamicDecorWeld có attr Follow (đốt đầu Part0 = Torso, đốt sau Part0 = đốt trước).
-- Hạt mô phỏng trong không gian thế giới: trọng lực + gió + cản + ràng buộc độ dài + tựa lên lưng/chân; rồi đặt C0 từng đốt khớp với hạt.
local scarfState: any = setmetatable({}, { __mode = "k" })

local function buildScarfChain(model: Model): any
	local byPart0: any = {}
	local first: any = nil
	for _, d in model:GetDescendants() do
		if d:IsA("Weld") and d.Name == "DynamicDecorWeld" and d:GetAttribute("Follow") ~= nil then
			local w: any = d
			if w.Part0 and w.Part0.Name == "Decor" then
				byPart0[w.Part0] = w
			else
				first = w
			end
		end
	end
	if not first then
		return nil
	end
	local chain: any = {}
	local cur: any = first
	while cur and #chain < 24 do
		table.insert(chain, cur)
		cur = byPart0[cur.Part1]
	end
	return chain
end

local function updateScarfPhysics(model: Model, root: BasePart?, dt: number): ()
	if not root then
		return
	end
	local clock = os.clock()
	local st: any = scarfState[model]
	if st and #st.chain == 0 and clock < st.retry then
		return
	end
	if not st or #st.chain == 0 or st.chain[1].Parent == nil or st.chain[#st.chain].Parent == nil then
		local chain = buildScarfChain(model)
		if not chain or #chain == 0 then
			scarfState[model] = { chain = {}, retry = clock + 1.5 }
			return
		end
		st = { chain = chain, len = {}, pos = {}, prev = {}, base1 = getBaseC0(chain[1] :: any) }
		for i, w in chain do
			st.len[i] = w.Part1.Size.Y
		end
		scarfState[model] = st
		st.needInit = true
	end

	local chain: any = st.chain
	local n: number = #chain
	local len: any = st.len
	local pos: any = st.pos
	local prev: any = st.prev
	local torso: any = chain[1].Part0
	if not torso then
		return
	end
	local rootCF: CFrame = root.CFrame
	local anchorCF: CFrame = torso.CFrame * st.base1 * CFrame.new(0, len[1] / 2, 0)
	local anchor: Vector3 = anchorCF.Position

	-- Khởi tạo / dịch chuyển tức thì: thả thẳng xuống từ mỏm neo
	if st.needInit or (pos[0] and (pos[0] - anchor).Magnitude > 10) then
		st.needInit = false
		local down = -torso.CFrame.UpVector
		pos[0] = anchor
		prev[0] = anchor
		local acc = 0
		for i = 1, n do
			acc += len[i]
			pos[i] = anchor + down * acc
			prev[i] = pos[i]
		end
	end

	local sub = 2
	local h = math.min(dt, 1 / 30) / sub
	local damp = math.exp(-2.2 * h)
	local t = clock
	local wind = Vector3.new(math.sin(t * 0.9) * 5 + math.sin(t * 2.3) * 3, math.sin(t * 1.7) * 1.5, math.cos(t * 0.7 + 1) * 5 + math.sin(t * 2.9) * 3)
	local accel = Vector3.new(0, -38, 0) + wind

	for _ = 1, sub do
		for i = 1, n do
			local p = pos[i]
			local v = (p - prev[i]) * damp
			prev[i] = p
			pos[i] = p + v + accel * (h * h)
		end
		for _ = 1, 5 do
			pos[0] = anchor
			for i = 1, n do
				local a = pos[i - 1]
				local b = pos[i]
				local d = b - a
				local m = d.Magnitude
				if m > 1e-4 then
					local diff = (m - len[i]) / m
					if i == 1 then
						pos[i] = b - d * diff
					else
						local c = d * (diff * 0.5)
						pos[i - 1] = a + c
						pos[i] = b - c
					end
				end
			end
			-- Tựa lên thân/chân (tấm phẳng sau lưng): không cho hạt xuyến vào người
			for i = 1, n do
				local lp = rootCF:PointToObjectSpace(pos[i])
				if math.abs(lp.X) < 1.15 and lp.Y > -3.2 and lp.Y < 1.3 and lp.Z < 0.66 and lp.Z > -0.7 then
					pos[i] = rootCF:PointToWorldSpace(Vector3.new(lp.X, lp.Y, 0.66))
				end
			end
		end
	end
	pos[0] = anchor

	-- Đặt C0 từng đốt theo đường nối hai hạt (trục Y đốt hướng lên mép treo, trục Z đốt hướng ra sau lưng)
	local hint = rootCF.LookVector
	local prevCF: CFrame? = nil
	for i = 1, n do
		local a = pos[i - 1]
		local b = pos[i]
		local up = a - b
		if up.Magnitude < 1e-4 then
			up = Vector3.yAxis
		end
		up = up.Unit
		local z = -hint + up * hint:Dot(up)
		if z.Magnitude < 1e-3 then
			z = rootCF.RightVector
		end
		z = z.Unit
		local x = up:Cross(z)
		local cf = CFrame.fromMatrix((a + b) / 2, x, up, z)
		local w: any = chain[i]
		if i == 1 or not prevCF then
			w.C0 = torso.CFrame:ToObjectSpace(cf)
		else
			w.C0 = prevCF:ToObjectSpace(cf)
		end
		prevCF = cf
	end
end

local function updateModelAnimation(model: Model, isDummy: boolean, now: number, dt: number): ()
	local joints = getJoints(model)
	local act = activeActions[model]
	if act then
		local p = (now - act.StartTime) / math.max(act.Duration, 0.05)
		if p >= 1 then
			activeActions[model] = nil
			setFistTrails(model, false)
			if isDummy then
				applyPose(joints, computeDummyIdlePose(model, now), 1 - math.exp(-16 * dt))
			else
				restoreJoints(joints, 1 - math.exp(-16 * dt))
			end
		else
			local basePose = computeActionPose(act.Name, p, now, act.SideSign, act.Intensity)
			local finalPose, extra = combatOverlay(act.Name, p, basePose)
			if act.Name == "G_Shot" or act.Name == "G_ShotL" then
				local isL = act.Name == "G_ShotL"
				-- Tay sung giuong huong toi diem crosshair: cong goc ngang/cui khi da giong, tha dan ve 0 khi cup tay
				local w = math.clamp(p / 0.2, 0, 1) * (1 - math.clamp((p - 0.6) / 0.4, 0, 1))
				local pitch, yaw = 0, 0
				local aimDir = gunAimDir(model, if isL then "L" else "R")
				local gunRoot = model:FindFirstChild("HumanoidRootPart")
				if aimDir and gunRoot and gunRoot:IsA("BasePart") then
					pitch = math.clamp(math.asin(math.clamp(aimDir.Y, -1, 1)), math.rad(-70), math.rad(70))
					local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
					local fwd = Vector3.new(gunRoot.CFrame.LookVector.X, 0, gunRoot.CFrame.LookVector.Z)
					if flat.Magnitude > 0.05 and fwd.Magnitude > 0.05 then
						-- phi: + = sang phải (ra ngoài với tay phải), - = chéo qua ngực
						local phi = math.atan2(flat.Unit:Dot(gunRoot.CFrame.RightVector), flat.Unit:Dot(fwd.Unit))
						yaw = if isL then math.clamp(phi, -GUN_YAW_RIGHT, GUN_YAW_LEFT) else math.clamp(phi, -GUN_YAW_LEFT, GUN_YAW_RIGHT)
					end
				end
				finalPose = table.clone(finalPose)
				-- ngẩng/cúi trong mặt phẳng cánh tay, rồi quét ngang quanh trục dọc thân (joint Y; +Y = quét sang trái nên đổi dấu)
				if isL then
					finalPose.LeftShoulder = CFrame.Angles(0, -w * yaw, 0) * (finalPose.LeftShoulder * CFrame.Angles(0, 0, -w * (pitch - math.rad(4))))
				else
					finalPose.RightShoulder = CFrame.Angles(0, -w * yaw, 0) * (finalPose.RightShoulder * CFrame.Angles(0, 0, w * (pitch - math.rad(4))))
				end
			end
			applyPose(joints, finalPose, 1 - math.exp(-34 * dt), extra)
		end
	else
		if isDummy then
			applyPose(joints, computeDummyIdlePose(model, now), 1 - math.exp(-10 * dt))
		else
			restoreJoints(joints, 1 - math.exp(-10 * dt))
		end
	end

	-- Chuyển động mềm mại + phản ứng theo tốc độ di chuyển cho phụ kiện (đuôi áo choàng, khăn bó trán, đuôi tóc)
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	local vel = if rootPart and rootPart:IsA("BasePart") then rootPart.AssemblyLinearVelocity else Vector3.zero
	local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local speedFactor = math.clamp(horizSpeed / 18, 0, 1.8)
	local vertFactor = math.clamp(-vel.Y / 35, -0.35, 0.45)

	for _, desc in model:GetDescendants() do
		if desc:IsA("Weld") and desc.Name == "DynamicDecorWeld" then
			if desc:GetAttribute("Follow") ~= nil then
				continue -- khăn dùng vật lý riêng (updateScarfPhysics)
			end
			local baseC0 = getBaseC0(desc :: any)
			local swayAmp = (desc:GetAttribute("SwayAmp") :: number?) or 0.06
			local swaySpeed = (desc:GetAttribute("SwaySpeed") :: number?) or 2.6
			local phase = (desc:GetAttribute("Phase") :: number?) or 0
			local hinge = desc:GetAttribute("Hinge") :: Vector3?
			if hinge then
				-- Dải khăn/vải treo: xoay quanh điểm treo, bạt ngược hướng vận tốc (local) + gió nhẹ + đung đưa
				local lv = if rootPart and rootPart:IsA("BasePart") then rootPart.CFrame:VectorToObjectSpace(vel) else Vector3.zero
				local wind = math.sin(now * 0.7 + phase * 0.3) * 0.5 + math.sin(now * 1.9 + phase) * 0.5
				local flutter = math.sin(now * swaySpeed * (1 + speedFactor) + phase) * swayAmp * (1 + speedFactor * 1.5)
				local follow = (desc:GetAttribute("Follow") :: number?) or 1
				local pitch = (-math.clamp(-lv.Z / 16, -0.2, 1.1) * 0.8 - 0.08 + wind * 0.1) * follow
				local roll = (-math.clamp(lv.X / 16, -0.8, 0.8) * 0.7 + wind * 0.08) * follow
				desc.C0 = baseC0 * CFrame.new(hinge) * CFrame.Angles(pitch + flutter, flutter * 0.5, roll + flutter * 0.4) * CFrame.new(-hinge)
				continue
			end
			local dynSpeed = swaySpeed * (1 + speedFactor * 1.4)
			local dynAmp = swayAmp * (1 + speedFactor * 1.6)
			local angle = math.sin(now * dynSpeed + phase) * dynAmp
			local trailAngle = speedFactor * 0.28 + vertFactor
			local bob = math.cos(now * dynSpeed * 0.85 + phase) * (dynAmp * 0.3)
			desc.C0 = baseC0 * CFrame.new(0, bob, 0) * CFrame.Angles(angle + trailAngle, angle * 0.45, 0)
		end
	end

	updateScarfPhysics(model, if rootPart and rootPart:IsA("BasePart") then rootPart else nil, dt)
end

function AnimationController.Init(): ()
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		local processed: { [Model]: boolean } = {}

		local localChar = localPlayer.Character
		if localChar and localChar.Parent then
			processed[localChar] = true
			updateModelAnimation(localChar, false, now, dt)
		end

		-- Cập nhật toàn bộ hình nhân để animation dính đòn và hồi phục mượt mà
		local worldFolder = Workspace:FindFirstChild("World")
		local dummiesFolder = if worldFolder then worldFolder:FindFirstChild("Dummies") else nil
		if dummiesFolder then
			for _, child in dummiesFolder:GetChildren() do
				if child:IsA("Model") and child.Parent then
					processed[child] = true
					updateModelAnimation(child, true, now, dt)
				end
			end
		end

		for char, _act in activeActions do
			if not char.Parent then
				activeActions[char] = nil
				cachedJoints[char] = nil
				hitSideFlip[char] = nil
				continue
			end
			if processed[char] then
				continue
			end
			local isDummy = char:GetAttribute("IsDummy") == true
			updateModelAnimation(char, isDummy, now, dt)
		end
	end)
end

return AnimationController
