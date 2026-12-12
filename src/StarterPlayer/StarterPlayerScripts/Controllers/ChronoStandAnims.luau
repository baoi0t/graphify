--!nonstrict
-- ChronoStandAnims: animation R6 khớp rời cho Hộ Thể kiểu Star Platinum (Stand_Idle + M1 combo 5 đòn)
-- Mỗi pose = bảng KÊNH số (độ / studs). Pose() đổi kênh thành Transform cho Motor6D R6 của stand.
-- Quy ước (khung Torso của stand, mặt trước = -Z):
--   tf/tu/tr = dịch cả thân tới trước / lên / sang phải (studs)   pit = chúi tới (+)   yaw = xoay sang trái (+)   rol = nghiêng sang trái (+)
--   np/ny = lệch cổ thêm (cổ tự khóa nhìn thẳng bù theo thân)   shk = biên độ rung lúc giữ đòn
--   Tay (R*/L*): f = tịnh tiến TỚI TRƯỚC, u = lên, o = RA NGOÀI (khớp rời), s = vung (0=thõng, 90=ngang, 180=thẳng lên),
--                y = xoay ngang vào trong (+), t = xoắn cổ tay
--   Chân (RL*/LL*): f/u/o như tay, s = đá tới trước (+), a = dang ngang ra ngoài

local M = {}

local rad, sin, clamp = math.rad, math.sin, math.clamp
local CF, ANG = CFrame.new, CFrame.Angles

local KEYS = {
	"tf", "tu", "tr", "pit", "yaw", "rol", "np", "ny", "shk",
	"Rf", "Ru", "Ro", "Rs", "Ry", "Rt",
	"Lf", "Lu", "Lo", "Ls", "Ly", "Lt",
	"RLf", "RLu", "RLo", "RLs", "RLa",
	"LLf", "LLu", "LLo", "LLs", "LLa",
}

-- thế sẵn sàng (gốc để các keyframe ghi đè)
local DEF = {
	tf = 0, tu = 0, tr = 0, pit = 6, yaw = 10, rol = 0, np = 0, ny = 0, shk = 0,
	Rf = 0.4, Ru = 0.15, Ro = 0, Rs = 62, Ry = 14, Rt = 0,
	Lf = 0.4, Lu = 0.15, Lo = 0, Ls = 62, Ly = 14, Lt = 0,
	RLf = 0.2, RLu = 0, RLo = 0, RLs = 18, RLa = 4,
	LLf = 0, LLu = 0, LLo = 0, LLs = -14, LLa = 6,
}

local function copy(t)
	local o = {}
	for k, v in t do
		o[k] = v
	end
	return o
end

local function smooth(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

----------------------------------------------------------------
-- Easing (tên giống Enum.PoseEasingStyle)
----------------------------------------------------------------
local EASE = {
	Linear = function(x)
		return x
	end,
	CubicIn = function(x)
		return x * x * x
	end,
	CubicOut = function(x)
		return 1 - (1 - x) ^ 3
	end,
	QuartIn = function(x)
		return x ^ 4
	end,
	QuartOut = function(x)
		return 1 - (1 - x) ^ 4
	end,
	ExpoOut = function(x)
		return if x >= 1 then 1 else 1 - 2 ^ (-10 * x)
	end,
	ExpoIn = function(x)
		return if x <= 0 then 0 else 2 ^ (10 * x - 10)
	end,
	BackOut = function(x)
		local c1 = 1.70158
		local c3 = c1 + 1
		return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
	end,
	SineInOut = function(x)
		return -(math.cos(math.pi * x) - 1) / 2
	end,
}

-- frame: t (giây), ease = kiểu easing của đoạn ĐI TỚI frame này, reset = true → về thế sẵn sàng; kênh khác ghi đè, kênh không ghi giữ nguyên frame trước
local function build(dur, list)
	local out = {}
	local cur = copy(DEF)
	for i, f in list do
		if f.reset then
			cur = copy(DEF)
		end
		for k, v in f do
			if k ~= "t" and k ~= "ease" and k ~= "reset" then
				cur[k] = v
			end
		end
		local fr = copy(cur)
		fr.t = f.t
		fr.ease = f.ease or "Linear"
		out[i] = fr
	end
	return { Dur = dur, Frames = out }
end

----------------------------------------------------------------
-- 5 đòn M1 (anticipation nhanh → impact bùng nổ → giữ 2-3 frame → thu về dứt khoát)
----------------------------------------------------------------
local ANIMS = {}

-- 1: Right Jab - thân xoay trái đẩy vai phải lao tới, tay trái giật ngược làm đối trọng, tay phải tách khớp 1.7 studs
ANIMS[1] = build(0.40, {
	{ t = 0 },
	{ t = 0.07, ease = "CubicOut", pit = 4, yaw = -20, tf = -0.35, tu = -0.1, Rs = 34, Rf = -1.0, Ru = 0.1, Ry = 2, Rt = -25, Ls = 96, Lf = 0.7, Lu = 0.35, Ly = 32, RLs = 14, LLs = -18, RLa = 8 },
	{ t = 0.14, ease = "ExpoOut", pit = 14, yaw = 34, tf = 0.9, tu = -0.05, Rs = 90, Rf = 1.7, Ru = 0.15, Ry = -6, Rt = 62, Ls = -28, Lf = -1.0, Lu = -0.15, Lo = 0.5, Ly = 0, Lt = 10, RLs = 30, RLf = 0.6, LLs = -34 },
	{ t = 0.21, shk = 1 },
	{ t = 0.40, ease = "QuartOut", reset = true },
})

-- 2: Left Hook - vặn thân từ trái sang phải, tay trái quét vòng cung rộng (tách ngang ra ngoài 2.1 studs) rồi gập vào mặt mục tiêu
ANIMS[2] = build(0.40, {
	{ t = 0 },
	{ t = 0.08, ease = "CubicOut", yaw = 24, pit = 6, rol = -4, tf = -0.3, Ls = 78, Lf = -0.5, Lo = 1.2, Ly = -84, Lu = 0.15, Lt = -20, Rs = 104, Rf = 0.2, Ru = 0.7, Ry = 26, RLs = 18, LLs = -14 },
	{ t = 0.115, Lo = 2.1, Ly = -30, Lf = 0.8, Lu = 0.25, yaw = -6 },
	{ t = 0.16, ease = "QuartOut", yaw = -46, pit = 10, rol = 3, tf = 0.7, Lo = -0.1, Ly = 66, Lf = 1.3, Ls = 94, Lu = 0.15, Lt = 40 },
	{ t = 0.23, shk = 1 },
	{ t = 0.40, ease = "QuartOut", reset = true },
})

-- 3: Heavy Uppercut - hạ trọng tâm, chân khuỵu, bật tung người, tay phải hất từ dưới lên vươn cao quá đầu
ANIMS[3] = build(0.46, {
	{ t = 0 },
	{ t = 0.10, ease = "CubicOut", tu = -0.95, pit = -12, yaw = -24, tf = -0.4, Rs = -14, Rf = 0.1, Ru = -0.9, Ry = 4, Rt = -20, Ls = 70, Lf = 0.5, Lu = 0.3, Ly = 28, RLs = 34, RLf = 0.3, RLa = 16, LLs = -32, LLa = 18 },
	{ t = 0.19, ease = "ExpoOut", tu = 0.7, pit = -16, yaw = 22, tf = 0.8, Rs = 168, Rf = 1.2, Ru = 1.9, Ry = 0, Rt = 44, Ls = -30, Lf = -0.8, Lu = -0.1, Lo = 0.5, Ly = 0, RLs = -34, RLf = -0.2, RLa = 6, LLs = 12, LLa = 10 },
	{ t = 0.27, shk = 1 },
	{ t = 0.46, ease = "QuartOut", reset = true },
})

-- 4: Crushing Mid-Kick - thân nghiêng rạp 40° sang trái, chân phải tống ngang ngực, hông tách ra ngoài ~1.9 studs, thẳng như thanh sắt
ANIMS[4] = build(0.46, {
	{ t = 0 },
	{ t = 0.12, ease = "CubicOut", yaw = 26, rol = 14, pit = 2, tf = -0.25, tu = 0.1, Rs = 30, Ry = 30, Rf = 0.2, Ls = 116, Lf = 0.8, Lu = 0.45, Ly = 36, RLa = 44, RLo = 0.3, RLu = 0.55, RLs = 24, RLf = 0.2, LLs = -6, LLa = 3, LLu = -0.1 },
	{ t = 0.20, ease = "ExpoOut", yaw = 62, rol = 40, pit = 0, tf = 0.45, tu = 0.25, Rs = 22, Ry = 20, Rf = -0.2, Ls = 130, Lf = 0.4, Ly = 20, RLa = 88, RLo = 1.9, RLu = 0.9, RLs = 6, RLf = 0.5, LLs = -4, LLa = 2, LLu = -0.2 },
	{ t = 0.29, shk = 1 },
	{ t = 0.46, ease = "QuartOut", reset = true },
})

-- 5: ORA finisher - lấy đà kéo tay phải ra sau lưng + tay trái ngắm (0-0.15s), bùng nổ lao thân gập, tay phải vươn 2.5 studs xoắn khoan (0.15-0.25s), giữ rung (0.25-0.37s), thu chậm
ANIMS[5] = build(0.50, {
	{ t = 0 },
	{ t = 0.15, ease = "CubicOut", yaw = -58, pit = -4, tf = -0.8, tu = -0.35, Rs = -72, Rf = -1.5, Ru = 0.5, Ro = 0.4, Ry = -10, Rt = -30, Ls = 92, Lf = 1.0, Lu = 0.4, Lo = -0.2, Ly = 2, RLs = 26, LLs = -28, RLa = 10, LLa = 12 },
	{ t = 0.25, ease = "ExpoOut", yaw = 32, pit = 26, tf = 1.5, tu = -0.2, Rs = 92, Rf = 2.5, Ru = 0.2, Ro = 0, Ry = -4, Rt = 84, Ls = -40, Lf = -1.1, Lu = -0.2, Lo = 0.7, Ly = 0, RLs = 42, RLf = 0.9, LLs = -40, LLa = 14 },
	{ t = 0.37, shk = 1.4 },
	{ t = 0.50, ease = "SineInOut", reset = true },
})

-- thời lượng từng đòn (giây) + thời điểm va chạm (để server đặt HitDelay khớp)
M.Dur = { ANIMS[1].Dur, ANIMS[2].Dur, ANIMS[3].Dur, ANIMS[4].Dur, ANIMS[5].Dur }
M.Impact = { 0.14, 0.16, 0.19, 0.20, 0.25 }

----------------------------------------------------------------
-- Stand_Idle: lơ lửng, khoanh tay, thân ngả sau chữ S, chân bất đối xứng; thở chu kỳ 2.0s
----------------------------------------------------------------
function M.Idle(now)
	local b = sin(now * math.pi) -- 2.0s / chu kỳ
	local b2 = sin(now * math.pi - 0.9) -- tay/chân trễ pha so với thân
	local sw = sin(now * 1.3)
	return {
		tf = 0, tu = 0, tr = 0, pit = -9 + b * 0.8, yaw = 20, rol = 6, np = 10, ny = 0, shk = 0,
		Rf = 1.0, Ru = 0.35 + b2 * 0.06, Ro = -0.1, Rs = 86, Ry = 70, Rt = -14,
		Lf = 0.7, Lu = -0.2 + b2 * 0.06, Lo = -0.1, Ls = 82, Ly = 64, Lt = 12,
		RLf = 0.3, RLu = 0.5 + b * 0.06, RLo = 0.1, RLs = 38 + sw * 3, RLa = 5,
		LLf = -0.3, LLu = -0.15, LLo = 0, LLs = -22 + sw * 3, LLa = 8,
	}
end

----------------------------------------------------------------
local function sampleFrames(a, t)
	local fr = a.Frames
	if t <= 0 then
		return copy(fr[1])
	end
	for i = 2, #fr do
		if t <= fr[i].t then
			local p, n = fr[i - 1], fr[i]
			local k = clamp((t - p.t) / math.max(n.t - p.t, 1e-4), 0, 1)
			k = (EASE[n.ease] or EASE.Linear)(k)
			local v = {}
			for _, key in KEYS do
				v[key] = p[key] + (n[key] - p[key]) * k
			end
			return v
		end
	end
	return copy(fr[#fr])
end

local function mix(a, b, w)
	local v = {}
	for _, key in KEYS do
		v[key] = a[key] + (b[key] - a[key]) * w
	end
	return v
end

local BLEND_IN = 0.05 -- trộn từ pose trước vào đòn mới
local BLEND_OUT = 0.09 -- trộn về idle ở cuối đòn

-- step: 1..5 hoặc nil; since: giây từ lúc tung đòn; from: kênh pose ngay trước đòn (để trộn mượt)
-- trả về (kênh, đang đánh)
function M.Compute(step, since, now, from)
	local idle = M.Idle(now)
	local a = step and ANIMS[step]
	if not a or since >= a.Dur then
		return idle, false
	end
	local v = sampleFrames(a, since)
	if from and since < BLEND_IN then
		v = mix(from, v, smooth(since / BLEND_IN))
	end
	if since > a.Dur - BLEND_OUT then
		v = mix(v, idle, smooth((since - (a.Dur - BLEND_OUT)) / BLEND_OUT))
	end
	return v, true
end

----------------------------------------------------------------
-- Kênh → Transform Motor6D của stand R6
-- Trục joint vai/hông: X = tới trước (phải) / lùi (trái), Y = lên, Z = ra ngoài (cả hai bên)
----------------------------------------------------------------
local function arm(s, f, u, o, sw, yi, tw, jit)
	return CF(s * (f + jit), u, o) * ANG(0, rad(s * yi), 0) * ANG(0, 0, rad(s * sw)) * ANG(0, rad(s * tw), 0)
end

local function leg(s, f, u, o, sw, ab)
	return CF(s * f, u, o) * ANG(-rad(ab), 0, 0) * ANG(0, 0, rad(s * sw))
end

function M.Pose(v, S, now)
	local shk = v.shk
	local pit = v.pit + shk * 1.4 * sin(now * 83)
	local rol = v.rol + shk * 1.1 * sin(now * 67)
	local jit = shk * 0.06 * sin(now * 91)
	-- thân xoay quanh gốc hông: yaw ngoài cùng → chúi → nghiêng
	local root = CF(v.tr, v.tu, -v.tf) * CF(0, -0.9 * S, 0) * ANG(0, rad(v.yaw), 0) * ANG(-rad(pit), 0, 0) * ANG(0, 0, rad(rol)) * CF(0, 0.9 * S, 0)
	-- cổ khóa ánh nhìn thẳng về mục tiêu: bù ngược độ chúi và độ xoay của thân
	local npT = v.np + pit * 0.9
	local nyT = v.ny - v.yaw * 0.85
	return {
		Root = root,
		Neck = ANG(0, 0, rad(nyT)) * ANG(-rad(npT), 0, 0),
		RS = arm(1, v.Rf, v.Ru, v.Ro, v.Rs, v.Ry, v.Rt, jit),
		LS = arm(-1, v.Lf, v.Lu, v.Lo, v.Ls, v.Ly, v.Lt, -jit),
		RH = leg(1, v.RLf, v.RLu, v.RLo, v.RLs, v.RLa),
		LH = leg(-1, v.LLf, v.LLu, v.LLo, v.LLs, v.LLa),
	}
end

return M
