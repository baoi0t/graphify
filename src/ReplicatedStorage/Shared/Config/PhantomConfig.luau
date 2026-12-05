--!nonstrict
-- PhantomConfig: Bóng Ma Ám Sát (nhân vật thứ tư) – xoay quanh tàng hình và kỹ năng XUẤT HIỆN

local V = Vector3.new
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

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

local CLOAK = C(30, 26, 46)
local DARK = C(20, 18, 30)
local STEEL = C(196, 200, 218)
local PURPLE = C(160, 110, 255)

local PhantomConfig = {
	ClassId = "Phantom",
	ClassName = "Bóng Ma Ám Sát",
	Color = C(160, 110, 255),

	MaxHealth = 120,
	AD = 22,
	AP = 0,
	WalkSpeed = 20,
	JumpPower = 55,
	Haste = 0,
	Crit = 0.15,

	ComboResetTime = 1.5,

	-- Nội tại: đứng yên lâu và đã rời giao tranh thì tự tàng hình; vỡ ẩn khi tấn công hoặc bị đánh
	Stealth = { IdleTime = 1.5, IdleSpeed = 2, PassiveCombatDelay = 2.0, SelfAlpha = 0.65 },
	AmbushMult = 2.2,

	Combo = {
		{ Name = "Nhát Cắt Thứ Nhất", Damage = 12, AdRatio = 0.7, Cooldown = 0.30, Forward = 3.2, Box = V(5.5, 6, 6.5), Knock = 6, KnockUp = 0, Hitstun = 0.12 },
		{ Name = "Nhát Cắt Thứ Hai", Damage = 12, AdRatio = 0.7, Cooldown = 0.30, Forward = 3.2, Box = V(5.5, 6, 6.5), Knock = 6, KnockUp = 0, Hitstun = 0.12 },
		{ Name = "Đâm Xuyên Bóng Tối", Damage = 20, AdRatio = 1.0, Cooldown = 0.5, Forward = 3.6, Box = V(5, 6, 8), Knock = 22, KnockUp = 8, Hitstun = 0.35, IsFinisher = true },
	},

	Dash = { Name = "Lướt Bóng", Cooldown = 1.4, Speed = 70, Duration = 0.2, IFrameDuration = 0.24 },

	Skills = {
		Q = {
			Key = "Q", Name = "Ẩn Thân", Subtitle = "Biến mất trong 6s, +25% tốc độ. Đòn đầu tiên khi ẩn gây sát thương Phục Kích x2.2",
			Kind = "Vanish", Cooldown = 10, Damage = 0, AdRatio = 0, ApRatio = 0, Mana = 20,
			Color = C(170, 130, 255),
			Duration = 6, SpeedBonus = 0.25,
		},
		E = {
			Key = "E", Name = "Xuất Hiện Sau Lưng", Subtitle = "Chớp mắt hiện ra sau lưng kẻ địch gần nhất rồi đâm, choáng ngắn. Từ lúc ẩn gây x1.8",
			Kind = "Appear", Cooldown = 8, Damage = 30, AdRatio = 0.9, ApRatio = 0, Mana = 25,
			Color = C(190, 90, 255),
			Range = 38, Behind = 3.2, Stun = 0.5, Knock = 16, KnockUp = 0, AmbushMult = 1.8,
		},
		R = {
			Key = "R", Name = "Ảo Ảnh Mồi Nhử", Subtitle = "Để lại phân thân chạy về phía trước rồi nổ sau 2s; bạn tàng hình ngay",
			Kind = "Decoy", Cooldown = 12, Damage = 35, AdRatio = 0.8, ApRatio = 0, Mana = 30,
			Color = C(120, 90, 255),
			Fuse = 2, RunDistance = 16, Radius = 11, Stun = 0.7, Knock = 22, KnockUp = 24, StealthTime = 5,
		},
		-- ĐẠI CHIÊU (SIGNATURE)
		F = {
			Key = "F", Name = "Màn Đêm Tuyệt Đối", Subtitle = "Tàng hình tuyệt đối và bất khả xâm phạm: liên tục xuất hiện quanh kẻ địch cắt 7 nhát rồi bồi nhát cuối",
			Kind = "Eclipse", Cooldown = 40, Damage = 55, AdRatio = 1.0, ApRatio = 0, Mana = 75,
			Color = C(190, 150, 255),
			Radius = 45, Strikes = 7, FirstDelay = 0.35, Interval = 0.42, Behind = 3.0,
			FinalDamage = 200, FinalAdRatio = 2.5, FinalKnock = 40, FinalKnockUp = 36, FinalStun = 1.0,
			StealthAfter = 4, MissCooldown = 5, MissRefund = 0.6,
		},
	},
}

PhantomConfig.Look = {
	IsHuman = true,
	Skin = C(214, 192, 178),
	Skin2 = CLOAK,
	LegColor = DARK,
	Accent = PURPLE,
	Glow = C(205, 175, 255),
	Decor = {
		-- Mũ trùm đầu và khăn che mặt, đôi mắt phát sáng, 2 dải đuôi khăn bay phía sau
		D("Head", "Block", 1.5, 0.95, 1.5, 0, 0.55, 0, CLOAK, "Fabric"),
		D("Head", "Block", 1.34, 0.5, 1.34, 0, -0.3, 0, DARK, "Fabric"),
		D("Head", "Block", 0.2, 0.95, 0.08, -0.22, -0.35, 0.7, PURPLE, "Fabric", false, 20, 0, -14),
		D("Head", "Block", 0.2, 1.05, 0.08, 0.22, -0.4, 0.72, PURPLE, "Fabric", false, 24, 0, 14),
		D("Head", "Block", 0.2, 0.1, 0.06, -0.26, 0.1, -0.66, "G", "Neon", true),
		D("Head", "Block", 0.2, 0.1, 0.06, 0.26, 0.1, -0.66, "G", "Neon", true),
		-- Áo choàng, vai và dải thắt lưng tím
		D("Torso", "Block", 2.5, 0.28, 1.3, 0, 0.95, 0, CLOAK, "Fabric"),
		D("Torso", "Block", 2.1, 2.3, 0.18, 0, -0.05, 0.62, CLOAK, "Fabric", false, 6, 0, 0),
		D("Torso", "Block", 2.1, 0.28, 1.1, 0, -0.8, 0, "A", "Fabric"),
		D("Torso", "Block", 0.2, 1.7, 1.06, 0.7, 0.05, 0, "A", "Metal", false, 0, 0, -20),
		-- Băng tay và giày tối
		D("Left Arm", "Block", 1.06, 0.7, 1.06, 0, -0.55, 0, DARK, "Fabric"),
		D("Right Arm", "Block", 1.06, 0.7, 1.06, 0, -0.55, 0, DARK, "Fabric"),
		D("Left Leg", "Block", 1.08, 0.8, 1.14, 0, -0.6, 0, DARK, "Fabric"),
		D("Right Leg", "Block", 1.08, 0.8, 1.14, 0, -0.6, 0, DARK, "Fabric"),
		-- Hai dao găm cầm ngược tay, lưỡi viền tím phát sáng
		D("Right Arm", "Block", 0.14, 1.0, 0.3, 0, -1.55, -0.1, STEEL, "Metal"),
		D("Right Arm", "Block", 0.06, 0.9, 0.34, 0, -1.55, -0.1, "A", "Neon", true),
		D("Right Arm", "Block", 0.2, 0.28, 0.2, 0, -1.0, -0.05, DARK, "Leather"),
		D("Left Arm", "Block", 0.14, 1.0, 0.3, 0, -1.55, -0.1, STEEL, "Metal"),
		D("Left Arm", "Block", 0.06, 0.9, 0.34, 0, -1.55, -0.1, "A", "Neon", true),
		D("Left Arm", "Block", 0.2, 0.28, 0.2, 0, -1.0, -0.05, DARK, "Leather"),
	},
}


-- Thể trạng: Drain = tốn/giây khi chạy, Regen = hồi/giây
PhantomConfig.Stamina = { Drain = 15, Regen = 16 }

-- Chuột phải: Parry = đỡ (bất tử ngắn + giảm sát thương), Evade = lướt né (bất tử ngắn)
PhantomConfig.RightClick = { Kind = "Evade", Cooldown = 2.5, Invuln = 0.4, Reduction = 0, ReductionTime = 0, Speed = 70, Duration = 0.2, Color = Color3.fromRGB(150, 90, 255) }
return PhantomConfig
