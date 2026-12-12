--!nonstrict
-- ============================================================================
-- AncientAssassin_Animations  (dán vào Command Bar của Roblox Studio, chế độ Edit)
-- Tạo ServerStorage.AncientAssassin_Animations chứa 8 KeyframeSequence R6:
--   Assassin_Idle, Assassin_Walk_Stealth, M1_Slash1, M1_Stab2, M1_BackstepCut3,
--   M1_Execution4, Skill_Assassinate_Air, Skill_ThrowKnives
--
-- Cấu trúc Pose R6:  HumanoidRootPart -> Torso -> Head, Left Arm, Right Arm, Left Leg, Right Leg
--   Pose.Torso = RootJoint, Pose.Head = Neck, Pose.<Arm/Leg> = Shoulder/Hip  (CFrame = Motor6D.Transform)
--
-- TRỤC R6 ĐÃ ĐO (C0 mặc định):
--   Vai/Hông: Angles Z = vung tiến (phải +, trái -), X = khép (+)/dang (-), Y = quét ngang quanh trục đứng
--   Root/Neck: Angles X+ = chúi/cúi, Y+ = nghiêng trái, Z+ = quay trái
--   Tịnh tiến vai: +X tay phải / -X tay trái = tiến tới, Z = ra ngoài, Y = lên
-- Easing: Roblox Pose không có Quart -> dùng Cubic Out cho nhát ra đòn (sắc lẹm), Cubic InOut cho phần còn lại.
-- Pose easing áp lên đoạn đi TỚI keyframe đó.
-- ============================================================================

local ServerStorage = game:GetService("ServerStorage")

local rad, sin, pi = math.rad, math.sin, math.pi
local A, CF = CFrame.Angles, CFrame.new

----------------------------------------------------------------
-- Ánh xạ ý nghĩa trực giác -> CFrame thật của từng khớp
----------------------------------------------------------------
local function rootCF(up, fwd, pitch, yaw, roll)
	return CF(0, fwd, up) * A(rad(pitch), rad(roll), rad(yaw))
end

local function neckCF(pitch, yaw, roll)
	return A(rad(pitch), rad(roll), rad(yaw))
end

local function armCF(isRight, sw, ac, ab, tf, tu, to)
	if isRight then
		return CF(tf, tu, to) * A(rad(-ab), rad(ac), rad(sw))
	end
	return CF(-tf, tu, to) * A(rad(-ab), rad(-ac), rad(-sw))
end

local function legCF(isRight, sw, out)
	if isRight then
		return A(rad(-out), 0, rad(sw))
	end
	return A(rad(-out), 0, rad(-sw))
end

local KEYS = {
	"ry", "rz", "rp", "rw", "rr", "np", "nw", "nr",
	"lsx", "lsy", "lsz", "lsf", "lsu", "lso",
	"rsx", "rsy", "rsz", "rsf", "rsu", "rso",
	"lhx", "lhz", "rhx", "rhz",
}

-- Thế đứng nền (side-stance): quay phải 24°, chúi 12°, hạ hông, tay phải giấu sau lưng, tay trái ép đùi
local BASE = {
	ry = -0.18, rp = 12, rw = -24, np = -10, nw = 20,
	lsx = 6, lsz = 5,
	rsx = -28, rsz = 8, rsf = -0.2,
	lhx = 14, lhz = 6, rhx = -18, rhz = 8,
}

-- t = 0..1 (tỉ lệ thời lượng); q = Cubic Out (ra đòn), c = Cubic Out nhẹ; mặc định Cubic InOut
local function F(t, over)
	local v = { t = t }
	for _, k in KEYS do
		v[k] = BASE[k] or 0
	end
	for k, val in over do
		v[k] = val
	end
	return v
end

----------------------------------------------------------------
-- Dựng Keyframe / KeyframeSequence
----------------------------------------------------------------
local function makePose(name, cf, weight, style, dir, parent)
	local p = Instance.new("Pose")
	p.Name = name
	p.CFrame = cf
	p.Weight = weight
	p.EasingStyle = style
	p.EasingDirection = dir
	p.Parent = parent
	return p
end

local function addKeyframe(seq, time, v, marker)
	local style, dir = Enum.PoseEasingStyle.Cubic, Enum.PoseEasingDirection.InOut
	if v.q or v.c then
		dir = Enum.PoseEasingDirection.Out
	end
	local kf = Instance.new("Keyframe")
	kf.Name = string.format("KF_%.3f", time)
	kf.Time = time
	local hrp = makePose("HumanoidRootPart", CF(), 0, style, dir, kf)
	local torso = makePose("Torso", rootCF(v.ry, v.rz, v.rp, v.rw, v.rr), 1, style, dir, hrp)
	makePose("Head", neckCF(v.np, v.nw, v.nr), 1, style, dir, torso)
	makePose("Left Arm", armCF(false, v.lsx, v.lsy, v.lsz, v.lsf, v.lsu, v.lso), 1, style, dir, torso)
	makePose("Right Arm", armCF(true, v.rsx, v.rsy, v.rsz, v.rsf, v.rsu, v.rso), 1, style, dir, torso)
	makePose("Left Leg", legCF(false, v.lhx, v.lhz), 1, style, dir, torso)
	makePose("Right Leg", legCF(true, v.rhx, v.rhz), 1, style, dir, torso)
	if marker then
		local m = Instance.new("KeyframeMarker")
		m.Name = marker
		m.Parent = kf
	end
	kf.Parent = seq
end

local function makeSequence(folder, name, duration, loop, priority, frames, hitIndex)
	local seq = Instance.new("KeyframeSequence")
	seq.Name = name
	seq.Loop = loop
	seq.Priority = priority
	for i, v in frames do
		addKeyframe(seq, v.t * duration, v, if i == hitIndex then "Hit" else nil)
	end
	seq.Parent = folder
	return seq
end

----------------------------------------------------------------
-- Idle (2.5s, loop) và Walk_Stealth (0.8s, loop): sinh keyframe theo pha
----------------------------------------------------------------
local function idleFrames()
	local frames = {}
	for i = 0, 4 do
		local ph = i / 4
		local breath = sin(ph * 2 * pi)
		frames[#frames + 1] = F(ph, {
			ry = -0.18 + breath * 0.018, rp = 12 + breath * 0.5, np = -10 - breath * 0.4,
			lsx = 6 + breath * 1.0, rsx = -28 - breath * 0.8,
		})
	end
	return frames
end

local function walkFrames()
	local frames = {}
	for i = 0, 4 do
		local ph = i / 4
		local swing = sin(ph * 2 * pi)
		local bob = math.abs(math.cos(ph * 2 * pi)) * 0.05
		frames[#frames + 1] = F(ph, {
			ry = -0.22 + bob, rp = 14, rw = -4 + swing * 2.5, rr = swing * 1.0, np = -12, nw = 4, nr = swing * 1.0,
			lsx = -swing * 16 + 6, lsz = 6, rsx = swing * 16 - 14, rsz = 8, rsf = -0.1,
			lhx = swing * 44 + 6, lhz = 4, rhx = -swing * 44 + 6, rhz = 4,
		})
	end
	return frames
end

----------------------------------------------------------------
-- Đòn thức
----------------------------------------------------------------
-- M1_Slash1 (0.30s): cổ tay phải vẩy ngang qua cổ họng, bước lướt chân trước
local SLASH1 = {
	F(0, {}),
	F(0.22, { rw = -40, rp = 14, np = -8, nw = 34, rsx = 55, rsy = -35, rsz = 0, rsf = 0.1, rso = 0.2, lhx = 26, rhx = -20 }),
	F(0.46, { q = true, rw = 14, rp = 20, rz = -0.35, nw = -10, rsx = 88, rsy = 28, rsz = 0, rsf = 0.9, rsu = 0.15, lhx = 34, rhx = -26, lsx = -20, lsz = 14 }),
	F(0.66, { rw = 10, rp = 18, rz = -0.3, nw = -6, rsx = 84, rsy = 24, rsz = 0, rsf = 0.8, lhx = 32, rhx = -24, lsx = -18, lsz = 12 }),
	F(1, {}),
}

-- M1_Stab2 (0.30s): thu tay phải, tay trái đâm từ dưới lên vào sườn/tim, khuỷu sát thân
local STAB2 = {
	F(0, {}),
	F(0.22, { rw = 10, rp = 18, ry = -0.28, nw = 6, lsx = -10, lsz = 0, lsf = -0.25, lsu = -0.3, rsx = 6, rsz = 6, rsf = 0, lhx = 22, rhx = -20 }),
	F(0.46, { q = true, rw = -38, rp = 14, ry = -0.24, rz = -0.3, nw = 30, lsx = 74, lsy = -10, lsz = 0, lsf = 1.1, lsu = 0.35, rsx = 10, rsz = 6, rsf = 0, lhx = 30, rhx = -24 }),
	F(0.66, { rw = -34, rp = 14, ry = -0.24, rz = -0.26, nw = 26, lsx = 70, lsy = -8, lsf = 0.95, lsu = 0.3, rsx = 10, rsz = 6, rsf = 0, lhx = 28, rhx = -22 }),
	F(1, {}),
}

-- M1_BackstepCut3 (0.35s): xoay hông lướt chéo sang sườn mục tiêu, tay phải vung ngược lưỡi rạch tầm thấp
local CUT3 = {
	F(0, {}),
	F(0.26, { rw = -48, rp = 26, ry = -0.4, rz = 0.1, nw = 40, rsx = 20, rsy = -40, rsz = 30, rsf = 0.1, rsu = -0.3, lhx = 36, rhx = -30 }),
	F(0.52, { q = true, rw = 20, rp = 30, ry = -0.46, rz = -0.7, nw = -10, rsx = 50, rsy = 40, rsz = 14, rsf = 0.8, rsu = -0.55, lhx = 38, rhx = -38, lsx = -20, lsz = 18 }),
	F(0.76, { rw = 14, rp = 24, ry = -0.36, rz = -0.4, nw = -6, rsx = 42, rsy = 30, rsz = 10, rsf = 0.5, rsu = -0.4, lhx = 30, rhx = -30, lsx = -14, lsz = 14 }),
	F(1, {}),
}

-- M1_Execution4 (0.40s): nghiêng đầu lạnh lùng, xoay nửa vòng, đâm điểm mù, giữ 3 frame sát khí rồi thu
local EXEC4 = {
	F(0, {}),
	F(0.28, { rw = -50, rp = 16, nr = 14, nw = 38, rsx = 30, rsy = -20, rsz = 20, rsf = -0.2, lhx = 18, rhx = -18 }),
	F(0.42, { q = true, rw = 30, rp = 22, ry = -0.26, rz = -0.3, nr = 14, nw = -30, np = -2, rsx = 96, rsy = 4, rsz = 0, rsf = 1.2, rsu = 0.1, lhx = 40, rhx = -28, lsx = -16, lsz = 20 }),
	F(0.62, { rw = 30, rp = 22, ry = -0.26, rz = -0.3, nr = 14, nw = -30, np = -2, rsx = 96, rsy = 4, rsz = 0, rsf = 1.2, rsu = 0.1, lhx = 40, rhx = -28, lsx = -16, lsz = 20 }),
	F(1, {}),
}

-- Skill_Assassinate_Air (0.45s): lao từ trên không, hai chân co gọn, tay phải giơ cao đâm xuống gáy
local AIR = {
	F(0, { rp = 20, ry = 0.15, rw = -6, nw = 6, rsx = 170, rsz = 8, rsf = 0, lsx = 40, lsz = 60, lhx = 60, rhx = 52, lhz = 10, rhz = 10 }),
	F(0.45, { rp = 52, ry = 0.1, rw = -6, nw = 6, np = 20, rsx = 176, rsz = 6, rsu = 0.3, lsx = 30, lsz = 70, lhx = 66, rhx = 58, lhz = 10, rhz = 10 }),
	F(0.78, { q = true, rp = 66, ry = -0.2, rw = -6, nw = 6, np = 28, rsx = 128, rsz = 4, rsf = 1.0, rsu = -0.4, lsx = 20, lsz = 60, lhx = 50, rhx = 40, lhz = 8, rhz = 8 }),
	F(1, { rp = 40, ry = -0.35, rw = -10, rsx = 96, rsf = 0.8, rsu = -0.3, lhx = 36, rhx = -28 }),
}

-- Skill_ThrowKnives (0.30s): nghiêng vai né nhẹ, vẩy cổ tay phải phóng phi đao, không xáo trộn trọng tâm
local THROW = {
	F(0, {}),
	F(0.3, { rw = -34, rr = -3, nw = 30, rsx = 30, rsy = -20, rsz = 20, rsf = 0.1 }),
	F(0.52, { q = true, rw = -4, rr = 6, nw = 4, rsx = 102, rsy = 6, rsz = 0, rsf = 0.6, rsu = 0.2 }),
	F(0.75, { rw = -6, rr = 5, nw = 6, rsx = 90, rsy = 4, rsz = 0, rsf = 0.5 }),
	F(1, {}),
}

----------------------------------------------------------------
-- Chạy
----------------------------------------------------------------
local old = ServerStorage:FindFirstChild("AncientAssassin_Animations")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "AncientAssassin_Animations"

local P = Enum.AnimationPriority
makeSequence(folder, "Assassin_Idle", 2.5, true, P.Idle, idleFrames())
makeSequence(folder, "Assassin_Walk_Stealth", 0.8, true, P.Movement, walkFrames())
makeSequence(folder, "M1_Slash1", 0.30, false, P.Action, SLASH1, 3)
makeSequence(folder, "M1_Stab2", 0.30, false, P.Action, STAB2, 3)
makeSequence(folder, "M1_BackstepCut3", 0.35, false, P.Action, CUT3, 3)
makeSequence(folder, "M1_Execution4", 0.40, false, P.Action, EXEC4, 3)
makeSequence(folder, "Skill_Assassinate_Air", 0.45, false, P.Action, AIR, 3)
makeSequence(folder, "Skill_ThrowKnives", 0.30, false, P.Action, THROW, 3)
folder.Parent = ServerStorage

print("[AncientAssassin] Đã tạo " .. #folder:GetChildren() .. " KeyframeSequence trong ServerStorage.AncientAssassin_Animations")
