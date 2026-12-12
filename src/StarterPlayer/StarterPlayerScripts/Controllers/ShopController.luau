--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)

local controllersFolder = script.Parent
local CameraController = require(controllersFolder:WaitForChild("CameraController") :: ModuleScript)

local ShopController = {}

local localPlayer = Players.LocalPlayer
local shopActionRemote: RemoteEvent
local shopSyncRemote: RemoteEvent

local shopModal: Frame
local goldLabel: TextLabel
local toastLabel: TextLabel
local equippedCards: { Frame } = {}
local statsSummaryLabel: TextLabel
local scalingSummaryLabel: TextLabel
local itemActionButtons: { [string]: TextButton } = {}

local currentGold = ItemConfig.StartingGold
local currentItems: { string } = {}
local currentStats: any = nil
local isOpen = false
local onSyncHudCallback: ((number, { string }, any) -> ())? = nil

local function formatItemStats(st: ItemConfig.ItemStats): string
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
	return table.concat(parts, "  •  ")
end

local function refreshShopView(): ()
	if not shopModal then
		return
	end

	goldLabel.Text = string.format("Vàng: %dg  |  Ô đồ: %d / %d", currentGold, #currentItems, ItemConfig.MaxSlots)

	for i = 1, ItemConfig.MaxSlots do
		local card = equippedCards[i]
		local itemId = currentItems[i]
		local nameLbl = card:FindFirstChild("ItemName") :: TextLabel
		local passiveLbl = card:FindFirstChild("ItemPassive") :: TextLabel
		local sellBtn = card:FindFirstChild("SellBtn") :: TextButton
		local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke

		if itemId and ItemConfig.ById[itemId] then
			local def = ItemConfig.ById[itemId]
			nameLbl.Text = def.Name
			nameLbl.TextColor3 = def.Color
			passiveLbl.Text = string.format("[%s] %s", def.PassiveName, formatItemStats(def.Stats))
			sellBtn.Visible = true
			sellBtn.Text = string.format("Bán (+%dg)", math.round(def.Price * ItemConfig.SellRefundRatio))
			stroke.Color = def.Color
		else
			nameLbl.Text = string.format("Ô Trang Bị #%d (Trống)", i)
			nameLbl.TextColor3 = Color3.fromRGB(130, 138, 155)
			passiveLbl.Text = "Mua trang bị bên trái để lắp vào ô này"
			sellBtn.Visible = false
			stroke.Color = Color3.fromRGB(60, 65, 82)
		end
	end

	for _, def in ItemConfig.Items do
		local btn = itemActionButtons[def.Id]
		if btn then
			if #currentItems >= ItemConfig.MaxSlots then
				btn.Text = "ĐẦY 4 MÓN"
				btn.BackgroundColor3 = Color3.fromRGB(70, 72, 85)
			elseif currentGold < def.Price then
				btn.Text = string.format("%dg", def.Price)
				btn.BackgroundColor3 = Color3.fromRGB(95, 52, 52)
			else
				btn.Text = string.format("MUA (%dg)", def.Price)
				btn.BackgroundColor3 = Color3.fromRGB(48, 145, 82)
			end
		end
	end

	if currentStats then
		local hastePct = math.round((1 - 100 / (100 + (currentStats.AbilityHaste or 0))) * 100)
		statsSummaryLabel.Text = string.format(
			"AD: %d  |  AP: %d  |  Máu: %d\nHồi chiêu: %d (-%d%% CD)  |  Chí mạng: %d%%  |  Tốc độ: %d",
			currentStats.AD or 0,
			currentStats.AP or 0,
			currentStats.MaxHP or 150,
			currentStats.AbilityHaste or 0,
			hastePct,
			math.round((currentStats.CritChance or 0) * 100),
			currentStats.WalkSpeed or 18
		)

		local ad = currentStats.AD or BrawlerConfig.BaseAD
		local ap = currentStats.AP or 0
		local bonusHp = currentStats.BonusHP or 0
		local char = localPlayer.Character
		if char and char:GetAttribute("ClassId") == "Omni" then
			local alienId = char:GetAttribute("AlienId")
			local alien = if alienId then OmniConfig.ById[alienId] else nil
			if alien then
				local fin = alien.Combo[#alien.Combo]
				local function dmg(k: string): number
					return math.round(OmniConfig.SkillDamage(alien.Skills[k], ad, ap, bonusHp))
				end
				scalingSummaryLabel.Text = string.format(
					"Scaling %s:\n• M1 (Hit cuối): %d dmg  •  Q: %d  •  E: %d\n• R: %d  •  F: %d",
					alien.Name,
					math.round(fin.Damage + ad * fin.AdRatio),
					dmg("Q"), dmg("E"), dmg("R"), dmg("F")
				)
			else
				scalingSummaryLabel.Text = "Dạng người: hãy biến hình (phím 1-0 / T) để dùng chiêu alien."
			end
			return
		end
		if char and char:GetAttribute("ClassId") == "Chrono" then
			local C: any = ChronoConfig
			local c = C.Combo
			local s = C.Skills
			scalingSummaryLabel.Text = string.format(
				"Scaling Hộ Vệ Thời Gian:\n• Combo: %d / %d / %d / %d  •  Q: %d/nhát\n• E: %d  •  R: %d  •  F: tích trữ x%.1f",
				math.round(c[1].Damage + ad * c[1].AdRatio),
				math.round(c[2].Damage + ad * c[2].AdRatio),
				math.round(c[3].Damage + ad * c[3].AdRatio),
				math.round(c[4].Damage + ad * c[4].AdRatio),
				math.round(s.Q.Damage + ad * s.Q.AdRatio),
				math.round(s.E.Damage + ad * s.E.AdRatio),
				math.round(s.R.Damage + ad * s.R.AdRatio),
				s.F.StoreMult
			)
			return
		end
		if char and char:GetAttribute("ClassId") == "Phantom" then
			local P: any = PhantomConfig
			local c = P.Combo
			local s = P.Skills
			scalingSummaryLabel.Text = string.format(
				"Scaling Sát Thủ: \nCombo: %d / %d / %d / %d (Ám sát x%.1f)\nQ: %d  •  R: %d/phi đao  •  F: %d/nhát, kết liễu %d",
				math.round(c[1].Damage + ad * c[1].AdRatio),
				math.round(c[2].Damage + ad * c[2].AdRatio),
				math.round(c[3].Damage + ad * c[3].AdRatio),
				math.round(c[4].Damage + ad * c[4].AdRatio),
				P.BackstabMult,
				math.round(s.Q.Damage + ad * s.Q.AdRatio),
				math.round(s.R.Damage + ad * s.R.AdRatio),
				math.round(s.F.Damage + ad * s.F.AdRatio),
				math.round(s.F.FinalDamage + ad * s.F.FinalAdRatio)
			)
			return
		end
		if char and char:GetAttribute("ClassId") == "Gunslinger" then
			local G: any = GunslingerConfig
			local s = G.Skills
			local shot = G.Shot.Damage + ad * G.Shot.AdRatio
			scalingSummaryLabel.Text = string.format(
				"Scaling Cao Bồi:\n• M1: %d (Phát 6: %d)  •  Q: %d/phát  •  E: %d\n• R: %d  •  F Phán Quyết: %d",
				math.round(shot),
				math.round(shot * G.SixthShot.DamageMult),
				math.round(s.Q.Damage + ad * s.Q.AdRatio),
				math.round(s.E.Damage + ad * s.E.AdRatio),
				math.round(s.R.Damage + ad * s.R.AdRatio),
				math.round(s.F.Damage + ad * s.F.AdRatio)
			)
			return
		end
		local q = BrawlerConfig.Skills.Q
		local e = BrawlerConfig.Skills.E
		local r = BrawlerConfig.Skills.R
		local f = BrawlerConfig.Skills.F
		local m1_4 = BrawlerConfig.ComboHits[4]
		scalingSummaryLabel.Text = string.format(
			"Scaling hiện tại:\n• M1 (Hit 4): %d dmg  •  Q (x6): %d/cú\n• E: %d dmg  •  R: %d dmg  •  F: %d dmg",
			math.round(m1_4.Damage + ad * m1_4.AdRatio),
			math.round(q.Damage + ad * q.AdRatio + ap * q.ApRatio),
			math.round(e.Damage + ad * e.AdRatio + ap * e.ApRatio),
			math.round(r.Damage + ad * r.AdRatio + ap * r.ApRatio + bonusHp * r.HpRatio),
			math.round(f.Damage + ad * f.AdRatio + ap * f.ApRatio)
		)
	end
end

function ShopController.SetOpen(open: boolean): ()
	isOpen = open
	if shopModal then
		shopModal.Visible = open
	end
	if open then
		local ok, SelectController = pcall(function()
			return require(script.Parent:WaitForChild("SelectController") :: ModuleScript)
		end)
		if ok and SelectController and SelectController.IsOpen() then
			SelectController.Close()
		end
		CameraController.SetCursorLocked(false)
		shopActionRemote:FireServer({ Action = "RequestSync" })
		refreshShopView()
	else
		CameraController.SetCursorLocked(true)
	end
end

function ShopController.Toggle(): ()
	ShopController.SetOpen(not isOpen)
end

function ShopController.IsOpen(): boolean
	return isOpen
end

local function buildShopUi(): ()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("BrawlerShopGui")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "BrawlerShopGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	gui.Parent = playerGui

	shopModal = Instance.new("Frame")
	shopModal.Name = "ShopModal"
	shopModal.Size = UDim2.fromOffset(820, 520)
	shopModal.Position = UDim2.fromScale(0.5, 0.54)
	shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
	shopModal.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
	shopModal.BackgroundTransparency = 0.04
	shopModal.BorderSizePixel = 0
	shopModal.Visible = false
	shopModal.Parent = gui

	local shopScale = Instance.new("UIScale")
	shopScale.Parent = shopModal
	local function updateShopScale()
		local size = gui.AbsoluteSize
		local fit = math.min(1, (size.X - 48) / 820, (size.Y - 120) / 520)
		shopScale.Scale = math.max(fit, 0.45)
	end
	updateShopScale()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateShopScale)

	local modalCorner = Instance.new("UICorner")
	modalCorner.CornerRadius = UDim.new(0, 14)
	modalCorner.Parent = shopModal

	local modalStroke = Instance.new("UIStroke")
	modalStroke.Color = Color3.fromRGB(255, 190, 65)
	modalStroke.Thickness = 2
	modalStroke.Parent = shopModal

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 54)
	header.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	header.BorderSizePixel = 0
	header.Parent = shopModal

	local hCorner = Instance.new("UICorner")
	hCorner.CornerRadius = UDim.new(0, 14)
	hCorner.Parent = header

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromOffset(330, 54)
	title.Position = UDim2.fromOffset(18, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 210, 90)
	title.Text = "CỬA HÀNG TRANG BỊ (TỐI ĐA 4 MÓN)"
	title.Parent = header

	goldLabel = Instance.new("TextLabel")
	goldLabel.Size = UDim2.fromOffset(320, 54)
	goldLabel.Position = UDim2.new(1, -390, 0, 0)
	goldLabel.BackgroundTransparency = 1
	goldLabel.Font = Enum.Font.GothamBold
	goldLabel.TextSize = 15
	goldLabel.TextXAlignment = Enum.TextXAlignment.Right
	goldLabel.TextColor3 = Color3.fromRGB(255, 225, 105)
	goldLabel.Text = "Vàng: 1200g  |  Ô đồ: 0 / 4"
	goldLabel.Parent = header

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(38, 34)
	closeBtn.Position = UDim2.new(1, -50, 0, 10)
	closeBtn.BackgroundColor3 = Color3.fromRGB(190, 55, 55)
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBlack
	closeBtn.TextSize = 15
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.Text = "X"
	closeBtn.Parent = header

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 8)
	cCorner.Parent = closeBtn
	closeBtn.MouseButton1Click:Connect(function()
		ShopController.SetOpen(false)
	end)

	-- Toast thông báo mua/bán
	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, -36, 0, 22)
	toastLabel.Position = UDim2.fromOffset(18, 56)
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 12
	toastLabel.TextXAlignment = Enum.TextXAlignment.Left
	toastLabel.TextColor3 = Color3.fromRGB(130, 240, 165)
	toastLabel.Text = "Mẹo: Đánh hình nhân để kiếm thêm Vàng. Nhấn [B] hoặc [Esc/X] để đóng cửa hàng."
	toastLabel.Parent = shopModal

	-- Danh sách trang bị bên trái
	local catalogScroll = Instance.new("ScrollingFrame")
	catalogScroll.Size = UDim2.new(0.58, -22, 1, -96)
	catalogScroll.Position = UDim2.fromOffset(16, 82)
	catalogScroll.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
	catalogScroll.BorderSizePixel = 0
	catalogScroll.ScrollBarThickness = 6
	catalogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	catalogScroll.CanvasSize = UDim2.fromOffset(0, 0)
	catalogScroll.Parent = shopModal

	local catCorner = Instance.new("UICorner")
	catCorner.CornerRadius = UDim.new(0, 10)
	catCorner.Parent = catalogScroll

	local catLayout = Instance.new("UIListLayout")
	catLayout.Padding = UDim.new(0, 8)
	catLayout.Parent = catalogScroll

	local catPad = Instance.new("UIPadding")
	catPad.PaddingTop = UDim.new(0, 8)
	catPad.PaddingBottom = UDim.new(0, 8)
	catPad.PaddingLeft = UDim.new(0, 8)
	catPad.PaddingRight = UDim.new(0, 10)
	catPad.Parent = catalogScroll

	for _, def in ItemConfig.Sorted do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 96)
		row.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
		row.BorderSizePixel = 0
		row.Parent = catalogScroll

		local rCorner = Instance.new("UICorner")
		rCorner.CornerRadius = UDim.new(0, 8)
		rCorner.Parent = row

		local rStroke = Instance.new("UIStroke")
		rStroke.Color = def.Color
		rStroke.Thickness = 1.2
		rStroke.Transparency = 0.35
		rStroke.Parent = row

		local iconBar = Instance.new("Frame")
		iconBar.Size = UDim2.new(0, 8, 1, -12)
		iconBar.Position = UDim2.fromOffset(6, 6)
		iconBar.BackgroundColor3 = def.Color
		iconBar.BorderSizePixel = 0
		iconBar.Parent = row
		local icCorner = Instance.new("UICorner")
		icCorner.CornerRadius = UDim.new(0, 4)
		icCorner.Parent = iconBar

		local iName = Instance.new("TextLabel")
		iName.Size = UDim2.new(1, -130, 0, 22)
		iName.Position = UDim2.fromOffset(22, 6)
		iName.BackgroundTransparency = 1
		iName.Font = Enum.Font.GothamBlack
		iName.TextSize = 14
		iName.TextXAlignment = Enum.TextXAlignment.Left
		iName.TextColor3 = def.Color
		iName.Text = string.format("%s  [%s • %s]", def.Name, def.Tier or "Cao Cấp", def.Tag)
		iName.Parent = row

		local iStats = Instance.new("TextLabel")
		iStats.Size = UDim2.new(1, -130, 0, 18)
		iStats.Position = UDim2.fromOffset(22, 27)
		iStats.BackgroundTransparency = 1
		iStats.Font = Enum.Font.GothamBold
		iStats.TextSize = 11
		iStats.TextXAlignment = Enum.TextXAlignment.Left
		iStats.TextColor3 = Color3.fromRGB(165, 235, 185)
		iStats.Text = formatItemStats(def.Stats)
		iStats.Parent = row

		local iPassive = Instance.new("TextLabel")
		iPassive.Size = UDim2.new(1, -130, 0, 44)
		iPassive.Position = UDim2.fromOffset(22, 45)
		iPassive.BackgroundTransparency = 1
		iPassive.Font = Enum.Font.Gotham
		iPassive.TextSize = 11
		iPassive.TextWrapped = true
		iPassive.TextXAlignment = Enum.TextXAlignment.Left
		iPassive.TextYAlignment = Enum.TextYAlignment.Top
		iPassive.TextColor3 = Color3.fromRGB(220, 224, 235)
		iPassive.Text = string.format("Nội tại - %s: %s", def.PassiveName, def.PassiveDesc)
		iPassive.Parent = row

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.fromOffset(98, 34)
		buyBtn.Position = UDim2.new(1, -108, 0.5, -17)
		buyBtn.BackgroundColor3 = Color3.fromRGB(48, 145, 82)
		buyBtn.BorderSizePixel = 0
		buyBtn.Font = Enum.Font.GothamBlack
		buyBtn.TextSize = 12
		buyBtn.TextColor3 = Color3.new(1, 1, 1)
		buyBtn.Text = string.format("MUA (%dg)", def.Price)
		buyBtn.Parent = row
		local bCorner = Instance.new("UICorner")
		bCorner.CornerRadius = UDim.new(0, 7)
		bCorner.Parent = buyBtn

		itemActionButtons[def.Id] = buyBtn
		buyBtn.MouseButton1Click:Connect(function()
			shopActionRemote:FireServer({ Action = "Buy", ItemId = def.Id })
		end)
	end

	-- Cột phải: 4 Ô trang bị & Chỉ số Scaling
	local rightCol = Instance.new("Frame")
	rightCol.Size = UDim2.new(0.42, -16, 1, -96)
	rightCol.Position = UDim2.new(0.58, 4, 0, 82)
	rightCol.BackgroundTransparency = 1
	rightCol.Parent = shopModal

	equippedCards = {}
	for i = 1, ItemConfig.MaxSlots do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 62)
		card.Position = UDim2.fromOffset(0, (i - 1) * 68)
		card.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		card.BorderSizePixel = 0
		card.Parent = rightCol

		local cCor = Instance.new("UICorner")
		cCor.CornerRadius = UDim.new(0, 8)
		cCor.Parent = card

		local cStr = Instance.new("UIStroke")
		cStr.Color = Color3.fromRGB(60, 65, 82)
		cStr.Thickness = 1.4
		cStr.Parent = card

		local nLbl = Instance.new("TextLabel")
		nLbl.Name = "ItemName"
		nLbl.Size = UDim2.new(1, -96, 0, 22)
		nLbl.Position = UDim2.fromOffset(10, 6)
		nLbl.BackgroundTransparency = 1
		nLbl.Font = Enum.Font.GothamBlack
		nLbl.TextSize = 13
		nLbl.TextXAlignment = Enum.TextXAlignment.Left
		nLbl.TextColor3 = Color3.fromRGB(130, 138, 155)
		nLbl.Text = string.format("Ô Trang Bị #%d (Trống)", i)
		nLbl.Parent = card

		local pLbl = Instance.new("TextLabel")
		pLbl.Name = "ItemPassive"
		pLbl.Size = UDim2.new(1, -96, 0, 28)
		pLbl.Position = UDim2.fromOffset(10, 28)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.Gotham
		pLbl.TextSize = 10
		pLbl.TextWrapped = true
		pLbl.TextXAlignment = Enum.TextXAlignment.Left
		pLbl.TextColor3 = Color3.fromRGB(195, 200, 215)
		pLbl.Text = "Trống"
		pLbl.Parent = card

		local sellBtn = Instance.new("TextButton")
		sellBtn.Name = "SellBtn"
		sellBtn.Size = UDim2.fromOffset(78, 28)
		sellBtn.Position = UDim2.new(1, -86, 0.5, -14)
		sellBtn.BackgroundColor3 = Color3.fromRGB(175, 105, 35)
		sellBtn.BorderSizePixel = 0
		sellBtn.Font = Enum.Font.GothamBold
		sellBtn.TextSize = 11
		sellBtn.TextColor3 = Color3.new(1, 1, 1)
		sellBtn.Text = "Bán"
		sellBtn.Visible = false
		sellBtn.Parent = card
		local sCor = Instance.new("UICorner")
		sCor.CornerRadius = UDim.new(0, 6)
		sCor.Parent = sellBtn

		sellBtn.MouseButton1Click:Connect(function()
			shopActionRemote:FireServer({ Action = "Sell", SlotIndex = i })
		end)

		table.insert(equippedCards, card)
	end

	local statsBox = Instance.new("Frame")
	statsBox.Size = UDim2.new(1, 0, 0, 146)
	statsBox.Position = UDim2.fromOffset(0, 276)
	statsBox.BackgroundColor3 = Color3.fromRGB(20, 23, 34)
	statsBox.BorderSizePixel = 0
	statsBox.Parent = rightCol

	local sbCor = Instance.new("UICorner")
	sbCor.CornerRadius = UDim.new(0, 8)
	sbCor.Parent = statsBox

	statsSummaryLabel = Instance.new("TextLabel")
	statsSummaryLabel.Size = UDim2.new(1, -16, 0, 52)
	statsSummaryLabel.Position = UDim2.fromOffset(8, 6)
	statsSummaryLabel.BackgroundTransparency = 1
	statsSummaryLabel.Font = Enum.Font.GothamBold
	statsSummaryLabel.TextSize = 11
	statsSummaryLabel.TextWrapped = true
	statsSummaryLabel.TextXAlignment = Enum.TextXAlignment.Left
	statsSummaryLabel.TextYAlignment = Enum.TextYAlignment.Top
	statsSummaryLabel.TextColor3 = Color3.fromRGB(255, 230, 145)
	statsSummaryLabel.Text = "Đang tải chỉ số..."
	statsSummaryLabel.Parent = statsBox

	scalingSummaryLabel = Instance.new("TextLabel")
	scalingSummaryLabel.Size = UDim2.new(1, -16, 0, 82)
	scalingSummaryLabel.Position = UDim2.fromOffset(8, 58)
	scalingSummaryLabel.BackgroundTransparency = 1
	scalingSummaryLabel.Font = Enum.Font.GothamMedium
	scalingSummaryLabel.TextSize = 11
	scalingSummaryLabel.TextWrapped = true
	scalingSummaryLabel.TextXAlignment = Enum.TextXAlignment.Left
	scalingSummaryLabel.TextYAlignment = Enum.TextYAlignment.Top
	scalingSummaryLabel.TextColor3 = Color3.fromRGB(165, 215, 255)
	scalingSummaryLabel.Text = "Đang tải scaling..."
	scalingSummaryLabel.Parent = statsBox
end

function ShopController.Init(onSyncHud: ((number, { string }, any) -> ())?): ()
	onSyncHudCallback = onSyncHud

	local remoteFolder = ReplicatedStorage:WaitForChild("Remote", 10)
	assert(remoteFolder, "[ShopController] Không tìm thấy ReplicatedStorage.Remote")

	local actionObj = remoteFolder:WaitForChild("ShopAction", 10)
	local syncObj = remoteFolder:WaitForChild("ShopSync", 10)
	assert(actionObj and actionObj:IsA("RemoteEvent"), "[ShopController] Thiếu RemoteEvent ShopAction")
	assert(syncObj and syncObj:IsA("RemoteEvent"), "[ShopController] Thiếu RemoteEvent ShopSync")

	shopActionRemote = actionObj
	shopSyncRemote = syncObj

	buildShopUi()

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
		if data.OpenShop == true then
			ShopController.SetOpen(true)
		end
		if type(data.Toast) == "string" and toastLabel then
			toastLabel.Text = data.Toast
			toastLabel.TextColor3 = if data.IsError then Color3.fromRGB(255, 115, 115) else Color3.fromRGB(130, 240, 165)
		end

		refreshShopView()
		if onSyncHudCallback then
			onSyncHudCallback(currentGold, currentItems, currentStats)
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			ShopController.Toggle()
		end
	end)

	shopActionRemote:FireServer({ Action = "RequestSync" })
end

return ShopController
