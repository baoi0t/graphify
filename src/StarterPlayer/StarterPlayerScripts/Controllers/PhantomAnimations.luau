--!nonstrict
-- PhantomAnimations: pose procedural cho Bóng Ma Ám Sát (hai dao găm, dáng cúi thấp rón rén)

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

-- Tư thế chân: cúi người, hai tay cầm dao găm hạ thấp trước bụng
local BASE = { ry = -0.12, rp = 14, rw = -10, np = -8, nw = 6, lsx = 34, lsy = 0, lsz = -18, rsx = 34, rsy = 0, rsz = 18, lhx = -16, lhz = -8, rhx = 20, rhz = 8 }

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
		-- Chạy rón rén, thân nghiêng về trước, hai tay vung nhẹ ở hai bên
		local freq = clamp(speed * 0.6, 8, 15)
		local swing = sin(t * freq)
		local stride = clamp(speed / 20, 0.4, 1.2)
		return pose(
			CF(0, abs(cos(t * freq)) * 0.1 * stride - 0.1, 0) * A(rad(22 * stride), rad(-6 + swing * 4), 0),
			A(rad(-14 * stride), rad(4), 0),
			A(rad(-swing * 34 * stride + 30), 0, rad(-12)),
			A(rad(swing * 34 * stride + 30), 0, rad(12)),
			A(rad(swing * 52 * stride), 0, 0),
			A(rad(-swing * 52 * stride), 0, 0)
		)
	end

	-- Đứng yên: cúi thấp, thở chậm như rình mồi
	local breath = sin(t * 2.0)
	return pose(
		CF(0, -0.12 + breath * 0.03, 0) * A(rad(14), rad(-10), 0),
		A(rad(-8 + breath), rad(6), 0),
		A(rad(34 + breath * 2), 0, rad(-18)),
		A(rad(34 - breath * 2), 0, rad(18)),
		A(rad(-16), 0, rad(-8)),
		A(rad(20), 0, rad(8))
	)
end

----------------------------------------------------------------
-- Chiêu thức
----------------------------------------------------------------
local SLASH1 = {
	F(0, {}),
	F(0.22, { rw = 22, rr = 4, rsx = 70, rsy = 40, rsz = 70 }),
	F(0.45, { out = true, rw = -34, rp = 22, rsx = 82, rsy = -50, rsz = 6 }),
	F(0.75, { rw = -20, rsx = 50 }),
	F(1, {}),
}

local SLASH2 = {
	F(0, {}),
	F(0.22, { rw = -34, rr = -4, lsx = 70, lsy = -40, lsz = -70 }),
	F(0.45, { out = true, rw = 22, rp = 22, lsx = 82, lsy = 50, lsz = -6 }),
	F(0.75, { rw = 0, lsx = 50 }),
	F(1, {}),
}

local SLASH3 = {
	F(0, {}),
	F(0.3, { rp = 28, rw = -6, lsx = 20, lsz = -40, rsx = 20, rsz = 40, ry = -0.25 }),
	F(0.5, { out = true, rp = 6, rw = -2, lsx = 100, lsz = -4, rsx = 100, rsz = 4, rz = -0.7, ry = -0.05 }),
	F(0.8, { rp = 12, lsx = 70, rsx = 70, rz = -0.3 }),
	F(1, {}),
}

local VANISH = {
	F(0, {}),
	F(0.3, { out = true, rp = 38, np = -24, ry = -0.5, lsx = 10, lsz = -60, rsx = 10, rsz = 60 }),
	F(0.7, { rp = 30, ry = -0.4, lsx = 90, lsz = -85, rsx = 90, rsz = 85 }),
	F(1, {}),
}

local APPEAR = {
	F(0, { rp = 30, rw = 30, rsx = 20, lsx = 10 }),
	F(0.35, { out = true, rp = 8, rw = -14, rsx = 100, rsy = -30, rsz = 4, lsx = 60, rz = -0.8 }),
	F(0.7, { rp = 12, rsx = 70 }),
	F(1, {}),
}

local THROW = {
	F(0, {}),
	F(0.3, { rp = 20, rw = 26, lsx = -40, lsz = -40, rsx = -40, rsz = 40 }),
	F(0.55, { out = true, rp = 6, rw = -22, lsx = 100, lsz = -50, rsx = 100, rsz = 50 }),
	F(1, {}),
}

function PhantomAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "P_Slash1" then
		return sample(SLASH1, p)
	elseif name == "P_Slash2" then
		return sample(SLASH2, p)
	elseif name == "P_Slash3" then
		return sample(SLASH3, p)
	elseif name == "P_Vanish" then
		return sample(VANISH, p)
	elseif name == "P_Appear" then
		return sample(APPEAR, p)
	elseif name == "P_Throw" then
		return sample(THROW, p)
	end

	local m = ease(seg(p, 0, 0.12)) * ease(1 - seg(p, 0.88, 1))
	if name == "P_Eclipse" then
		-- Giữ tư thế hai tay dài chéo ra sau, thân rạp xuống, run nhẹ theo nhịp đòn đánh
		return hold(
			{ ry = -0.35, rp = 36, rw = -16, np = -20, lsx = 70, lsz = -100, rsx = 70, rsz = 100, lhx = -26, lhz = -14, rhx = 30, rhz = 14 },
			m,
			{ rr = sin(t * 30) * 1.2, lsz = sin(t * 12) * 10, rsz = -sin(t * 12) * 10 }
		)
	end
	return nil
end

return PhantomAnimations
