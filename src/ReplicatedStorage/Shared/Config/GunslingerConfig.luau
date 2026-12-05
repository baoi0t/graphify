--!nonstrict
-- GunslingerConfig: Tay Súng Cao Bồi (nhân vật thứ ba) – súng lục hitscan, Dấu Tử Thần và đại chiêu sát thương cực khủng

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

local HAT = C(96, 62, 38)
local LEATHER = C(72, 48, 33)
local BOOT = C(58, 38, 27)
local PONCHO = C(178, 124, 78)
local VEST = C(88, 58, 40)
local STEEL = C(74, 78, 90)
local BRASS = C(214, 172, 72)
local WOOD = C(112, 72, 42)
local BANDANA = C(190, 46, 46)
local SHIRT = C(188, 56, 46)

local GunslingerConfig = {
	ClassId = "Gunslinger",
	ClassName = "Tay Súng Cao Bồi",
	Color = C(255, 190, 70),

	MaxHealth = 140,
	AD = 20,
	AP = 0,
	WalkSpeed = 18,
	JumpPower = 50,
	Haste = 0,
	Crit = 0.10,

	ComboResetTime = 1.6,

	-- Hai súng hai tay: mỗi khẩu PerGun viên, hết sạch cả hai thì tự nạp ReloadTime giây
	Ammo = { PerGun = 6, Guns = 2, ReloadTime = 1.6 },

	-- Súng lục sáu viên: 5 phát thường + phát thứ sáu mạnh hơn hẳn
	Shot = { Damage = 11, AdRatio = 0.75, Range = 90, Radius = 1.3, Cooldown = 0.32, KnockbackForce = 6, Hitstun = 0.12 },
	SixthShot = { Name = "Phát Đạn Thứ Sáu", DamageMult = 2.1, Cooldown = 0.62, Knock = 26, KnockUp = 10, Hitstun = 0.3 },

	-- Dấu Tử Thần: mỗi phát trúng cộng 1 tầng, đại chiêu F tang sát thương theo số tầng
	Marks = { Max = 5, Duration = 6 },

	Passive = {
		Name = "Bản Năng Xạ Thủ",
		Desc = "Mỗi tầng Dấu Tử Thần trên mục tiêu giúp đòn bắn thường gây thêm 6% sát thương; hạ gục kẻ địch hồi lại 15% Mana.",
	},

	Dash = { Name = "Lăn Né Ngựa Hoang", Cooldown = 1.6, Speed = 64, Duration = 0.22, IFrameDuration = 0.26 },

	Skills = {
		Q = {
			Key = "Q", Name = "Bắn Nhanh Liên Hoàn", Subtitle = "Xả 6 phát đạn quét hình quạt trong 0.9s, mỗi phát cộng Dấu Tử Thần",
			Kind = "Fan", Cooldown = 6, Damage = 9, AdRatio = 0.38, ApRatio = 0, Mana = 25,
			Color = C(255, 205, 90),
			Shots = 6, Interval = 0.15, Spread = 14, Range = 70, Radius = 1.5, KnockLast = 30,
		},
		E = {
			Key = "E", Name = "Lộn Ngược Bắn Trả", Subtitle = "Lộn ra sau, bất tử 0.35s và bắn trả một phát đẩy lùi",
			Kind = "Roll", Cooldown = 7, Damage = 32, AdRatio = 0.75, ApRatio = 0, Mana = 25,
			Color = C(255, 150, 70),
			BackSpeed = 70, Duration = 0.3, IFrame = 0.35, ShotDelay = 0.14, Range = 60, Radius = 1.6, Knock = 44, KnockUp = 14, Stun = 0.5,
		},
		R = {
			Key = "R", Name = "Thuốc Nổ Dynamite", Subtitle = "Ném bó thuốc nổ, nổ sau 1.1s: hất tung và choáng diện rộng",
			Kind = "Dynamite", Cooldown = 10, Damage = 40, AdRatio = 0.9, ApRatio = 0, Mana = 35,
			Color = C(255, 110, 60),
			Distance = 36, Fuse = 1.1, Radius = 13, Knock = 36, KnockUp = 44, Stun = 0.9,
		},
		-- ĐẠI CHIÊU (SIGNATURE)
		F = {
			Key = "F", Name = "Phán Quyết Giờ Ngọ", Subtitle = "Bấm F để ngắm: tự đưa tâm lên từng mục tiêu để khóa, rồi bấm F / chuột trái để xả đạn hủy diệt",
			Kind = "Judgement", Cooldown = 38, Damage = 480, AdRatio = 3.5, ApRatio = 0, Mana = 80,
			Color = C(255, 225, 120),
			-- Chế độ ngắm: AimWindow giây để tự đưa tâm ngắm lên mục tiêu. Tâm ngắm nằm trên mục tiêu liên tục LockTime giây thì mục tiêu bị KHÓA
			AimWindow = 6, AimWalkSpeed = 5, WindupReduction = 0.6, Range = 400, MaxTargets = 8,
			LockTime = 0.3, LockAngle = 2.5, LockRadius = 2.6, FireDelay = 0.45, TargetStagger = 0.12,
			Rapid = { Shots = 6, Damage = 35, AdRatio = 0.6, Interval = 0.1 },
			MarkBonus = 0.12, ExecuteBelow = 0.35, ExecuteBonus = 0.4,
			Splash = { Radius = 8, Ratio = 0.35 },
			Knock = 60, KnockUp = 40, Stun = 1.2, MissCooldown = 6, MissRefund = 0.6,
		},
	},
}

-- Ngoại hình cao bồi (dựng bằng AlienMorph, dạng người)
GunslingerConfig.Look = {
	IsHuman = true,
	Skin = C(232, 184, 150),
	Skin2 = SHIRT,
	LegColor = C(64, 86, 128),
	Accent = C(255, 190, 70),
	Glow = C(255, 236, 160),
	Decor = {
		-- Nón cao bồi
		D("Head", "Cyl", 0.16, 2.5, 2.5, 0, 0.68, 0, HAT, "Leather", false, 0, 0, 90),
		D("Head", "Cyl", 0.95, 1.45, 1.45, 0, 1.12, 0, HAT, "Leather", false, 0, 0, 90),
		D("Head", "Cyl", 0.22, 1.5, 1.5, 0, 0.86, 0, "A", "Metal", false, 0, 0, 90),
		-- Khăn bịt mặt + 2 dải đuôi khăn bay phía sau đầu
		D("Head", "Block", 1.15, 0.42, 1.15, 0, -0.26, -0.05, BANDANA, "Fabric"),
		D("Head", "Block", 0.18, 0.75, 0.08, -0.18, -0.35, 0.65, BANDANA, "Fabric", false, 18, 0, -12),
		D("Head", "Block", 0.18, 0.85, 0.08, 0.18, -0.4, 0.68, BANDANA, "Fabric", false, 22, 0, 12),
		-- Khan quang co
		D("Torso", "Block", 1.5, 0.32, 1.25, 0, 0.98, 0, BANDANA, "Fabric"),
		-- Áo giốc da, sơ mi đỏ lộ ở giữa
		D("Torso", "Block", 2.06, 1.6, 1.06, 0, -0.1, 0, VEST, "Leather"),
		D("Torso", "Block", 0.5, 1.6, 0.1, 0, -0.1, -0.54, SHIRT, "Fabric"),
		-- Poncho vai và tấm che sau lưng
		D("Torso", "Block", 2.4, 0.45, 1.5, 0, 0.85, 0, PONCHO, "Fabric"),
		D("Torso", "Block", 2.0, 1.6, 0.12, 0, 0.1, 0.58, PONCHO, "Fabric", false, 8, 0, 0),
		-- Thắt lưng, khóa, bao đạn chéo, huy hiệu cảnh sát
		D("Torso", "Block", 2.1, 0.3, 1.1, 0, -0.82, 0, LEATHER, "Leather"),
		D("Torso", "Block", 0.42, 0.32, 0.1, 0, -0.82, -0.56, "G", "Metal"),
		D("Torso", "Block", 0.24, 2.2, 1.08, 0, 0, 0, LEATHER, "Leather", false, 0, 0, -35),
		D("Torso", "Block", 0.14, 0.3, 0.12, -0.22, 0.28, -0.56, BRASS, "Metal", false, 0, 0, -35),
		D("Torso", "Block", 0.14, 0.3, 0.12, 0.05, -0.02, -0.56, BRASS, "Metal", false, 0, 0, -35),
		-- Huy hiệu cảnh sát phát sáng & tua poncho
		D("Torso", "Block", 0.36, 0.36, 0.1, 0.55, 0.55, -0.6, "G", "Metal", true, 0, 0, 45),
		D("Torso", "Block", 2.1, 0.14, 0.14, 0, -0.7, 0.62, "A", "Fabric", true, 8, 0, 0),
		-- Gang tay da
		D("Left Arm", "Block", 1.08, 0.5, 1.08, 0, -0.78, 0, LEATHER, "Leather"),
		D("Right Arm", "Block", 1.08, 0.5, 1.08, 0, -0.78, 0, LEATHER, "Leather"),
		-- Giày bốt + cựa (bánh xe)
		D("Left Leg", "Block", 1.1, 0.75, 1.2, 0, -0.62, -0.04, BOOT, "Leather"),
		D("Right Leg", "Block", 1.1, 0.75, 1.2, 0, -0.62, -0.04, BOOT, "Leather"),
		D("Left Leg", "Ball", 0.24, 0.24, 0.24, 0, -0.8, 0.62, "G", "Metal"),
		D("Right Leg", "Ball", 0.24, 0.24, 0.24, 0, -0.8, 0.62, "G", "Metal"),
		-- Bao súng bên hông trái (khẩu thứ hai)
		D("Left Leg", "Block", 0.3, 0.9, 0.55, -0.5, 0.4, 0, LEATHER, "Leather"),
		D("Left Leg", "Block", 0.22, 0.32, 0.3, -0.5, 0.95, 0.04, WOOD, "Wood"),
		-- Khẩu revolver cầm tay phải (chỉ xuống dưới theo trục cánh tay; khi giơ lên thì nòng súng hướng phía trước)
		D("Right Arm", "Block", 0.26, 0.62, 0.34, 0, -1.0, -0.05, STEEL, "Metal"),
		D("Right Arm", "Block", 0.16, 0.95, 0.16, 0, -1.55, -0.06, STEEL, "Metal"),
		D("Right Arm", "Cyl", 0.4, 0.36, 0.36, 0, -1.05, -0.06, BRASS, "Metal", false, 0, 0, 90),
		D("Right Arm", "Block", 0.24, 0.5, 0.28, 0, -0.85, 0.22, WOOD, "Wood", false, -30, 0, 0),
		D("Right Arm", "Block", 0.2, 0.12, 0.2, 0, -2.05, -0.06, C(40, 40, 48), "Metal"),
	},
}


-- Thể trạng: Drain = tốn/giây khi chạy, Regen = hồi/giây
GunslingerConfig.Stamina = { Drain = 22, Regen = 14 }

-- Chuột phải: Parry = đỡ (bất tử ngắn + giảm sát thương), Evade = lướt né (bất tử ngắn)
GunslingerConfig.RightClick = { Kind = "Evade", Cooldown = 2.0, Invuln = 0.35, Reduction = 0, ReductionTime = 0, Speed = 55, Duration = 0.22, Color = Color3.fromRGB(230, 200, 140) }
return GunslingerConfig
