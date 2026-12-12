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

-- ltx/lty/ltz, rtx/rty/rtz = tịnh tiến vai (khớp rời, khung Torso: -Z = tới trước, +Y = lên, ±X = sang phải/trái)
local KEYS = { "ry", "rz", "rp", "rw", "rr", "np", "nw", "lsx", "lsy", "lsz", "rsx", "rsy", "rsz", "lhx", "lhz", "rhx", "rhz", "ltx", "lty", "ltz", "rtx", "rty", "rtz" }

local function build(v)
	return pose(
		CF(0, v.ry, v.rz) * A(rad(v.rp), rad(v.rw), rad(v.rr)),
		A(rad(v.np), rad(v.nw), 0),
		CF(v.ltx, v.lty, v.ltz) * A(rad(v.lsx), rad(v.lsy), rad(v.lsz)),
		CF(v.rtx, v.rty, v.rtz) * A(rad(v.rsx), rad(v.rsy), rad(v.rsz)),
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
	F(0.175, { rw = 34, rp = 12, rsx = 38, rsy = 18, rsz = 26, lsx = 82, lhx = -20, rtz = 0.7 }),
	F(0.35, { out = true, rw = -44, rp = 24, ry = -0.38, rz = -0.2, np = -10, nw = 14, rsx = 94, rsy = 0, rsz = 2, lsx = 34, lsz = -28, lhx = -38, rhx = 26, rtz = -1.4, ltz = 0.8 }),
	F(0.52, { rw = -34, rp = 18, ry = -0.3, rsx = 88, rsz = 4, lsx = 40, lsz = -26, rtz = -1.3, ltz = 0.7 }),
	F(0.8, { rw = 10, rp = 10, rsx = 66, rsz = 12, lsx = 76 }),
	F(1, {}),
}

-- Móc trái: văng cung ngang, thân quật mạnh sang trái
local PUNCH_L = {
	F(0, {}),
	F(0.2, { rw = -14, rp = 14, rr = -3, lsx = 40, lsy = -28, lsz = -46, rsx = 76, ltx = -1.0, ltz = 0.3 }),
	F(0.4, { out = true, rw = 72, rp = 22, rr = 3, ry = -0.28, rz = -0.18, np = -6, nw = -40, lsx = 90, lsy = 14, lsz = -12, rsx = 36, rsz = 26, lhx = -14, rhx = 34, ltx = 0.2, ltz = -1.3 }),
	F(0.58, { rw = 62, rp = 16, lsx = 84, lsz = -14, rsx = 44, ltx = 0.2, ltz = -1.2 }),
	F(0.8, { rw = 8, rp = 10, lsx = 62, rsx = 70 }),
	F(1, {}),
}

-- Đá tống ngang (đòn 4): thân nghiêng rạp sang trái, chân phải dăng ngang thẳng như thanh sắt
local KICK_STRIKE = { out = true, rw = -60, rp = -2, rr = 34, ry = -0.1, rz = -0.15, np = -4, nw = 20, rsx = 26, rsz = 24, lsx = 118, lsz = -24, lhx = -8, lhz = -8, rhx = 12, rhz = 86 }
local KICK = {
	F(0, {}),
	F(0.26, { rw = -26, rp = 4, rr = 14, np = -2, nw = 14, rsx = 30, rsz = 22, lsx = 104, lsz = -24, rhx = 34, rhz = 44, lhx = -10 }),
	F(0.435, KICK_STRIKE),
	F(0.64, { rw = -60, rp = -2, rr = 34, ry = -0.1, rz = -0.15, np = -4, nw = 20, rsx = 26, rsz = 24, lsx = 118, lsz = -24, lhx = -8, lhz = -8, rhx = 12, rhz = 86 }),
	F(0.85, { rw = -10, rp = 8, rsx = 62, lsx = 70, rhx = 20 }),
	F(1, {}),
}

-- ORA finisher (đòn 5, 0.5s): lấy đà 0-0.3 (kéo tay phải ra sau lưng, tay trái ngắm) → bùng nổ → giữ rung → thu chậm
local FINISH = {
	F(0, {}),
	F(0.3, { rw = 58, rp = -4, ry = -0.35, np = 4, nw = -24, rsx = -75, rsy = 0, rsz = 18, rtz = 0.9, rty = 0.2, lsx = 92, lsz = -8, ltz = -0.9, lhx = -26, rhx = 26 }),
	F(0.5, { out = true, rw = -34, rp = 28, rr = -2, ry = -0.2, rz = -0.9, np = -12, nw = 12, rsx = 92, rsy = -4, rsz = 0, rtz = -2.4, lsx = -38, lsz = -30, ltz = 1.0, lhx = -42, rhx = 44 }),
	F(0.74, { rw = -34, rp = 28, rr = -2, ry = -0.2, rz = -0.9, np = -12, nw = 12, rsx = 92, rsy = -4, rsz = 0, rtz = -2.4, lsx = -38, lsz = -30, ltz = 1.0, lhx = -42, rhx = 44 }),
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

----------------------------------------------------------------
-- Ora Ora Barrage (Star Platinum): 24 frame @60fps = 0.4s / chu kỳ, loop hoàn hảo
-- Mỗi tay đấm 2 lần / chu kỳ (nhịp 12 frame), tay trái lệch pha 6 frame (180°)
-- Khớp vai bị tịnh tiến ra xa thân (detached limb): vươn 1.5-2.5 stud, quỹ đạo phân tán trong hình nón
----------------------------------------------------------------
local BARRAGE_CYCLE = 0.4
local BARRAGE_SUB = BARRAGE_CYCLE / 2 -- 12 frame

local function hash(n, k)
	local x = sin(n * 12.9898 + k * 78.233) * 43758.5453
	return x - math.floor(x)
end

-- Đường cong 12 frame: 0-4 vươn (Exponential Out), 4-5 giữ đỉnh, 5-8 thu giật (Linear gắt, nhanh hơn lúc ra), 8-12 nghỉ ở sườn
local function barrageCurve(ph)
	local f = ph * 12
	if f < 4 then
		return (1 - 2 ^ (-10 * f / 4)) / (1 - 2 ^ -10)
	elseif f < 5 then
		return 1
	elseif f < 8 then
		return 1 - (f - 5) / 3
	end
	return 0
end

-- Tay đấm: side = +1 phải, -1 trái; e = độ vươn 0..1; n = số thứ tự nhịp (để random hình nón)
local function barrageArm(side, e, n)
	local ky = hash(n, side)
	local kx = hash(n, side * 3.7)
	local kr = hash(n, side * 9.1)
	local pitchOff = (ky - 0.5) * 2 * 20 -- lên/xuống ±20°
	local yawOff = (kx - 0.5) * 2 * 16 -- lệch ngang ±16°
	local reach = 2.3 + kr * 1.0 -- 2.3 - 3.3 stud
	local tx = side * (0.15 + 0.7 * kx) * e -- mở sang hai bên
	local ty = (ky - 0.5) * 1.4 * e -- cao độ khác nhau mỗi nhịp
	local tz = -reach * e -- ra trước (-Z)
	local rx = 32 + (90 + pitchOff - 32) * e -- sát sườn → duỗi thẳng
	local rz = side * (14 - 10 * e)
	local twist = side * 22 * e -- xoay cổ tay
	return CF(tx, ty, tz) * A(0, rad(yawOff * e), 0) * A(rad(rx), 0, rad(rz)) * A(0, rad(twist), 0)
end

local function blendPose(a, b, m)
	return {
		Root = a.Root:Lerp(b.Root, m),
		Neck = a.Neck:Lerp(b.Neck, m),
		LeftShoulder = a.LeftShoulder:Lerp(b.LeftShoulder, m),
		RightShoulder = a.RightShoulder:Lerp(b.RightShoulder, m),
		LeftHip = a.LeftHip:Lerp(b.LeftHip, m),
		RightHip = a.RightHip:Lerp(b.RightHip, m),
	}
end

local function barragePose(t, m)
	local u = t / BARRAGE_SUB
	local nR = math.floor(u)
	local eR = barrageCurve(u - nR)
	local uL = u + 0.5 -- lệch pha 180°
	local nL = math.floor(uL)
	local eL = barrageCurve(uL - nL)

	local beat = sin(t / BARRAGE_SUB * math.pi * 2) -- nhịp bật của chân/thân
	local lean = 12 + (eR + eL) * 1.6 -- chúi 10-15°, rung theo nhịp đấm
	local twistRoot = -(eR - eL) * 5 -- xoắn nhẹ theo tay đang đấm
	local root = CF(0, -0.28 + abs(beat) * 0.04, -0.15) * A(rad(lean), rad(twistRoot), 0)
	-- Cổ: khóa ánh nhìn, bù ngược độ chúi + độ xoắn của thân
	local neck = A(rad(-lean * 0.9), rad(-twistRoot), 0)
	-- Thế tấn: chân phải trước, chân trái sau, bám trụ ít xê dịch
	local lh = A(rad(-22 + beat * 1.5), 0, rad(-10))
	local rh = A(rad(26 - beat * 1.5), 0, rad(10))

	local full = {
		Root = root,
		Neck = neck,
		LeftShoulder = barrageArm(-1, eL, nL),
		RightShoulder = barrageArm(1, eR, nR),
		LeftHip = lh,
		RightHip = rh,
	}
	return blendPose(build(BASE), full, m)
end

function ChronoAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "C_Punch1" then
		return sample(PUNCH_R, p)
	elseif name == "C_Punch2" then
		return sample(PUNCH_L, p)
	elseif name == "C_Punch3" then
		return sample(PUNCH_HEAVY, p)
	elseif name == "C_Punch4" then
		return sample(KICK, p)
	elseif name == "C_Punch5" then
		-- giữ đòn: thân rung nhẹ (1-2°) trong lúc nắm đấm khóa cứng
		local add = nil
		if p > 0.5 and p < 0.76 then
			add = { rp = sin(t * 80) * 1.6, rr = sin(t * 66) * 1.2 }
		end
		return sample(FINISH, p, add)
	elseif name == "C_Step" then
		return sample(STEP, p)
	elseif name == "C_Pierce" then
		return sample(PIERCE, p)
	end

	local m = ease(seg(p, 0, 0.1)) * ease(1 - seg(p, 0.9, 1))
	if name == "C_Barrage" then
		-- Loạt đấm TSB: hai nắm đấm thay nhau bật tới, thân xoắn theo từng nhát, người chúi và nảy theo nhịp
		return barragePose(t, m)
	end
	if name == "C_Freeze" then
		-- Tay phải chỉ thẳng lên trời, tay trái hạ thủ ấn, hai chân mở vững, run nhẹ vì dồn lực
		return hold({ rp = -8, rw = 0, rz = -0.22, np = -16, nw = 0, rsx = 172, rsz = 14, lsx = 40, lsz = -34, lhx = -22, lhz = -16, rhx = 22, rhz = 16 }, m, { rsz = sin(t * 9) * 2.5, rr = sin(t * 13) * 0.8 })
	end
	return nil
end

return ChronoAnimations
