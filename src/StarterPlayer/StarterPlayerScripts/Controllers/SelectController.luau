--!nonstrict
-- SelectController: menu chọn nhân vật (xem trước 3D)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)
local AlienMorph = require(ReplicatedStorage.Shared.Modules.AlienMorph)
local CameraController = require(script.Parent:WaitForChild("CameraController"))

local SelectController = {}

local localPlayer = Players.LocalPlayer
local isOpen = false
local gui, group, openBtn
local onSelectCb = nil
local brawlerPreview = nil
local omniPreview = nil
local gunslingerPreview = nil
local phantomPreview = nil

local BRAWLER_COLOR = Color3.fromRGB(255, 130, 45)
local OMNI_COLOR = Color3.fromRGB(70, 255, 150)
local CARD_W = 235

local function make(class, props, parent)
	local inst = Instance.new(class)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function anchorAll(model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
end

local function makeViewport(parent, camPos, lookAt, fov)
	local vp = make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(150, 150, 165),
		LightColor = Color3.fromRGB(255, 244, 230),
		LightDirection = Vector3.new(0.3, -0.8, 1),
	}, parent)
	local cam = make("Camera", { FieldOfView = fov, CFrame = CFrame.lookAt(camPos, lookAt) }, vp)
	vp.CurrentCamera = cam
	return vp
end

local function hex(c)
	return "#" .. c:ToHex()
end

----------------------------------------------------------------
-- Thẻ nhân vật
----------------------------------------------------------------
local function buildCard(parent, x, info)
	local card = make("Frame", {
		Size = UDim2.fromOffset(CARD_W, 462),
		Position = UDim2.fromOffset(x, 92),
		BackgroundColor3 = Color3.fromRGB(17, 20, 31),
		BorderSizePixel = 0,
	}, parent)
	corner(card, 14)
	local stroke = make("UIStroke", { Color = info.Color, Thickness = 2, Transparency = 0.15 }, card)

	local pv = make("Frame", {
		Size = UDim2.new(1, -20, 0, 170),
		Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Color3.fromRGB(10, 12, 20),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, card)
	corner(pv, 10)
	make("UIGradient", {
		Color = ColorSequence.new(info.Color:Lerp(Color3.new(0, 0, 0), 0.8), Color3.fromRGB(10, 12, 20)),
		Rotation = 90,
	}, pv)

	make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 30),
		Position = UDim2.fromOffset(12, 186),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = info.Color,
		Text = info.Name,
	}, card)
	make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 212),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(170, 178, 200),
		Text = info.Role,
	}, card)
	make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 74),
		Position = UDim2.fromOffset(12, 242),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(225, 228, 240),
		Text = info.Desc,
	}, card)

	-- chip chỉ số
	for i, chip in info.Chips do
		local c = make("TextLabel", {
			Size = UDim2.fromOffset((CARD_W - 40) / 3, 24),
			Position = UDim2.fromOffset(12 + (i - 1) * ((CARD_W - 40) / 3 + 8), 320),
			BackgroundColor3 = Color3.fromRGB(28, 32, 48),
			BorderSizePixel = 0,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = info.Color,
			Text = chip,
		}, card)
		corner(c, 6)
	end

	make("TextLabel", {
		Size = UDim2.new(1, -24, 0, 62),
		Position = UDim2.fromOffset(12, 350),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		RichText = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(200, 205, 222),
		Text = info.Skills,
	}, card)

	local btn = make("TextButton", {
		Size = UDim2.new(1, -24, 0, 36),
		Position = UDim2.new(0, 12, 1, -46),
		BackgroundColor3 = info.Color,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(14, 16, 22),
		Text = "CHỌN NHÂN VẬT NÀY",
		AutoButtonColor = true,
	}, card)
	corner(btn, 9)

	btn.MouseButton1Click:Connect(function()
		if onSelectCb then
			onSelectCb(info.ClassId)
		end
		SelectController.Close()
	end)
	card.MouseEnter:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.15), { Thickness = 3.6, Transparency = 0 }):Play()
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.15), { Thickness = 2, Transparency = 0.15 }):Play()
	end)

	return card, pv
end

----------------------------------------------------------------
-- Xem trước
----------------------------------------------------------------
local function setupBrawlerPreview(pv)
	local vp = makeViewport(pv, Vector3.new(0, 0.9, -10), Vector3.new(0, 0.2, 0), 38)
	local model
	local previews = ReplicatedStorage.Shared:FindFirstChild("Previews")
	local src = previews and previews:FindFirstChild("Brawler")
	if src then
		model = src:Clone()
	else
		model = AlienMorph.BuildRig("BrawlerPreview")
		AlienMorph.Apply(model, OmniConfig.Human, true)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	model.Parent = vp
	if not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChild("HumanoidRootPart")
	end
	model:PivotTo(CFrame.new())
	anchorAll(model)
	brawlerPreview = { Model = model }
end

local function setupOmniPreview(pv, card)
	local vp = makeViewport(pv, Vector3.new(0, 1.0, -10.5), Vector3.new(0, 0.5, 0), 38)
	local model = AlienMorph.BuildRig("OmniPreview")
	AlienMorph.Apply(model, OmniConfig.Human, true)
	model.Parent = vp

	local nameLbl = make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 26),
		Position = UDim2.new(0, 8, 1, -50),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = OMNI_COLOR,
		TextStrokeTransparency = 0.5,
		Text = "Dạng người",
		ZIndex = 5,
	}, pv)
	local subLbl = make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 16),
		Position = UDim2.new(0, 8, 1, -26),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(200, 208, 225),
		Text = "Đeo Đồng Hồ Prism để biến hình",
		ZIndex = 5,
	}, pv)

	local dots = {}
	local dotRow = make("Frame", { Size = UDim2.fromOffset(11 * 16, 8), Position = UDim2.new(0.5, -88, 0, 8), BackgroundTransparency = 1, ZIndex = 5 }, pv)
	for i = 0, 10 do
		local d = make("Frame", {
			Size = UDim2.fromOffset(12, 6),
			Position = UDim2.fromOffset(i * 16, 0),
			BackgroundColor3 = Color3.fromRGB(70, 76, 96),
			BorderSizePixel = 0,
			ZIndex = 5,
		}, dotRow)
		corner(d, 3)
		dots[i] = d
	end

	omniPreview = { Model = model, Index = -1, NextAt = 0, Name = nameLbl, Sub = subLbl, Dots = dots }
end

local function showOmniForm(index)
	local pr = omniPreview
	if not pr then
		return
	end
	local def = if index == 0 then OmniConfig.Human else OmniConfig.Aliens[index]
	pr.Model:PivotTo(CFrame.new())
	AlienMorph.Apply(pr.Model, def, true)
	pr.Index = index
	local color = if index == 0 then OMNI_COLOR else def.Color
	pr.Name.Text = if index == 0 then "Dạng người" else (def.Name .. "  •  " .. def.Title)
	pr.Name.TextColor3 = color
	pr.Sub.Text = if index == 0 then "Đeo Đồng Hồ Prism để biến hình" else ("Nguyên tố: " .. def.Element .. "  •  " .. def.Desc)
	for i, d in pr.Dots do
		local col = if i == 0 then OMNI_COLOR else OmniConfig.Aliens[i].Color
		d.BackgroundColor3 = if i == index then col else Color3.fromRGB(60, 66, 86)
		d.Size = if i == index then UDim2.fromOffset(12, 8) else UDim2.fromOffset(12, 6)
	end
end

local function setupPhantomPreview(pv)
	local vp = makeViewport(pv, Vector3.new(0, 1.0, -10.5), Vector3.new(0, 0.5, 0), 38)
	local model = AlienMorph.BuildRig("PhantomPreview")
	AlienMorph.Apply(model, PhantomConfig.Look, true)
	model.Parent = vp
	phantomPreview = { Model = model }
end

local chronoPreview = nil

local function setupChronoPreview(pv)
	local vp = makeViewport(pv, Vector3.new(0, 1.0, -10.5), Vector3.new(0, 0.5, 0), 38)
	local model = AlienMorph.BuildRig("ChronoPreview")
	AlienMorph.Apply(model, ChronoConfig.Look, true)
	model.Parent = vp
	chronoPreview = { Model = model }
end

local function setupGunslingerPreview(pv)
	local vp = makeViewport(pv, Vector3.new(0, 1.0, -10.5), Vector3.new(0, 0.5, 0), 38)
	local model = AlienMorph.BuildRig("GunslingerPreview")
	AlienMorph.Apply(model, GunslingerConfig.Look, true)
	model.Parent = vp
	gunslingerPreview = { Model = model }
end

local function onRender(dt)
	if not isOpen then
		return
	end
	local t = os.clock()
	if phantomPreview then
		phantomPreview.Model:PivotTo(CFrame.new(0, math.sin(t * 1.9) * 0.09, 0) * CFrame.Angles(0, t * 0.7, 0))
	end
	if chronoPreview then
		chronoPreview.Model:PivotTo(CFrame.new(0, math.sin(t * 2.0) * 0.09, 0) * CFrame.Angles(0, t * 0.65, 0))
	end
	if gunslingerPreview then
		gunslingerPreview.Model:PivotTo(CFrame.new(0, math.sin(t * 2.1) * 0.09, 0) * CFrame.Angles(0, t * 0.75, 0))
	end
	if brawlerPreview then
		brawlerPreview.Model:PivotTo(CFrame.new(0, math.sin(t * 2) * 0.08, 0) * CFrame.Angles(0, t * 0.7, 0))
	end
	if omniPreview then
		if t >= omniPreview.NextAt then
			omniPreview.NextAt = t + 2.4
			showOmniForm((omniPreview.Index + 1) % 11)
		end
		omniPreview.Model:PivotTo(CFrame.new(0, math.sin(t * 2.2) * 0.1, 0) * CFrame.Angles(0, -t * 0.8, 0))
	end
end

----------------------------------------------------------------
-- Giao diện chính
----------------------------------------------------------------
local function build()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("CharacterSelectGui")
	if old then
		old:Destroy()
	end
	gui = make("ScreenGui", { Name = "CharacterSelectGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)

	openBtn = make("TextButton", {
		Size = UDim2.fromOffset(150, 28),
		Position = UDim2.fromOffset(18, 50),
		BackgroundColor3 = Color3.fromRGB(24, 26, 38),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(235, 238, 250),
		Text = "Đổi Nhân Vật [M]",
	}, gui)
	corner(openBtn, 7)
	make("UIStroke", { Color = Color3.fromRGB(110, 120, 160), Thickness = 1.2 }, openBtn)
	openBtn.MouseButton1Click:Connect(function()
		SelectController.Toggle()
	end)

	group = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 8, 14),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
	}, gui)

	local container = make("Frame", {
		Size = UDim2.fromOffset(1230, 570),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, group)
	local scale = make("UIScale", {}, container)
	local function updateScale()
		local cam = Workspace.CurrentCamera
		if cam then
			local vp = cam.ViewportSize
			scale.Scale = math.clamp(math.min(vp.X / 1290, vp.Y / 620), 0.45, 1.2)
		end
	end
	updateScale()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, 8),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 36,
		TextColor3 = Color3.fromRGB(255, 240, 210),
		Text = "CHỌN NHÂN VẬT",
	}, container)
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 54),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(170, 178, 205),
		Text = "Mỗi nhân vật có lối chơi, bộ chiêu, hiệu ứng và animation riêng.",
	}, container)

	local closeBtn = make("TextButton", {
		Size = UDim2.fromOffset(36, 32),
		Position = UDim2.new(1, -36, 0, 10),
		BackgroundColor3 = Color3.fromRGB(190, 55, 55),
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "X",
	}, container)
	corner(closeBtn, 8)
	closeBtn.MouseButton1Click:Connect(function()
		SelectController.Close()
	end)

	local B = BrawlerConfig.Skills
	local _, pvB = buildCard(container, 10, {
		ClassId = "Brawler", Color = BRAWLER_COLOR, Name = BrawlerConfig.ClassName, Role = "Cận chiến • Tốc độ cao • Combo",
		Desc = "Võ sư dùng hỏa quyền: combo 4 đòn, lướt né bất tử, 4 chiêu hỏa quyền và trạng thái Chân Khí cường hóa. Dễ làm quen, sát thương ổn định.",
		Chips = {
			string.format("Máu %d", BrawlerConfig.MaxHealth),
			string.format("AD %d", BrawlerConfig.BaseAD),
			string.format("Tốc độ %d", BrawlerConfig.BaseWalkSpeed),
		},
		Skills = string.format(
			"<font color='%s'><b>Q</b></font> %s   <font color='%s'><b>E</b></font> %s\n<font color='%s'><b>R</b></font> %s   <font color='%s'><b>F</b></font> %s",
			hex(B.Q.Color), B.Q.Name, hex(B.E.Color), B.E.Name, hex(B.R.Color), B.R.Name, hex(B.F.Color), B.F.Name
		),
	})
	local names = {}
	for _, a in OmniConfig.Aliens do
		table.insert(names, string.format("<font color='%s'>%s</font>", hex(a.Color), a.Name))
	end
	local cardO, pvO = buildCard(container, 255, {
		ClassId = "Omni", Color = OMNI_COLOR, Name = OmniConfig.ClassName, Role = "Biến hình • 10 alien • Linh hoạt",
		Desc = "Đeo Đồng Hồ Prism và biến thành 1 trong 10 alien (phím 1-0). Mỗi alien có 4 chiêu riêng, hiệu ứng và kiểu chiến đấu khác nhau.",
		Chips = { "10 alien", string.format("%ds / lần biến", OmniConfig.FormDuration), "4 chiêu / alien" },
		Skills = table.concat(names, "  •  "),
	})

	local G = GunslingerConfig.Skills
	local _, pvG = buildCard(container, 500, {
		ClassId = "Gunslinger", Color = GunslingerConfig.Color, Name = GunslingerConfig.ClassName, Role = "Tầm xa • Hitscan • Sát thương bùng nổ",
		Desc = "Tay súng viễn tây: súng lục 6 viên, tích Dấu Tử Thần rồi kết liễu bằng đại chiêu Phán Quyết Giờ Ngọ với sát thương cực khủng.",
		Chips = {
			string.format("Máu %d", GunslingerConfig.MaxHealth),
			string.format("AD %d", GunslingerConfig.AD),
			string.format("Tốc độ %d", GunslingerConfig.WalkSpeed),
		},
		Skills = string.format(
			"<font color='%s'><b>Q</b></font> %s   <font color='%s'><b>E</b></font> %s\n<font color='%s'><b>R</b></font> %s   <font color='%s'><b>F</b></font> %s",
			hex(G.Q.Color), G.Q.Name, hex(G.E.Color), G.E.Name, hex(G.R.Color), G.R.Name, hex(G.F.Color), G.F.Name
		),
	})

	local PS = PhantomConfig.Skills
	local _, pvP = buildCard(container, 745, {
		ClassId = "Phantom", Color = PhantomConfig.Color, Name = PhantomConfig.ClassName, Role = "Ám sát • Tàng hình • Cận chiến",
		Desc = "Sát thủ bóng tối: ẩn thân khi đứng yên, ra đòn Phục Kích từ hư vô, hiện ra sau lưng kẻ địch và xóa sổ bằng Màn Đêm Tuyệt Đối.",
		Chips = {
			string.format("Máu %d", PhantomConfig.MaxHealth),
			string.format("AD %d", PhantomConfig.AD),
			string.format("Tốc độ %d", PhantomConfig.WalkSpeed),
		},
		Skills = string.format(
			"<font color='%s'><b>Q</b></font> %s   <font color='%s'><b>E</b></font> %s\n<font color='%s'><b>R</b></font> %s   <font color='%s'><b>F</b></font> %s",
			hex(PS.Q.Color), PS.Q.Name, hex(PS.E.Color), PS.E.Name, hex(PS.R.Color), PS.R.Name, hex(PS.F.Color), PS.F.Name
		),
	})

	local CS = ChronoConfig.Skills
	local _, pvC = buildCard(container, 990, {
		ClassId = "Chrono", Color = ChronoConfig.Color, Name = ChronoConfig.ClassName, Role = "Cận chiến • Đấm liên hoàn • Ngưng đọng thời gian",
		Desc = "Người điều khiển thực thể hộ vệ đấm như mưa, cô đọng thời gian của mọi thực thể trong vùng, tích trữ sát thương rồi bùng nổ khi thời gian chuyển động.",
		Chips = {
			string.format("Máu %d", ChronoConfig.MaxHealth),
			string.format("AD %d", ChronoConfig.AD),
			string.format("Tốc độ %d", ChronoConfig.WalkSpeed),
		},
		Skills = string.format(
			"<font color='%s'><b>Q</b></font> %s   <font color='%s'><b>E</b></font> %s\n<font color='%s'><b>R</b></font> %s   <font color='%s'><b>F</b></font> %s",
			hex(CS.Q.Color), CS.Q.Name, hex(CS.E.Color), CS.E.Name, hex(CS.R.Color), CS.R.Name, hex(CS.F.Color), CS.F.Name
		),
	})

	setupBrawlerPreview(pvB)
	setupChronoPreview(pvC)
	setupOmniPreview(pvO, cardO)
	setupGunslingerPreview(pvG)
	setupPhantomPreview(pvP)
	showOmniForm(0)
	RunService.RenderStepped:Connect(onRender)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.M then
			SelectController.Toggle()
		elseif input.KeyCode == Enum.KeyCode.Escape and isOpen then
			SelectController.Close()
		end
	end)
end

function SelectController.IsOpen()
	return isOpen
end

function SelectController.Open()
	if isOpen or not group then
		return
	end
	local ok, ShopController = pcall(function()
		return require(script.Parent:WaitForChild("ShopController") :: ModuleScript)
	end)
	if ok and ShopController and ShopController.IsOpen() then
		ShopController.SetOpen(false)
	end
	isOpen = true
	group.Visible = true
	TweenService:Create(group, TweenInfo.new(0.25), { BackgroundTransparency = 0.18 }):Play()
	CameraController.SetCursorLocked(false)
end

function SelectController.Close()
	if not isOpen or not group then
		return
	end
	isOpen = false
	local tw = TweenService:Create(group, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
	tw:Play()
	tw.Completed:Connect(function()
		if not isOpen then
			group.Visible = false
		end
	end)
	CameraController.SetCursorLocked(true)
end

function SelectController.Toggle()
	if isOpen then
		SelectController.Close()
	else
		SelectController.Open()
	end
end

function SelectController.Init(onSelect)
	onSelectCb = onSelect
	build()
end

return SelectController
