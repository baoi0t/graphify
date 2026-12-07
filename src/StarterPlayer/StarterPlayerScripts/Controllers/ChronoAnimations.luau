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

-- Dáng chuẩn kiểu The Strongest Battlegrounds: thế đấm bốc, người xoay chéo, hai nắm đấm giơ cao trước mặt, gối khuỵu, chân so le
local BASE = { ry = 0, rz = -0.12, rp = 8, rw = 22, rr = 0, np = -4, nw = -20, lsx = 74, lsy = 0, lsz = -12, rsx = 60, rsy = 0, rsz = 16, lhx = -16, lhz = -10, rhx = 18, rhz = 10 }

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

	-- Chạy kiểu TSB: người chúi mạnh về trước, thân xoắn ngược chiều tay, tay vung rộng, nảy mạnh mỗi bước
	if speed > 1.5 then
		local freq = clamp(speed * 0.6, 9, 15)
		local swing = sin(t * freq)
		local stride = clamp(speed / 18, 0.5, 1.25)
		return pose(
			CF(0, -0.05 * stride, abs(cos(t * freq)) * 0.16 * stride - 0.1) * A(rad(22 * stride), rad(-swing * 9), rad(swing * 2.5)),
			A(rad(-14 * stride), rad(swing * 5), 0),
			A(rad(-swing * 62 * stride + 8), 0, rad(-6)),
			A(rad(swing * 62 * stride + 8), 0, rad(6)),
			A(rad(swing * 62 * stride), 0, 0),
			A(rad(-swing * 62 * stride), 0, 0)
		)
	end

	-- Đứng yên: thế đấm bốc, nảy nhịp nhanh trên mũi chân, nắm đấm lắc nhẹ theo nhịp
	local bob = sin(t * 5.2)
	local sway = sin(t * 2.6)
	return pose(
		CF(0, 0, -0.12 + bob * 0.045) * A(rad(8 + bob * 1.2), rad(22 + sway * 2.5), rad(sway * 1.5)),
		A(rad(-4), rad(-20 - sway * 2), 0),
		A(rad(74 + bob * 2.5), 0, rad(-12)),
		A(rad(60 - bob * 2.5), 0, rad(16)),
		A(rad(-16 + bob * 2), 0, rad(-10)),
		A(rad(18 - bob * 2), 0, rad(10))
	)
end

----------------------------------------------------------------
-- Chiêu thức
----------------------------------------------------------------
-- M1 kiểu TSB: gồng cực ngắn rồi bật đấm giật (out = tới nhanh, giảm tốc cuối), giữ nắm đấm một nhịp rồi thu về thế đấm bốc
local PUNCH_R = {
	F(0, {}),
	F(0.1, { rw = 34, rp = 12, rsx = 38, rsy = 18, rsz = 26, lsx = 82, lhx = -20 }),
	F(0.26, { out = true, rw = -44, rp = 24, ry = -0.38, rz = -0.2, np = -10, nw = 14, rsx = 94, rsy = 0, rsz = 2, lsx = 34, lsz = -28, lhx = -38, rhx = 26 }),
	F(0.42, { rw = -34, rp = 18, ry = -0.3, rsx = 88, rsz = 4, lsx = 40, lsz = -26 }),
	F(0.7, { rw = 10, rp = 10, rsx = 66, rsz = 12, lsx = 76 }),
	F(1, {}),
}

-- Móc trái: văng cung ngang, thân quật mạnh sang trái
local PUNCH_L = {
	F(0, {}),
	F(0.1, { rw = -14, rp = 14, rr = -3, lsx = 40, lsy = -28, lsz = -46, rsx = 76 }),
	F(0.26, { out = true, rw = 72, rp = 22, rr = 3, ry = -0.28, rz = -0.18, np = -6, nw = -40, lsx = 90, lsy = 14, lsz = -12, rsx = 36, rsz = 26, lhx = -14, rhx = 34 }),
	F(0.42, { rw = 62, rp = 16, lsx = 84, lsz = -14, rsx = 44 }),
	F(0.7, { rw = 8, rp = 10, lsx = 62, rsx = 70 }),
	F(1, {}),
}

-- Đấm thẳng phải hạ trọng tâm: gối sụp rồi dồn cả người vào nắm đấm
local PUNCH_R2 = {
	F(0, {}),
	F(0.12, { rw = 44, rp = 24, rz = -0.4, rsx = 22, rsy = 24, rsz = 30, lsx = 84, lhx = -24, rhx = 24 }),
	F(0.28, { out = true, rw = -48, rp = 28, ry = -0.45, rz = -0.32, np = -12, nw = 16, rsx = 100, rsy = -6, rsz = 0, lsx = 32, lsz = -30, lhx = -40, rhx = 28 }),
	F(0.44, { rw = -38, rp = 20, ry = -0.4, rsx = 94, lsx = 40 }),
	F(0.72, { rw = 10, rp = 10, rsx = 66, lsx = 76 }),
	F(1, {}),
}

-- Cú hất tung: ngồi sụp thật thấp, bật lên quét nắm đấm từ dưới lên
local PUNCH_HEAVY = {
	F(0, {}),
	F(0.22, { rz = -0.55, rp = 14, rw = 34, np = -6, rsx = 40, rsz = 24, lsx = 50, lsz = -26, lhx = -30, rhx = 20 }),
	F(0.4, { out = true, rz = -0.1, rp = -38, rw = -30, ry = -0.2, np = 18, nw = 8, rsx = 18, rsz = 20, lsx = 24, lsz = -20, lhx = -22, rhx = 88 }),
	F(0.62, { rz = -0.1, rp = -30, rw = -24, rsx = 20, rsz = 20, lsx = 24, rhx = 80 }),
	F(0.85, { rz = 0, rp = 6, rw = 14, rhx = 10, rsx = 60, lsx = 70 }),
	F(1, {}),
}

-- Bước nhảy: chúi cả người về trước như vừa búng ra khỏi chỗ, hai tay kéo ra sau
local STEP = {
	F(0, {}),
	F(0.28, { out = true, rp = 40, np = -28, rw = 0, ry = -0.5, rz = -0.2, lsx = -38, lsz = -22, rsx = -38, rsz = 22, lhx = -42, rhx = 42 }),
	F(0.65, { rp = 18, np = -12, rw = 12, ry = -0.2, lsx = 30, rsx = 36 }),
	F(1, {}),
}

-- Xuyên thấu: lùi người gồng dồn lực, rồi lao thẳng một cú đấm duy nhất
local PIERCE = {
	F(0, {}),
	F(0.48, { rp = -6, rw = 52, rz = -0.34, ry = 0.1, np = 2, nw = -34, rsx = -82, rsy = 14, rsz = 26, lsx = 64, lsz = -32, lhx = -32, rhx = 32 }),
	F(0.54, { out = true, rp = 32, rw = -54, ry = -0.75, rz = -0.5, np = -14, nw = 12, rsx = 102, rsy = -4, rsz = 0, lsx = 18, lsz = -42, lhx = -36, rhx = 42 }),
	F(0.88, { rp = 26, rw = -44, ry = -0.58, rsx = 98, lsx = 24 }),
	F(1, {}),
}

function ChronoAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "C_Punch1" then
		return sample(PUNCH_R, p)
	elseif name == "C_Punch3" then
		return sample(PUNCH_R2, p)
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
		-- Loạt đấm TSB: hai nắm đấm thay nhau bật tới, thân xoắn theo từng nhát, người chúi và nảy theo nhịp
		local s = sin(t * 52)
		return hold({ rp = 22, rw = 0, ry = -0.3, rz = -0.3, np = -12, nw = 0, lsx = 84, lsz = -8, rsx = 84, rsz = 8, lhx = -26, rhx = 26 }, m, { lsx = s * 38, rsx = -s * 38, rw = -s * 46, rr = s * 2, rz = abs(s) * 0.07 })
	end
	if name == "C_Freeze" then
		-- Tay phải chỉ thẳng lên trời, tay trái hạ thủ ấn, hai chân mở vững, run nhẹ vì dồn lực
		return hold({ rp = -8, rw = 0, rz = -0.22, np = -16, nw = 0, rsx = 172, rsz = 14, lsx = 40, lsz = -34, lhx = -22, lhz = -16, rhx = 22, rhz = 16 }, m, { rsz = sin(t * 9) * 2.5, rr = sin(t * 13) * 0.8 })
	end
	return nil
end

return ChronoAnimations
