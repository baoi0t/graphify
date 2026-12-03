--!strict

-- Giao diện Túi Đồ (Inventory): xem 4 ô trang bị, chi tiết món đồ, chỉ số hiện tại và bán đồ.
-- Dữ liệu do server quản lý (ShopService); client chỉ nhận qua ShopSync và gửi yêu cầu qua ShopAction.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local BagConfig = require(ReplicatedStorage.Shared.Config.BagConfig)

local controllersFolder = script.Parent
local CameraController = require(controllersFolder:WaitForChild("CameraController") :: ModuleScript)
local ShopController = require(controllersFolder:WaitForChild("ShopController") :: ModuleScript)
local SelectController = require(controllersFolder:WaitForChild("SelectController") :: ModuleScript)

local InventoryController = {}

type SlotVisual = {
	Button: TextButton,
	Stroke: UIStroke,
	Icon: Frame,
	IconLetter: TextLabel,
	NameLabel: TextLabel,
	TierLabel: TextLabel,
	StatsLabel: TextLabel,
	SellLabel: TextLabel,
}

type TabVisual = {
	Button: TextButton,
	Stroke: UIStroke,
	CountLabel: TextLabel,
}

local WINDOW_W = 800
local WINDOW_H = 460
local WINDOW_OFFSET_Y = 16 -- đẩy cửa sổ xuống một chút để không đè lên thanh menu Roblox
local TOGGLE_KEY = Enum.KeyCode.K
local SELL_CONFIRM_SECONDS = 3
local DEFAULT_HINT = "Bấm vào một ô để xem chi tiết. Mua thêm trang bị tại Thương Nhân [G] hoặc Cửa Hàng [B]."

local COLOR_BG = Color3.fromRGB(16, 19, 28)
local COLOR_PANEL = Color3.fromRGB(24, 28, 42)
local COLOR_PANEL_HOVER = Color3.fromRGB(30, 35, 52)
local COLOR_PANEL_SELECTED = Color3.fromRGB(36, 42, 64)
local COLOR_DARK = Color3.fromRGB(12, 14, 22)
local COLOR_GOLD = Color3.fromRGB(255, 190, 65)
local COLOR_MUTED = Color3.fromRGB(130, 138, 155)
local COLOR_EMPTY_STROKE = Color3.fromRGB(60, 65, 82)
local COLOR_TEXT = Color3.fromRGB(220, 224, 235)
local COLOR_STAT = Color3.fromRGB(165, 235, 185)
local COLOR_SELL = Color3.fromRGB(175, 105, 35)
local COLOR_SELL_CONFIRM = Color3.fromRGB(205, 60, 60)
local COLOR_USE = Color3.fromRGB(48, 145, 82)

local localPlayer = Players.LocalPlayer
local shopActionRemote: RemoteEvent
local shopSyncRemote: RemoteEvent

local windowFrame: Frame
local goldLabel: TextLabel
local toastLabel: TextLabel
local slotVisuals: { SlotVisual } = {}
local statCells: { TextLabel } = {}
local detailEmpty: TextLabel
local detailContent: Frame
local detailName: TextLabel
local detailMeta: TextLabel
local detailStats: TextLabel
local detailPassiveName: TextLabel
local detailPassiveDesc: TextLabel
local detailSellBtn: TextButton
local slotGridFrame: Frame
local bagScroll: ScrollingFrame
local bagEmptyLabel: TextLabel
local tabButtons: { [string]: TabVisual } = {}
local selectBag: (string) -> ()

local currentGold = ItemConfig.StartingGold
local currentItems: { string } = {}
local currentStats: any = nil
local selectedIndex: number? = nil
local isOpen = false
local initialized = false
local toastToken = 0
local sellArmedIndex: number? = nil
local sellArmedAt = 0
local currentTab = "Equipment"
local currentBag: { [string]: number } = {}
local selectedBagId: string? = nil

local function create(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for key, value in props do
		(inst :: any)[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function addCorner(parent: Instance, radius: number): ()
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function addStroke(parent: Instance, color: Color3, thickness: number): UIStroke
	return create("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function createLabel(parent: Instance, props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = COLOR_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	return create("TextLabel", base, parent)
end

local function formatItemStats(st: ItemConfig.ItemStats, separator: string): string
	local parts: { string } = {}
	if st.AD and st.AD > 0 then
		table.insert(parts, string.format("+%d AD", st.AD))
	end
	if st.AP and st.AP > 0 then
		table.insert(parts, string.format("+%d AP", st.AP))
	end
	if st.HP and st.HP > 0 then
		table.insert(parts, string.format("+%d Máu", st.HP))
	end
	if st.AbilityHaste and st.AbilityHaste > 0 then
		table.insert(parts, string.format("+%d Hồi chiêu", st.AbilityHaste))
	end
	if st.CritChance and st.CritChance > 0 then
		table.insert(parts, string.format("+%d%% Chí mạng", math.round(st.CritChance * 100)))
	end
	if st.MoveSpeed and st.MoveSpeed > 0 then
		table.insert(parts, string.format("+%d Tốc độ", st.MoveSpeed))
	end
	return table.concat(parts, separator)
end

local function firstLetter(name: string): string
	local ok, codepoint = pcall(utf8.codepoint, name, 1)
	if ok and codepoint then
		return utf8.char(codepoint)
	end
	return "?"
end

local function getRefund(def: ItemConfig.ItemDefinition): number
	return math.round(def.Price * ItemConfig.SellRefundRatio)
end

local function showToast(text: string, isError: boolean): ()
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = text
	toastLabel.TextColor3 = if isError then Color3.fromRGB(255, 115, 115) else Color3.fromRGB(130, 240, 165)
	task.delay(3.5, function()
		if toastToken == myToken then
			toastLabel.Text = DEFAULT_HINT
			toastLabel.TextColor3 = COLOR_MUTED
		end
	end)
end

local function refreshStats(): ()
	local s: any = currentStats
	local mutedHex = COLOR_MUTED:ToHex()

	local function setCell(index: number, label: string, value: string, color: Color3): ()
		statCells[index].Text = string.format(
			'<font color="#%s">%s</font>  <font color="#%s"><b>%s</b></font>',
			mutedHex,
			label,
			color:ToHex(),
			value
		)
	end

	if type(s) ~= "table" then
		setCell(1, "AD", "—", COLOR_TEXT)
		setCell(2, "AP", "—", COLOR_TEXT)
		setCell(3, "Máu", "—", COLOR_TEXT)
		setCell(4, "Hồi chiêu", "—", COLOR_TEXT)
		setCell(5, "Chí mạng", "—", COLOR_TEXT)
		setCell(6, "Tốc độ", "—", COLOR_TEXT)
		return
	end

	local haste = s.AbilityHaste or 0
	local hastePct = math.round((1 - 100 / (100 + haste)) * 100)
	setCell(1, "AD", tostring(math.round(s.AD or 0)), Color3.fromRGB(255, 150, 90))
	setCell(2, "AP", tostring(math.round(s.AP or 0)), Color3.fromRGB(190, 140, 255))
	setCell(3, "Máu", tostring(math.round(s.MaxHP or 0)), Color3.fromRGB(110, 225, 140))
	setCell(4, "Hồi chiêu", string.format("%d (-%d%%)", math.round(haste), hastePct), Color3.fromRGB(110, 200, 255))
	setCell(5, "Chí mạng", string.format("%d%%", math.round((s.CritChance or 0) * 100)), Color3.fromRGB(255, 215, 90))
	setCell(6, "Tốc độ", tostring(math.round(s.WalkSpeed or 0)), Color3.fromRGB(150, 235, 210))
end

local function categoryName(categoryId: string): string
	for _, cat in BagConfig.Categories do
		if cat.Id == categoryId then
			return cat.Name
		end
	end
	return categoryId
end

local function refreshBagDetail(): ()
	local id = selectedBagId
	local def: BagConfig.BagItemDef? = if id then BagConfig.ById[id] else nil
	local count = if id then (currentBag[id] or 0) else 0

	if not def or count <= 0 then
		detailEmpty.Text = "Chọn một vật phẩm để xem chi tiết."
		detailEmpty.Text = "Chọn một ô có trang bị để xem chi tiết và nội tại."
		detailEmpty.Visible = true
		detailContent.Visible = false
		return
	end

	detailEmpty.Visible = false
	detailContent.Visible = true
	detailSellBtn.Visible = true
	detailName.Text = def.Name
	detailName.TextColor3 = def.Color
	detailMeta.Text = string.format("%s  •  %s  •  Số lượng x%d", categoryName(def.Category), def.Rarity, count)

	local use = def.Use
	if use and use.Kind == "Heal" then
		detailStats.Text = string.format("Dùng: hồi %d máu", use.Amount)
	elseif use and use.Kind == "Gold" then
		detailStats.Text = string.format("Dùng: nhận %d Vàng", use.Amount)
	else
		detailStats.Text = "Không thể dùng trực tiếp"
	end
	detailPassiveName.Text = "Mô tả"
	detailPassiveName.TextColor3 = def.Color
	detailPassiveDesc.Text = def.Desc

	detailSellBtn.Visible = use ~= nil
	detailSellBtn.Text = "Dùng 1 cái"
	detailSellBtn.BackgroundColor3 = COLOR_USE
end

local function refreshDetail(): ()
	if currentTab ~= "Equipment" then
		refreshBagDetail()
		return
	end

	local itemId: string? = if selectedIndex then currentItems[selectedIndex] else nil
	local def: ItemConfig.ItemDefinition? = if itemId then ItemConfig.ById[itemId] else nil

	if not def then
		detailEmpty.Visible = true
		detailContent.Visible = false
		return
	end

	detailEmpty.Visible = false
	detailContent.Visible = true
	detailName.Text = def.Name
	detailName.TextColor3 = def.Color
	detailMeta.Text = string.format("%s  •  %s  •  Giá gốc %dg", def.Tier or "Cơ Bản", def.Tag, def.Price)
	detailStats.Text = formatItemStats(def.Stats, "  •  ")
	detailPassiveName.Text = "Nội tại: " .. def.PassiveName
	detailPassiveName.TextColor3 = def.Color
	detailPassiveDesc.Text = def.PassiveDesc

	if sellArmedIndex == selectedIndex then
		detailSellBtn.Text = string.format("BẤM LẦN NỮA ĐỂ BÁN (+%dg)", getRefund(def))
		detailSellBtn.BackgroundColor3 = COLOR_SELL_CONFIRM
	else
		detailSellBtn.Text = string.format("Bán (+%dg)", getRefund(def))
		detailSellBtn.BackgroundColor3 = COLOR_SELL
	end
end

local function refreshSlots(): ()
	for i = 1, ItemConfig.MaxSlots do
		local slot = slotVisuals[i]
		local itemId: string? = currentItems[i]
		local def: ItemConfig.ItemDefinition? = if itemId then ItemConfig.ById[itemId] else nil
		local selected = (i == selectedIndex)

		if def then
			slot.NameLabel.Text = def.Name
			slot.NameLabel.TextColor3 = def.Color
			slot.TierLabel.Text = def.Tier or "Cơ Bản"
			slot.StatsLabel.Text = formatItemStats(def.Stats, ", ")
			slot.SellLabel.Text = string.format("Bán lại: +%dg", getRefund(def))
			slot.IconLetter.Text = firstLetter(def.Name)
			slot.IconLetter.TextColor3 = def.Color
			slot.Icon.BackgroundColor3 = def.Color:Lerp(Color3.new(0, 0, 0), 0.6)
			slot.Stroke.Color = def.Color
			slot.Stroke.Transparency = if selected then 0 else 0.45
			slot.Stroke.Thickness = if selected then 2.5 else 1.5
		else
			slot.NameLabel.Text = "Ô trống"
			slot.NameLabel.TextColor3 = COLOR_MUTED
			slot.TierLabel.Text = "Chưa trang bị"
			slot.StatsLabel.Text = ""
			slot.SellLabel.Text = ""
			slot.IconLetter.Text = "+"
			slot.IconLetter.TextColor3 = COLOR_MUTED
			slot.Icon.BackgroundColor3 = COLOR_DARK
			slot.Stroke.Color = COLOR_EMPTY_STROKE
			slot.Stroke.Transparency = if selected then 0.1 else 0.3
			slot.Stroke.Thickness = if selected then 2 else 1.5
		end
		slot.Button.BackgroundColor3 = if selected then COLOR_PANEL_SELECTED else COLOR_PANEL
	end
end

local function getBagList(categoryId: string): { BagConfig.BagItemDef }
	local list: { BagConfig.BagItemDef } = {}
	for _, def in BagConfig.Items do
		if def.Category == categoryId and (currentBag[def.Id] or 0) > 0 then
			table.insert(list, def)
		end
	end
	return list
end

local function countCategory(categoryId: string): number
	local total = 0
	for _, def in BagConfig.Items do
		if def.Category == categoryId then
			total += currentBag[def.Id] or 0
		end
	end
	return total
end

local function refreshTabs(): ()
	for _, cat in BagConfig.Categories do
		local tab = tabButtons[cat.Id]
		if tab then
			local selected = (cat.Id == currentTab)
			tab.Button.BackgroundColor3 = if selected then COLOR_PANEL_SELECTED else COLOR_PANEL
			tab.Stroke.Transparency = if selected then 0 else 0.6
			tab.Stroke.Thickness = if selected then 2 else 1.2
			tab.CountLabel.Text = if cat.Id == "Equipment"
				then string.format("%d / %d ô", #currentItems, ItemConfig.MaxSlots)
				else string.format("%d món", countCategory(cat.Id))
		end
	end
end

local function refreshBagGrid(): ()
	local isEquip = (currentTab == "Equipment")
	slotGridFrame.Visible = isEquip
	bagScroll.Visible = not isEquip
	bagEmptyLabel.Visible = false
	if isEquip then
		return
	end

	for _, child in bagScroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local list = getBagList(currentTab)

	-- Giữ lựa chọn hợp lệ trong tab hiện tại
	local valid = false
	for _, def in list do
		if def.Id == selectedBagId then
			valid = true
		end
	end
	if not valid then
		selectedBagId = if #list > 0 then list[1].Id else nil
	end

	if #list == 0 then
		local emptyText = "Trống."
		for _, cat in BagConfig.Categories do
			if cat.Id == currentTab then
				emptyText = cat.EmptyText
			end
		end
		bagEmptyLabel.Text = emptyText
		bagEmptyLabel.Visible = true
		return
	end

	for i, def in list do
		local selected = (def.Id == selectedBagId)
		local cell: TextButton = create("TextButton", {
			Name = "Bag_" .. def.Id,
			LayoutOrder = i,
			BackgroundColor3 = if selected then COLOR_PANEL_SELECTED else COLOR_PANEL,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, bagScroll)
		addCorner(cell, 10)
		local stroke = addStroke(cell, def.Color, if selected then 2.5 else 1.2)
		stroke.Transparency = if selected then 0 else 0.5

		local icon: Frame = create("Frame", {
			Size = UDim2.fromOffset(48, 48),
			Position = UDim2.new(0.5, -24, 0, 12),
			BackgroundColor3 = def.Color:Lerp(Color3.new(0, 0, 0), 0.6),
			BorderSizePixel = 0,
		}, cell)
		addCorner(icon, 10)
		createLabel(icon, {
			Size = UDim2.fromScale(1, 1),
			Font = Enum.Font.GothamBlack,
			TextSize = 24,
			TextColor3 = def.Color,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Text = firstLetter(def.Name),
		})

		local countBadge = createLabel(cell, {
			Size = UDim2.fromOffset(32, 16),
			Position = UDim2.new(1, -38, 0, 6),
			BackgroundTransparency = 0,
			BackgroundColor3 = COLOR_DARK,
			Font = Enum.Font.GothamBlack,
			TextSize = 11,
			TextColor3 = COLOR_GOLD,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Text = string.format("x%d", currentBag[def.Id] or 0),
		})
		addCorner(countBadge, 5)

		createLabel(cell, {
			Size = UDim2.new(1, -8, 0, 36),
			Position = UDim2.fromOffset(4, 66),
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextWrapped = true,
			TextColor3 = def.Color,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = def.Name,
		})

		cell.MouseButton1Click:Connect(function()
			selectBag(def.Id)
		end)
	end
end

local function useSelectedBag(): ()
	local id = selectedBagId
	if not id or (currentBag[id] or 0) <= 0 then
		return
	end
	shopActionRemote:FireServer({ Action = "UseItem", ItemId = id })
end

local function refresh(): ()
	if not windowFrame then
		return
	end
	goldLabel.Text = string.format("Vàng: %dg  |  Ô đồ: %d / %d", currentGold, #currentItems, ItemConfig.MaxSlots)
	refreshTabs()
	refreshBagGrid()
	refreshSlots()
	refreshDetail()
	refreshStats()
end

selectBag = function(id: string): ()
	selectedBagId = id
	refresh()
end

local function selectSlot(index: number): ()
	selectedIndex = index
	sellArmedIndex = nil
	refresh()
end

local function onSellPressed(): ()
	local index = selectedIndex
	if not index or not currentItems[index] then
		return
	end

	local now = os.clock()
	if sellArmedIndex == index and now - sellArmedAt < SELL_CONFIRM_SECONDS then
		sellArmedIndex = nil
		shopActionRemote:FireServer({ Action = "Sell", SlotIndex = index })
	else
		-- Lần bấm đầu chỉ "lên nòng", bấm lần hai trong vài giây mới bán thật (tránh bán nhầm)
		sellArmedIndex = index
		sellArmedAt = now
		local armedAt = now
		task.delay(SELL_CONFIRM_SECONDS, function()
			if sellArmedAt == armedAt and sellArmedIndex ~= nil then
				sellArmedIndex = nil
				refresh()
			end
		end)
	end
	refresh()
end

local function buildSlot(parent: Instance, index: number): SlotVisual
	local button: TextButton = create("TextButton", {
		Name = "Slot" .. index,
		LayoutOrder = index,
		BackgroundColor3 = COLOR_PANEL,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, parent)
	addCorner(button, 10)
	local stroke = addStroke(button, COLOR_EMPTY_STROKE, 1.5)

	local badge = createLabel(button, {
		Size = UDim2.fromOffset(22, 18),
		Position = UDim2.fromOffset(8, 7),
		BackgroundTransparency = 0,
		BackgroundColor3 = COLOR_DARK,
		Font = Enum.Font.GothamBlack,
		TextSize = 11,
		TextColor3 = COLOR_GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = tostring(index),
	})
	addCorner(badge, 5)

	local icon: Frame = create("Frame", {
		Size = UDim2.fromOffset(52, 52),
		Position = UDim2.fromOffset(10, 34),
		BackgroundColor3 = COLOR_DARK,
		BorderSizePixel = 0,
	}, button)
	addCorner(icon, 10)

	local iconLetter = createLabel(icon, {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		TextSize = 26,
		TextColor3 = COLOR_MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "+",
	})

	local nameLabel = createLabel(button, {
		Size = UDim2.new(1, -80, 0, 34),
		Position = UDim2.fromOffset(70, 33),
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = COLOR_MUTED,
		Text = "Ô trống",
	})

	local tierLabel = createLabel(button, {
		Size = UDim2.new(1, -80, 0, 16),
		Position = UDim2.fromOffset(70, 70),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = COLOR_MUTED,
		Text = "Chưa trang bị",
	})

	local statsLabel = createLabel(button, {
		Size = UDim2.new(1, -20, 0, 40),
		Position = UDim2.fromOffset(10, 94),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextWrapped = true,
		TextColor3 = COLOR_STAT,
	})

	local sellLabel = createLabel(button, {
		Size = UDim2.new(1, -20, 0, 16),
		Position = UDim2.new(0, 10, 1, -24),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(255, 205, 120),
	})

	button.MouseButton1Click:Connect(function()
		selectSlot(index)
	end)
	button.MouseEnter:Connect(function()
		if selectedIndex ~= index then
			button.BackgroundColor3 = COLOR_PANEL_HOVER
		end
	end)
	button.MouseLeave:Connect(function()
		if selectedIndex ~= index then
			button.BackgroundColor3 = COLOR_PANEL
		end
	end)

	return {
		Button = button,
		Stroke = stroke,
		Icon = icon,
		IconLetter = iconLetter,
		NameLabel = nameLabel,
		TierLabel = tierLabel,
		StatsLabel = statsLabel,
		SellLabel = sellLabel,
	}
end

local function buildUi(): ()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("BrawlerInventoryGui")
	if old then
		old:Destroy()
	end

	local gui: ScreenGui = create("ScreenGui", {
		Name = "BrawlerInventoryGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 21,
	}, playerGui)

	-- Nút mở túi đồ (dưới nút Cửa Hàng ở góc trên phải)
	local openBtn: TextButton = create("TextButton", {
		Name = "OpenInventoryButton",
		Size = UDim2.fromOffset(105, 28),
		Position = UDim2.new(1, -120, 0, 112),
		BackgroundColor3 = Color3.fromRGB(60, 105, 190),
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Túi Đồ [K]",
	}, gui)
	addCorner(openBtn, 7)
	openBtn.MouseButton1Click:Connect(function()
		InventoryController.Toggle()
	end)

	windowFrame = create("Frame", {
		Name = "InventoryWindow",
		Size = UDim2.fromOffset(WINDOW_W, WINDOW_H),
		Position = UDim2.new(0.5, 0, 0.5, WINDOW_OFFSET_Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COLOR_BG,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
	}, gui)
	addCorner(windowFrame, 14)
	addStroke(windowFrame, COLOR_GOLD, 2)

	-- Tự thu nhỏ khi màn hình nhỏ (điện thoại)
	local windowScale: UIScale = create("UIScale", {}, windowFrame)
	local function updateFitScale(): ()
		local size = gui.AbsoluteSize
		-- Chừa chỗ cho thanh menu Roblox ở trên cùng (IgnoreGuiInset = true)
		local fit = math.min(1, (size.X - 48) / WINDOW_W, (size.Y - 120) / WINDOW_H)
		windowScale.Scale = math.max(fit, 0.45)
	end
	updateFitScale()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFitScale)

	-- Header
	local header: Frame = create("Frame", {
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundColor3 = COLOR_PANEL,
		BorderSizePixel = 0,
	}, windowFrame)
	addCorner(header, 14)

	createLabel(header, {
		Size = UDim2.fromOffset(300, 52),
		Position = UDim2.fromOffset(18, 0),
		Font = Enum.Font.GothamBlack,
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 210, 90),
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "TÚI ĐỒ",
	})

	goldLabel = createLabel(header, {
		Size = UDim2.fromOffset(300, 52),
		Position = UDim2.new(1, -366, 0, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(255, 225, 105),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
	})

	local closeBtn: TextButton = create("TextButton", {
		Size = UDim2.fromOffset(38, 34),
		Position = UDim2.new(1, -50, 0, 9),
		BackgroundColor3 = Color3.fromRGB(190, 55, 55),
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "X",
	}, header)
	addCorner(closeBtn, 8)
	closeBtn.MouseButton1Click:Connect(function()
		InventoryController.SetOpen(false)
	end)

	toastLabel = createLabel(windowFrame, {
		Size = UDim2.new(1, -36, 0, 18),
		Position = UDim2.fromOffset(18, 56),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = COLOR_MUTED,
		Text = DEFAULT_HINT,
	})

	-- Lưới 2x2 ô trang bị (bên trái)
	local slotGrid: Frame = create("Frame", {
		Name = "SlotGrid",
		Size = UDim2.fromOffset(356, 332),
		Position = UDim2.fromOffset(114, 78),
		BackgroundTransparency = 1,
	}, windowFrame)
	create("UIGridLayout", {
		CellSize = UDim2.fromOffset(172, 160),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, slotGrid)

	slotVisuals = {}
	for i = 1, ItemConfig.MaxSlots do
		table.insert(slotVisuals, buildSlot(slotGrid, i))
	end

	-- Cột phải: chi tiết món đồ đang chọn
	slotGridFrame = slotGrid

	-- Lưới vật phẩm cuộn được cho các tab Quà Tặng / Đồ Ăn / Vật Phẩm / Nguyên Liệu
	bagScroll = create("ScrollingFrame", {
		Name = "BagScroll",
		Size = UDim2.fromOffset(356, 332),
		Position = UDim2.fromOffset(114, 78),
		BackgroundColor3 = COLOR_DARK,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.fromOffset(0, 0),
		Visible = false,
	}, windowFrame)
	addCorner(bagScroll, 10)
	create("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, bagScroll)
	create("UIGridLayout", {
		CellSize = UDim2.fromOffset(104, 108),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, bagScroll)

	bagEmptyLabel = createLabel(windowFrame, {
		Name = "BagEmpty",
		Size = UDim2.fromOffset(356, 332),
		Position = UDim2.fromOffset(114, 78),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = COLOR_MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
	})

	-- Cột tab dọc bên trái
	local tabColumn: Frame = create("Frame", {
		Name = "Tabs",
		Size = UDim2.fromOffset(86, 332),
		Position = UDim2.fromOffset(16, 78),
		BackgroundTransparency = 1,
	}, windowFrame)
	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabColumn)

	tabButtons = {}
	for order, cat in BagConfig.Categories do
		local tab: TextButton = create("TextButton", {
			Name = "Tab_" .. cat.Id,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundColor3 = COLOR_PANEL,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, tabColumn)
		addCorner(tab, 8)
		local tabStroke = addStroke(tab, cat.Color, 1.2)

		local bar: Frame = create("Frame", {
			Size = UDim2.new(0, 4, 1, -16),
			Position = UDim2.fromOffset(6, 8),
			BackgroundColor3 = cat.Color,
			BorderSizePixel = 0,
		}, tab)
		addCorner(bar, 2)

		createLabel(tab, {
			Size = UDim2.new(1, -18, 0, 32),
			Position = UDim2.fromOffset(16, 5),
			Font = Enum.Font.GothamBlack,
			TextSize = 11,
			TextWrapped = true,
			TextColor3 = cat.Color,
			TextYAlignment = Enum.TextYAlignment.Center,
			Text = cat.Name,
		})
		local countLabel = createLabel(tab, {
			Size = UDim2.new(1, -18, 0, 14),
			Position = UDim2.fromOffset(16, 37),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = COLOR_MUTED,
			Text = "0",
		})

		tab.MouseButton1Click:Connect(function()
			currentTab = cat.Id
			sellArmedIndex = nil
			refresh()
		end)

		tabButtons[cat.Id] = {
			Button = tab,
			Stroke = tabStroke,
			CountLabel = countLabel,
		}
	end

	local detailPanel: Frame = create("Frame", {
		Name = "DetailPanel",
		Size = UDim2.fromOffset(296, 190),
		Position = UDim2.fromOffset(486, 78),
		BackgroundColor3 = COLOR_PANEL,
		BorderSizePixel = 0,
	}, windowFrame)
	addCorner(detailPanel, 10)
	addStroke(detailPanel, COLOR_EMPTY_STROKE, 1.2)

	detailEmpty = createLabel(detailPanel, {
		Size = UDim2.new(1, -24, 1, -24),
		Position = UDim2.fromOffset(12, 12),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = COLOR_MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "Chọn một ô có trang bị để xem chi tiết và nội tại.",
	})

	detailContent = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, detailPanel)

	detailName = createLabel(detailContent, {
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.fromOffset(10, 8),
		Font = Enum.Font.GothamBlack,
		TextSize = 17,
	})
	detailMeta = createLabel(detailContent, {
		Size = UDim2.new(1, -20, 0, 16),
		Position = UDim2.fromOffset(10, 32),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = COLOR_MUTED,
	})
	detailStats = createLabel(detailContent, {
		Size = UDim2.new(1, -20, 0, 32),
		Position = UDim2.fromOffset(10, 52),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextWrapped = true,
		TextColor3 = COLOR_STAT,
	})
	detailPassiveName = createLabel(detailContent, {
		Size = UDim2.new(1, -20, 0, 16),
		Position = UDim2.fromOffset(10, 88),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
	})
	detailPassiveDesc = createLabel(detailContent, {
		Size = UDim2.new(1, -20, 0, 44),
		Position = UDim2.fromOffset(10, 106),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
	})

	detailSellBtn = create("TextButton", {
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.new(0, 10, 1, -38),
		BackgroundColor3 = COLOR_SELL,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "Bán",
	}, detailContent)
	addCorner(detailSellBtn, 7)
	detailSellBtn.MouseButton1Click:Connect(function()
		if currentTab == "Equipment" then
			onSellPressed()
		else
			useSelectedBag()
		end
	end)

	-- Cột phải: bảng chỉ số hiện tại
	local statsPanel: Frame = create("Frame", {
		Name = "StatsPanel",
		Size = UDim2.fromOffset(296, 134),
		Position = UDim2.fromOffset(486, 276),
		BackgroundColor3 = COLOR_PANEL,
		BorderSizePixel = 0,
	}, windowFrame)
	addCorner(statsPanel, 10)
	addStroke(statsPanel, COLOR_EMPTY_STROKE, 1.2)

	createLabel(statsPanel, {
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.fromOffset(10, 6),
		Font = Enum.Font.GothamBlack,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(255, 225, 145),
		Text = "CHỈ SỐ HIỆN TẠI",
	})

	local statsGrid: Frame = create("Frame", {
		Size = UDim2.fromOffset(276, 98),
		Position = UDim2.fromOffset(10, 28),
		BackgroundTransparency = 1,
	}, statsPanel)
	create("UIGridLayout", {
		CellSize = UDim2.fromOffset(134, 28),
		CellPadding = UDim2.fromOffset(8, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, statsGrid)

	statCells = {}
	for i = 1, 6 do
		local cell = createLabel(statsGrid, {
			LayoutOrder = i,
			BackgroundTransparency = 0,
			BackgroundColor3 = COLOR_DARK,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			RichText = true,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		addCorner(cell, 6)
		create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, cell)
		table.insert(statCells, cell)
	end

	-- Chân trang: gợi ý phím tắt
	createLabel(windowFrame, {
		Size = UDim2.new(1, -36, 0, 24),
		Position = UDim2.new(0, 18, 1, -32),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = COLOR_MUTED,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "[I] Mở / đóng túi đồ   •   [Ctrl] Hiện / khóa chuột   •   [B] Cửa hàng",
	})
end

function InventoryController.SetOpen(open: boolean, keepCursor: boolean?): ()
	if open == isOpen then
		return
	end
	isOpen = open
	windowFrame.Visible = open

	if open then
		if ShopController.IsOpen() then
			ShopController.SetOpen(false)
		end
		CameraController.SetCursorLocked(false)
		shopActionRemote:FireServer({ Action = "RequestSync" })
		if selectedIndex == nil and #currentItems > 0 then
			selectedIndex = 1
		end
		refresh()

		windowFrame.Position = UDim2.new(0.5, 0, 0.5, WINDOW_OFFSET_Y + 16)
		TweenService:Create(
			windowFrame,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0.5, WINDOW_OFFSET_Y) }
		):Play()
	else
		sellArmedIndex = nil
		if not keepCursor then
			CameraController.SetCursorLocked(true)
		end
	end
end

function InventoryController.Toggle(): ()
	InventoryController.SetOpen(not isOpen)
end

function InventoryController.IsOpen(): boolean
	return isOpen
end

function InventoryController.Init(): ()
	if initialized then
		return
	end
	initialized = true

	local remoteFolder = ReplicatedStorage:WaitForChild("Remote", 10)
	assert(remoteFolder, "[InventoryController] Không tìm thấy ReplicatedStorage.Remote")

	local actionObj = remoteFolder:WaitForChild("ShopAction", 10)
	local syncObj = remoteFolder:WaitForChild("ShopSync", 10)
	assert(actionObj and actionObj:IsA("RemoteEvent"), "[InventoryController] Thiếu RemoteEvent ShopAction")
	assert(syncObj and syncObj:IsA("RemoteEvent"), "[InventoryController] Thiếu RemoteEvent ShopSync")

	shopActionRemote = actionObj
	shopSyncRemote = syncObj

	buildUi()
	refresh()

	shopSyncRemote.OnClientEvent:Connect(function(data: any)
		if type(data) ~= "table" then
			return
		end
		if data.Gold ~= nil then
			currentGold = data.Gold
		end
		if type(data.Items) == "table" then
			currentItems = data.Items
		end
		if type(data.Stats) == "table" then
			currentStats = data.Stats
		end
		if type(data.Bag) == "table" then
			currentBag = data.Bag
		end
		-- Thương nhân mở cửa hàng -> nhường chỗ (cửa hàng tự khóa/mở chuột)
		if data.OpenShop == true and isOpen then
			InventoryController.SetOpen(false, true)
		end
		if type(data.Toast) == "string" and isOpen then
			showToast(data.Toast, data.IsError == true)
		end

		-- Giữ lựa chọn hợp lệ sau khi bán/mua; tự chọn món đầu tiên nếu chưa chọn gì
		if selectedIndex ~= nil and currentItems[selectedIndex] == nil then
			selectedIndex = if #currentItems > 0 then math.min(selectedIndex, #currentItems) else nil
			sellArmedIndex = nil
		end
		if selectedIndex == nil and #currentItems > 0 then
			selectedIndex = 1
		end
		refresh()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.KeyCode == TOGGLE_KEY and not UserInputService:GetFocusedTextBox() then
			-- Không mở túi đồ khi đang ở menu chọn nhân vật
			if not SelectController.IsOpen() then
				InventoryController.Toggle()
			end
			return
		end
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.M and isOpen then
			-- Phím M mở menu chọn nhân vật: đóng túi đồ nhưng không khóa chuột lại
			InventoryController.SetOpen(false, true)
		elseif input.KeyCode == Enum.KeyCode.B and isOpen then
			-- Phím B mở Cửa Hàng: đóng túi đồ nhưng không khóa chuột lại
			InventoryController.SetOpen(false, true)
		end
	end)

	shopActionRemote:FireServer({ Action = "RequestSync" })
end

return InventoryController
