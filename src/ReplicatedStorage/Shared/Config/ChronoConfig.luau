--!nonstrict
-- ChronoConfig: Hộ Vệ Thời Gian (nhân vật thứ năm) – thực thể hộ vệ đấm liên hoàn và NGƯNG ĐỌNG THỜI GIAN trong một vùng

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

local COAT = C(236, 238, 245)
local NAVY = C(28, 40, 78)
local GOLD = C(255, 210, 90)
local CYAN = C(120, 230, 255)
local HAIR = C(190, 200, 225)

local ChronoConfig = {
	ClassId = "Chrono",
	ClassName = "Hộ Vệ Thời Gian",
	Color = C(255, 210, 90),

	MaxHealth = 160,
	AD = 26,
	AP = 0,
	WalkSpeed = 18,
	JumpPower = 52,
	Haste = 0,
	Crit = 0.10,

	ComboResetTime = 1.4,

	-- Thực thể Hộ Thể: hiện sau lưng khi chiến đấu, đấm theo đòn của chủ
	-- Scale = cỡ người của stand; TargetRange = tầm chọn mục tiêu quanh chủ (studs, ~2.5m); Ghosts = số tay ma khi ORA ORA
	Stand = { Offset = V(2.2, 0.8, 2.6), IdleFade = 3.0, Color = C(120, 190, 255), Scale = 1.25, TargetRange = 9, Ghosts = 28 },

	-- 5 đòn khớp rời kiểu Star Platinum (anim: ChronoStandAnims). HitDelay = giây từ lúc ra đòn đến lúc nắm đấm chạm (khớp đỉnh impact của anim)
	Combo = {
		{ Name = "Jab Thẳng Phải", Damage = 12, AdRatio = 0.7, Cooldown = 0.34, HitDelay = 0.12, Forward = 3.8, Box = V(5.5, 6, 7.5), Knock = 5, KnockUp = 0, Hitstun = 0.14 },
		{ Name = "Móc Ngang Trái", Damage = 13, AdRatio = 0.75, Cooldown = 0.34, HitDelay = 0.14, Forward = 3.6, Box = V(6.5, 6, 7), Knock = 6, KnockUp = 0, Hitstun = 0.15 },
		{ Name = "Móc Ngược Hất Tung", Damage = 18, AdRatio = 0.9, Cooldown = 0.4, HitDelay = 0.16, Forward = 3.2, Box = V(5.5, 8, 6.5), Knock = 8, KnockUp = 24, Hitstun = 0.3 },
		{ Name = "Đá Tống Ngang", Damage = 16, AdRatio = 0.85, Cooldown = 0.4, HitDelay = 0.17, Forward = 4.2, Box = V(5.5, 6, 8.5), Knock = 16, KnockUp = 0, Hitstun = 0.25 },
		{ Name = "ORA! Đấm Quyết Định", Damage = 28, AdRatio = 1.4, Cooldown = 0.6, HitDelay = 0.19, Forward = 4.4, Box = V(6.5, 7, 9.5), Knock = 30, KnockUp = 12, Hitstun = 0.45, IsFinisher = true },
	},

	Dash = { Name = "Lướt Thực Thể", Cooldown = 1.6, Speed = 64, Duration = 0.2, IFrameDuration = 0.24 },

	Skills = {
		Q = {
			Key = "Q", Name = "Loạt Đấm Liên Hoàn", Subtitle = "Thực thể tung loạt đấm cực nhanh về phía trước trong 0.9s, ~12 nhát",
			Kind = "Barrage", Cooldown = 9, Damage = 9, AdRatio = 0.45, ApRatio = 0, Mana = 25,
			Color = C(120, 190, 255),
			Hits = 12, Duration = 0.9, Forward = 5, Box = V(7, 7, 10), Knock = 3, FinalKnock = 26, FinalKnockUp = 14,
		},
		E = {
			Key = "E", Name = "Bước Nhảy Thời Gian", Subtitle = "Dịch chuyển tức thời 20 studs theo hướng nhìn, bất khả xâm phạm; kẻ bị chạm bị làm chậm 2s",
			Kind = "Step", Cooldown = 8, Damage = 24, AdRatio = 0.7, ApRatio = 0, Mana = 25,
			Color = C(160, 220, 255),
			Distance = 20, Width = 6, IFrame = 0.3, SlowTime = 2, SlowMult = 0.4, Knock = 10, KnockUp = 0,
		},
		R = {
			Key = "R", Name = "Cú Đấm Xuyên Thấu", Subtitle = "Dồn lực 0.4s rồi tung cú đấm xuyên thẳng tầm 28, xuyên mọi mục tiêu trên đường",
			Kind = "Pierce", Cooldown = 12, Damage = 70, AdRatio = 1.6, ApRatio = 0, Mana = 35,
			Color = C(255, 230, 140),
			Windup = 0.4, Range = 28, Width = 6, Knock = 40, KnockUp = 12, Stun = 0.8,
		},
		-- ĐẠI CHIÊU (SIGNATURE)
		F = {
			Key = "F", Name = "Thời Gian Ngưng Đọng", Subtitle = "Cô đọng thời gian trong cầu bán kính 60 suốt 5s: mọi thực thể bị đóng băng, sát thương lên chúng được tích trữ rồi bùng nổ x1.5 khi thời gian chuyển động lại. Trong lãnh địa: dùng chiêu không tốn năng lượng, hồi chiêu nhanh gấp ~3 lần",
			Kind = "Freeze", Cooldown = 35, Damage = 0, AdRatio = 0, ApRatio = 0, Mana = 90,
			Color = C(255, 220, 110),
			Radius = 60, Duration = 5, Windup = 0.6, StoreMult = 1.5, TickRate = 0.25,
			MaxTargets = 40, FreezeProjectiles = true, SelfSpeedBonus = 0.2,
			DomainFreeMana = true, DomainCooldownMult = 0.35, -- trong lãnh địa: không tốn mana, hồi chiêu còn 35%
			MissCooldown = 6, MissRefund = 0.6,
		},
	},
}

ChronoConfig.Look = {
	IsHuman = true,
	Skin = C(226, 196, 176),
	Skin2 = COAT,
	LegColor = NAVY,
	Accent = GOLD,
	Glow = CYAN,
	Decor = {
		-- Tóc bạc dựng ngược, băng đô vàng, đôi mắt xanh phát sáng
		D("Head", "Block", 1.4, 0.55, 1.4, 0, 0.6, 0, HAIR, "SmoothPlastic"),
		D("Head", "Block", 0.3, 0.7, 0.3, -0.4, 0.95, 0, HAIR, "SmoothPlastic", false, 0, 0, 20),
		D("Head", "Block", 0.3, 0.8, 0.3, 0.1, 1.0, 0, HAIR, "SmoothPlastic", false, 0, 0, -8),
		D("Head", "Block", 0.3, 0.7, 0.3, 0.45, 0.95, 0, HAIR, "SmoothPlastic", false, 0, 0, -22),
		D("Head", "Block", 1.36, 0.18, 1.36, 0, 0.3, 0, GOLD, "Metal"),
		D("Head", "Block", 0.22, 0.1, 0.06, -0.26, 0.05, -0.66, "G", "Neon", true),
		D("Head", "Block", 0.22, 0.1, 0.06, 0.26, 0.05, -0.66, "G", "Neon", true),
		-- Áo khoác dài trắng, huy hiệu đồng hồ vàng, thắt lưng xanh đậm
		D("Torso", "Block", 2.5, 0.3, 1.3, 0, 0.95, 0, COAT, "Fabric"),
		D("Torso", "Block", 2.1, 2.4, 0.18, 0, -0.1, 0.62, COAT, "Fabric", false, 5, 0, 0),
		D("Torso", "Block", 2.1, 0.3, 1.1, 0, -0.8, 0, NAVY, "Fabric"),
		D("Torso", "Block", 0.7, 0.7, 0.1, 0, 0.3, -0.62, GOLD, "Metal"),
		D("Torso", "Block", 0.12, 0.45, 0.06, 0, 0.35, -0.68, "G", "Neon", true),
		-- Găng tay và giày xanh đậm viền vàng
		D("Left Arm", "Block", 1.08, 0.8, 1.08, 0, -0.55, 0, NAVY, "Fabric"),
		D("Right Arm", "Block", 1.08, 0.8, 1.08, 0, -0.55, 0, NAVY, "Fabric"),
		D("Left Arm", "Block", 1.1, 0.12, 1.1, 0, -0.1, 0, GOLD, "Metal"),
		D("Right Arm", "Block", 1.1, 0.12, 1.1, 0, -0.1, 0, GOLD, "Metal"),
		D("Left Leg", "Block", 1.08, 0.8, 1.14, 0, -0.6, 0, NAVY, "Fabric"),
		D("Right Leg", "Block", 1.08, 0.8, 1.14, 0, -0.6, 0, NAVY, "Fabric"),
	},
}


-- Thể trạng: Drain = tốn/giây khi chạy, Regen = hồi/giây
ChronoConfig.Stamina = { Drain = 24, Regen = 12 }

-- Chuột phải: Parry = đỡ (bất tử ngắn + giảm sát thương), Evade = lướt né (bất tử ngắn)
ChronoConfig.RightClick = { Kind = "Parry", Cooldown = 3.0, Invuln = 0.45, Reduction = 0.4, ReductionTime = 0.4, Speed = 0, Duration = 0, Color = Color3.fromRGB(120, 220, 255) }
return ChronoConfig
