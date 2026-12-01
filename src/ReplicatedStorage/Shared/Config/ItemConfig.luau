--!strict

export type ItemStats = {
	AD: number?,
	AP: number?,
	HP: number?,
	AbilityHaste: number?,
	CritChance: number?, -- 0.15 = 15%
	MoveSpeed: number?,
}

export type ItemDefinition = {
	Id: string,
	Name: string,
	Tag: string,
	Price: number,
	Color: Color3,
	Stats: ItemStats,
	PassiveName: string,
	PassiveDesc: string,
	Tier: string?,
}

local ItemConfig = {
	MaxSlots = 4,
	StartingGold = 1200,
	SellRefundRatio = 0.7,
	GoldPerHit = 18,
	GoldPerDummyKill = 140,

	Items = {
		{
			Id = "Bloodthirster",
			Name = "Huyết Kiếm",
			Tag = "Đấu Sĩ / Hút Máu",
			Price = 550,
			Color = Color3.fromRGB(220, 55, 65),
			Stats = {
				AD = 18,
				CritChance = 0.15,
			},
			PassiveName = "Hút Huyết",
			PassiveDesc = "Hồi máu bằng 14% sát thương gây ra từ mọi đòn đánh và chiêu thức.",
		},
		{
			Id = "TrinityForce",
			Name = "Tam Hợp Kiếm",
			Tag = "Đấu Sĩ / Kiếm Phép",
			Price = 750,
			Color = Color3.fromRGB(255, 195, 55),
			Stats = {
				AD = 16,
				HP = 60,
				AbilityHaste = 18,
				MoveSpeed = 2,
			},
			PassiveName = "Kiếm Phép",
			PassiveDesc = "Sau khi dùng chiêu (Q/E/R/F/Dash), đòn M1 kế tiếp gây thêm +100% AD sát thương bùng nổ.",
		},
		{
			Id = "IcebornGauntlet",
			Name = "Găng Tay Băng Giá",
			Tag = "Chống Chịu / Khống Chế",
			Price = 650,
			Color = Color3.fromRGB(95, 205, 255),
			Stats = {
				HP = 120,
				AP = 12,
				AbilityHaste = 22,
			},
			PassiveName = "Vùng Băng Giá",
			PassiveDesc = "Sau khi dùng chiêu, đòn M1 kế tiếp tạo vùng băng bán kính 10 gây thêm 18 + 45% AP sát thương.",
		},
		{
			Id = "RabadonsDeathcap",
			Name = "Mũ Phù Thủy",
			Tag = "Pháp Sư / Bùng Nổ AP",
			Price = 800,
			Color = Color3.fromRGB(175, 85, 255),
			Stats = {
				AP = 45,
			},
			PassiveName = "Khuếch Đại Ma Lực",
			PassiveDesc = "Tăng tổng Sức Mạnh Phép Thuật (AP) thêm +35%.",
		},
		{
			Id = "SunfireAegis",
			Name = "Khiên Thái Dương",
			Tag = "Đấu Sĩ / Đốt AoE",
			Price = 600,
			Color = Color3.fromRGB(255, 120, 40),
			Stats = {
				HP = 150,
				AbilityHaste = 12,
			},
			PassiveName = "Hiến Tế",
			PassiveDesc = "Mỗi 1s tỏa vòng lửa bán kính 9 studs, đốt 10 + 7% Máu Cộng Thêm sát thương phép.",
		},
		{
			Id = "YoumuusGhostblade",
			Name = "Kiếm Ma Youmuu",
			Tag = "Cơ Động / Tốc Độ",
			Price = 620,
			Color = Color3.fromRGB(205, 95, 245),
			Stats = {
				AD = 20,
				AbilityHaste = 12,
				MoveSpeed = 4,
			},
			PassiveName = "Bước Chân Bóng Ma",
			PassiveDesc = "Khi Dash nhận thêm +8 tốc độ chạy trong 2s và để lại vệt bóng ma.",
		},
		{
			Id = "BladeOfRuinedKing",
			Name = "Gươm Suy Vong",
			Tag = "Khắc Chế Máu Trâu",
			Price = 700,
			Color = Color3.fromRGB(65, 215, 175),
			Stats = {
				AD = 16,
				CritChance = 0.10,
			},
			PassiveName = "Lưỡi Kiếm Đổ Nát",
			PassiveDesc = "Đòn M1 gây thêm 6% máu hiện tại của mục tiêu thành sát thương vật lý (tối đa 55 lên quái/dummy).",
		},
		{
			Id = "BlackCleaver",
			Name = "Rìu Đen",
			Tag = "Phá Giáp / Đấu Sĩ",
			Price = 680,
			Color = Color3.fromRGB(240, 85, 55),
			Stats = {
				AD = 18,
				HP = 90,
				AbilityHaste = 24,
			},
			PassiveName = "Phá Giáp",
			PassiveDesc = "Mỗi đòn trúng tăng 1 tầng Phá Giáp (tối đa 5 tầng): mục tiêu chịu thêm 6%/tầng sát thương trong 4s.",
		},
		-- ===== CẤP THẤP (Cơ Bản) =====
		{
			Id = "TrainingSword", Name = "Kiếm Gỗ Tập Luyện", Tag = "Sát Thương", Price = 120,
			Color = Color3.fromRGB(190, 150, 100), Stats = { AD = 8 },
			PassiveName = "Cơ Bản", PassiveDesc = "Trang bị khởi đầu rẻ tiền, không có nội tại.",
		},
		{
			Id = "ApprenticeWand", Name = "Gậy Phép Học Việc", Tag = "Phép Thuật", Price = 130,
			Color = Color3.fromRGB(150, 130, 230), Stats = { AP = 12 },
			PassiveName = "Cơ Bản", PassiveDesc = "Trang bị khởi đầu cho pháp sư, không có nội tại.",
		},
		{
			Id = "ClothArmor", Name = "Áo Vải Thô", Tag = "Chống Chịu", Price = 100,
			Color = Color3.fromRGB(170, 175, 160), Stats = { HP = 50 },
			PassiveName = "Cơ Bản", PassiveDesc = "Tăng độ trâu nhẹ, không có nội tại.",
		},
		{
			Id = "LightBoots", Name = "Giày Cỏ Nhẹ", Tag = "Cơ Động", Price = 110,
			Color = Color3.fromRGB(120, 200, 130), Stats = { MoveSpeed = 3 },
			PassiveName = "Cơ Bản", PassiveDesc = "Chạy nhanh hơn một chút.",
		},
		{
			Id = "CooldownCharm", Name = "Bùa Tốc Chiêu", Tag = "Hồi Chiêu", Price = 140,
			Color = Color3.fromRGB(110, 190, 235), Stats = { AbilityHaste = 10 },
			PassiveName = "Cơ Bản", PassiveDesc = "Giảm thời gian hồi chiêu nhẹ.",
		},
		{
			Id = "HunterGloves", Name = "Găng Thợ Săn", Tag = "Chí Mạng", Price = 150,
			Color = Color3.fromRGB(215, 120, 90), Stats = { AD = 3, CritChance = 0.06 },
			PassiveName = "Cơ Bản", PassiveDesc = "Tăng nhẹ sát thương và tỉ lệ chí mạng.",
		},
		{
			Id = "VampiricRing", Name = "Nhẫn Hút Máu", Tag = "Hút Máu Nhẹ", Price = 220,
			Color = Color3.fromRGB(200, 70, 90), Stats = { AD = 8 },
			PassiveName = "Hút Máu Nhẹ", PassiveDesc = "Hồi máu bằng 6% sát thương gây ra từ mọi đòn đánh và chiêu thức.",
		},
		{
			Id = "OldCharm", Name = "Bùa Hộ Mệnh Cũ", Tag = "Cân Bằng", Price = 180,
			Color = Color3.fromRGB(210, 190, 120), Stats = { HP = 40, AP = 6 },
			PassiveName = "Cơ Bản", PassiveDesc = "Một chút máu và sức mạnh phép thuật.",
		},
		-- ===== CẤP TRUNG =====
		{
			Id = "SteelSword", Name = "Kiếm Thép Rèn", Tag = "Sát Thương / Cơ Động", Price = 320,
			Color = Color3.fromRGB(180, 190, 205), Stats = { AD = 14, MoveSpeed = 2 },
			PassiveName = "Không có", PassiveDesc = "Kiếm thép bền bỉ, sát thương ổn định.",
		},
		{
			Id = "AncientTome", Name = "Sách Phép Cổ", Tag = "Pháp Sư / Hồi Chiêu", Price = 340,
			Color = Color3.fromRGB(160, 110, 235), Stats = { AP = 24, AbilityHaste = 8 },
			PassiveName = "Không có", PassiveDesc = "Quyển sách cổ tăng sức mạnh phép thuật.",
		},
		{
			Id = "ChainMail", Name = "Giáp Xích Sắt", Tag = "Chống Chịu", Price = 330,
			Color = Color3.fromRGB(150, 160, 175), Stats = { HP = 110, AbilityHaste = 4 },
			PassiveName = "Không có", PassiveDesc = "Giáp xích dày, tăng máu đáng kể.",
		},
		{
			Id = "SwiftBoots", Name = "Giày Tốc Hành", Tag = "Cơ Động", Price = 300,
			Color = Color3.fromRGB(100, 220, 200), Stats = { MoveSpeed = 5, AbilityHaste = 8 },
			PassiveName = "Không có", PassiveDesc = "Chạy nhanh và hồi chiêu tốt hơn.",
		},
		{
			Id = "SharpScope", Name = "Kính Ngắm Sắc Bén", Tag = "Chí Mạng", Price = 380,
			Color = Color3.fromRGB(235, 160, 80), Stats = { AD = 10, CritChance = 0.12 },
			PassiveName = "Không có", PassiveDesc = "Tăng sát thương và chí mạng ổn định.",
		},
	} :: { ItemDefinition },
}

local byId: { [string]: ItemDefinition } = {}
for _, item in ItemConfig.Items do
	byId[item.Id] = item
	if not item.Tier then
		item.Tier = if item.Price >= 500 then "Cao Cấp" elseif item.Price >= 250 then "Trung Cấp" else "Cơ Bản"
	end
end
ItemConfig.ById = byId

-- Danh sách sắp xếp theo giá tăng dần (cấp thấp hiện trước)
local sorted: { ItemDefinition } = table.clone(ItemConfig.Items)
table.sort(sorted, function(a, b)
	return a.Price < b.Price
end)
ItemConfig.Sorted = sorted

table.freeze(ItemConfig)

return ItemConfig
