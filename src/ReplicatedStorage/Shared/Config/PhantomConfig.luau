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

	-- NỘI TẠI: Bước Chân Vô Thanh (Phantom Step)
	-- Hết giao tranh PassiveDelay giây (hoặc ngay sau khi hạ gục) tự hòa vào bóng tối: Transparency 0.85, +tốc độ
	-- Tàng hình tuyệt đối (Khói / Đại chiêu): Transparency 1, ẩn tên + thanh máu
	Stealth = {
		PassiveDelay = 3.0, AfterKillDelay = 0.6,
		PassiveAlpha = 0.85, AbsoluteAlpha = 1.0,
		SelfPassiveAlpha = 0.7, SelfAbsoluteAlpha = 0.82,
		SpeedBonus = 0.12,
	},
	-- Đòn đầu khi thoát tàng hình luôn chí mạng; đánh từ phía sau nhân lên BackstabMult
	StealthCritMult = 1.6,
	BackstabMult = 2.5,

	Combo = {
		{ Name = "Cắt Cổ Họng", Damage = 10, AdRatio = 0.7, Cooldown = 0.26, Anim = 0.30, Forward = 3.5, Box = V(4.6, 6, 7.2), Knock = 3, KnockUp = 0, Hitstun = 0.10, HitDelay = 0.07 },
		{ Name = "Đâm Sườn Non", Damage = 11, AdRatio = 0.7, Cooldown = 0.26, Anim = 0.30, Forward = 3.5, Box = V(4.2, 6, 7.2), Knock = 3, KnockUp = 0, Hitstun = 0.10, HitDelay = 0.07 },
		{ Name = "Rạch Gân Khoeo", Damage = 9, AdRatio = 0.6, Cooldown = 0.30, Anim = 0.35, Forward = 3.4, Box = V(5.0, 6, 7.2), Knock = 2, KnockUp = 0, Hitstun = 0.12, HitDelay = 0.10, Slow = 0.30, SlowTime = 1.5 },
		{ Name = "Đâm Điểm Mù", Damage = 18, AdRatio = 1.0, Cooldown = 0.42, Anim = 0.40, Forward = 3.8, Box = V(4.4, 6, 7.8), Knock = 10, KnockUp = 0, Hitstun = 0.30, HitDelay = 0.14, IsFinisher = true, Bleed = { Time = 4, Tick = 0.5, Dmg = 3, AdRatio = 0.06 } },
	},

	Dash = { Name = "Lướt Bóng", Cooldown = 1.4, Speed = 70, Duration = 0.2, IFrameDuration = 0.24 },

	Skills = {
		-- Q = Shadow Blink (Z trong prompt): lướt khói ra sau lưng mục tiêu, đâm chí mạng. Mục tiêu quay lưng → hồi 50% hồi chiêu
		Q = {
			Key = "Q", Name = "Lướt Bóng", Subtitle = "Hóa khói đen xuất hiện sau lưng mục tiêu, đâm chí mạng từ điểm mù. Mục tiêu quay lưng: hồi 50% hồi chiêu",
			Kind = "Blink", Cooldown = 7, Damage = 32, AdRatio = 1.0, ApRatio = 0, Mana = 20,
			Color = C(150, 110, 230),
			Range = 36, Behind = 2.4, Stun = 0.35, Knock = 8, KnockUp = 0, CritMult = 1.8, BackRefund = 0.5,
		},
		-- E = Smoke Bomb (X): vùng khói 4s, địch chậm + mù tầm nhìn, bản thân tàng hình tuyệt đối
		E = {
			Key = "E", Name = "Bom Khói Tử Thần", Subtitle = "Ném bom khói tạo vùng mù 4s: địch bị chậm và mất tầm nhìn; bạn tàng hình tuyệt đối",
			Kind = "Smoke", Cooldown = 14, Damage = 0, AdRatio = 0, ApRatio = 0, Mana = 25,
			Color = C(90, 70, 130),
			Duration = 4, Radius = 14, Slow = 0.35, SpeedBonus = 0.15,
		},
		-- R = Phi Đao Độc Dược (C): 3 phi đao hình quạt, Poison DOT + lộ vị trí
		R = {
			Key = "R", Name = "Phi Đao Độc", Subtitle = "Búng cổ tay phóng 3 phi đao tẩm độc hình quạt: gây độc theo thời gian và làm lộ vị trí mục tiêu",
			Kind = "Knives", Cooldown = 8, Damage = 13, AdRatio = 0.45, ApRatio = 0, Mana = 20,
			Color = C(120, 230, 150),
			Count = 3, FanDeg = 16, Speed = 120, Range = 60, HitRadius = 3.2,
			Poison = { Time = 5, Tick = 1, Dmg = 4, AdRatio = 0.10 }, MarkTime = 5,
		},
		-- F = ULTIMATE (V): Lưỡi Hái Ngàn Năm / Thợ Săn Bóng Đêm
		F = {
			Key = "F", Name = "Lưỡi Hái Ngàn Năm", Subtitle = "8s Thợ Săn Bóng Đêm: tàng hình hoàn toàn, mỗi M1 tự lướt xuyên mục tiêu từ góc khuất; nhát thứ 4 nhảy lên cắm dao từ trên không xuống gáy",
			Kind = "Requiem", Cooldown = 45, Damage = 24, AdRatio = 0.8, ApRatio = 0, Mana = 75,
			Color = C(190, 150, 255),
			Duration = 8, Range = 42, HitInterval = 0.34, Behind = 2.2, RevealTime = 0.2,
			FinalDamage = 130, FinalAdRatio = 2.0, FinalKnock = 14, FinalKnockUp = 0, FinalStun = 0.9, FinalEvery = 4,
			MissCooldown = 4, MissRefund = 0.6,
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
