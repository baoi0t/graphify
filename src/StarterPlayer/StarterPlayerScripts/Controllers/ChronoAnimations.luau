--!nonstrict
-- ChronoAnimations: pose procedural cho Hộ Vệ Thời Gian (dáng vữ vàng, đấm liên hoàn, đứng tay chỉ khi ngưng đọng thời gian)

local ChronoAnimations = {}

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

-- Dáng chuẩn: hai tay buông nhẹ, chân mở rộng, ngực ưỡn
local BASE = { ry = 0, rp = 0, rw = 8, np = 0, nw = -6, lsx = 6, lsy = 0, lsz = -10, rsx = 6, rsy = 0, rsz = 10, lhx = -6, lhz = -6, rhx = 6, rhz = 6 }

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

local function hold(target, m, add)
	local o = {}
	for _, key in KEYS do
		local b = BASE[key] or 0
		local tv = (target[key] or b) + ((add and add[key]) or 0)
		o[key] = b + (tv - b) * m
	end
	return build(o)
end

----------------------------------------------------------------
-- Di chuyển / đứng yên
----------------------------------------------------------------
function ChronoAnimations.ComputeLocomotion(character, t)
	if character:GetAttribute("ClassId") ~= "Chrono" then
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
	-- Đang bị đóng băng (bản thân bị Chrono khác ngưng đọng): giữ nguyên một tư thế cứng
	if character:GetAttribute("ChFrozen") == true then
		return pose(CF(0, 0, 0) * A(rad(4), rad(8), 0), A(0, rad(-6), 0), A(rad(20), 0, rad(-14)), A(rad(20), 0, rad(14)), A(rad(-6), 0, rad(-6)), A(rad(6), 0, rad(6)))
	end
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude

	if speed > 1.5 then
		local freq = clamp(speed * 0.55, 8, 14)
		local swing = sin(t * freq)
		local stride = clamp(speed / 18, 0.4, 1.2)
		return pose(
			CF(0, abs(cos(t * freq)) * 0.12 * stride - 0.06, 0) * A(rad(12 * stride), rad(swing * 4), 0),
			A(rad(-8 * stride), 0, 0),
			A(rad(-swing * 40 * stride), 0, rad(-8)),
			A(rad(swing * 40 * stride), 0, rad(8)),
			A(rad(swing * 50 * stride), 0, 0),
			A(rad(-swing * 50 * stride), 0, 0)
		)
	end

	-- Đứng yên: ngực ưỡn, thở chậm, một tay đặt hờ như đang lắng nghe đồng hồ
	local breath = sin(t * 1.8)
	return pose(
		CF(0, breath * 0.03, 0) * A(rad(-2), rad(8), 0),
		A(rad(2 + breath), rad(-6), 0),
		A(rad(8 + breath * 2), 0, rad(-10)),
		A(rad(8 - breath * 2), 0, rad(10)),
		A(rad(-6), 0, rad(-6)),
		A(rad(6), 0, rad(6))
	)
end

----------------------------------------------------------------
-- Chiêu thức
----------------------------------------------------------------
local PUNCH_R = {
	F(0, {}),
	F(0.25, { rw = 24, rr = 4, rsx = 40, rsy = 30, rsz = 40 }),
	F(0.5, { out = true, rw = -26, rp = 8, rsx = 92, rsy = -12, rsz = 4 }),
	F(0.8, { rw = -12, rsx = 60 }),
	F(1, {}),
}

local PUNCH_L = {
	F(0, {}),
	F(0.25, { rw = -24, rr = -4, lsx = 40, lsy = -30, lsz = -40 }),
	F(0.5, { out = true, rw = 26, rp = 8, lsx = 92, lsy = 12, lsz = -4 }),
	F(0.8, { rw = 12, lsx = 60 }),
	F(1, {}),
}

local PUNCH_HEAVY = {
	F(0, {}),
	F(0.35, { rp = -8, rw = 30, rsx = -30, rsz = 40, lsx = 40, lsz = -30, ry = -0.1 }),
	F(0.55, { out = true, rp = 20, rw = -34, rsx = 100, rsz = 2, lsx = 30, ry = -0.2, rz = -0.5 }),
	F(0.85, { rp = 10, rsx = 70, rz = -0.2 }),
	F(1, {}),
}

local STEP = {
	F(0, {}),
	F(0.3, { out = true, rp = 26, np = -14, ry = -0.2, lsx = -30, lsz = -30, rsx = -30, rsz = 30, lhx = -30, rhx = 34 }),
	F(0.7, { rp = 10, lsx = 20, rsx = 20 }),
	F(1, {}),
}

local PIERCE = {
	F(0, {}),
	F(0.45, { rp = -6, rw = 40, rsx = -70, rsz = 30, lsx = 30, lsz = -40, ry = 0.05 }),
	F(0.62, { out = true, rp = 24, rw = -40, rsx = 105, rsz = 0, lsx = 40, lsz = -30, ry = -0.35, rz = -0.7, lhx = -30, rhx = 36 }),
	F(0.88, { rp = 14, rsx = 80, rz = -0.3 }),
	F(1, {}),
}

function ChronoAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "C_Punch1" or name == "C_Punch3" then
		return sample(PUNCH_R, p)
	elseif name == "C_Punch2" then
		return sample(PUNCH_L, p)
	elseif name == "C_Punch4" then
		return sample(PUNCH_HEAVY, p)
	elseif name == "C_Step" then
		return sample(STEP, p)
	elseif name == "C_Pierce" then
		return sample(PIERCE, p)
	end

	local m = ease(seg(p, 0, 0.1)) * ease(1 - seg(p, 0.9, 1))
	if name == "C_Barrage" then
		-- Hai tay vung luân phiêu phía trước, thân rạp nhẹ
		local s = sin(t * 44)
		return hold({ rp = 12, rw = 0, lsx = 80, lsz = -8, rsx = 80, rsz = 8 }, m, { lsx = s * 34, rsx = -s * 34, rw = s * 10, rr = s * 1.5 })
	end
	if name == "C_Freeze" then
		-- Tay phải giơ cao chỉ lên trời, tay trái áp ngực: "thời gian, dừng lại"
		return hold({ rp = -6, np = -14, rsx = 170, rsz = 14, lsx = 30, lsz = -30 }, m, { rsz = sin(t * 8) * 2 })
	end
	return nil
end

return ChronoAnimations
