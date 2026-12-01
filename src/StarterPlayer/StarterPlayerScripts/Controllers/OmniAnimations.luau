--!nonstrict
-- OmniAnimations: pose procedural cho Người Hóa Thân (dùng cùng hệ thống Motor6D của AnimationController)

local OmniAnimations = {}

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

----------------------------------------------------------------
-- Di chuyển / đứng yên theo phong cách alien
----------------------------------------------------------------
function OmniAnimations.ComputeLocomotion(character, t)
	if character:GetAttribute("ClassId") ~= "Omni" then
		return nil
	end
	local style = character:GetAttribute("AlienStyle")
	if not style or style == "Standard" then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	local state = humanoid:GetState()
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local airborne = state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall

	if style == "Mystic" then
		local moving = speed > 1.5
		local bob = sin(t * 2.2) * 0.14
		local lean = if moving then 16 else 3
		local legTrail = if moving then 24 else 6
		return pose(
			CF(0, 0.65 + bob, 0) * A(rad(lean), 0, 0),
			A(rad(-lean * 0.6 + sin(t * 1.4) * 2), 0, 0),
			A(rad(15 + sin(t * 2) * 6), 0, rad(-38 + sin(t * 1.7) * 4)),
			A(rad(15 + sin(t * 2 + 1) * 6), 0, rad(38 - sin(t * 1.7) * 4)),
			A(rad(legTrail + 4), 0, rad(-3)),
			A(rad(legTrail + 8), 0, rad(3))
		)
	end

	if airborne then
		return nil
	end

	if style == "Heavy" then
		if speed > 1.5 then
			local freq = clamp(speed * 0.42, 5, 10)
			local swing = sin(t * freq)
			local stride = clamp(speed / 14, 0.4, 1.1)
			return pose(
				CF(0, abs(cos(t * freq)) * 0.12, 0) * A(rad(8 * stride), rad(swing * 10), rad(swing * 4)),
				A(rad(-6), rad(-swing * 6), 0),
				A(rad(-swing * 32 * stride + 10), 0, rad(-26)),
				A(rad(swing * 32 * stride + 10), 0, rad(26)),
				A(rad(swing * 36 * stride), 0, rad(-6)),
				A(rad(-swing * 36 * stride), 0, rad(6))
			)
		end
		local breath = sin(t * 2.2)
		return pose(
			CF(0, breath * 0.05, 0) * A(rad(5), 0, 0),
			A(rad(-6 + breath * 2), 0, 0),
			A(rad(12 + breath * 3), 0, rad(-30)),
			A(rad(12 + breath * 3), 0, rad(30)),
			A(0, 0, rad(-8)),
			A(0, 0, rad(8))
		)
	end

	if style == "Agile" then
		if speed > 1.5 then
			local freq = clamp(speed * 0.7, 9, 18)
			local swing = sin(t * freq)
			local stride = clamp(speed / 20, 0.5, 1.4)
			return pose(
				CF(0, abs(cos(t * freq)) * 0.14 * stride, 0) * A(rad(22 * stride), rad(swing * 6), 0),
				A(rad(-14 * stride), 0, 0),
				A(rad(-swing * 62 * stride + 14), 0, rad(-10)),
				A(rad(swing * 62 * stride + 14), 0, rad(10)),
				A(rad(swing * 58 * stride), 0, 0),
				A(rad(-swing * 58 * stride), 0, 0)
			)
		end
		local b = abs(sin(t * 5))
		return pose(
			CF(0, b * 0.1, 0) * A(rad(6), rad(-24), 0),
			A(rad(-4), rad(20), 0),
			A(rad(80 + b * 6), rad(-20), rad(-18)),
			A(rad(60 + b * 6), rad(20), rad(18)),
			A(rad(-14 + b * 6), rad(-8), rad(-4)),
			A(rad(16 - b * 6), rad(8), rad(4))
		)
	end

	return nil
end

----------------------------------------------------------------
-- Chiêu thức / đòn đánh
----------------------------------------------------------------
----------------------------------------------------------------
-- Hệ keyframe: chuẩn bị (anticipation) -> tung đòn (easing + overshoot) -> thu về
-- Đơn vị góc: độ. ry/rz = dịch gốc (lên/xuống, tiến/lùi), rp/rw/rr = gập/xoay/nghiêng thân,
-- np/nw = cổ, ls*/rs* = vai trái/phải, lh*/rh* = hông trái/phải
----------------------------------------------------------------
local function ease(x)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function seg(p, a, b)
	return clamp((p - a) / (b - a), 0, 1)
end

local KEYS = { "ry", "rz", "rp", "rw", "rr", "np", "nw", "lsx", "lsy", "lsz", "rsx", "rsy", "rsz", "lhx", "lhz", "rhx", "rhz" }

local function build(v)
	return pose(
		CF(0, v.ry, v.rz) * A(rad(v.rp), rad(v.rw), rad(v.rr)),
		A(rad(v.np), rad(v.nw), 0),
		A(rad(v.lsx), rad(v.lsy), rad(v.lsz)),
		A(rad(v.rsx), rad(v.rsy), rad(v.rsz)),
		A(rad(v.lhx), 0, rad(v.lhz)),
		A(rad(v.rhx), 0, rad(v.rhz))
	)
end

local function K(t, v)
	v.t = t
	return v
end

-- Nội suy giữa các keyframe; frame có out=true sẽ bật mạnh rồi giảm tốc (cảm giác lực)
local function sample(frames, p, add)
	p = clamp(p, 0, 1)
	local v = {}
	for i = 2, #frames do
		if p <= frames[i].t then
			local a, b = frames[i - 1], frames[i]
			local k = (p - a.t) / math.max(b.t - a.t, 1e-4)
			k = if b.out then 1 - (1 - k) ^ 3 else ease(k)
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

-- Tư thế giữ (kênh chiêu) với đoạn vào/ra mượt
local function hold(v, m, add)
	local o = {}
	for _, key in KEYS do
		o[key] = ((v[key] or 0) + ((add and add[key]) or 0)) * m
	end
	return build(o)
end

local CAST = {
	K(0, {}),
	K(0.28, { ry = -0.12, rz = 0.08, rp = -6, np = 5, lsx = 45, lsz = -22, rsx = 45, rsz = 22, lhx = 10, rhx = -14 }),
	K(0.46, { out = true, ry = -0.2, rz = -0.3, rp = 14, np = -9, lsx = 102, lsz = -6, rsx = 102, rsz = 6, lhx = -16, rhx = 24 }),
	K(0.72, { ry = -0.14, rz = -0.2, rp = 10, np = -5, lsx = 92, lsz = -8, rsx = 92, rsz = 8, lhx = -12, rhx = 18 }),
	K(1, {}),
}

local SLAM = {
	K(0, {}),
	K(0.18, { ry = -0.4, rp = 18, np = -10, lsx = -40, lsz = -12, rsx = -40, rsz = 12, lhx = 18, rhx = 18 }),
	K(0.38, { out = true, ry = 0.6, rp = -14, np = 12, lsx = 165, lsz = -14, rsx = 165, rsz = 14, lhx = -38, rhx = -28 }),
	K(0.52, { out = true, ry = -0.5, rz = -0.3, rp = 42, np = -28, lsx = 30, lsz = -30, rsx = 30, rsz = 30, lhx = -10, rhx = 30 }),
	K(0.62, { out = true, ry = -0.75, rz = -0.35, rp = 34, np = -22, lsx = 10, lsz = -40, rsx = 10, rsz = 40, lhx = 40, rhx = 55 }),
	K(0.85, { ry = -0.3, rp = 12, np = -6, lsx = 20, lsz = -20, rsx = 20, rsz = 20, lhx = 14, rhx = 18 }),
	K(1, {}),
}

local BUFF = {
	K(0, {}),
	K(0.3, { ry = -0.42, rp = 20, np = -16, lsx = -28, lsz = -10, rsx = -28, rsz = 10, lhx = 22, lhz = -6, rhx = 22, rhz = 6 }),
	K(0.5, { out = true, ry = 0.28, rp = -22, np = 34, lsx = 8, lsz = -88, rsx = 8, rsz = 88, lhx = -8, lhz = -12, rhx = -8, rhz = 12 }),
	K(0.8, { ry = 0.12, rp = -12, np = 22, lsx = 10, lsz = -70, rsx = 10, rsz = 70, lhz = -10, rhz = 10 }),
	K(1, {}),
}

local NOVA = {
	K(0, {}),
	K(0.45, { ry = -0.32, rp = 18, np = -16, lsx = 70, lsy = 34, lsz = 18, rsx = 70, rsy = -34, rsz = -18, lhx = -24, lhz = -10, rhx = -24, rhz = 10 }),
	K(0.62, { out = true, ry = 0.22, rp = -24, np = 28, lsx = 30, lsz = -85, rsx = 30, rsz = 85, lhx = 12, lhz = -14, rhx = 12, rhz = 14 }),
	K(0.85, { ry = 0.05, rp = -8, np = 10, lsx = 20, lsz = -60, rsx = 20, rsz = 60 }),
	K(1, {}),
}

-- Biến hình: nhìn đồng hồ Prism ở tay trái, đập tay phải lên đồng hồ rồi bùng nổ
local TRANSFORM = {
	K(0, {}),
	K(0.25, { ry = -0.1, rp = 8, rw = -14, np = 18, nw = 12, lsx = 85, lsy = 28, lsz = -30, rsx = 55, rsy = -22, rsz = 24, lhx = -6, rhx = 10 }),
	K(0.4, { out = true, ry = -0.2, rp = 12, rw = -18, np = 22, nw = 14, lsx = 92, lsy = 30, lsz = -30, rsx = 88, rsy = -30, rsz = 20, lhx = -6, rhx = 10 }),
	K(0.58, { out = true, ry = 0.28, rp = -26, np = 36, lsx = 20, lsz = -95, rsx = 20, rsz = 95, lhx = 14, lhz = -14, rhx = 14, rhz = 14 }),
	K(0.82, { ry = 0.1, rp = -10, np = 18, lsx = 22, lsz = -72, rsx = 22, rsz = 72, lhz = -10, rhz = 10 }),
	K(1, {}),
}

function OmniAnimations.ComputeSkill(name, p, t)
	if name == "O_Cast" then
		return sample(CAST, p)
	elseif name == "O_Slam" then
		return sample(SLAM, p)
	elseif name == "O_Buff" then
		return sample(BUFF, p, { rr = sin(t * 45) * 2.5 * sin(math.pi * seg(p, 0.48, 0.85)) })
	elseif name == "O_Nova" then
		return sample(NOVA, p, { rr = sin(t * 40) * 2 * seg(p, 0.1, 0.45) * (1 - seg(p, 0.45, 0.5)) })
	elseif name == "O_Transform" then
		return sample(TRANSFORM, p, { rr = sin(t * 50) * 2.5 * sin(math.pi * seg(p, 0.56, 0.82)) })
	end

	-- Chiêu kênh/giữ: vào mượt 12%, ra mượt 12%
	local m = ease(seg(p, 0, 0.12)) * ease(1 - seg(p, 0.88, 1))
	if name == "O_Channel" then
		local tr = sin(t * 48) * 2.5
		return hold({ ry = -0.3, rz = -0.08, rp = 12, np = -10, lsx = 84 + tr, lsy = 10, lsz = -10, rsx = 84 - tr, rsy = -10, rsz = 10, lhx = -24, lhz = -8, rhx = 26, rhz = 8 }, m, { rr = sin(t * 37) * 1.2, ry = sin(t * 20) * 0.03 })
	elseif name == "O_Beam" then
		local tr = sin(t * 60) * 2
		return hold({ ry = -0.22, rp = 6, rw = -30, nw = 28, lsx = 22, lsz = -34, rsx = 90 + tr, rsy = -6, rsz = 6, lhx = -26, lhz = -12, rhx = 22, rhz = 10 }, m, { rr = sin(t * 33) * 0.8 })
	elseif name == "O_Pull" then
		local osc = sin(t * 9)
		return hold({ ry = -0.28, rp = 8 - osc * 8, np = -6, lsx = 100 - osc * 28, lsy = 12, lsz = -24, rsx = 100 - osc * 28, rsy = -12, rsz = 24, lhx = -24, lhz = -10, rhx = 26, rhz = 10 }, m)
	elseif name == "O_Summon" then
		return hold({ ry = 0.28 + sin(t * 5) * 0.06, rp = -12, np = 20, lsx = 168 + sin(t * 7) * 5, lsz = -18, rsx = 168 - sin(t * 7) * 5, rsz = 18, lhx = -8, rhx = 8 }, m)
	end
	return nil
end

function OmniAnimations.ComputeAction(name, p, t, sideSign, intensity)
	local skill = OmniAnimations.ComputeSkill(name, p, t)
	if skill then
		return skill
	end

	-- ===== Bộ Heavy (Cự nhân) =====
	if name == "OHeavy_1" then
		if p < 0.4 then
			local w = p / 0.4
			return pose(CF(0, 0.1 * w, 0) * A(rad(-14 * w), 0, 0), A(rad(10 * w), 0, 0), A(rad(155 * w), 0, rad(-14)), A(rad(155 * w), 0, rad(14)), A(rad(-8 * w), 0, 0), A(rad(8 * w), 0, 0))
		end
		local s = clamp((p - 0.4) / 0.4, 0, 1)
		return pose(CF(0, -0.35 * s, -0.2 * s) * A(rad(32 * s - 14 * (1 - s)), 0, 0), A(rad(-20 * s), 0, 0), A(rad(155 - 120 * s), 0, rad(-14)), A(rad(155 - 120 * s), 0, rad(14)), A(rad(-20 * s), 0, 0), A(rad(24 * s), 0, 0))
	elseif name == "OHeavy_2" then
		local k = sin(clamp(p * 1.2, 0, 1) * math.pi)
		local yaw = -55 + 115 * clamp(p * 1.3, 0, 1)
		return pose(CF(0, -0.2 * k, 0) * A(rad(10 * k), rad(yaw * k), 0), A(0, rad(-yaw * 0.5 * k), 0), A(rad(10), 0, rad(-80 * k)), A(rad(10), 0, rad(80 * k)), A(rad(14 * k), 0, rad(-6)), A(rad(-10 * k), 0, rad(6)))
	elseif name == "OHeavy_3" then
		if p < 0.35 then
			local w = p / 0.35
			return pose(CF(0, 0, 0.1 * w) * A(rad(-10 * w), 0, 0), nil, A(rad(120 * w), 0, rad(-6)), A(rad(120 * w), 0, rad(6)))
		end
		local s = sin(clamp((p - 0.35) / 0.5, 0, 1) * math.pi)
		return pose(CF(0, -0.3 * s, -0.4 * s) * A(rad(26 * s), 0, 0), A(rad(-14 * s), 0, 0), A(rad(120 - 70 * s), 0, rad(-6)), A(rad(120 - 70 * s), 0, rad(6)), A(rad(-18 * s), 0, 0), A(rad(22 * s), 0, 0))
	elseif name == "OHeavy_4" then
		if p < 0.45 then
			local w = p / 0.45
			return pose(CF(0, 0.75 * w, 0) * A(rad(-20 * w), 0, 0), A(rad(14 * w), 0, 0), A(rad(170 * w), 0, rad(-10)), A(rad(170 * w), 0, rad(10)), A(rad(-40 * w), 0, 0), A(rad(-30 * w), 0, 0))
		end
		local s = clamp((p - 0.45) / 0.3, 0, 1)
		return pose(CF(0, 0.75 - 1.4 * s, -0.4 * s) * A(rad(-20 + 62 * s), 0, 0), A(rad(14 - 34 * s), 0, 0), A(rad(170 - 130 * s), 0, rad(-10)), A(rad(170 - 130 * s), 0, rad(10)), A(rad(-40 + 20 * s), 0, 0), A(rad(-30 + 50 * s), 0, 0))

	-- ===== Bộ Palm (chưởng năng lượng) =====
	elseif name == "OPalm_1" then
		local s = sin(clamp(p * 1.3, 0, 1) * math.pi)
		return pose(A(rad(4 * s), rad(-20 * s), 0), A(0, rad(18 * s), 0), A(rad(30), 0, rad(-14)), A(rad(95 * s + 20), rad(-10 * s), rad(8)), A(rad(-10), 0, 0), A(rad(14 * s), 0, 0))
	elseif name == "OPalm_2" then
		local s = sin(clamp(p * 1.3, 0, 1) * math.pi)
		return pose(A(rad(4 * s), rad(20 * s), 0), A(0, rad(-18 * s), 0), A(rad(95 * s + 20), rad(10 * s), rad(-8)), A(rad(30), 0, rad(14)), A(rad(14 * s), 0, 0), A(rad(-10), 0, 0))
	elseif name == "OPalm_3" then
		local s = sin(clamp(p * 1.25, 0, 1) * math.pi)
		return pose(CF(0, 0, -0.2 * s) * A(rad(10 * s), 0, 0), A(rad(-6 * s), 0, 0), A(rad(85 * s + 15), rad(14 * s), rad(-6)), A(rad(85 * s + 15), rad(-14 * s), rad(6)), A(rad(-14 * s), 0, 0), A(rad(18 * s), 0, 0))
	elseif name == "OPalm_4" then
		if p < 0.4 then
			local c = p / 0.4
			return pose(CF(0, -0.2 * c, 0) * A(rad(10 * c), 0, 0), A(rad(-8 * c), 0, 0), A(rad(-20 * c), 0, rad(-50 * c)), A(rad(-20 * c), 0, rad(50 * c)), A(rad(-18 * c), 0, 0), A(rad(18 * c), 0, 0))
		end
		local s = clamp((p - 0.4) / 0.35, 0, 1)
		return pose(CF(0, 0, 0.25 * s) * A(rad(-14 * s), 0, 0), A(rad(10 * s), 0, 0), A(rad(-20 + 115 * s), 0, rad(-50 + 44 * s)), A(rad(-20 + 115 * s), 0, rad(50 - 44 * s)), A(rad(14 * s), 0, 0), A(rad(-14 * s), 0, 0))

	-- ===== Bộ Fluid (nhanh, xoay) =====
	elseif name == "OFluid_1" then
		local k = clamp(p * 1.2, 0, 1)
		return pose(A(rad(8), -k * math.pi * 1.2, rad(6)), A(0, rad(30 * sin(k * math.pi)), 0), A(rad(20), 0, rad(-95)), A(rad(20), 0, rad(95)), A(rad(-18), 0, 0), A(rad(22), 0, 0))
	elseif name == "OFluid_2" then
		local k = clamp(p * 1.2, 0, 1)
		return pose(A(rad(8), k * math.pi * 1.2, rad(-6)), A(0, rad(-30 * sin(k * math.pi)), 0), A(rad(20), 0, rad(-95)), A(rad(20), 0, rad(95)), A(rad(22), 0, 0), A(rad(-18), 0, 0))
	elseif name == "OFluid_3" then
		local s = sin(clamp(p * 1.2, 0, 1) * math.pi)
		return pose(CF(0, -0.45 * s, 0) * A(rad(-24 * s), rad(-30 * s), rad(14 * s)), A(rad(10 * s), 0, 0), A(rad(40), 0, rad(-55)), A(rad(-30 * s), 0, rad(55)), A(rad(-30 * s), 0, 0), A(rad(100 * s), 0, rad(12 * s)))
	elseif name == "OFluid_4" then
		local k = clamp(p * 1.1, 0, 1)
		local arc = sin(k * math.pi)
		return pose(CF(0, 0.8 * arc, 0) * A(-k * math.pi * 2, 0, 0), A(rad(-10 * arc), 0, 0), A(rad(150 * arc), 0, rad(-10)), A(rad(150 * arc), 0, rad(10)), A(rad(-60 * arc), 0, 0), A(rad(-60 * arc), 0, 0))

	-- ===== Chiêu thức theo loại =====
	elseif name == "O_Cast" then
		local s = sin(clamp(p * 1.3, 0, 1) * math.pi)
		return pose(CF(0, 0, -0.15 * s) * A(rad(-8 * s), 0, 0), A(rad(-4 * s), 0, 0), A(rad(95 * s + 20), rad(8 * s), rad(-8)), A(rad(95 * s + 20), rad(-8 * s), rad(8)), A(rad(-10 * s), 0, 0), A(rad(14 * s), 0, 0))
	elseif name == "O_Channel" then
		local tr = sin(t * 50) * 3
		return pose(CF(0, -0.15, 0) * A(rad(8), rad(tr * 0.5), 0), A(rad(-6), 0, 0), A(rad(82 + tr), rad(10), rad(-10)), A(rad(82 - tr), rad(-10), rad(10)), A(rad(-18), 0, rad(-10)), A(rad(20), 0, rad(10)))
	elseif name == "O_Slam" then
		if p < 0.4 then
			local r = p / 0.4
			return pose(CF(0, 0.5 * r, 0) * A(rad(-18 * r), 0, 0), A(rad(12 * r), 0, 0), A(rad(150 * r), 0, rad(-20)), A(rad(150 * r), 0, rad(20)), A(rad(-50 * r), 0, 0), A(rad(-40 * r), 0, 0))
		end
		local s = clamp((p - 0.4) / 0.3, 0, 1)
		return pose(CF(0, 0.5 - 1.2 * s, 0) * A(rad(-18 + 56 * s), 0, 0), A(rad(12 - 32 * s), 0, 0), A(rad(150 - 105 * s), 0, rad(-20 - 20 * s)), A(rad(150 - 105 * s), 0, rad(20 + 20 * s)), A(rad(-50 + 12 * s), 0, 0), A(rad(-40 + 95 * s), 0, 0))
	elseif name == "O_Beam" then
		local tr = sin(t * 60) * 2
		return pose(CF(0, -0.15, 0) * A(rad(6), rad(-26), 0), A(0, rad(24), 0), A(rad(25), 0, rad(-30)), A(rad(88 + tr), rad(-6), rad(6)), A(rad(-20), 0, rad(-8)), A(rad(24), 0, rad(8)))
	elseif name == "O_Buff" then
		if p < 0.5 then
			local c = p / 0.5
			return pose(CF(0, -0.3 * c, 0) * A(rad(14 * c), 0, 0), A(rad(-14 * c), 0, 0), A(rad(-30 * c), 0, rad(-14)), A(rad(-30 * c), 0, rad(14)), A(rad(-28 * c), 0, rad(-6)), A(rad(-28 * c), 0, rad(6)))
		end
		local b = clamp((p - 0.5) / 0.3, 0, 1)
		local shake = sin(t * 45) * 2 * (1 - b)
		return pose(CF(0, -0.3 + 0.5 * b, 0) * A(rad(14 - 34 * b), 0, rad(shake)), A(rad(-14 + 40 * b), 0, 0), A(rad(-30 + 30 * b), 0, rad(-14 - 82 * b)), A(rad(-30 + 30 * b), 0, rad(14 + 82 * b)), A(rad(-28 + 40 * b), 0, rad(-6)), A(rad(-28 + 40 * b), 0, rad(6)))
	elseif name == "O_Nova" then
		if p < 0.5 then
			local c = p / 0.5
			return pose(CF(0, -0.3 * c, 0) * A(rad(16 * c), 0, 0), A(rad(-15 * c), 0, 0), A(rad(68 * c), rad(35 * c), rad(20 * c)), A(rad(68 * c), rad(-35 * c), rad(-20 * c)), A(rad(-24 * c), 0, rad(-10)), A(rad(-24 * c), 0, rad(10)))
		end
		local b = clamp((p - 0.5) / 0.3, 0, 1)
		return pose(CF(0, 0.2 * b - 0.3 * (1 - b), 0) * A(rad(16 - 38 * b), 0, 0), A(rad(-15 + 41 * b), 0, 0), A(rad(35), 0, rad(-82 * b)), A(rad(35), 0, rad(82 * b)), A(rad(-24 + 39 * b), 0, rad(-14)), A(rad(-24 + 39 * b), 0, rad(14)))
	elseif name == "O_Pull" then
		local w = sin(t * 14) * 18
		return pose(CF(0, -0.25, 0) * A(rad(12), 0, 0), A(rad(-8), 0, 0), A(rad(100), rad(w), rad(-26)), A(rad(100), rad(-w), rad(26)), A(rad(-22), 0, rad(-8)), A(rad(22), 0, rad(8)))
	elseif name == "O_Summon" then
		local w = sin(t * 8) * 5
		return pose(CF(0, 0.3 + sin(t * 6) * 0.06, 0) * A(rad(-12), 0, 0), A(rad(18), 0, 0), A(rad(165 + w), 0, rad(-14)), A(rad(165 - w), 0, rad(14)), A(rad(-10), 0, 0), A(rad(10), 0, 0))
	elseif name == "O_Transform" then
		if p < 0.4 then
			local r = p / 0.4
			return pose(CF(0, -0.15 * r, 0) * A(rad(8 * r), rad(-18 * r), 0), A(rad(18 * r), rad(14 * r), 0), A(rad(88 * r), rad(30 * r), rad(-34 * r)), A(rad(66 * r), rad(-20 * r), rad(30 * r)), A(rad(-10 * r), 0, 0), A(rad(14 * r), 0, 0))
		end
		local b = clamp((p - 0.4) / 0.35, 0, 1)
		local shake = sin(t * 55) * 3 * (1 - b)
		return pose(CF(0, 0.2 * b, 0) * A(rad(8 - 28 * b), rad(-18 * (1 - b)), rad(shake)), A(rad(18 - 38 * b), rad(14 * (1 - b)), 0), A(rad(88 - 50 * b), rad(30 * (1 - b)), rad(-34 - 56 * b)), A(rad(66 - 26 * b), rad(-20 * (1 - b)), rad(30 + 60 * b)), A(rad(-10 + 20 * b), 0, rad(-10 * b)), A(rad(14 - 4 * b), 0, rad(10 * b)))
	end
	return nil
end

return OmniAnimations
