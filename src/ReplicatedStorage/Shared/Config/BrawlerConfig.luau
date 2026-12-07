--!strict

export type ComboHitConfig = {
	Name: string,
	Damage: number,
	AdRatio: number,
	Cooldown: number,
	HitboxSize: Vector3,
	ForwardOffset: number,
	KnockbackForce: number,
	KnockUpForce: number,
	Hitstun: number,
	IsFinisher: boolean,
}

export type SkillConfig = {
	Key: "Q" | "E" | "R" | "F",
	Name: string,
	Subtitle: string,
	Cooldown: number,
	Damage: number,
	AdRatio: number,
	ApRatio: number,
	HpRatio: number,
	Color: Color3,
}

local BrawlerConfig = {
	ClassId = "Brawler",
	ClassName = "Võ Sư Hỏa Quyền",
	MaxHealth = 150,
	BaseAD = 18,
	BaseAP = 0,
	BaseCritChance = 0.05,
	BaseAbilityHaste = 0,
	BaseWalkSpeed = 18,
	JumpPower = 50,
	CritMultiplier = 1.65,

	ComboResetTime = 1.25,
	ComboHits = {
		{
			Name = "Trực Quyền",
			Damage = 10,
			AdRatio = 0.75,
			Cooldown = 0.28,
			HitboxSize = Vector3.new(5.5, 5.5, 6),
			ForwardOffset = 3.2,
			KnockbackForce = 14,
			KnockUpForce = 0,
			Hitstun = 0.28,
			IsFinisher = false,
		},
		{
			Name = "Hoành Quyền",
			Damage = 12,
			AdRatio = 0.85,
			Cooldown = 0.28,
			HitboxSize = Vector3.new(5.5, 5.5, 6),
			ForwardOffset = 3.4,
			KnockbackForce = 16,
			KnockUpForce = 0,
			Hitstun = 0.30,
			IsFinisher = false,
		},
		{
			Name = "Liên Hoàn Cước",
			Damage = 14,
			AdRatio = 0.95,
			Cooldown = 0.34,
			HitboxSize = Vector3.new(6.2, 5.5, 6.5),
			ForwardOffset = 3.6,
			KnockbackForce = 20,
			KnockUpForce = 10,
			Hitstun = 0.34,
			IsFinisher = false,
		},
		{
			Name = "Phá Sơn Quyền",
			Damage = 20,
			AdRatio = 1.30,
			Cooldown = 0.65,
			HitboxSize = Vector3.new(7, 6, 7.5),
			ForwardOffset = 4.0,
			KnockbackForce = 58,
			KnockUpForce = 22,
			Hitstun = 0.55,
			IsFinisher = true,
		},
	} :: { ComboHitConfig },

	Dash = {
		Name = "Thân Pháp Lướt",
		Cooldown = 1.6,
		Speed = 68,
		Duration = 0.22,
		IFrameDuration = 0.28,
	},

	Skills = {
		Q = {
			Key = "Q",
			Name = "Bạo Vũ Liên Quyền",
			Subtitle = "6 cú: 6 + 32% AD + 20% AP",
			Cooldown = 5.0,
			Damage = 6, -- mỗi cú đấm (6 cú)
			AdRatio = 0.32,
			ApRatio = 0.20,
			HpRatio = 0,
			Color = Color3.fromRGB(255, 130, 45),
		},
		E = {
			Key = "E",
			Name = "Thăng Long Quyền",
			Subtitle = "Hất tung: 28 + 90% AD + 55% AP",
			Cooldown = 7.0,
			Damage = 28,
			AdRatio = 0.90,
			ApRatio = 0.55,
			HpRatio = 0,
			Color = Color3.fromRGB(255, 195, 50),
		},
		R = {
			Key = "R",
			Name = "Địa Liệt Cước",
			Subtitle = "AoE: 40 + 75% AD + 70% AP + 12% BonusHP",
			Cooldown = 9.0,
			Damage = 40,
			AdRatio = 0.75,
			ApRatio = 0.70,
			HpRatio = 0.12,
			Color = Color3.fromRGB(255, 85, 55),
		},
		F = {
			Key = "F",
			Name = "Chân Khí Bùng Nổ",
			Subtitle = "Nova: 60 + 110% AD + 125% AP | Buff 8s",
			Cooldown = 28.0,
			Damage = 60,
			AdRatio = 1.10,
			ApRatio = 1.25,
			HpRatio = 0,
			Color = Color3.fromRGB(255, 225, 90),
		},
	} :: { [string]: SkillConfig },

	-- Cường hóa cấp THÀNH PHỐ: F bùng nổ diện rộng; trong Overdrive, Q/E/R được nâng tầm
	CityScale = {
		NovaRadius = 120,
		EdgeDamageMul = 0.5, -- sát thương còn lại ở mép bán kính
		Q = { Forward = 15, Box = Vector3.new(26, 18, 34) },
		E = { Forward = 16, Box = Vector3.new(30, 44, 36) },
		R = { Radius = 90 },
	},

	Overdrive = {
		Duration = 8.0,
		DamageMultiplier = 1.25,
		SpeedBonus = 6,
		BonusAD = 12,
		BonusAP = 15,
	},

	Passive = {
		Name = "Hỏa Ý Bất Diệt",
		Desc = "Mỗi đòn đánh trúng tích 1 tầng Hỏa Ý (tối đa 5 tầng, duy trì 5s): mỗi tầng tăng 4% sát thương và +2% Hút Máu.",
	},
}



-- Thể trạng: Drain = tốn/giây khi chạy, Regen = hồi/giây
BrawlerConfig.Stamina = { Drain = 20, Regen = 15 }

-- Chuột phải: Parry = đỡ (bất tử ngắn + giảm sát thương), Evade = lướt né (bất tử ngắn)
BrawlerConfig.RightClick = { Kind = "Parry", Cooldown = 2.5, Invuln = 0.3, Reduction = 0.6, ReductionTime = 0.5, Speed = 0, Duration = 0, Color = Color3.fromRGB(255, 190, 90) }
table.freeze(BrawlerConfig)
return BrawlerConfig
