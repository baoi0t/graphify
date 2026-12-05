--!nonstrict
-- OmniConfig: Người Hóa Thân Prism + 10 alien nguyên bản (thiết kế riêng, không dựa trên IP có bản quyền)

local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Decor: P=bộ phận, Sh=hình dạng, S=kích thước, O=độ lệch, R=xoay (độ), C=màu ("B"/"D"/"A"/"G" hoặc Color3), M=vật liệu, N=neon
local function D(part, shape, sx, sy, sz, ox, oy, oz, color, material, neon, rx, ry, rz)
	return {
		P = part,
		Sh = shape,
		S = V(sx, sy, sz),
		O = V(ox, oy, oz),
		R = V(rx or 0, ry or 0, rz or 0),
		C = color,
		M = material,
		N = neon == true,
	}
end

local function join(...)
	local out = {}
	for _, list in { ... } do
		for _, d in list do
			table.insert(out, d)
		end
	end
	return out
end

local function eyes(color, z, spread, y, w, h)
	spread = spread or 0.27
	y = y or 0.08
	w = w or 0.26
	h = h or 0.12
	return {
		D("Head", "Block", w, h, 0.1, -spread, y, z, color, nil, true),
		D("Head", "Block", w, h, 0.1, spread, y, z, color, nil, true),
	}
end

local function wrists(color, y, mat, neon, thick)
	y = y or -0.7
	thick = thick or 0.45
	return {
		D("Left Arm", "Block", 1.12, thick, 1.12, 0, y, 0, color, mat, neon),
		D("Right Arm", "Block", 1.12, thick, 1.12, 0, y, 0, color, mat, neon),
	}
end

local function ankles(color, y, mat, neon, thick)
	y = y or -0.6
	thick = thick or 0.35
	return {
		D("Left Leg", "Block", 1.12, thick, 1.12, 0, y, 0, color, mat, neon),
		D("Right Leg", "Block", 1.12, thick, 1.12, 0, y, 0, color, mat, neon),
	}
end

local function chestDisc(color, diameter, ox, oy)
	return { D("Torso", "Cyl", 0.14, diameter, diameter, ox or 0, oy or 0.3, -0.52, color, nil, true, 0, 90, 0) }
end

local function pads(color, size, mat, tilt, neon, y)
	y = y or 1.05
	return {
		D("Torso", "Block", size, size * 0.9, size, -1.15, y, 0, color, mat, neon, 0, 0, tilt),
		D("Torso", "Block", size, size * 0.9, size, 1.15, y, 0, color, mat, neon, 0, 0, -tilt),
	}
end

local function H(name, dmg, ad, cd, sx, sy, sz, fo, kb, ku, stun, fin)
	return {
		Name = name,
		Damage = dmg,
		AdRatio = ad,
		Cooldown = cd,
		HitboxSize = V(sx, sy, sz),
		ForwardOffset = fo,
		KnockbackForce = kb,
		KnockUpForce = ku,
		Hitstun = stun,
		IsFinisher = fin == true,
	}
end

local function S(key, name, sub, kind, cd, dmg, ad, ap, hp, color, lock, params)
	return {
		Key = key,
		Name = name,
		Subtitle = sub,
		Kind = kind,
		Cooldown = cd,
		Damage = dmg,
		AdRatio = ad,
		ApRatio = ap,
		HpRatio = hp,
		Color = color,
		Lock = lock,
		P = params,
	}
end

local function Dsh(name, cd, speed, dur, iframe)
	return { Name = name, Cooldown = cd, Speed = speed, Duration = dur, IFrameDuration = iframe }
end

local OmniConfig = {
	ClassId = "Omni",
	ClassName = "Người Hóa Thân Prism",
	FormDuration = 60,
	RechargeTime = 10,
	SwitchCooldown = 1.5,
	ComboResetTime = 1.25,

	Passive = {
		Name = "Thích Nghi Prism",
		Desc = "Khi biến hình sang dạng Alien mới, hồi ngay 12% Máu tối đa và nhận 15% Tốc độ di chuyển trong 3s.",
	},

	-- Dạng người (chưa biến hình)
	BaseForm = {
		Name = "Thợ Săn Prism",
		MaxHealth = 130,
		AD = 14,
		AP = 0,
		WalkSpeed = 18,
		JumpPower = 50,
		Haste = 0,
		Crit = 0.05,
		AnimSet = "Fist",
		Color = C(70, 255, 150),
		Combo = {
			H("Đấm Thẳng", 9, 0.7, 0.28, 5.5, 5.5, 6, 3.2, 12, 0, 0.26, false),
			H("Móc Phải", 10, 0.75, 0.28, 5.5, 5.5, 6, 3.3, 14, 0, 0.28, false),
			H("Đá Quét", 14, 0.95, 0.5, 6.2, 5.5, 6.5, 3.6, 38, 12, 0.45, true),
		},
		Dash = Dsh("Lướt Nhanh", 1.6, 64, 0.22, 0.26),
	},

	Human = {
		IsHuman = true,
		Skin = C(236, 190, 160),
		Skin2 = C(34, 44, 40),
		LegColor = C(40, 40, 52),
		Accent = C(70, 255, 150),
		Glow = C(180, 255, 210),
		Decor = {
			D("Head", "Block", 1.34, 0.4, 1.34, 0, 0.55, 0.05, C(38, 26, 20), "SmoothPlastic"),
			D("Head", "Block", 1.34, 0.8, 0.3, 0, 0.25, 0.62, C(38, 26, 20), "SmoothPlastic"),
			-- Khăn bó trán + 2 dải đuôi khăn & đuôi tóc buộc sau đầu
			D("Head", "Block", 1.36, 0.22, 1.36, 0, 0.32, 0, "A", "Fabric", false),
			D("Head", "Block", 0.16, 0.8, 0.08, -0.2, 0.05, 0.72, "A", "Fabric", false, 22, 0, -14),
			D("Head", "Block", 0.16, 0.9, 0.08, 0.2, 0.0, 0.74, "A", "Fabric", false, 26, 0, 14),
			D("Head", "Block", 0.36, 0.75, 0.28, 0, 0.15, 0.8, C(38, 26, 20), "SmoothPlastic", false, 18, 0, 0),
			D("Torso", "Block", 0.18, 2.0, 0.12, -0.55, 0, -0.5, "A", nil, true),
			D("Torso", "Block", 0.18, 2.0, 0.12, 0.55, 0, -0.5, "A", nil, true),
			D("Torso", "Block", 2.05, 0.22, 1.05, 0, -0.9, 0, C(20, 20, 24), "Metal"),
			D("Left Arm", "Cyl", 0.45, 1.2, 1.2, 0, -0.55, 0, C(90, 95, 105), "Metal", false, 0, 0, 90),
			D("Left Arm", "Block", 0.14, 0.66, 0.66, -0.62, -0.55, 0, "A", nil, true),
			D("Left Arm", "Ball", 0.3, 0.3, 0.3, -0.7, -0.55, 0, "G", nil, true),
			D("Left Leg", "Block", 1.06, 0.55, 1.1, 0, -0.72, -0.04, C(25, 25, 30), "SmoothPlastic"),
			D("Right Leg", "Block", 1.06, 0.55, 1.1, 0, -0.72, -0.04, C(25, 25, 30), "SmoothPlastic"),
		},
	},

	Aliens = {},
}

local A = OmniConfig.Aliens

-- 1. PYROVEX: Hỏa nhân dung nham
A[1] = {
	Id = "Pyrovex", Index = 1, Name = "Pyrovex", Title = "Hỏa Nhân Dung Nham", Element = "Lửa",
	Desc = "Cận chiến bùng nổ, chiêu thức thiêu đốt diện rộng.",
	Style = "Standard", AnimSet = "Fist", DotStatus = "Burn",
	Color = C(255, 120, 40), Skin = C(46, 32, 30), Skin2 = C(32, 22, 22), Accent = C(255, 110, 30), Glow = C(255, 205, 80),
	Material = Enum.Material.Slate, HeadShape = "Block", HeadSize = 1.35,
	MaxHealth = 170, AD = 18, AP = 10, WalkSpeed = 17, JumpPower = 50, Haste = 0, Crit = 0.05, KnockResist = 0.1,
	Aura = { Color = C(255, 150, 40), Color2 = C(255, 60, 20), Rate = 26, Texture = "fire", Size = 1.4, Speed = 3, Life = 0.8 },
	Decor = join(
		eyes("G", -0.68),
		{
			D("Head", "Block", 0.3, 1.1, 0.3, 0, 1.0, 0.05, "A", nil, true, -8, 0, 0),
			D("Head", "Block", 0.24, 0.8, 0.24, -0.4, 0.9, 0.05, "G", nil, true, 0, 0, 24),
			D("Head", "Block", 0.24, 0.8, 0.24, 0.4, 0.9, 0.05, "G", nil, true, 0, 0, -24),
			D("Head", "Block", 1.45, 0.18, 1.45, 0, 0.36, 0, "D", Enum.Material.Slate),
			D("Torso", "Block", 0.35, 1.6, 0.14, -0.6, 0.1, -0.52, "A", nil, true, 0, 0, 12),
			D("Torso", "Block", 0.35, 1.6, 0.14, 0.6, 0.1, -0.52, "A", nil, true, 0, 0, -12),
			D("Torso", "Block", 2.15, 0.28, 1.15, 0, -0.92, 0, "A", nil, true),
			D("Torso", "Block", 0.55, 1.2, 0.15, 0, 0.3, 0.52, "G", nil, true),
			D("Left Arm", "Block", 0.45, 0.9, 0.14, 0, 0.15, -0.52, "G", nil, true),
			D("Right Arm", "Block", 0.45, 0.9, 0.14, 0, 0.15, -0.52, "G", nil, true),
		},
		chestDisc("G", 0.85, 0, 0.35),
		pads("D", 0.95, Enum.Material.Slate, 18),
		wrists("A", -0.7, nil, true),
		ankles("A", -0.6, nil, true)
	),
	Combo = {
		H("Quyền Dung Nham", 10, 0.75, 0.28, 5.5, 5.5, 6, 3.2, 14, 0, 0.28, false),
		H("Móc Lửa", 12, 0.85, 0.28, 5.5, 5.5, 6, 3.4, 16, 0, 0.30, false),
		H("Cước Hỏa Xà", 14, 0.95, 0.34, 6.2, 5.5, 6.5, 3.6, 20, 10, 0.34, false),
		H("Bạo Hỏa Quyền", 22, 1.3, 0.65, 7, 6, 7.5, 4.0, 58, 22, 0.55, true),
	},
	Dash = Dsh("Lướt Lửa", 1.6, 66, 0.22, 0.28),
	Skills = {
		Q = S("Q", "Hỏa Cầu Liên Hoàn", "3 cầu lửa nổ, thiêu đốt 3s", "Projectile", 5.0, 14, 0.45, 0.35, 0, C(255, 130, 45), 0.45, {
			Count = 3, Spread = 14, Speed = 72, Range = 62, Radius = 1.8, Explode = 6, Size = 2.2, Shape = "Ball",
			Knock = 22, KnockUp = 10, Stun = 0.3, Dot = { Dps = 7, Duration = 3, ApRatio = 0.05 },
		}),
		E = S("E", "Phun Lửa Long Diễm", "Phun lửa hình quạt 1.3s", "Cone", 7.5, 7, 0.2, 0.22, 0, C(255, 170, 50), 1.5, {
			Range = 22, HalfAngle = 30, Ticks = 9, Duration = 1.3, Windup = 0.1, TickKnock = 3, Knock = 26, KnockUp = 14,
			Dot = { Dps = 6, Duration = 2.5 },
		}),
		R = S("R", "Lướt Hỏa Tiễn", "Lao xuyên 30 studs, để lại vệt lửa", "Dash", 10, 34, 0.8, 0.5, 0, C(255, 95, 50), 0.4, {
			Distance = 30, Duration = 0.28, Width = 7, Knock = 34, KnockUp = 14, Stun = 0.5,
			Trail = { Radius = 3.8, Duration = 3, Tick = 0.5, Damage = 5, ApRatio = 0.08 }, Dot = { Dps = 6, Duration = 2 },
		}),
		F = S("F", "Núi Lửa Thức Tỉnh", "Nova dung nham + vùng lửa 5s + cường hóa (Cần: 3 đòn đánh / 2 chiêu Lửa)", "Nova", 30, 75, 1.2, 1.3, 0, C(255, 215, 90), 0.8, {
			UltReq = "Tích đủ 3 đòn đánh trúng hoặc dùng 2 chiêu Lửa",
			Radius = 24, Delay = 0.5, Knock = 72, KnockUp = 36, Stun = 0.9,
			Zone = { Radius = 18, Duration = 5, Tick = 0.5, Damage = 9, ApRatio = 0.1 },
			Buff = { Duration = 6, AD = 10, AP = 14, Speed = 4 }, Dot = { Dps = 8, Duration = 3 },
		}),
	},
}

-- 2. BOULDERON: Cự nhân đá
A[2] = {
	Id = "Boulderon", Index = 2, Name = "Boulderon", Title = "Cự Nhân Đá Cổ", Element = "Đá",
	Desc = "Trâu bò, sát thương nặng, khống chế bằng địa chấn.",
	Style = "Heavy", AnimSet = "Heavy", DotStatus = "Burn",
	Color = C(214, 150, 60), Skin = C(122, 108, 92), Skin2 = C(92, 84, 76), Accent = C(214, 150, 60), Glow = C(255, 215, 120),
	Material = Enum.Material.Granite, HeadShape = "Block", HeadSize = 1.55,
	MaxHealth = 260, AD = 22, AP = 0, WalkSpeed = 14, JumpPower = 45, Haste = 0, Crit = 0.03, KnockResist = 0.5,
	Aura = { Color = C(200, 170, 120), Color2 = C(120, 100, 80), Rate = 10, Texture = "smoke", Size = 1.6, Speed = 1.5, Life = 1.0 },
	Decor = join(
		eyes("G", -0.79, 0.3, 0.1, 0.3, 0.14),
		{
			D("Head", "Block", 1.7, 0.3, 0.4, 0, 0.28, -0.7, "D", Enum.Material.Granite),
			D("Head", "Block", 0.4, 0.55, 0.4, -0.6, 0.85, 0, "D", Enum.Material.Granite, false, 0, 0, 15),
			D("Head", "Block", 0.4, 0.55, 0.4, 0.6, 0.85, 0, "D", Enum.Material.Granite, false, 0, 0, -15),
			D("Head", "Block", 0.5, 0.7, 0.5, 0, 0.98, 0.1, "B", Enum.Material.Granite),
			D("Torso", "Block", 1.7, 1.5, 0.3, 0, 0.2, -0.6, "D", Enum.Material.Granite),
			D("Torso", "Block", 0.5, 0.5, 0.15, 0, 0.4, -0.78, "G", nil, true, 0, 0, 45),
			D("Torso", "Ball", 1.5, 1.5, 1.5, -1.3, 1.05, 0, "D", Enum.Material.Granite),
			D("Torso", "Ball", 1.5, 1.5, 1.5, 1.3, 1.05, 0, "D", Enum.Material.Granite),
			D("Left Arm", "Block", 1.45, 1.1, 1.45, 0, -0.85, 0, "D", Enum.Material.Granite),
			D("Right Arm", "Block", 1.45, 1.1, 1.45, 0, -0.85, 0, "D", Enum.Material.Granite),
			D("Torso", "Block", 0.35, 1.2, 0.35, -0.55, 0.8, 0.7, "A", nil, true, 20, 0, -10),
			D("Torso", "Block", 0.35, 1.5, 0.35, 0, 0.9, 0.75, "A", nil, true, 20, 0, 0),
			D("Torso", "Block", 0.35, 1.2, 0.35, 0.55, 0.8, 0.7, "A", nil, true, 20, 0, 10),
			D("Torso", "Block", 2.2, 0.4, 1.2, 0, -0.9, 0, "A", Enum.Material.Metal),
			D("Left Leg", "Block", 1.25, 0.6, 1.25, 0, 0.1, -0.1, "D", Enum.Material.Granite),
			D("Right Leg", "Block", 1.25, 0.6, 1.25, 0, 0.1, -0.1, "D", Enum.Material.Granite),
		}
	),
	Combo = {
		H("Búa Tạ Đá", 14, 0.9, 0.42, 7, 6, 6.5, 3.6, 24, 0, 0.38, false),
		H("Quét Đá", 16, 1.0, 0.42, 7.2, 6, 6.5, 3.6, 26, 0, 0.38, false),
		H("Nện Địa", 20, 1.1, 0.5, 7.2, 6, 7, 3.8, 22, 14, 0.42, false),
		H("Chấn Động Sơn Hà", 32, 1.5, 0.85, 8, 6.5, 8, 4.2, 70, 26, 0.7, true),
	},
	Dash = Dsh("Lao Giáp", 2.2, 52, 0.26, 0.3),
	Skills = {
		Q = S("Q", "Ném Tảng Đá", "Ném tảng đá nổ, choáng 0.9s", "Projectile", 6.0, 30, 0.9, 0, 0, C(210, 160, 80), 0.6, {
			Count = 1, Speed = 52, Range = 55, Radius = 2.4, Explode = 8, Size = 3.4, Shape = "Rock", Knock = 44, KnockUp = 26, Stun = 0.9, Windup = 0.25,
		}),
		E = S("E", "Sóng Địa Chấn", "Sóng đá xuyên mục tiêu, hất tung", "Projectile", 8.0, 26, 0.8, 0, 0, C(190, 140, 70), 0.6, {
			Count = 1, Speed = 46, Range = 40, Radius = 4.0, Size = 4.0, Shape = "Wave", Ground = true, Pierce = true, Knock = 18, KnockUp = 46, Stun = 0.6, Windup = 0.2,
		}),
		R = S("R", "Giáp Đá Kiên Cố", "-55% sát thương nhận 7s, kháng đẩy", "Buff", 13, 20, 0.5, 0, 0, C(235, 190, 90), 0.6, {
			Duration = 7, DamageReduction = 0.55, KnockResist = 0.9, AD = 10,
			Nova = { Radius = 10, Knock = 34, KnockUp = 14, Stun = 0.4 },
		}),
		F = S("F", "Đại Địa Chấn", "Nhảy dập đất, AoE rộng, choáng 1.5s (Cần: chịu đòn hoặc 3 đòn M1)", "Slam", 32, 88, 1.35, 0, 0.16, C(255, 205, 100), 0.9, {
			UltReq = "Chịu sát thương hoặc tích đủ 3 đòn M1",
			Dist = 14, Radius = 24, Knock = 64, KnockUp = 40, Stun = 1.2, Rings = 3,
		}),
	},
}

-- 3. VOLTARIS: Sinh vật điện
A[3] = {
	Id = "Voltaris", Index = 3, Name = "Voltaris", Title = "Thể Điện Cao Thế", Element = "Điện",
	Desc = "Nhanh, sét lan truyền, choáng diện rộng.",
	Style = "Agile", AnimSet = "Fluid", DotStatus = "Shock",
	Color = C(255, 235, 70), Skin = C(34, 42, 96), Skin2 = C(22, 26, 64), Accent = C(255, 235, 60), Glow = C(120, 230, 255),
	Material = Enum.Material.Metal, HeadShape = "Block", HeadSize = 1.2,
	MaxHealth = 135, AD = 16, AP = 20, WalkSpeed = 21, JumpPower = 55, Haste = 8, Crit = 0.06, KnockResist = 0,
	Aura = { Color = C(255, 240, 90), Color2 = C(120, 230, 255), Rate = 40, Texture = "sparkle", Size = 0.45, Speed = 6, Life = 0.35 },
	Decor = join(
		eyes("G", -0.62, 0.25, 0.05, 0.3, 0.1),
		{
			D("Head", "Block", 0.1, 1.1, 0.1, -0.35, 0.95, 0, "A", nil, true, 0, 0, 12),
			D("Head", "Block", 0.1, 1.1, 0.1, 0.35, 0.95, 0, "A", nil, true, 0, 0, -12),
			D("Head", "Ball", 0.3, 0.3, 0.3, -0.5, 1.5, 0, "G", nil, true),
			D("Head", "Ball", 0.3, 0.3, 0.3, 0.5, 1.5, 0, "G", nil, true),
			D("Torso", "Block", 0.28, 0.9, 0.12, 0.2, 0.6, -0.52, "A", nil, true, 0, 0, 25),
			D("Torso", "Block", 0.9, 0.24, 0.12, 0, 0.15, -0.52, "A", nil, true),
			D("Torso", "Block", 0.28, 0.9, 0.12, -0.2, -0.35, -0.52, "A", nil, true, 0, 0, 25),
			D("Left Arm", "Cyl", 0.3, 1.15, 1.15, 0, 0.55, 0, "A", nil, true, 0, 0, 90),
			D("Left Arm", "Cyl", 0.3, 1.15, 1.15, 0, -0.1, 0, "A", nil, true, 0, 0, 90),
			D("Right Arm", "Cyl", 0.3, 1.15, 1.15, 0, 0.55, 0, "A", nil, true, 0, 0, 90),
			D("Right Arm", "Cyl", 0.3, 1.15, 1.15, 0, -0.1, 0, "A", nil, true, 0, 0, 90),
			D("Torso", "Ball", 0.6, 0.6, 0.6, -1.2, 1.1, 0, "G", nil, true),
			D("Torso", "Ball", 0.6, 0.6, 0.6, 1.2, 1.1, 0, "G", nil, true),
			D("Torso", "Block", 1.2, 1.2, 0.3, 0, 0.3, 0.6, "D", Enum.Material.Metal),
			D("Torso", "Block", 0.9, 0.15, 0.1, 0, 0.3, 0.78, "G", nil, true),
		},
		ankles("A", -0.6, nil, true, 0.2)
	),
	Combo = {
		H("Xung Điện", 8, 0.7, 0.22, 5.2, 5.5, 6, 3.2, 10, 0, 0.2, false),
		H("Roi Sét", 9, 0.75, 0.22, 5.4, 5.5, 6.2, 3.3, 12, 0, 0.22, false),
		H("Cước Chớp", 11, 0.85, 0.26, 6, 5.5, 6.4, 3.5, 16, 8, 0.26, false),
		H("Bạo Điện Trảm", 18, 1.2, 0.5, 6.8, 6, 7, 3.9, 46, 20, 0.5, true),
	},
	Dash = Dsh("Chớp Bước", 1.2, 80, 0.2, 0.25),
	Skills = {
		Q = S("Q", "Sét Chuyền", "Tia sét nảy qua 5 mục tiêu", "Chain", 5.0, 20, 0.35, 0.55, 0, C(255, 240, 90), 0.4, {
			Range = 26, Jumps = 5, JumpRange = 16, Falloff = 0.88, Stun = 0.35, Knock = 6,
		}),
		E = S("E", "Bước Sét", "Lao như chớp 34 studs, choáng 0.6s", "Dash", 6.5, 26, 0.6, 0.5, 0, C(150, 235, 255), 0.35, {
			Distance = 34, Duration = 0.16, Width = 6, Knock = 20, KnockUp = 10, Stun = 0.6,
		}),
		R = S("R", "Lồng Điện Cao Thế", "Nova điện, choáng 1s + vùng sét 3s", "Nova", 11, 34, 0.5, 0.8, 0, C(255, 230, 80), 0.5, {
			Radius = 17, Delay = 0.25, Knock = 30, KnockUp = 12, Stun = 1.0,
			Zone = { Radius = 17, Duration = 3, Tick = 0.5, Damage = 6, ApRatio = 0.15 },
		}),
		F = S("F", "Thiên Lôi Giáng", "12 tia sét giáng xuống + tăng tốc (Cần: 4 đòn đánh / chiêu Điện)", "Storm", 30, 36, 0.55, 0.75, 0, C(190, 245, 255), 0.7, {
			UltReq = "Tích đủ 4 đòn đánh hoặc chiêu Điện để nạp quá tải",
			CenterSelf = true, Radius = 26, Count = 12, Duration = 2.4, StrikeRadius = 6, StrikeDelay = 0.35, Stun = 0.4, Knock = 22, KnockUp = 18,
			Buff = { Duration = 6, Speed = 6 },
		}),
	},
}

-- 4. GLACIUS: Thể băng
A[4] = {
	Id = "Glacius", Index = 4, Name = "Glacius", Title = "Hàn Băng Vĩnh Cửu", Element = "Băng",
	Desc = "Làm chậm, đóng băng, kiểm soát chiến trường.",
	Style = "Standard", AnimSet = "Palm", DotStatus = "Freeze",
	Color = C(110, 210, 255), Skin = C(176, 226, 250), Skin2 = C(110, 170, 215), Accent = C(90, 200, 255), Glow = C(235, 250, 255),
	Material = Enum.Material.Ice, HeadShape = "Ball", HeadSize = 1.35,
	MaxHealth = 165, AD = 16, AP = 24, WalkSpeed = 17, JumpPower = 50, Haste = 0, Crit = 0.05, KnockResist = 0.1,
	Aura = { Color = C(235, 250, 255), Color2 = C(130, 210, 255), Rate = 22, Texture = "sparkle", Size = 0.4, Speed = 2, Life = 1.2, Accel = Vector3.new(0, -2, 0) },
	Decor = join(
		eyes("A", -0.62, 0.25, 0.05),
		{
			D("Head", "Block", 0.28, 1.0, 0.28, 0, 0.95, 0, "G", Enum.Material.Ice),
			D("Head", "Block", 0.26, 0.8, 0.26, -0.36, 0.88, 0, "G", Enum.Material.Ice, false, 0, 0, 24),
			D("Head", "Block", 0.26, 0.8, 0.26, 0.36, 0.88, 0, "G", Enum.Material.Ice, false, 0, 0, -24),
			D("Head", "Block", 0.26, 0.7, 0.26, 0, 0.85, 0.35, "G", Enum.Material.Ice, false, 28, 0, 0),
			D("Torso", "Block", 0.45, 1.3, 0.45, -1.2, 1.25, 0, "A", Enum.Material.Ice, false, 0, 0, 28),
			D("Torso", "Block", 0.45, 1.3, 0.45, 1.2, 1.25, 0, "A", Enum.Material.Ice, false, 0, 0, -28),
			D("Torso", "Block", 0.6, 0.6, 0.15, 0, 0.35, -0.53, "G", nil, true, 0, 0, 45),
			D("Torso", "Block", 0.3, 1.8, 0.2, -0.6, 0, 0.6, "A", Enum.Material.Ice, false, 8, 0, 6),
			D("Torso", "Block", 0.3, 2.2, 0.2, 0, 0, 0.65, "A", Enum.Material.Ice, false, 8, 0, 0),
			D("Torso", "Block", 0.3, 1.8, 0.2, 0.6, 0, 0.6, "A", Enum.Material.Ice, false, 8, 0, -6),
			D("Left Arm", "Block", 0.25, 0.9, 0.25, -0.62, -0.5, 0, "G", Enum.Material.Ice, false, 0, 0, 20),
			D("Right Arm", "Block", 0.25, 0.9, 0.25, 0.62, -0.5, 0, "G", Enum.Material.Ice, false, 0, 0, -20),
		},
		ankles("G", -0.65, Enum.Material.Ice, false, 0.4)
	),
	Combo = {
		H("Chưởng Băng", 9, 0.7, 0.28, 5.5, 5.5, 6.4, 3.9, 12, 0, 0.28, false),
		H("Chưởng Tuyết", 11, 0.75, 0.28, 5.5, 5.5, 6.4, 4.0, 14, 0, 0.3, false),
		H("Lưỡi Băng", 13, 0.85, 0.34, 6.2, 5.5, 6.6, 4.1, 18, 8, 0.34, false),
		H("Băng Chấn", 20, 1.2, 0.6, 7, 6, 7.4, 4.4, 48, 20, 0.55, true),
	},
	Dash = Dsh("Trượt Băng", 1.5, 70, 0.22, 0.26),
	Skills = {
		Q = S("Q", "Mưa Băng Tiễn", "5 mũi băng, làm chậm 35%", "Projectile", 4.5, 11, 0.3, 0.35, 0, C(150, 225, 255), 0.4, {
			Count = 5, Spread = 30, Speed = 82, Range = 55, Radius = 1.2, Explode = 3, Size = 1.2, Shape = "Shard", Knock = 8, KnockUp = 4,
			Slow = { Amount = 0.35, Duration = 2.5 },
		}),
		E = S("E", "Hơi Thở Cực Hàn", "Phun khí lạnh, đóng băng cuối", "Cone", 8.0, 8, 0.15, 0.3, 0, C(190, 240, 255), 1.0, {
			Range = 20, HalfAngle = 35, Ticks = 6, Duration = 0.9, Windup = 0.1, TickKnock = 2, Knock = 14, KnockUp = 10, FinalStun = 0.8,
			Slow = { Amount = 0.6, Duration = 3 },
		}),
		R = S("R", "Trượt Băng Xuyên", "Lao 28 studs để lại vệt băng", "Dash", 10, 30, 0.7, 0.55, 0, C(120, 215, 255), 0.4, {
			Distance = 28, Duration = 0.26, Width = 7, Knock = 24, KnockUp = 10,
			Slow = { Amount = 0.5, Duration = 3 },
			Trail = { Radius = 3.5, Duration = 4, Tick = 0.5, Damage = 4, ApRatio = 0.06, Slow = 0.5 },
		}),
		F = S("F", "Bão Tuyết Vĩnh Cửu", "Bão tuyết 6s làm chậm 55% (Cần: mục tiêu bị Làm Chậm hoặc 3 đòn M1)", "Zone", 32, 52, 0.75, 1.1, 0, C(235, 252, 255), 0.7, {
			UltReq = "Mục tiêu đang bị Làm Chậm/Đóng Băng hoặc tích 3 đòn M1",
			Distance = 16, Windup = 0.3,
			Zone = { Radius = 17, Duration = 6, Tick = 0.5, Damage = 14, AdRatio = 0.1, ApRatio = 0.3, Slow = 0.55 },
			Blast = { Radius = 17, Stun = 0.9, Knock = 30, KnockUp = 18 },
		}),
	},
}

-- 5. ZEPHYRON: Thể gió
A[5] = {
	Id = "Zephyron", Index = 5, Name = "Zephyron", Title = "Linh Phong Tốc Độ", Element = "Gió",
	Desc = "Cực nhanh, cuốn và hất tung mục tiêu.",
	Style = "Agile", AnimSet = "Fluid", DotStatus = "Slow",
	Color = C(120, 240, 190), Skin = C(210, 240, 225), Skin2 = C(120, 190, 160), Accent = C(110, 230, 180), Glow = C(255, 255, 255),
	Material = Enum.Material.SmoothPlastic, HeadShape = "Ball", HeadSize = 1.25,
	MaxHealth = 125, AD = 20, AP = 10, WalkSpeed = 24, JumpPower = 60, Haste = 10, Crit = 0.08, KnockResist = 0,
	Aura = { Color = C(255, 255, 255), Color2 = C(160, 245, 210), Rate = 16, Texture = "smoke", Size = 1.2, Speed = 4, Life = 0.6 },
	Decor = join(
		eyes("A", -0.58, 0.24, 0.06),
		{
			D("Head", "Block", 0.18, 0.18, 1.1, -0.25, 0.55, 0.55, "A", nil, true, -10, 0, 0),
			D("Head", "Block", 0.18, 0.18, 1.1, 0.25, 0.55, 0.55, "A", nil, true, -10, 0, 0),
			D("Head", "Block", 0.12, 0.6, 0.5, -0.68, 0.1, 0.1, "G", nil, true, 0, 0, 20),
			D("Head", "Block", 0.12, 0.6, 0.5, 0.68, 0.1, 0.1, "G", nil, true, 0, 0, -20),
			D("Torso", "Block", 0.15, 1.5, 1.0, -0.9, 0.5, 0.65, "A", nil, true, 0, -25, 20),
			D("Torso", "Block", 0.15, 1.5, 1.0, 0.9, 0.5, 0.65, "A", nil, true, 0, 25, -20),
			D("Torso", "Block", 0.12, 1.0, 0.7, -0.7, -0.4, 0.6, "G", nil, true, 0, -20, 12),
			D("Torso", "Block", 0.12, 1.0, 0.7, 0.7, -0.4, 0.6, "G", nil, true, 0, 20, -12),
			D("Left Leg", "Block", 0.12, 0.7, 0.5, -0.58, -0.6, 0.1, "A", nil, true, 0, 0, 15),
			D("Right Leg", "Block", 0.12, 0.7, 0.5, 0.58, -0.6, 0.1, "A", nil, true, 0, 0, -15),
		},
		chestDisc("A", 0.7, 0, 0.3),
		wrists("A", -0.2, nil, true, 0.2),
		wrists("G", -0.7, nil, true, 0.25)
	),
	Combo = {
		H("Cước Gió", 8, 0.7, 0.2, 5.2, 5.5, 6, 3.2, 10, 0, 0.18, false),
		H("Chém Lốc", 9, 0.75, 0.2, 5.4, 5.5, 6.2, 3.3, 12, 0, 0.2, false),
		H("Xoáy Chân", 11, 0.85, 0.24, 6, 5.5, 6.4, 3.5, 16, 10, 0.24, false),
		H("Gió Cuốn Trảm", 16, 1.1, 0.45, 6.8, 6, 7, 3.9, 40, 24, 0.45, true),
	},
	Dash = Dsh("Phi Gió", 1.0, 84, 0.2, 0.25),
	Skills = {
		Q = S("Q", "Lưỡi Gió Xoáy", "2 lưỡi gió xuyên mục tiêu", "Projectile", 4.0, 14, 0.5, 0.2, 0, C(190, 255, 225), 0.4, {
			Count = 2, Delay = 0.16, Speed = 90, Range = 48, Radius = 2.6, Size = 3.0, Shape = "Disc", Pierce = true, Knock = 14, KnockUp = 6,
		}),
		E = S("E", "Lốc Xoáy Cuồng Phong", "Hút mục tiêu vào tâm rồi hất tung", "Pull", 8.0, 22, 0.5, 0.4, 0, C(215, 255, 235), 1.4, {
			Radius = 16, Duration = 1.2, PullSpeed = 26, Final = { Radius = 9, Knock = 14, KnockUp = 48, Stun = 0.7 },
		}),
		R = S("R", "Siêu Tốc Liên Hoàn", "Dịch chuyển chém 4 mục tiêu", "Rush", 11, 16, 0.45, 0.2, 0, C(140, 250, 200), 1.0, {
			Hits = 4, Range = 26, Interval = 0.17, Knock = 12, KnockUp = 14, Stun = 0.25,
		}),
		F = S("F", "Mắt Bão", "Tăng tốc đánh +67%, sát thương +25%, 8s (Cần: Lướt hoặc 4 đòn đánh)", "Buff", 28, 40, 0.75, 0, 0, C(255, 255, 255), 0.7, {
			UltReq = "Di chuyển/Lướt hoặc tích đủ 4 đòn đánh trúng",
			Duration = 8, Speed = 12, M1Speed = 0.6, DamageMult = 1.2, AD = 8, Haste = 20, Mana = 20,
			Nova = { Radius = 14, Knock = 40, KnockUp = 30, Stun = 0.4 },
		}),
	},
}

-- 6. TOXAR: Thể độc
A[6] = {
	Id = "Toxar", Index = 6, Name = "Toxar", Title = "Quái Vật Độc Tố", Element = "Độc",
	Desc = "Sát thương theo thời gian, ăn mòn và hút máu.",
	Style = "Standard", AnimSet = "Fist", DotStatus = "Poison",
	Color = C(160, 230, 60), Skin = C(70, 120, 60), Skin2 = C(46, 80, 52), Accent = C(160, 230, 60), Glow = C(190, 255, 90),
	Material = Enum.Material.SmoothPlastic, HeadShape = "Block", HeadSize = 1.4,
	MaxHealth = 190, AD = 17, AP = 22, WalkSpeed = 16, JumpPower = 50, Haste = 0, Crit = 0.05, KnockResist = 0.2,
	Aura = { Color = C(170, 255, 90), Color2 = C(70, 160, 60), Rate = 16, Texture = "sparkle", Size = 0.6, Speed = 2, Life = 1.0, Accel = Vector3.new(0, 2, 0) },
	Decor = join(
		eyes("G", -0.71, 0.3, 0.12, 0.3, 0.16),
		{
			D("Head", "Block", 0.15, 0.15, 0.6, -0.4, -0.4, -0.72, "A", nil, true, 0, 25, 0),
			D("Head", "Block", 0.15, 0.15, 0.6, 0.4, -0.4, -0.72, "A", nil, true, 0, -25, 0),
			D("Head", "Block", 0.22, 0.7, 0.22, -0.4, 0.88, 0, "D", nil, false, 0, 0, 15),
			D("Head", "Block", 0.22, 0.7, 0.22, 0.4, 0.88, 0, "D", nil, false, 0, 0, -15),
			D("Head", "Block", 0.22, 0.9, 0.22, 0, 0.92, 0, "D"),
			D("Torso", "Cyl", 1.5, 0.9, 0.9, 0, 0.4, 0.85, "D", Enum.Material.Metal, false, 0, 0, 90),
			D("Torso", "Block", 0.4, 1.0, 0.1, 0, 0.4, 1.34, "G", nil, true),
			D("Torso", "Block", 0.2, 0.9, 0.2, -0.6, 1.1, 0.6, "A", nil, true, 20, 0, 10),
			D("Torso", "Block", 0.2, 1.0, 0.2, 0.6, 1.1, 0.6, "A", nil, true, 20, 0, -10),
			D("Left Arm", "Block", 0.2, 0.2, 0.8, 0, 0.1, 0.65, "A", nil, true),
			D("Right Arm", "Block", 0.2, 0.2, 0.8, 0, 0.1, 0.65, "A", nil, true),
		},
		chestDisc("G", 0.7, 0, 0.35),
		pads("A", 0.8, nil, 15, true),
		ankles("A", -0.65, nil, true, 0.3)
	),
	Combo = {
		H("Vuốt Độc", 9, 0.7, 0.3, 5.5, 5.5, 6, 3.2, 13, 0, 0.28, false),
		H("Cào Axit", 11, 0.8, 0.3, 5.5, 5.5, 6, 3.3, 15, 0, 0.3, false),
		H("Quật Đuôi", 13, 0.9, 0.36, 6.4, 5.5, 6.6, 3.6, 18, 8, 0.34, false),
		H("Bạo Độc Quyền", 21, 1.25, 0.65, 7, 6, 7.4, 4.0, 52, 20, 0.55, true),
	},
	Dash = Dsh("Trườn Độc", 1.7, 60, 0.22, 0.26),
	Skills = {
		Q = S("Q", "Bom Axit", "Nổ axit, để lại vũng ăn mòn", "Projectile", 5.5, 26, 0.6, 0.55, 0, C(170, 255, 80), 0.45, {
			Count = 1, Speed = 54, Range = 48, Radius = 1.8, Explode = 7, Size = 2.4, Shape = "Ball", Knock = 14, KnockUp = 8,
			ZoneOnHit = { Radius = 6, Duration = 4, Tick = 0.5, Damage = 5, ApRatio = 0.1, Slow = 0.3 },
			Dot = { Dps = 7, Duration = 3 },
		}),
		E = S("E", "Phun Độc Mù Mịt", "Đám khí độc hình quạt, ngộ độc", "Cone", 7.5, 6, 0.15, 0.25, 0, C(150, 230, 90), 1.5, {
			Range = 18, HalfAngle = 38, Ticks = 8, Duration = 1.4, Windup = 0.1, TickKnock = 2, Knock = 14, KnockUp = 6,
			Dot = { Dps = 8, Duration = 3 },
		}),
		R = S("R", "Hố Axit Ăn Mòn", "Hố axit 6s, làm chậm 40%", "Zone", 11, 28, 0.5, 0.5, 0, C(130, 220, 70), 0.6, {
			Distance = 14, Windup = 0.25,
			Zone = { Radius = 13, Duration = 6, Tick = 0.5, Damage = 10, AdRatio = 0.1, ApRatio = 0.22, Slow = 0.4 },
			Blast = { Radius = 13, Stun = 0.5, Knock = 14, KnockUp = 10 },
		}),
		F = S("F", "Đột Biến Độc Tố", "Hào quang độc 9s + hút máu 18% (Cần: mục tiêu trúng Độc hoặc 3 đòn đánh)", "Buff", 30, 52, 0.85, 0.85, 0, C(190, 255, 90), 0.7, {
			UltReq = "Mục tiêu đang trúng Độc hoặc tích đủ 3 đòn đánh",
			Duration = 9, AD = 10, AP = 18, Lifesteal = 0.15,
			Aura = { Radius = 12, Tick = 0.5, Damage = 7, ApRatio = 0.12, Slow = 0.3 },
			Nova = { Radius = 14, Knock = 40, KnockUp = 22, Stun = 0.5 },
		}),
	},
}

-- 7. GRAVITOR: Thể trọng lực
A[7] = {
	Id = "Gravitor", Index = 7, Name = "Gravitor", Title = "Chúa Tể Trọng Lực", Element = "Trọng Lực",
	Desc = "Kéo, đẩy, nén mục tiêu; lơ lửng giữa không trung.",
	Style = "Mystic", AnimSet = "Palm", DotStatus = "Slow",
	Color = C(190, 110, 255), Skin = C(60, 40, 96), Skin2 = C(36, 26, 66), Accent = C(190, 110, 255), Glow = C(235, 200, 255),
	Material = Enum.Material.Metal, HeadShape = "Ball", HeadSize = 1.3,
	MaxHealth = 175, AD = 14, AP = 30, WalkSpeed = 16, JumpPower = 55, Haste = 0, Crit = 0.04, KnockResist = 0.15,
	Aura = { Color = C(200, 140, 255), Color2 = C(90, 50, 160), Rate = 20, Texture = "sparkle", Size = 0.5, Speed = 1, Life = 1.2, Accel = Vector3.new(0, 0, 0) },
	Decor = join(
		eyes("G", -0.6, 0.24, 0.04),
		{
			D("Head", "Cyl", 0.12, 1.9, 1.9, 0, 1.0, 0, "A", nil, true, 0, 0, 90),
			D("Torso", "Cyl", 0.1, 2.8, 2.8, 0, 0.4, 0.7, "A", nil, true, 0, 90, 0),
			D("Torso", "Ball", 0.7, 0.7, 0.7, 0, 0.35, -0.55, "G", nil, true),
			D("Left Leg", "Cyl", 0.1, 1.1, 1.1, 0, -1.05, 0, "G", nil, true, 0, 0, 90),
			D("Right Leg", "Cyl", 0.1, 1.1, 1.1, 0, -1.05, 0, "G", nil, true, 0, 0, 90),
		},
		wrists("A", -0.6, nil, true, 0.25),
		wrists("D", -0.15, Enum.Material.Metal, false, 0.3),
		ankles("A", -0.55, nil, true, 0.25),
		pads("D", 0.8, Enum.Material.Metal, 20)
	),
	Combo = {
		H("Nén Lực", 9, 0.65, 0.3, 5.6, 5.5, 6.4, 4.2, 12, 0, 0.28, false),
		H("Đẩy Lực", 11, 0.7, 0.3, 5.6, 5.5, 6.4, 4.3, 14, 0, 0.3, false),
		H("Ép Lực", 13, 0.8, 0.36, 6.2, 5.5, 6.8, 4.4, 18, 8, 0.34, false),
		H("Nghiền Trọng Lực", 22, 1.1, 0.65, 7, 6, 7.6, 4.6, 55, 22, 0.6, true),
	},
	Dash = Dsh("Lướt Phản Trọng", 1.6, 62, 0.22, 0.26),
	Skills = {
		Q = S("Q", "Cầu Hố Đen", "Cầu trọng lực hút mục tiêu rồi nổ", "Projectile", 6.0, 24, 0.3, 0.65, 0, C(200, 130, 255), 0.5, {
			Count = 1, Speed = 40, Range = 45, Radius = 2.0, Explode = 9, Size = 2.6, Shape = "Void", Pull = 34, Knock = 0, KnockUp = 8, Stun = 0.5, Windup = 0.2,
		}),
		E = S("E", "Xung Đẩy Trọng Lực", "Sóng xung kích hất văng, choáng 0.7s", "Cone", 6.5, 28, 0.3, 0.6, 0, C(220, 170, 255), 0.7, {
			Range = 16, HalfAngle = 50, Ticks = 1, Duration = 0.1, Windup = 0.25, Knock = 80, KnockUp = 22, Stun = 0.7,
		}),
		R = S("R", "Trường Nén Trọng Lực", "Vùng nén 5s: hút, làm chậm 50%", "Zone", 12, 20, 0.3, 0.4, 0, C(170, 100, 240), 0.6, {
			Distance = 14, Windup = 0.3,
			Zone = { Radius = 14, Duration = 5, Tick = 0.5, Damage = 11, AdRatio = 0.1, ApRatio = 0.25, Slow = 0.5, Pull = 14 },
			Blast = { Radius = 14, Stun = 0.4, Knock = 0, KnockUp = 10 },
		}),
		F = S("F", "Sụp Đổ Vũ Trụ", "Hút mọi thứ vào tâm rồi nổ tung (Cần: 3 đòn đánh hoặc chiêu Hút/Đẩy)", "Pull", 32, 78, 0.9, 1.25, 0, C(235, 200, 255), 1.6, {
			UltReq = "Tích đủ 3 đòn đánh hoặc dùng chiêu Hút/Đẩy trước",
			Radius = 26, Duration = 1.3, PullSpeed = 38, Final = { Radius = 14, Knock = 60, KnockUp = 40, Stun = 1.2 },
		}),
	},
}

-- 8. SPECTRIX: Thể bóng
A[8] = {
	Id = "Spectrix", Index = 8, Name = "Spectrix", Title = "Sát Thủ Hư Ảnh", Element = "Bóng Tối",
	Desc = "Ám sát: dịch chuyển, phân thân, tàng hình.",
	Style = "Agile", AnimSet = "Fluid", DotStatus = "Slow",
	Color = C(160, 100, 255), Skin = C(24, 22, 34), Skin2 = C(14, 12, 22), Accent = C(150, 90, 255), Glow = C(240, 240, 255),
	Material = Enum.Material.SmoothPlastic, HeadShape = "Ball", HeadSize = 1.25,
	MaxHealth = 120, AD = 20, AP = 16, WalkSpeed = 22, JumpPower = 58, Haste = 5, Crit = 0.12, KnockResist = 0,
	Aura = { Color = C(90, 60, 140), Color2 = C(30, 20, 50), Rate = 18, Texture = "smoke", Size = 1.4, Speed = 2, Life = 0.9 },
	Decor = join(
		{
			D("Head", "Block", 0.95, 0.4, 0.1, 0, 0.06, -0.6, "G", Enum.Material.SmoothPlastic),
		},
		eyes("A", -0.65, 0.22, 0.06, 0.3, 0.07),
		{
			D("Head", "Block", 0.2, 0.9, 0.2, -0.3, 0.8, 0.3, "D", nil, false, -20, 0, 12),
			D("Head", "Block", 0.2, 0.9, 0.2, 0.3, 0.8, 0.3, "D", nil, false, -20, 0, -12),
			D("Head", "Block", 0.18, 0.8, 0.2, 0, 0.9, 0.4, "D", nil, false, -25, 0, 0),
			D("Torso", "Block", 1.6, 1.8, 0.12, 0, -0.1, 0.6, "D", nil, false, 6, 0, 0),
			D("Torso", "Block", 1.0, 1.2, 0.1, 0, -1.4, 0.75, "A", nil, true, 6, 0, 0),
			D("Left Arm", "Block", 0.12, 1.5, 0.5, -0.05, -1.1, -0.2, "G", nil, true),
			D("Right Arm", "Block", 0.12, 1.5, 0.5, 0.05, -1.1, -0.2, "G", nil, true),
			D("Torso", "Block", 0.5, 0.5, 0.12, 0, 0.35, -0.52, "A", nil, true, 0, 0, 45),
			D("Torso", "Block", 2.1, 0.25, 1.1, 0, -0.92, 0, "A", nil, true),
		},
		ankles("A", -0.6, nil, true, 0.25)
	),
	Combo = {
		H("Chém Bóng", 8, 0.7, 0.2, 5.2, 5.5, 6, 3.2, 10, 0, 0.18, false),
		H("Cắt Ảnh", 9, 0.75, 0.2, 5.4, 5.5, 6.2, 3.3, 12, 0, 0.2, false),
		H("Xoáy Dao", 11, 0.85, 0.24, 6, 5.5, 6.4, 3.5, 16, 8, 0.24, false),
		H("Vô Ảnh Trảm", 18, 1.15, 0.45, 6.8, 6, 7, 3.9, 40, 18, 0.45, true),
	},
	Dash = Dsh("Ẩn Bước", 1.0, 76, 0.2, 0.25),
	Skills = {
		Q = S("Q", "Phi Tiêu Bóng", "5 phi tiêu bóng tối tỏa quạt", "Projectile", 4.0, 9, 0.3, 0.25, 0, C(170, 120, 255), 0.35, {
			Count = 5, Spread = 22, Speed = 100, Range = 55, Radius = 0.9, Size = 1.0, Shape = "Shard", Knock = 6, KnockUp = 0,
		}),
		E = S("E", "Dịch Chuyển Bóng", "Chớp tới 20 studs, chém tại điểm đến", "Blink", 6.0, 30, 0.7, 0.45, 0, C(190, 150, 255), 0.5, {
			Distance = 20, Radius = 8, Knock = 24, KnockUp = 14, Stun = 0.5,
		}),
		R = S("R", "Phân Thân Nổ", "2 phân thân lao tới rồi tự nổ", "Projectile", 10, 24, 0.5, 0.45, 0, C(150, 100, 255), 0.5, {
			Count = 2, Spread = 24, Speed = 34, Range = 36, Radius = 2.0, Explode = 8, Size = 2.4, Shape = "Clone", Ground = true, Knock = 30, KnockUp = 20, Stun = 0.5,
		}),
		F = S("F", "Vũ Điệu Hư Ảnh", "Tàng hình, đánh nhanh, sát thương +30% (Cần: đánh sau lưng hoặc 3 đòn M1)", "Buff", 28, 36, 0.7, 0, 0, C(240, 235, 255), 0.7, {
			UltReq = "Đánh trúng từ sau lưng hoặc tích đủ 3 đòn M1",
			Duration = 7, Invis = 0.7, AD = 10, M1Speed = 0.55, Speed = 8, DamageMult = 1.25,
			Nova = { Radius = 12, Knock = 28, KnockUp = 24, Stun = 0.3 },
		}),
	},
}

-- 9. AQUARION: Thể nước
A[9] = {
	Id = "Aquarion", Index = 9, Name = "Aquarion", Title = "Thủy Thần Đại Dương", Element = "Nước",
	Desc = "Hồi máu, sóng thần và áp lực nước nghiền nát.",
	Style = "Standard", AnimSet = "Palm", DotStatus = "Slow",
	Color = C(70, 170, 255), Skin = C(40, 120, 190), Skin2 = C(28, 82, 150), Accent = C(90, 200, 255), Glow = C(190, 245, 255),
	Material = Enum.Material.SmoothPlastic, HeadShape = "Ball", HeadSize = 1.35,
	MaxHealth = 185, AD = 15, AP = 26, WalkSpeed = 17, JumpPower = 50, Haste = 0, Crit = 0.05, KnockResist = 0.1,
	Aura = { Color = C(190, 245, 255), Color2 = C(70, 170, 255), Rate = 20, Texture = "sparkle", Size = 0.5, Speed = 2.5, Life = 1.0, Accel = Vector3.new(0, 3, 0) },
	Decor = join(
		eyes("G", -0.62, 0.27, 0.1),
		{
			D("Head", "Block", 0.12, 0.9, 1.3, 0, 0.85, 0, "A", nil, true),
			D("Head", "Block", 0.12, 0.6, 0.5, -0.7, 0.1, 0.1, "A", nil, true, 0, 0, 25),
			D("Head", "Block", 0.12, 0.6, 0.5, 0.7, 0.1, 0.1, "A", nil, true, 0, 0, -25),
			D("Torso", "Block", 1.5, 1.3, 0.22, 0, 0.2, -0.58, "A", Enum.Material.SmoothPlastic),
			D("Torso", "Ball", 0.5, 0.5, 0.5, 0, 0.3, -0.72, "G", nil, true),
			D("Torso", "Block", 0.12, 1.8, 0.9, 0, 0.5, 0.7, "A", nil, true, -20, 0, 0),
			D("Left Arm", "Block", 0.1, 1.1, 0.6, -0.55, -0.3, 0.15, "A", nil, true, 0, 0, -18),
			D("Right Arm", "Block", 0.1, 1.1, 0.6, 0.55, -0.3, 0.15, "A", nil, true, 0, 0, 18),
			D("Left Leg", "Block", 0.1, 0.7, 0.5, -0.55, -0.7, 0.2, "A", nil, true, 0, 0, 15),
			D("Right Leg", "Block", 0.1, 0.7, 0.5, 0.55, -0.7, 0.2, "A", nil, true, 0, 0, -15),
		},
		wrists("G", -0.75, nil, true, 0.3)
	),
	Combo = {
		H("Chưởng Nước", 9, 0.7, 0.28, 5.5, 5.5, 6.4, 3.9, 12, 0, 0.28, false),
		H("Sóng Chưởng", 11, 0.75, 0.28, 5.5, 5.5, 6.4, 4.0, 14, 0, 0.3, false),
		H("Cuộn Sóng", 13, 0.85, 0.34, 6.2, 5.5, 6.6, 4.1, 18, 10, 0.34, false),
		H("Thủy Chấn", 21, 1.2, 0.62, 7, 6, 7.4, 4.4, 52, 22, 0.55, true),
	},
	Dash = Dsh("Lướt Sóng", 1.5, 66, 0.22, 0.26),
	Skills = {
		Q = S("Q", "Tia Nước Áp Lực", "Tia nước 0.9s, làm chậm 25%", "Beam", 5.5, 8, 0.15, 0.28, 0, C(120, 210, 255), 1.2, {
			Range = 34, Width = 4, Duration = 0.9, Ticks = 6, Windup = 0.15, TickKnock = 5, Knock = 14,
			Slow = { Amount = 0.25, Duration = 1 },
		}),
		E = S("E", "Sóng Thần", "Con sóng khổng lồ cuốn trôi mục tiêu", "Projectile", 8.0, 24, 0.4, 0.5, 0, C(80, 180, 255), 0.6, {
			Count = 1, Speed = 50, Range = 44, Radius = 4.5, Size = 4.5, Shape = "Wave", Ground = true, Pierce = true, Knock = 38, KnockUp = 14, Stun = 0.4, Windup = 0.2,
		}),
		R = S("R", "Vòng Xoáy Nước", "Xoáy nước 4s kéo và làm chậm", "Zone", 11, 20, 0.3, 0.4, 0, C(90, 190, 255), 0.6, {
			Distance = 10, Windup = 0.25,
			Zone = { Radius = 12, Duration = 4, Tick = 0.4, Damage = 8, ApRatio = 0.1, Slow = 0.35, Pull = 16 },
			Blast = { Radius = 12, Stun = 0.3, Knock = 0, KnockUp = 16 },
		}),
		F = S("F", "Thủy Triều Dâng", "Triều dâng 6s: sát thương + hồi máu & năng lượng (Cần: hồi phục hoặc 3 đòn đánh)", "Zone", 32, 52, 0.65, 1.0, 0, C(190, 245, 255), 0.8, {
			UltReq = "Hồi phục hoặc tích đủ 3 đòn đánh trúng",
			CenterSelf = true, Windup = 0.35,
			Zone = { Radius = 22, Duration = 6, Tick = 0.5, Damage = 12, AdRatio = 0.1, ApRatio = 0.28, Slow = 0.35, Heal = 8, Mana = 2.5 },
			Blast = { Radius = 22, Stun = 0.5, Knock = 40, KnockUp = 30 },
		}),
	},
}

-- 10. COSMOTRON: Thể vũ trụ
A[10] = {
	Id = "Cosmotron", Index = 10, Name = "Cosmotron", Title = "Tinh Tú Vĩnh Hằng", Element = "Vũ Trụ",
	Desc = "Laser sao, mưa sao băng và siêu tân tinh hủy diệt.",
	Style = "Mystic", AnimSet = "Palm", DotStatus = "Burn",
	Color = C(255, 205, 90), Skin = C(18, 20, 52), Skin2 = C(10, 12, 34), Accent = C(255, 205, 80), Glow = C(130, 200, 255),
	Material = Enum.Material.Metal, HeadShape = "Ball", HeadSize = 1.3,
	MaxHealth = 160, AD = 14, AP = 32, WalkSpeed = 17, JumpPower = 55, Haste = 5, Crit = 0.05, KnockResist = 0.1,
	Aura = { Color = C(255, 220, 120), Color2 = C(130, 200, 255), Rate = 30, Texture = "sparkle", Size = 0.35, Speed = 4, Life = 0.9 },
	Decor = join(
		eyes("A", -0.6, 0.25, 0.06),
		{
			D("Head", "Cyl", 0.1, 2.0, 2.0, 0, 1.2, 0, "A", nil, true, 0, 0, 90),
			D("Torso", "Block", 1.1, 0.14, 0.14, 0, 0.35, -0.53, "A", nil, true),
			D("Torso", "Block", 0.14, 1.1, 0.14, 0, 0.35, -0.53, "A", nil, true),
			D("Torso", "Block", 0.7, 0.1, 0.12, 0, 0.35, -0.54, "G", nil, true, 0, 0, 45),
			D("Torso", "Block", 0.7, 0.1, 0.12, 0, 0.35, -0.54, "G", nil, true, 0, 0, -45),
			D("Torso", "Ball", 0.14, 0.14, 0.14, -0.6, -0.3, -0.52, "G", nil, true),
			D("Torso", "Ball", 0.14, 0.14, 0.14, 0.55, -0.2, -0.52, "G", nil, true),
			D("Torso", "Ball", 0.14, 0.14, 0.14, -0.3, -0.6, -0.52, "A", nil, true),
			D("Torso", "Ball", 0.14, 0.14, 0.14, 0.3, 0.9, -0.52, "A", nil, true),
			D("Left Arm", "Ball", 0.14, 0.14, 0.14, -0.3, 0.2, -0.52, "G", nil, true),
			D("Right Arm", "Ball", 0.14, 0.14, 0.14, 0.3, -0.3, -0.52, "G", nil, true),
			D("Torso", "Cyl", 0.1, 1.3, 1.3, -1.3, 1.1, 0, "A", nil, true, 0, 0, 90),
			D("Torso", "Cyl", 0.1, 1.3, 1.3, 1.3, 1.1, 0, "A", nil, true, 0, 0, 90),
			D("Torso", "Block", 1.8, 2.2, 0.1, 0, -0.1, 0.6, "D", nil, false, 5, 0, 0),
		},
		wrists("A", -0.7, nil, true, 0.25),
		ankles("G", -0.6, nil, true, 0.25)
	),
	Combo = {
		H("Tia Sao", 9, 0.65, 0.28, 5.6, 5.5, 6.4, 4.2, 12, 0, 0.28, false),
		H("Chùm Sao", 11, 0.7, 0.28, 5.6, 5.5, 6.4, 4.3, 14, 0, 0.3, false),
		H("Sao Chổi", 13, 0.8, 0.34, 6.2, 5.5, 6.8, 4.4, 18, 8, 0.34, false),
		H("Siêu Tân Tinh", 22, 1.15, 0.65, 7, 6, 7.6, 4.6, 54, 22, 0.58, true),
	},
	Dash = Dsh("Lướt Tinh Vân", 1.5, 66, 0.22, 0.26),
	Skills = {
		Q = S("Q", "Laser Sao", "Tia laser dài 48 studs, xuyên mục tiêu", "Beam", 5.0, 10, 0.15, 0.35, 0, C(255, 230, 140), 1.1, {
			Range = 48, Width = 3, Duration = 0.8, Ticks = 5, Windup = 0.15, TickKnock = 4, Knock = 20,
		}),
		E = S("E", "Mưa Sao Băng", "8 thiên thạch rơi xuống vùng chỉ định", "Storm", 8.0, 22, 0.3, 0.45, 0, C(255, 190, 90), 0.8, {
			Distance = 20, Radius = 14, Count = 8, Duration = 1.6, StrikeRadius = 5, StrikeDelay = 0.4, Stun = 0.3, Knock = 22, KnockUp = 20,
		}),
		R = S("R", "Giáp Tinh Vân", "Giảm 45% sát thương, hào quang thiêu 6s, hồi năng lượng", "Buff", 13, 24, 0, 0.5, 0, C(150, 210, 255), 0.7, {
			Duration = 6, DamageReduction = 0.45, AP = 20, Mana = 25,
			Aura = { Radius = 9, Tick = 0.5, Damage = 6, ApRatio = 0.15 },
			Nova = { Radius = 12, Knock = 30, KnockUp = 16, Stun = 0.3 },
		}),
		F = S("F", "Đại Bùng Nổ Vũ Trụ", "Siêu tân tinh bán kính 28, choáng 1.5s (Cần: 4 đòn đánh / chiêu Vũ Trụ)", "Nova", 35, 95, 1.0, 1.45, 0, C(255, 240, 180), 1.4, {
			UltReq = "Tích đủ 4 đòn đánh hoặc chiêu Vũ Trụ để mở Tinh Tú",
			Radius = 28, Delay = 0.9, Knock = 80, KnockUp = 42, Stun = 1.4,
		}),
	},
}

local byId = {}
for _, alien in A do
	byId[alien.Id] = alien
end
OmniConfig.ById = byId

function OmniConfig.SkillDamage(skill, ad, ap, bonusHp)
	return skill.Damage + ad * (skill.AdRatio or 0) + ap * (skill.ApRatio or 0) + (bonusHp or 0) * (skill.HpRatio or 0)
end


-- Thể trạng: Drain = tốn/giây khi chạy, Regen = hồi/giây
OmniConfig.Stamina = { Drain = 30, Regen = 10 }

-- Chuột phải: Parry = đỡ (bất tử ngắn + giảm sát thương), Evade = lướt né (bất tử ngắn)
OmniConfig.RightClick = { Kind = "Parry", Cooldown = 3.0, Invuln = 0.2, Reduction = 0.5, ReductionTime = 0.7, Speed = 0, Duration = 0, Color = Color3.fromRGB(110, 255, 140) }
return OmniConfig
