--!strict

-- Cấu hình Túi Đồ phụ: Quà Tặng, Đồ Ăn, Vật Phẩm, Nguyên Liệu.
-- (Trang bị chiến đấu vẫn nằm trong ItemConfig; tab "Equipment" chỉ là tab hiển thị.)

export type UseEffect = {
	Kind: string, -- "Heal" (hồi máu) | "Gold" (nhận vàng)
	Amount: number,
}

export type CategoryDef = {
	Id: string,
	Name: string,
	Color: Color3,
	EmptyText: string,
}

export type BagItemDef = {
	Id: string,
	Name: string,
	Category: string,
	Rarity: string,
	Color: Color3,
	Desc: string,
	StackMax: number,
	Use: UseEffect?,
}

local BagConfig = {
	-- Vật phẩm khởi đầu của mỗi người chơi (để thấy các tab có đồ)
	StartingBag = {
		GiftBox = 2,
		RiceBall = 3,
		GrilledFish = 1,
		TeleportScroll = 1,
		IronOre = 5,
		MagicCrystal = 2,
	} :: { [string]: number },

	Categories = {
		{ Id = "Equipment", Name = "Trang Bị", Color = Color3.fromRGB(255, 190, 65), EmptyText = "Chưa có trang bị." },
		{ Id = "Gift", Name = "Quà Tặng", Color = Color3.fromRGB(255, 130, 170), EmptyText = "Chưa có quà tặng nào." },
		{ Id = "Food", Name = "Đồ Ăn", Color = Color3.fromRGB(255, 170, 80), EmptyText = "Chưa có đồ ăn nào." },
		{ Id = "Misc", Name = "Vật Phẩm", Color = Color3.fromRGB(120, 190, 255), EmptyText = "Chưa có vật phẩm nào." },
		{ Id = "Material", Name = "Nguyên Liệu", Color = Color3.fromRGB(130, 225, 150), EmptyText = "Chưa có nguyên liệu nào." },
	} :: { CategoryDef },

	Items = {
		-- ===== QUÀ TẶNG =====
		{
			Id = "GiftBox", Name = "Hộp Quà Nhỏ", Category = "Gift", Rarity = "Thường",
			Color = Color3.fromRGB(255, 130, 170), StackMax = 20,
			Desc = "Mở ra nhận ngay 150 Vàng.",
			Use = { Kind = "Gold", Amount = 150 },
		},
		{
			Id = "LuckyEnvelope", Name = "Bao Lì Xì May Mắn", Category = "Gift", Rarity = "Hiếm",
			Color = Color3.fromRGB(255, 90, 90), StackMax = 10,
			Desc = "Bao lì xì đỏ thắm, bên trong có 400 Vàng.",
			Use = { Kind = "Gold", Amount = 400 },
		},
		{
			Id = "FriendCharm", Name = "Bùa Tình Bạn", Category = "Gift", Rarity = "Hiếm",
			Color = Color3.fromRGB(255, 160, 220), StackMax = 10,
			Desc = "Món quà dành để tặng bạn bè (tính năng tặng quà sắp có).",
		},
		-- ===== ĐỒ ĂN =====
		{
			Id = "RiceBall", Name = "Cơm Nắm", Category = "Food", Rarity = "Thường",
			Color = Color3.fromRGB(240, 235, 215), StackMax = 20,
			Desc = "Nắm cơm đơn giản nhưng no bụng. Hồi 40 máu.",
			Use = { Kind = "Heal", Amount = 40 },
		},
		{
			Id = "GrilledFish", Name = "Cá Nướng", Category = "Food", Rarity = "Thường",
			Color = Color3.fromRGB(255, 170, 80), StackMax = 20,
			Desc = "Cá tươi nướng thơm lừng. Hồi 90 máu.",
			Use = { Kind = "Heal", Amount = 90 },
		},
		{
			Id = "HerbSoup", Name = "Canh Thảo Dược", Category = "Food", Rarity = "Hiếm",
			Color = Color3.fromRGB(120, 215, 130), StackMax = 10,
			Desc = "Canh hầm từ thảo dược quý. Hồi 160 máu.",
			Use = { Kind = "Heal", Amount = 160 },
		},
		-- ===== VẬT PHẨM =====
		{
			Id = "TeleportScroll", Name = "Cuộn Dịch Chuyển", Category = "Misc", Rarity = "Hiếm",
			Color = Color3.fromRGB(120, 190, 255), StackMax = 10,
			Desc = "Cuộn giấy phép thuật dùng cho tính năng dịch chuyển (sắp có).",
		},
		{
			Id = "NoviceBadge", Name = "Huy Hiệu Tân Thủ", Category = "Misc", Rarity = "Thường",
			Color = Color3.fromRGB(190, 200, 215), StackMax = 1,
			Desc = "Huy hiệu chứng nhận bạn đã bước chân vào thế giới này.",
		},
		-- ===== NGUYÊN LIỆU =====
		{
			Id = "IronOre", Name = "Quặng Sắt", Category = "Material", Rarity = "Thường",
			Color = Color3.fromRGB(170, 180, 195), StackMax = 99,
			Desc = "Quặng sắt thô, nguyên liệu rèn vũ khí và giáp cơ bản.",
		},
		{
			Id = "MagicCrystal", Name = "Tinh Thể Ma Lực", Category = "Material", Rarity = "Hiếm",
			Color = Color3.fromRGB(175, 110, 255), StackMax = 99,
			Desc = "Tinh thể chứa ma lực, dùng để chế tạo vật phẩm phép thuật.",
		},
		{
			Id = "WolfFang", Name = "Nanh Sói", Category = "Material", Rarity = "Thường",
			Color = Color3.fromRGB(235, 230, 215), StackMax = 99,
			Desc = "Chiếc nanh sắc nhọn rơi ra từ sói hoang.",
		},
		{
			Id = "AncientHerb", Name = "Thảo Dược Cổ", Category = "Material", Rarity = "Hiếm",
			Color = Color3.fromRGB(110, 225, 140), StackMax = 99,
			Desc = "Loại thảo dược hiếm mọc ở nơi linh khí dồi dào.",
		},
	} :: { BagItemDef },
}

local byId: { [string]: BagItemDef } = {}
for _, item in BagConfig.Items do
	byId[item.Id] = item
end
BagConfig.ById = byId

table.freeze(BagConfig)

return BagConfig
