--!nonstrict
-- PhantomAnimations: pose procedural cho Sát Thủ Cổ Đại (R6, thanh thoát - gọn gàng - hiểm độc)
-- Nguyên tắc: trọng tâm thấp, thân chúi 10-15°, hạ hông; tay chỉ tịnh tiến 0.5-1.2 stud đúng khung đâm/cắt rồi thu về ngay.
--
-- TRỤC R6 (đo thật, C0 mặc định, AnimationController: C0 = base * pose). Khóa pose dùng ý nghĩa TRỰC GIÁC, hàm build() ánh xạ sang góc thật:
--   Root : rp = chúi tới (+), rw = QUAY TRÁI (+), rr = nghiêng trái (+), ry = cao/thấp (âm = hạ), rz = tiến (âm = tiến)
--   Neck : np = cúi đầu (+), nw = quay trái (+), nr = nghiêng trái (+)
--   Tay  : *sx = giơ tiến (0 = thả xuôi, 90 = ngang), *sy = quét ngang vào trong (+), *sz = dang ra (+)
--          *sf = tịnh tiến tiến tới, *su = lên, *so = ra ngoài (stud)
--   Chân: *hx = vung tiến (+), *hz = dạng ra (+)

local PhantomAnimations = {}

local rad = math.rad
local A = CFrame.Angles
local CF = CFrame.new
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp

local function pose(root, neck, ls, rs, lh, rh)
	return {
		Root = root or CF(),
		Neck = neck or CF(),
		LeftShoulder = ls or CF(),
		RightShoulder = rs or CF(),
		LeftHip = lh or CF(),
		RightHip = rh or CF(),
	}
end

-- Ánh xạ ý nghĩa -> CFrame thật của từng khớp
local function rootCF(up, fwd, pitch, yaw, roll)
	return CF(0, fwd, up) * A(rad(pitch), rad(roll), rad(yaw))
end

local function neckCF(pitch, yaw, roll)
	return A(rad(pitch), rad(roll), rad(yaw))
end

-- sw = giơ tiến, ac = quét vào trong, ab = dang ra; tf/tu/to = tịnh tiến tiến/lên/ra ngoài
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

local function ease(x)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function seg(p, a, b)
	return clamp((p - a) / (b - a), 0, 1)
end

local KEYS = {
	"ry", "rz", "rp", "rw", "rr", "np", "nw", "nr",
	"lsx", "lsy", "lsz", "lsf", "lsu", "lso",
	"rsx", "rsy", "rsz", "rsf", "rsu", "rso",
	"lhx", "lhz", "rhx", "rhz",
}

local function build(v)
	return pose(
		rootCF(v.ry, v.rz, v.rp, v.rw, v.rr),
		neckCF(v.np, v.nw, v.nr),
		armCF(false, v.lsx, v.lsy, v.lsz, v.lsf, v.lsu, v.lso),
		armCF(true, v.rsx, v.rsy, v.rsz, v.rsf, v.rsu, v.rso),
		legCF(false, v.lhx, v.lhz),
		legCF(true, v.rhx, v.rhz)
	)
end

-- Thế đứng nền (side-stance): quay người sang phải 24° (vai phải lùi ra sau che dao), chúi 12°, hạ hông,
-- tay phải (cầm dao) giấu sau lưng, tay trái ép sát đùi, đầu quay lại nhìn thẳng
local BASE = {
	ry = -0.18, rp = 12, rw = -24, np = -10, nw = 20,
	lsx = 6, lsz = 5,
	rsx = -28, rsz = 8, rsf = -0.2,
	lhx = 14, lhz = 6, rhx = -18, rhz = 8,
}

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

-- Easing: q = Quart Out (đường dao sắc lẽm như cắt lụa), c = Cubic Out, mặc định = mượt InOut
local function sample(frames, p, add)
	p = clamp(p, 0, 1)
	local v = {}
	for i = 2, #frames do
		if p <= frames[i].t then
			local a, b = frames[i - 1], frames[i]
			local k = (p - a.t) / math.max(b.t - a.t, 1e-4)
			if b.q then
				k = 1 - (1 - k) ^ 4
			elseif b.c then
				k = 1 - (1 - k) ^ 3
			else
				k = ease(k)
			end
			for _, key in KEYS do
				v[key] = (a[key] or 0) + ((b[key] or 0) - (a[key] or 0)) * k
			end
			break
		end
	end
	if next(v) == nil then
		local last = frames[#frames]
		for _, key in KEYS do
			v[key] = last[key] or 0
		end
	end
	if add then
		for key, val in add do
			v[key] += val
		end
	end
	return build(v)
end

----------------------------------------------------------------
-- Đứng yên / Di chuyển
----------------------------------------------------------------
function PhantomAnimations.ComputeLocomotion(character, t)
	if character:GetAttribute("ClassId") ~= "Phantom" then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
		return nil
	end
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude

	if speed > 1.5 then
		-- Assassin_Walk_Stealth (chu kỳ 0.8s): khòm người nhẹ, bước lướt trên mũi chân,
		-- thân trên giữ thăng bằng (cổ bù độ chúi, gần như không lắc), hai tay ép sát thân
		local freq = clamp(speed * 0.42, 6, 11)
		local swing = sin(t * freq)
		local stride = clamp(speed / 20, 0.5, 1.15)
		local bob = abs(cos(t * freq)) * 0.05 * stride
		return pose(
			rootCF(-0.22 + bob, 0, 14 * stride, -4 + swing * 2.5, swing * 1.0),
			neckCF(-12 * stride, 4, swing * 1.0),
			armCF(false, -swing * 16 + 6, 0, 6, 0, 0, 0),
			armCF(true, swing * 16 - 14, 0, 8, -0.1, 0, 0),
			legCF(false, swing * 44 * stride + 6, 4),
			legCF(true, -swing * 44 * stride + 6, 4)
		)
	end

	-- Assassin_Idle (chu kỳ 2.5s): side-stance, nhịp thở cực khẽ, gần như bất động như tượng đá
	local breath = sin(t * (2 * math.pi / 2.5))
	return pose(
		rootCF(-0.18 + breath * 0.018, 0, 12 + breath * 0.5, -24, 0),
		neckCF(-10 - breath * 0.4, 20, 0),
		armCF(false, 6 + breath * 1.0, 0, 5, 0, 0, 0),
		armCF(true, -28 - breath * 0.8, 0, 8, -0.2, 0, 0),
		legCF(false, 14, 6),
		legCF(true, -18, 8)
	)
end

----------------------------------------------------------------
-- M1: Hidden Blade Arts
----------------------------------------------------------------
-- Đòn 1 (0.30s): cổ tay phải vẩy ngang qua tầm cổ họng (từ phải-sau sang trái-trước), bước lướt chân trước
local SLASH1 = {
	F(0, {}),
	F(0.22, { rw = -40, rp = 14, np = -8, nw = 34, rsx = 55, rsy = -35, rsz = 0, rsf = 0.1, rso = 0.2, lhx = 26, rhx = -20 }),
	F(0.46, { q = true, rw = 14, rp = 20, rz = -0.35, nw = -10, rsx = 88, rsy = 28, rsz = 0, rsf = 0.9, rsu = 0.15, lhx = 34, rhx = -26, lsx = -20, lsz = 14 }),
	F(0.66, { rw = 10, rp = 18, rz = -0.3, nw = -6, rsx = 84, rsy = 24, rsz = 0, rsf = 0.8, lhx = 32, rhx = -24, lsx = -18, lsz = 12 }),
	F(1, {}),
}

-- Đòn 2 (0.30s): thu tay phải, tay trái đâm ngược từ dưới lên vào sườn non, khuỷu sát thân
local SLASH2 = {
	F(0, {}),
	F(0.22, { rw = 10, rp = 18, ry = -0.28, nw = 6, lsx = -10, lsz = 0, lsf = -0.25, lsu = -0.3, rsx = 6, rsz = 6, rsf = 0, lhx = 22, rhx = -20 }),
	F(0.46, { q = true, rw = -38, rp = 14, ry = -0.24, rz = -0.3, nw = 30, lsx = 74, lsy = -10, lsz = 0, lsf = 1.1, lsu = 0.35, rsx = 10, rsz = 6, rsf = 0, lhx = 30, rhx = -24 }),
	F(0.66, { rw = -34, rp = 14, ry = -0.24, rz = -0.26, nw = 26, lsx = 70, lsy = -8, lsf = 0.95, lsu = 0.3, rsx = 10, rsz = 6, rsf = 0, lhx = 28, rhx = -22 }),
	F(1, {}),
}

-- Đòn 3 (0.35s): xoay hông lướt chéo sang sườn mục tiêu, tay phải vẩy ngược lưỡi dạch ngang tầm thấp (gân khoeo)
local SLASH3 = {
	F(0, {}),
	F(0.26, { rw = -48, rp = 26, ry = -0.4, rz = 0.1, nw = 40, rsx = 20, rsy = -40, rsz = 30, rsf = 0.1, rsu = -0.3, lhx = 36, rhx = -30 }),
	F(0.52, { q = true, rw = 20, rp = 30, ry = -0.46, rz = -0.7, nw = -10, rsx = 50, rsy = 40, rsz = 14, rsf = 0.8, rsu = -0.55, lhx = 38, rhx = -38, lsx = -20, lsz = 18 }),
	F(0.76, { rw = 14, rp = 24, ry = -0.36, rz = -0.4, nw = -6, rsx = 42, rsy = 30, rsz = 10, rsf = 0.5, rsu = -0.4, lhx = 30, rhx = -30, lsx = -14, lsz = 14 }),
	F(1, {}),
}

-- Đòn 4 (0.40s): nghiêng đầu lạnh lùng, xoay nửa vòng, đâm dứt khoát vào điểm mù, giữ 3 frame sát khí rồi thu
local SLASH4 = {
	F(0, {}),
	F(0.28, { rw = -50, rp = 16, nr = 14, nw = 38, rsx = 30, rsy = -20, rsz = 20, rsf = -0.2, lhx = 18, rhx = -18 }),
	F(0.42, { q = true, rw = 30, rp = 22, ry = -0.26, rz = -0.3, nr = 14, nw = -30, np = -2, rsx = 96, rsy = 4, rsz = 0, rsf = 1.2, rsu = 0.1, lhx = 40, rhx = -28, lsx = -16, lsz = 20 }),
	F(0.62, { rw = 30, rp = 22, ry = -0.26, rz = -0.3, nr = 14, nw = -30, np = -2, rsx = 96, rsy = 4, rsz = 0, rsf = 1.2, rsu = 0.1, lhx = 40, rhx = -28, lsx = -16, lsz = 20 }),
	F(1, {}),
}

----------------------------------------------------------------
-- Kỹ năng
----------------------------------------------------------------
-- Lướt Bóng (Q) – sau khi hiện sau lưng: đâm chí mạng từ điểm mù (0.45s)
local BLINKSTAB = {
	F(0, { rp = 28, rw = -40, nw = 34, rsx = 30, rsy = -20, rsz = 30, rsf = -0.2 }),
	F(0.3, { q = true, rp = 22, rw = 20, ry = -0.3, rz = -0.4, nr = 8, nw = -12, rsx = 96, rsy = 0, rsz = 0, rsf = 1.2, rsu = 0.1, lhx = 36, rhx = -24, lsx = -14, lsz = 18 }),
	F(0.62, { rp = 20, rw = 16, ry = -0.26, rz = -0.3, nw = -8, rsx = 92, rsy = 0, rsz = 0, rsf = 1.0, lhx = 32, rhx = -22, lsx = -12, lsz = 16 }),
	F(1, {}),
}

-- Bom Khói (E): khụy gối, hất tay phải ném xuống chân (0.40s)
local SMOKE = {
	F(0, {}),
	F(0.3, { rp = 20, ry = -0.35, rw = -30, nw = 26, rsx = -40, rsz = 14, rsf = -0.3, lhx = 24, rhx = -24 }),
	F(0.55, { q = true, rp = 34, ry = -0.55, np = -20, rw = -8, nw = 8, rsx = 74, rsy = 0, rsz = 0, rsf = 0.7, rsu = -0.6, lhx = 30, rhx = -30 }),
	F(0.8, { rp = 30, ry = -0.5, rw = -10, rsx = 50, rsf = 0.3, rsu = -0.4, lhx = 28, rhx = -28 }),
	F(1, {}),
}

-- Phi Đao (R): nghiêng vai né nhẹ, vẩy cổ tay phải dứt khoát, không xáo trộn trọng tâm (0.30s)
local THROW = {
	F(0, {}),
	F(0.3, { rw = -34, rr = -3, nw = 30, rsx = 30, rsy = -20, rsz = 20, rsf = 0.1 }),
	F(0.52, { q = true, rw = -4, rr = 6, nw = 4, rsx = 102, rsy = 6, rsz = 0, rsf = 0.6, rsu = 0.2 }),
	F(0.75, { rw = -6, rr = 5, nw = 6, rsx = 90, rsy = 4, rsz = 0, rsf = 0.5 }),
	F(1, {}),
}

-- Tiển khoảnh Thợ Săn Bóng Đêm (F): hạ thấp, hai tay dài chéo ra sau như lưỡi hái (0.50s)
local VANISH = {
	F(0, {}),
	F(0.3, { q = true, rp = 38, np = -24, ry = -0.5, lsx = -10, lsz = 70, rsx = -10, rsz = 70, lhx = 18, rhx = -18 }),
	F(0.7, { rp = 30, ry = -0.4, lsx = -30, lsz = 85, rsx = -30, rsz = 85, lhx = 22, rhx = -22 }),
	F(1, {}),
}

-- Kiết liễu từ trên không (F-nhát 4): lao xuống, hai chân co gọn, tay phải giơ cao đâm thẳng xuống gáy (0.45s)
local AIR = {
	F(0, { rp = 20, ry = 0.15, rw = -6, nw = 6, rsx = 170, rsz = 8, rsf = 0, lsx = 40, lsz = 60, lhx = 60, rhx = 52, lhz = 10, rhz = 10 }),
	F(0.45, { rp = 52, ry = 0.1, rw = -6, nw = 6, np = 20, rsx = 176, rsz = 6, rsu = 0.3, lsx = 30, lsz = 70, lhx = 66, rhx = 58, lhz = 10, rhz = 10 }),
	F(0.78, { q = true, rp = 66, ry = -0.2, rw = -6, nw = 6, np = 28, rsx = 128, rsz = 4, rsf = 1.0, rsu = -0.4, lsx = 20, lsz = 60, lhx = 50, rhx = 40, lhz = 8, rhz = 8 }),
	F(1, { rp = 40, ry = -0.35, rw = -10, rsx = 96, rsf = 0.8, rsu = -0.3, lhx = 36, rhx = -28 }),
}

function PhantomAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "P_Slash1" then
		return sample(SLASH1, p)
	elseif name == "P_Slash2" then
		return sample(SLASH2, p)
	elseif name == "P_Slash3" then
		return sample(SLASH3, p)
	elseif name == "P_Slash4" then
		-- giữ tư thế sát khí: rung cực nhẹ lúc giữ miệng dao
		local hold = seg(p, 0.42, 0.46) * (1 - seg(p, 0.58, 0.62))
		return sample(SLASH4, p, { rw = sin(t * 55) * 1.0 * hold, rsf = sin(t * 48) * 0.04 * hold })
	elseif name == "P_Vanish" then
		return sample(VANISH, p)
	elseif name == "P_Appear" then
		return sample(BLINKSTAB, p)
	elseif name == "P_Smoke" then
		return sample(SMOKE, p)
	elseif name == "P_Throw" then
		return sample(THROW, p)
	elseif name == "P_Air" then
		return sample(AIR, p)
	end
	return nil
end

return PhantomAnimations
