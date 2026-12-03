--!nonstrict
-- OmniController: bánh xe chọn alien, đồng hồ Prism, thông báo và đồng bộ HUD theo alien đang dùng

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local AlienMorph = require(ReplicatedStorage.Shared.Modules.AlienMorph)

local controllersFolder = script.Parent
local CameraController = require(controllersFolder:WaitForChild("CameraController"))
local HudController = require(controllersFolder:WaitForChild("HudController"))
local SelectController = require(controllersFolder:WaitForChild("SelectController"))

local OmniController = {}

local localPlayer = Players.LocalPlayer
local sendAction = nil

local gui, wheel, widget, toastLabel
local widgetName, widgetSub, widgetBar, widgetIcon
local tiles = {}
local wheelOpen = false
local wheelBuilt = false
local wheelModels = {}

local activeAlien = nil
local formEndsAt, formDuration = 0, OmniConfig.FormDuration
local rechargeEndsAt = 0
local charConns = {}

local DIGIT_KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.KeypadFour] = 4,
	[Enum.KeyCode.KeypadFive] = 5, [Enum.KeyCode.KeypadSix] = 6, [Enum.KeyCode.KeypadSeven] = 7, [Enum.KeyCode.KeypadEight] = 8,
	[Enum.KeyCode.KeypadNine] = 9, [Enum.KeyCode.KeypadZero] = 10,
}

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

local function isOmniChar()
	local c = localPlayer.Character
	return c ~= nil and c:GetAttribute("ClassId") == "Omni"
end

local function requestTransform(index)
	if sendAction then
		sendAction({ Action = "Transform", AlienIndex = index })
	end
end

----------------------------------------------------------------
-- Bánh xe alien
----------------------------------------------------------------
local function buildWheelTiles()
	if wheelBuilt then
		return
	end
	wheelBuilt = true
	local grid = wheel:FindFirstChild("Grid")
	for i, a in OmniConfig.Aliens do
		local col = (i - 1) % 5
		local row = math.floor((i - 1) / 5)
		local tile = make("TextButton", {
			Size = UDim2.fromOffset(148, 132),
			Position = UDim2.fromOffset(col * 156, row * 140),
			BackgroundColor3 = Color3.fromRGB(18, 21, 32),
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
		}, grid)
		corner(tile, 10)
		local stroke = make("UIStroke", { Color = a.Color, Thickness = 1.5, Transparency = 0.35 }, tile)

		local pv = make("Frame", { Size = UDim2.new(1, -8, 0, 84), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(10, 12, 20), BorderSizePixel = 0, ClipsDescendants = true }, tile)
		corner(pv, 8)
		local vp = make("ViewportFrame", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
			Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 244, 230), LightDirection = Vector3.new(0.3, -0.8, 1),
		}, pv)
		local cam = make("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(0, 1.0, -9.5), Vector3.new(0, 0.5, 0)) }, vp)
		vp.CurrentCamera = cam
		local model = AlienMorph.BuildRig("W" .. i)
		AlienMorph.Apply(model, a, true)
		model.Parent = vp
		table.insert(wheelModels, model)

		make("TextLabel", {
			Size = UDim2.fromOffset(22, 18), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = a.Color, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = Color3.fromRGB(14, 16, 22), Text = tostring(if i == 10 then 0 else i), ZIndex = 3,
		}, tile)
		corner(tile:FindFirstChildWhichIsA("TextLabel"), 5)
		make("TextLabel", {
			Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 92), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = a.Color, Text = a.Name,
		}, tile)
		make("TextLabel", {
			Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 112), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(175, 182, 205), Text = a.Element .. " • " .. a.Style,
		}, tile)
		local lock = make("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(6, 8, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0,
			Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = Color3.fromRGB(255, 120, 120), Text = "", Visible = false, ZIndex = 6,
		}, tile)
		corner(lock, 10)

		tile.MouseEnter:Connect(function()
			TweenService:Create(stroke, TweenInfo.new(0.12), { Thickness = 3, Transparency = 0 }):Play()
			TweenService:Create(tile, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(28, 32, 48) }):Play()
		end)
		tile.MouseLeave:Connect(function()
			TweenService:Create(stroke, TweenInfo.new(0.12), { Thickness = 1.5, Transparency = 0.35 }):Play()
			TweenService:Create(tile, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(18, 21, 32) }):Play()
		end)
		tile.MouseButton1Click:Connect(function()
			requestTransform(i)
			OmniController.SetWheelOpen(false)
		end)
		tiles[i] = { Tile = tile, Stroke = stroke, Lock = lock }
	end
end

function OmniController.IsWheelOpen()
	return wheelOpen
end

function OmniController.SetWheelOpen(open)
	if open and (not isOmniChar() or SelectController.IsOpen()) then
		return
	end
	if open then
		buildWheelTiles()
	end
	wheelOpen = open
	wheel.Visible = open
	CameraController.SetCursorLocked(not open)
end

----------------------------------------------------------------
-- Thông báo
----------------------------------------------------------------
local toastToken = 0
function OmniController.OnToast(data)
	if not toastLabel then
		return
	end
	toastToken += 1
	local tok = toastToken
	toastLabel.Text = tostring(data.Text or "")
	toastLabel.TextColor3 = if data.IsError then Color3.fromRGB(255, 120, 120) else Color3.fromRGB(140, 255, 190)
	toastLabel.Visible = true
	toastLabel.TextTransparency = 0
	task.delay(2.4, function()
		if tok == toastToken then
			local tw = TweenService:Create(toastLabel, TweenInfo.new(0.4), { TextTransparency = 1 })
			tw:Play()
			tw.Completed:Connect(function()
				if tok == toastToken then
					toastLabel.Visible = false
				end
			end)
		end
	end)
end

function OmniController.OnState(data)
	local now = os.clock()
	if data.Active then
		activeAlien = OmniConfig.ById[data.AlienId]
		formEndsAt = now + (data.FormEndsIn or OmniConfig.FormDuration)
		formDuration = data.FormDuration or OmniConfig.FormDuration
		rechargeEndsAt = 0
	else
		activeAlien = nil
		rechargeEndsAt = now + (data.RechargeTime or 0)
	end
end

----------------------------------------------------------------
-- Đồng bộ loadout HUD theo nhân vật / alien
----------------------------------------------------------------
local function applyLoadout(char)
	if char:GetAttribute("ClassId") == "Omni" then
		local id = char:GetAttribute("AlienId")
		HudController.ApplyOmniLoadout(if id then OmniConfig.ById[id] else nil)
	elseif char:GetAttribute("ClassId") == "Chrono" then
		HudController.ApplyChronoLoadout()
	elseif char:GetAttribute("ClassId") == "Phantom" then
		HudController.ApplyPhantomLoadout()
	elseif char:GetAttribute("ClassId") == "Gunslinger" then
		HudController.ApplyGunslingerLoadout()
	else
		HudController.ApplyBrawlerLoadout()
	end
end

local function bindCharacter(char)
	for _, c in charConns do
		c:Disconnect()
	end
	table.clear(charConns)
	activeAlien = nil
	rechargeEndsAt = 0
	OmniController.SetWheelOpen(false)
	applyLoadout(char)
	table.insert(charConns, char:GetAttributeChangedSignal("AlienId"):Connect(function()
		applyLoadout(char)
	end))
	table.insert(charConns, char:GetAttributeChangedSignal("ClassId"):Connect(function()
		applyLoadout(char)
	end))
end

----------------------------------------------------------------
local function build()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("OmniGui")
	if old then
		old:Destroy()
	end
	gui = make("ScreenGui", { Name = "OmniGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30 }, playerGui)

	toastLabel = make("TextLabel", {
		Size = UDim2.fromOffset(520, 28), Position = UDim2.new(0.5, -260, 0, 120), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextSize = 16, TextStrokeTransparency = 0.4, Text = "", Visible = false,
	}, gui)

	-- Đồng hồ Prism (góc dưới phải)
	widget = make("TextButton", {
		Size = UDim2.fromOffset(232, 76), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18),
		BackgroundColor3 = Color3.fromRGB(16, 19, 30), BackgroundTransparency = 0.08, BorderSizePixel = 0, Text = "", Visible = false,
		AutoButtonColor = false,
	}, gui)
	corner(widget, 12)
	local wStroke = make("UIStroke", { Color = Color3.fromRGB(70, 255, 150), Thickness = 1.8 }, widget)
	widgetIcon = make("Frame", { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(12, 14), BackgroundColor3 = Color3.fromRGB(70, 255, 150), BorderSizePixel = 0 }, widget)
	corner(widgetIcon, 24)
	make("UIStroke", { Color = Color3.fromRGB(14, 16, 22), Thickness = 3 }, widgetIcon)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 20,
		TextColor3 = Color3.fromRGB(14, 16, 22), Text = "T",
	}, widgetIcon)
	widgetName = make("TextLabel", {
		Size = UDim2.new(1, -76, 0, 22), Position = UDim2.fromOffset(68, 10), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(70, 255, 150), Text = "Đồng Hồ Prism",
	}, widget)
	widgetSub = make("TextLabel", {
		Size = UDim2.new(1, -76, 0, 18), Position = UDim2.fromOffset(68, 32), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 208, 225), Text = "Sẵn sàng [T]",
	}, widget)
	local barBack = make("Frame", { Size = UDim2.new(1, -80, 0, 6), Position = UDim2.fromOffset(68, 56), BackgroundColor3 = Color3.fromRGB(36, 40, 58), BorderSizePixel = 0 }, widget)
	corner(barBack, 3)
	widgetBar = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(70, 255, 150), BorderSizePixel = 0 }, barBack)
	corner(widgetBar, 3)
	widget.MouseButton1Click:Connect(function()
		OmniController.SetWheelOpen(not wheelOpen)
	end)
	widget:SetAttribute("StrokeRef", "")

	-- Bánh xe
	wheel = make("Frame", {
		Size = UDim2.fromOffset(800, 376), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 14, 22), BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false,
	}, gui)
	corner(wheel, 14)
	make("UIStroke", { Color = Color3.fromRGB(70, 255, 150), Thickness = 2 }, wheel)
	make("TextLabel", {
		Size = UDim2.new(1, -120, 0, 30), Position = UDim2.fromOffset(18, 8), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(70, 255, 150), Text = "ĐỒNG HỒ PRISM • Chọn alien",
	}, wheel)
	make("TextLabel", {
		Size = UDim2.new(1, -120, 0, 18), Position = UDim2.fromOffset(18, 36), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(170, 178, 205), Text = "Nhấn phím 1-0 hoặc bấm vào alien. X: trở về dạng người. T: đóng.",
	}, wheel)
	local closeBtn = make("TextButton", {
		Size = UDim2.fromOffset(36, 30), Position = UDim2.new(1, -50, 0, 10), BackgroundColor3 = Color3.fromRGB(190, 55, 55), BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = "X",
	}, wheel)
	corner(closeBtn, 8)
	closeBtn.MouseButton1Click:Connect(function()
		OmniController.SetWheelOpen(false)
	end)
	make("Frame", { Name = "Grid", Size = UDim2.fromOffset(772, 272), Position = UDim2.fromOffset(14, 64), BackgroundTransparency = 1 }, wheel)
	local revertBtn = make("TextButton", {
		Size = UDim2.fromOffset(260, 28), Position = UDim2.new(0.5, -130, 1, -36), BackgroundColor3 = Color3.fromRGB(52, 58, 80), BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(235, 238, 250), Text = "X • Trở về dạng người",
	}, wheel)
	corner(revertBtn, 8)
	revertBtn.MouseButton1Click:Connect(function()
		requestTransform(0)
		OmniController.SetWheelOpen(false)
	end)

	RunService.RenderStepped:Connect(function()
		local omni = isOmniChar()
		widget.Visible = omni
		if not omni then
			if wheelOpen then
				OmniController.SetWheelOpen(false)
			end
			return
		end
		local now = os.clock()
		local recharge = rechargeEndsAt - now
		if activeAlien then
			local remain = math.max(0, formEndsAt - now)
			widgetIcon.BackgroundColor3 = activeAlien.Color
			widgetName.Text = activeAlien.Name
			widgetName.TextColor3 = activeAlien.Color
			widgetSub.Text = string.format("Dạng alien: còn %ds  •  [T] đổi", math.ceil(remain))
			widgetBar.Size = UDim2.fromScale(math.clamp(remain / math.max(formDuration, 1), 0, 1), 1)
			widgetBar.BackgroundColor3 = activeAlien.Color
		elseif recharge > 0 then
			widgetIcon.BackgroundColor3 = Color3.fromRGB(255, 120, 90)
			widgetName.Text = "Đang nạp năng lượng"
			widgetName.TextColor3 = Color3.fromRGB(255, 140, 110)
			widgetSub.Text = string.format("Sẵn sàng sau %ds", math.ceil(recharge))
			widgetBar.Size = UDim2.fromScale(math.clamp(1 - recharge / OmniConfig.RechargeTime, 0, 1), 1)
			widgetBar.BackgroundColor3 = Color3.fromRGB(255, 140, 110)
		else
			widgetIcon.BackgroundColor3 = Color3.fromRGB(70, 255, 150)
			widgetName.Text = "Đồng Hồ Prism"
			widgetName.TextColor3 = Color3.fromRGB(70, 255, 150)
			widgetSub.Text = "Sẵn sàng • [T] chọn alien"
			widgetBar.Size = UDim2.fromScale(1, 1)
			widgetBar.BackgroundColor3 = Color3.fromRGB(70, 255, 150)
		end

		if wheelOpen then
			local t = os.clock()
			for i, model in wheelModels do
				model:PivotTo(CFrame.Angles(0, math.sin(t * 0.9 + i) * 0.7, 0))
			end
			for i, tl in tiles do
				local a = OmniConfig.Aliens[i]
				local current = activeAlien ~= nil and activeAlien.Id == a.Id
				tl.Lock.Visible = recharge > 0 and not activeAlien
				if tl.Lock.Visible then
					tl.Lock.Text = string.format("%ds", math.ceil(recharge))
				end
				if current then
					tl.Stroke.Thickness = 3.5
					tl.Stroke.Transparency = 0
				end
			end
		end
	end)
end

function OmniController.Init(send)
	sendAction = send
	build()

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or UserInputService:GetFocusedTextBox() or SelectController.IsOpen() then
			return
		end
		if not isOmniChar() then
			return
		end
		local digit = DIGIT_KEYS[input.KeyCode]
		if digit then
			requestTransform(digit)
			if wheelOpen then
				OmniController.SetWheelOpen(false)
			end
		elseif input.KeyCode == Enum.KeyCode.T then
			OmniController.SetWheelOpen(not wheelOpen)
		elseif input.KeyCode == Enum.KeyCode.X then
			requestTransform(0)
			if wheelOpen then
				OmniController.SetWheelOpen(false)
			end
		end
	end)

	if localPlayer.Character then
		task.spawn(bindCharacter, localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(bindCharacter)
end

return OmniController
