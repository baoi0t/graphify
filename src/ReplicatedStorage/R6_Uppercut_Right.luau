--!strict
-- Đấm móc phải từ dưới lên - R6 Extreme Joint Breaking (0.72s, Action, không lặp)
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")

local rad = math.rad
-- Pose chỉ hỗ trợ Linear/Constant/Elastic/Cubic/Bounce/CubicV2 (không có Quart/Quint) -> dùng Cubic
local C = Enum.PoseEasingStyle.Cubic
local Q, QQ = C, C
local OUT, IN, INOUT = Enum.PoseEasingDirection.Out, Enum.PoseEasingDirection.In, Enum.PoseEasingDirection.InOut

-- Torso: RootJoint có C0 xoay -> local (x,y,z) = world (-x, z, y)
-- r = sang phải, u = lên, f = tiến; yaw dương = quay trái, pitch dương = ngả trước
local function T(r: number, u: number, f: number, yaw: number, pitch: number, tiltRight: number): CFrame
	return CFrame.new(-r, -f, u) * CFrame.Angles(rad(pitch), rad(-tiltRight), rad(yaw))
end

local function H(yaw: number, pitch: number, tiltRight: number): CFrame
	return CFrame.Angles(rad(pitch), rad(-tiltRight), rad(yaw))
end

-- swing = vung trước(+)/sau(-); cross = khép vào giữa; abduct = dạng ra; o > 0 ra ngoài
local function A(side: string, swing: number, cross: number, abduct: number, f: number, u: number, o: number): CFrame
	local s = if side == "R" then 1 else -1
	return CFrame.new(s * f, u, o)
		* CFrame.Angles(rad(-abduct), 0, 0)
		* CFrame.Angles(0, rad(s * cross), 0)
		* CFrame.Angles(0, 0, rad(s * swing))
end

-- yaw đặt ngoài cùng để chân giữ hướng khi Torso xoắn (counter-rotation)
local function L(side: string, swing: number, abduct: number, yaw: number, f: number, u: number, o: number): CFrame
	local s = if side == "R" then 1 else -1
	return CFrame.new(s * f, u, o)
		* CFrame.Angles(0, rad(yaw), 0)
		* CFrame.Angles(rad(-abduct), 0, 0)
		* CFrame.Angles(0, 0, rad(s * swing))
end

type PoseMap = { [string]: CFrame }
type FrameSpec = {
	time: number,
	name: string,
	style: Enum.PoseEasingStyle,
	dir: Enum.PoseEasingDirection,
	poses: PoseMap,
	marker: string?,
}

local GUARD: PoseMap = {
	Torso = T(0, 0, 0, -10, 6, 0),
	Head = H(10, 0, 0),
	["Right Arm"] = A("R", 40, 25, 0, 0.2, 0, 0),
	["Left Arm"] = A("L", 75, 35, 0, 0.3, 0.2, -0.1),
	["Right Leg"] = L("R", -14, 8, 10, -0.2, 0.1, 0.1),
	["Left Leg"] = L("L", 20, 8, 10, 0.3, 0, 0.1),
}

local FRAMES: { FrameSpec } = {
	{ time = 0.00, name = "Guard", style = Q, dir = OUT, poses = GUARD },

	{ -- 0.14s ANTICIPATION / SQUASH: nén -0.65, xoắn -60°, nghiêng 22°
		time = 0.14, name = "Anticipation", style = C, dir = INOUT,
		poses = {
			Torso = T(0.15, -0.65, -0.2, -60, 14, 22),
			Head = H(58, -8, -18),
			["Right Arm"] = A("R", -45, -10, 12, -0.5, -0.35, 0.1),
			["Left Arm"] = A("L", 95, 45, 0, 0.55, 0.3, -0.3),
			["Right Leg"] = L("R", -26, 14, 55, -0.3, 0.45, 0.35),
			["Left Leg"] = L("L", 30, 16, 55, 0.5, 0.45, 0.4),
		},
	},

	{ -- 0.22s LAUNCH
		time = 0.22, name = "Launch", style = Q, dir = IN,
		poses = {
			Torso = T(0, 0.1, 0.35, -5, 18, 12),
			Head = H(5, -5, -8),
			["Right Arm"] = A("R", 55, 0, 6, 0.3, 0.1, 0),
			["Left Arm"] = A("L", 80, 50, 0, 0.35, 0.25, -0.2),
			["Right Leg"] = L("R", -34, 12, 3, -0.45, 0.35, 0.3),
			["Left Leg"] = L("L", 26, 14, 5, 0.6, 0.15, 0.4),
		},
	},

	{ -- 0.28s CONTACT: stretch tối đa (xoắn +75°, ưỡn -24°, nghiêng -26°, tay vươn +0.9)
		time = 0.28, name = "Contact", style = QQ, dir = OUT, marker = "Hit",
		poses = {
			Torso = T(-0.15, 0.55, 0.95, 75, -24, -26),
			Head = H(-70, -14, 22),
			["Right Arm"] = A("R", 148, 28, 0, 0.9, 0.55, -0.25),
			["Left Arm"] = A("L", -60, 35, 25, -0.45, 0.35, -0.2),
			["Right Leg"] = L("R", -42, 10, -65, -0.6, 0.5, 0.15),
			["Left Leg"] = L("L", 38, 18, -65, 0.8, -0.2, 0.45),
		},
	},

	{ -- 0.34s FOLLOW-THROUGH
		time = 0.34, name = "FollowThrough", style = C, dir = OUT,
		poses = {
			Torso = T(-0.1, 0.45, 0.8, 72, -30, -28),
			Head = H(-66, -16, 24),
			["Right Arm"] = A("R", 160, 45, 0, 0.7, 0.6, -0.3),
			["Left Arm"] = A("L", -70, 30, 30, -0.5, 0.3, -0.2),
			["Right Leg"] = L("R", -46, 10, -62, -0.55, 0.4, 0.15),
			["Left Leg"] = L("L", 40, 18, -62, 0.8, -0.15, 0.5),
		},
	},

	{ -- 0.44s THU HỒI 1
		time = 0.44, name = "Recover1", style = Q, dir = INOUT,
		poses = {
			Torso = T(0.05, 0.05, 0.25, 30, -8, -8),
			Head = H(-25, -3, 8),
			["Right Arm"] = A("R", 95, 30, 5, 0.4, 0.25, -0.1),
			["Left Arm"] = A("L", 60, 40, 0, 0.3, 0.2, -0.1),
			["Right Leg"] = L("R", -25, 10, -25, -0.3, 0.2, 0.1),
			["Left Leg"] = L("L", 30, 12, -25, 0.45, 0, 0.3),
		},
	},

	{ -- 0.56s THU HỒI 2: nảy nén nhẹ
		time = 0.56, name = "Recover2", style = C, dir = OUT,
		poses = {
			Torso = T(0, -0.25, 0.05, -14, 10, 4),
			Head = H(12, 2, -3),
			["Right Arm"] = A("R", 50, 22, 4, 0.2, -0.05, 0),
			["Left Arm"] = A("L", 78, 35, 0, 0.3, 0.2, -0.1),
			["Right Leg"] = L("R", -16, 9, 12, -0.2, 0.2, 0.15),
			["Left Leg"] = L("L", 22, 10, 12, 0.3, 0.15, 0.15),
		},
	},

	{ time = 0.72, name = "GuardEnd", style = Q, dir = INOUT, poses = GUARD },
}

local function addPose(parent: Instance, name: string, cf: CFrame, style: Enum.PoseEasingStyle, dir: Enum.PoseEasingDirection, weight: number): Pose
	local p = Instance.new("Pose")
	p.Name = name
	p.CFrame = cf
	p.EasingStyle = style
	p.EasingDirection = dir
	p.Weight = weight
	p.Parent = parent
	return p
end

local Module = {}

function Module.build(): KeyframeSequence
	local seq = Instance.new("KeyframeSequence")
	seq.Name = "R6_Uppercut_Right"
	seq.Loop = false
	seq.Priority = Enum.AnimationPriority.Action

	for _, f in FRAMES do
		local kf = Instance.new("Keyframe")
		kf.Name = f.name
		kf.Time = f.time

		local root = addPose(kf, "HumanoidRootPart", CFrame.new(), f.style, f.dir, 0)
		local torso = addPose(root, "Torso", f.poses.Torso, f.style, f.dir, 1)
		for _, limb in { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			addPose(torso, limb, f.poses[limb], f.style, f.dir, 1)
		end

		if f.marker then
			local mk = Instance.new("KeyframeMarker")
			mk.Name = f.marker
			mk.Value = "Uppercut"
			mk.Parent = kf
		end
		kf.Parent = seq
	end
	return seq
end

-- Chạy thử trong Studio (không cần publish)
function Module.play(humanoid: Humanoid): AnimationTrack
	local anim = Instance.new("Animation")
	anim.AnimationId = KeyframeSequenceProvider:RegisterKeyframeSequence(Module.build())
	local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
	local track = animator:LoadAnimation(anim)
	track:Play()
	return track
end

return Module
