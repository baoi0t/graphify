--!strict
-- R6 mô phỏng R15: mỗi chi R6 = cẳng tay/cẳng chân R15, gắn vào khuỷu/đầu gối ẢO (khớp ảo 2 đốt)
-- Quy ước trục (Motor6D.Transform của Shoulder/Hip R6, chi treo xuống -Y):
--   Vector3.X = swing/gập về trước (+ trước, - sau)  [quay quanh Z]
--   Vector3.Y = xoay dọc trục chi (twist)             [quay quanh Y]
--   Vector3.Z = dạng ra ngoài (abduct, độ)            [quay quanh X]
-- Chi PHẢI là chuẩn; chi TRÁI do limbPose() tự lật dấu X và Y.
-- Easing: Quart/Quint không tồn tại trong PoseEasingStyle -> dùng Cubic.

local rad = math.rad
local CUBIC = Enum.PoseEasingStyle.Cubic
local OUT, IN, INOUT = Enum.PoseEasingDirection.Out, Enum.PoseEasingDirection.In, Enum.PoseEasingDirection.InOut

local M = {}

-- Bù trừ: giữ đầu chi R6 còn chạm mép Torso (khớp cầu ngầm), 0.65 = giữ 65% dịch chuyển khuỷu
local OVERLAP_KEEP = 0.65

function M.solveVirtualR15Limb(upperAngles: Vector3, lowerBendAngles: Vector3, virtualLength: number): CFrame
	-- Bước 1: xoay khớp gốc (vai/hông) theo chi trên ảo
	local upper = CFrame.Angles(rad(-upperAngles.Z), 0, 0)
		* CFrame.Angles(0, rad(upperAngles.Y), 0)
		* CFrame.Angles(0, 0, rad(upperAngles.X))
	-- Bước 2: tịnh tiến xuống dọc chi trên ảo tới khuỷu/đầu gối ảo
	local toJoint = CFrame.new(0, -virtualLength, 0)
	-- Bước 3: gập tại khuỷu/đầu gối (cẳng tay/cẳng chân R15)
	local lower = CFrame.Angles(rad(-lowerBendAngles.Z), 0, 0)
		* CFrame.Angles(0, rad(lowerBendAngles.Y), 0)
		* CFrame.Angles(0, 0, rad(lowerBendAngles.X))
	local full = upper * toJoint * lower
	-- Bước 4: kéo vị trí về gốc một phần để không lộ khe hở với Torso
	local pos = full.Position
	local rot = full - full.Position
	return CFrame.new(pos * OVERLAP_KEEP) * rot
end

local function limbPose(side: string, upper: Vector3, lower: Vector3, len: number): CFrame
	if side == "L" then
		upper = Vector3.new(-upper.X, -upper.Y, upper.Z)
		lower = Vector3.new(-lower.X, -lower.Y, lower.Z)
	end
	return M.solveVirtualR15Limb(upper, lower, len)
end

-- Torso (RootJoint C0 xoay): local = (-phải, -tiến, lên)
local function T(r: number, u: number, f: number, yaw: number, pitch: number, tilt: number): CFrame
	return CFrame.new(-r, -f, u) * CFrame.Angles(rad(pitch), rad(-tilt), rad(yaw))
end

type Frame = {
	time: number, name: string, dir: Enum.PoseEasingDirection,
	torso: CFrame, head: CFrame?,
	ra: { Vector3 }, la: { Vector3 }, rl: { Vector3 }, ll: { Vector3 }, -- {upper, lower}
}
type Seq = { name: string, loop: boolean, priority: Enum.AnimationPriority, frames: { Frame } }

local ARM_LEN, LEG_LEN = 0.85, 0.95
local V = Vector3.new

local function F(time: number, name: string, dir: Enum.PoseEasingDirection, torso: CFrame, ra: { Vector3 }, la: { Vector3 }, rl: { Vector3 }, ll: { Vector3 }, head: CFrame?): Frame
	return { time = time, name = name, dir = dir, torso = torso, head = head, ra = ra, la = la, rl = rl, ll = ll }
end

local SEQS: { [string]: Seq } = {}

-- CHẠY: đùi ảo nhấc 35-60° trước, cẳng chân (khối Leg) bẻ ngược -45..-80°; tay co cẳng tay 50°
SEQS.Run = {
	name = "R6_VR15_Run", loop = true, priority = Enum.AnimationPriority.Movement,
	frames = {
		F(0.00, "ContactR", OUT, T(0, -0.25, 0.05, -8, 14, 0), { V(-40, 0, 6), V(60, 0, 0) }, { V(45, 0, 6), V(55, 0, 0) }, { V(50, 0, 4), V(-45, 0, 0) }, { V(-25, 0, 4), V(-30, 0, 0) }),
		F(0.15, "PassR", INOUT, T(0, -0.05, 0.05, 0, 14, 0), { V(0, 0, 6), V(70, 0, 0) }, { V(5, 0, 6), V(60, 0, 0) }, { V(25, 0, 4), V(-80, 0, 0) }, { V(-5, 0, 4), V(-10, 0, 0) }),
		F(0.30, "ContactL", OUT, T(0, -0.25, 0.05, 8, 14, 0), { V(45, 0, 6), V(55, 0, 0) }, { V(-40, 0, 6), V(60, 0, 0) }, { V(-25, 0, 4), V(-30, 0, 0) }, { V(50, 0, 4), V(-45, 0, 0) }),
		F(0.45, "PassL", INOUT, T(0, -0.05, 0.05, 0, 14, 0), { V(5, 0, 6), V(60, 0, 0) }, { V(0, 0, 6), V(70, 0, 0) }, { V(-5, 0, 4), V(-10, 0, 0) }, { V(25, 0, 4), V(-80, 0, 0) }),
		F(0.60, "ContactR", OUT, T(0, -0.25, 0.05, -8, 14, 0), { V(-40, 0, 6), V(60, 0, 0) }, { V(45, 0, 6), V(55, 0, 0) }, { V(50, 0, 4), V(-45, 0, 0) }, { V(-25, 0, 4), V(-30, 0, 0) }),
	},
}

-- CHÙNG GỐI / TIẾP ĐẤT: đùi ảo 55° trước, cẳng chân -70°, Torso hạ -0.9
SEQS.Crouch = {
	name = "R6_VR15_Crouch", loop = false, priority = Enum.AnimationPriority.Action,
	frames = {
		F(0.00, "Stand", OUT, T(0, 0, 0, 0, 0, 0), { V(0, 0, 4), V(10, 0, 0) }, { V(0, 0, 4), V(10, 0, 0) }, { V(0, 0, 3), V(0, 0, 0) }, { V(0, 0, 3), V(0, 0, 0) }),
		F(0.22, "Crouch", OUT, T(0, -0.9, 0.2, 0, 22, 0), { V(25, 0, 8), V(60, 0, 0) }, { V(25, 0, 8), V(60, 0, 0) }, { V(55, 0, 10), V(-70, 0, 0) }, { V(40, 0, 10), V(-60, 0, 0) }),
	},
}

-- ĐẤM THẲNG: lấy đà (khuỷu ra sau lưng, cẳng tay gập 95° thủ thế) -> tung (khuỷu lao tới, duỗi 0°)
SEQS.Punch = {
	name = "R6_VR15_Punch", loop = false, priority = Enum.AnimationPriority.Action,
	frames = {
		F(0.00, "Guard", OUT, T(0, -0.3, 0, -10, 8, 0), { V(35, 0, 8), V(95, 0, 0) }, { V(40, 0, 8), V(100, 0, 0) }, { V(20, 0, 8), V(-40, 0, 0) }, { V(-15, 0, 8), V(-20, 0, 0) }),
		F(0.16, "Anticipation", INOUT, T(0.1, -0.5, -0.1, -45, 10, 10), { V(-45, 0, 10), V(100, 0, 0) }, { V(45, 0, 8), V(105, 0, 0) }, { V(25, 0, 10), V(-55, 0, 0) }, { V(-20, 0, 10), V(-25, 0, 0) }),
		F(0.26, "Strike", IN, T(0, -0.35, 0.5, 30, 18, 6), { V(88, 0, 0), V(0, 0, 0) }, { V(30, 0, 8), V(100, 0, 0) }, { V(40, 0, 10), V(-60, 0, 0) }, { V(-25, 0, 10), V(-15, 0, 0) }),
		F(0.38, "Impact", OUT, T(0, -0.3, 0.4, 24, 14, 4), { V(92, 0, 0), V(0, 0, 0) }, { V(30, 0, 8), V(100, 0, 0) }, { V(38, 0, 10), V(-60, 0, 0) }, { V(-24, 0, 10), V(-15, 0, 0) }),
		F(0.55, "Recover", OUT, T(0, -0.3, 0, -10, 8, 0), { V(35, 0, 8), V(95, 0, 0) }, { V(40, 0, 8), V(100, 0, 0) }, { V(20, 0, 8), V(-40, 0, 0) }, { V(-15, 0, 8), V(-20, 0, 0) }),
	},
}

function M.build(name: string): KeyframeSequence
	local def = SEQS[name]
	assert(def, "Không có sequence: " .. name)
	local ks = Instance.new("KeyframeSequence")
	ks.Name = def.name
	ks.Loop = def.loop
	ks.Priority = def.priority
	local function pose(n: string, cf: CFrame): Pose
		local p = Instance.new("Pose")
		p.Name = n
		p.CFrame = cf
		return p
	end
	for _, fr in def.frames do
		local kf = Instance.new("Keyframe")
		kf.Name = fr.name
		kf.Time = fr.time
		local function mk(n: string, cf: CFrame, parent: Pose): Pose
			local p = pose(n, cf)
			p.EasingStyle = CUBIC
			p.EasingDirection = fr.dir
			p.Parent = parent
			return p
		end
		local root = pose("HumanoidRootPart", CFrame.new())
		root.Weight = 0
		local torso = mk("Torso", fr.torso, root)
		mk("Head", fr.head or CFrame.new(), torso)
		mk("Right Arm", limbPose("R", fr.ra[1], fr.ra[2], ARM_LEN), torso)
		mk("Left Arm", limbPose("L", fr.la[1], fr.la[2], ARM_LEN), torso)
		mk("Right Leg", limbPose("R", fr.rl[1], fr.rl[2], LEG_LEN), torso)
		mk("Left Leg", limbPose("L", fr.ll[1], fr.ll[2], LEG_LEN), torso)
		root.Parent = kf
		kf.Parent = ks
	end
	return ks
end

function M.play(humanoid: Humanoid, name: string): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ks = M.build(name)
	local ok, id = pcall(function()
		return game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(ks)
	end)
	if not ok then return nil end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local track = animator:LoadAnimation(anim)
	track:Play()
	return track
end

M.Sequences = SEQS

return M
