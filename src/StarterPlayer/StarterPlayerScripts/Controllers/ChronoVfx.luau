--!nonstrict
-- ChronoVfx: hiệu ứng của Hộ Vệ Thời Gian (Hộ Thể, đấm liên hoàn, bước nhảy, đấm xuyên thấu, THỜI GIAN NGƯNG ĐỌNG)

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local controllersFolder = script.Parent
local AnimationController = require(controllersFolder:WaitForChild("AnimationController"))
local CameraController = require(controllersFolder:WaitForChild("CameraController"))
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)

local ChronoVfx = {}

local localPlayer = Players.LocalPlayer
local rad = math.rad
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local WHITE = Color3.new(1, 1, 1)
local BLUE = Color3.fromRGB(120, 190, 255)
local GOLD = Color3.fromRGB(255, 215, 110)
local SEPIA = Color3.fromRGB(255, 232, 190)
local RED = Color3.fromRGB(255, 110, 90)

----------------------------------------------------------------
-- Tiện ích
----------------------------------------------------------------
local function vfxFolder()
	local f = Workspace:FindFirstChild("CombatVFX")
	if f and f:IsA("Folder") then
		return f
	end
	f = Instance.new("Folder")
	f.Name = "CombatVFX"
	f.Parent = Workspace
	return f
end

local function part(size, cf, color, shape, transp, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = transp or 0.15
	if shape then
		p.Shape = shape
	end
	p.Parent = vfxFolder()
	return p
end

local function tw(obj, t, props, style, dir)
	local tween = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function ring(pos, d0, d1, color, t, thick)
	local r = part(V3(thick or 0.3, d0, d0), CF(pos) * ANG(0, 0, rad(90)), color, CYL, 0.2)
	tw(r, t, { Size = V3(thick or 0.3, d1, d1), Transparency = 1 })
	Debris:AddItem(r, t + 0.05)
end

local function ball(pos, s0, s1, color, t, transp)
	local b = part(V3(s0, s0, s0), CF(pos), color, BALL, transp or 0.1)
	tw(b, t, { Size = V3(s1, s1, s1), Transparency = 1 })
	Debris:AddItem(b, t + 0.05)
end

local function floatText(pos, text, color, size, life)
	local holder = part(V3(0.2, 0.2, 0.2), CF(pos), WHITE, BLOCK, 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(320, 60)
	bb.AlwaysOnTop = true
	bb.Adornee = holder
	bb.Parent = holder
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.3
	l.Text = text
	l.Parent = bb
	tw(holder, life, { CFrame = holder.CFrame * CF(0, 3, 0) })
	tw(l, life, { TextTransparency = 1, TextStrokeTransparency = 1 })
	Debris:AddItem(holder, life + 0.1)
end

local function charRoot(char)
	return typeof(char) == "Instance" and char:FindFirstChild("HumanoidRootPart") or nil
end

local function isLocal(char)
	return char ~= nil and char == localPlayer.Character
end

local function groundAt(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { vfxFolder(), localPlayer.Character }
	local res = Workspace:Raycast(pos + V3(0, 3, 0), V3(0, -60, 0), params)
	return if res then res.Position else pos - V3(0, 3, 0)
end

----------------------------------------------------------------
-- Hộ Thể (thực thể hộ vệ mờ phía sau lưng)
----------------------------------------------------------------
local stands = {}
local standConn = nil

local function newStandPart(size, color, transp)
	return part(size, CF(0, -500, 0), color, BLOCK, transp or 0.5)
end

local function destroyStand(char)
	local st = stands[char]
	if not st then
		return
	end
	stands[char] = nil
	for _, p in st.Parts do
		p:Destroy()
	end
end

local function updateStands(dt)
	local now = os.clock()
	for char, st in stands do
		local root = charRoot(char)
		if not char.Parent or not root or char:GetAttribute("ClassId") ~= "Chrono" then
			destroyStand(char)
		else
			local active = char:GetAttribute("ChDomain") == true or now - (char:GetAttribute("ChLastCombat") or 0) < ChronoConfig.Stand.IdleFade
			st.A += ((if active then 1 else 0) - st.A) * math.min(1, dt * 7)
			local barrage = now < st.BarrageUntil
			local off = ChronoConfig.Stand.Offset
			local bob = math.sin(now * 2.4) * 0.25
			local base
			if barrage or now - st.PunchAt < 0.22 then
				base = root.CFrame * CF(0.4, 0.6 + bob * 0.3, 2.2)
			else
				base = root.CFrame * CF(off.X, off.Y + bob, off.Z)
			end
			local transp = 1 - st.A * 0.55
			local t = st.Parts
			t.Torso.CFrame = base
			t.Head.CFrame = base * CF(0, 1.9, -0.1)
			t.Chest.CFrame = base * CF(0, 0.5, -0.58)
			for i, side in { -1, 1 } do
				local arm = if side < 0 then t.ArmL else t.ArmR
				local e = 0
				if barrage then
					e = math.abs(math.sin(now * 22 + i * math.pi / 2))
				elseif (st.Side == i) and now - st.PunchAt < 0.22 then
					e = math.sin(math.clamp((now - st.PunchAt) / 0.22, 0, 1) * math.pi) * (if st.Heavy then 1.35 else 1)
				end
				if e > 0.02 then
					arm.CFrame = base * CF(side * 0.9, 0.7, -1.4 - e * 2.6) * ANG(rad(90), 0, 0)
				else
					arm.CFrame = base * CF(side * 1.5, 0.1, 0) * ANG(0, 0, rad(side * 8))
				end
			end
			for _, p in t do
				p.Transparency = math.max(transp, if p == t.Chest then 0.2 else 0)
			end
		end
	end
	if next(stands) == nil and standConn then
		standConn:Disconnect()
		standConn = nil
	end
end

local function getStand(char)
	local st = stands[char]
	if st then
		return st
	end
	local c = ChronoConfig.Stand.Color
	st = {
		A = 0, PunchAt = 0, Side = 1, Heavy = false, BarrageUntil = 0,
		Parts = {
			Torso = newStandPart(V3(2.2, 2.6, 1.2), c),
			Head = newStandPart(V3(1.4, 1.5, 1.4), c),
			Chest = newStandPart(V3(0.8, 0.8, 0.12), GOLD),
			ArmL = newStandPart(V3(0.9, 2.6, 0.9), c),
			ArmR = newStandPart(V3(0.9, 2.6, 0.9), c),
		},
	}
	stands[char] = st
	if not standConn then
		standConn = RunService.RenderStepped:Connect(updateStands)
	end
	return st
end

----------------------------------------------------------------
-- Đấm liên hoàn (M1)
----------------------------------------------------------------
function ChronoVfx.Punch(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	local step = data.Step or 1
	local heavy = data.Heavy == true
	AnimationController.PlayAction(char, "C_Punch" .. step, if heavy then 0.6 else 0.36)
	local st = getStand(char)
	st.PunchAt = os.clock()
	st.Side = if step % 2 == 1 then 2 else 1
	st.Heavy = heavy
	local cf = root.CFrame
	local tip = cf.Position + cf.LookVector * 4.2 + V3(0, 0.8, 0)
	ball(tip, 1.2, if heavy then 4.5 else 2.4, BLUE, 0.2, 0.2)
	if heavy then
		ring(tip, 2, 11, GOLD, 0.35, 0.25)
		if isLocal(char) then
			CameraController.AddShake(0.25)
		end
	end
end

----------------------------------------------------------------
-- Q: Loạt Đấm Liên Hoàn
----------------------------------------------------------------
function ChronoVfx.Barrage(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	local dur = data.Duration or 0.9
	local hits = data.Hits or 12
	AnimationController.PlayAction(char, "C_Barrage", dur + 0.1)
	getStand(char).BarrageUntil = os.clock() + dur
	task.spawn(function()
		for _ = 1, hits do
			local r = charRoot(char)
			if not r then
				break
			end
			local jitter = V3(math.random(-20, 20) / 10, math.random(-5, 20) / 10, 0)
			local pos = r.CFrame * CF(jitter.X, 0.6 + jitter.Y, -5.2).Position
			ball(pos, 0.8, 2.6, if math.random() < 0.5 then BLUE else WHITE, 0.16, 0.1)
			task.wait(dur / hits)
		end
		local r = charRoot(char)
		if r then
			ring(r.Position + r.CFrame.LookVector * 5, 2, 14, GOLD, 0.35, 0.25)
			if isLocal(char) then
				CameraController.AddShake(0.3)
			end
		end
	end)
end

----------------------------------------------------------------
-- E: Bước Nhảy Thời Gian
----------------------------------------------------------------
function ChronoVfx.Step(data)
	local char = data.Character
	local from, to = data.From, data.To
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	AnimationController.PlayAction(char, "C_Step", 0.4)
	local len = (to - from).Magnitude
	if len > 0.5 then
		local mid = (from + to) / 2
		local trail = part(V3(2.6, 4.5, len), CFrame.lookAt(mid, to), data.Color or BLUE, BLOCK, 0.45)
		tw(trail, 0.4, { Size = V3(0.2, 4.5, len), Transparency = 1 })
		Debris:AddItem(trail, 0.45)
	end
	ball(from, 3, 8, WHITE, 0.3, 0.3)
	ring(from, 2, 10, BLUE, 0.35, 0.25)
	ball(to, 3, 7, BLUE, 0.3, 0.3)
	getStand(char).BarrageUntil = 0
	if isLocal(char) then
		CameraController.AddShake(0.15)
	end
end

----------------------------------------------------------------
-- R: Cú Đấm Xuyên Thấu
----------------------------------------------------------------
function ChronoVfx.Pierce(data)
	local char = data.Character
	if data.Phase == "Windup" then
		local root = charRoot(char)
		if not root then
			return
		end
		AnimationController.PlayAction(char, "C_Pierce", (data.Windup or 0.4) + 0.5)
		local st = getStand(char)
		st.PunchAt = os.clock()
		st.Heavy = true
		local pos = root.Position + root.CFrame.LookVector * 3 + V3(0, 0.8, 0)
		ball(pos, 5, 0.5, GOLD, data.Windup or 0.4, 0.4)
		ring(root.Position, 14, 3, GOLD, data.Windup or 0.4, 0.2)
	elseif data.Phase == "Fire" then
		local from, to = data.From, data.To
		if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
			return
		end
		local len = (to - from).Magnitude
		local mid = (from + to) / 2
		local beam = part(V3(3.4, 3.4, len), CFrame.lookAt(mid, to), GOLD, BLOCK, 0.15)
		tw(beam, 0.4, { Size = V3(0.3, 0.3, len), Transparency = 1 })
		Debris:AddItem(beam, 0.45)
		local core = part(V3(1.4, 1.4, len), CFrame.lookAt(mid, to), WHITE, BLOCK, 0.05)
		tw(core, 0.3, { Size = V3(0.1, 0.1, len), Transparency = 1 })
		Debris:AddItem(core, 0.35)
		ring(from + (to - from).Unit * 3, 3, 14, WHITE, 0.3, 0.3)
		ring(to, 3, 18, GOLD, 0.4, 0.3)
		ball(to, 2, 9, GOLD, 0.3, 0.2)
		if isLocal(char) then
			CameraController.AddShake(0.6)
		end
	end
end

----------------------------------------------------------------
-- F: THỜI GIAN NGƯNG ĐỌNG
----------------------------------------------------------------
local zones = {}
local marked = {}
local zoneConn = nil
local ccEffect = nil
local ccValue = 0

local function clearZone(char)
	local z = zones[char]
	if not z then
		return
	end
	zones[char] = nil
	if z.Sphere then
		local s = z.Sphere
		tw(s, 0.4, { Transparency = 1 })
		Debris:AddItem(s, 0.45)
	end
	for _, p in { z.Ring, z.HandA, z.HandB } do
		p:Destroy()
	end
	if z.Tag then
		z.Tag:Destroy()
	end
end

local function updateZones(dt)
	local lroot = charRoot(localPlayer.Character)
	local want = 0
	local now = os.clock()
	for char, z in zones do
		if not char.Parent or now > z.EndsAt then
			clearZone(char)
		else
			local c = z.Center
			z.Sphere.CFrame = CF(c)
			local g = groundAt(c) + V3(0, 0.25, 0)
			z.Ring.CFrame = CF(g) * ANG(0, 0, rad(90))
			local a = now * 1.6
			local b = now * 0.35
			z.HandA.CFrame = CF(g) * ANG(0, a, 0) * CF(0, 0, -z.Radius * 0.45)
			z.HandB.CFrame = CF(g) * ANG(0, b, 0) * CF(0, 0, -z.Radius * 0.3)
			if lroot and (lroot.Position - c).Magnitude <= z.Radius then
				want = 1
			end
		end
	end
	ccValue += (want - ccValue) * math.min(1, dt * 6)
	if want > 0 or ccValue > 0.01 then
		if not ccEffect then
			ccEffect = Instance.new("ColorCorrectionEffect")
			ccEffect.Name = "ChFreezeCC"
			ccEffect.Parent = Lighting
		end
		ccEffect.TintColor = WHITE:Lerp(SEPIA, ccValue)
		ccEffect.Saturation = -0.85 * ccValue
		ccEffect.Contrast = 0.18 * ccValue
		ccEffect.Brightness = -0.04 * ccValue
	elseif ccEffect then
		ccEffect:Destroy()
		ccEffect = nil
	end
	if next(zones) == nil and ccValue <= 0.01 and zoneConn then
		zoneConn:Disconnect()
		zoneConn = nil
		if ccEffect then
			ccEffect:Destroy()
			ccEffect = nil
		end
	end
end

local function startZone(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	clearZone(char)
	local radius = data.Radius or 60
	local center = data.Position or root.Position
	local windup = data.Windup or 0.6
	local dur = data.Duration or 5

	AnimationController.PlayAction(char, "C_Freeze", windup + 0.6)
	getStand(char).PunchAt = os.clock()

	local sphere = part(V3(1, 1, 1), CF(center), GOLD, BALL, 0.55, Enum.Material.ForceField)
	tw(sphere, windup, { Size = V3(radius * 2, radius * 2, radius * 2) }, Enum.EasingStyle.Quint)
	local ringPart = part(V3(0.4, radius * 2, radius * 2), CF(center) * ANG(0, 0, rad(90)), GOLD, CYL, 0.6)
	local handA = part(V3(1.2, 0.5, radius * 0.9), CF(center), WHITE, BLOCK, 0.2)
	local handB = part(V3(1.6, 0.5, radius * 0.6), CF(center), GOLD, BLOCK, 0.2)

	local z = { Sphere = sphere, Ring = ringPart, HandA = handA, HandB = handB, Center = center, Radius = radius, EndsAt = os.clock() + windup + dur + 1.5 }
	zones[char] = z
	if isLocal(char) then
		-- Nhãn LÃNH ĐỊA cho chủ nhân: không tốn mana, hồi chiêu nhanh
		local tagGui = Instance.new("ScreenGui")
		tagGui.Name = "ChronoDomainTag"
		tagGui.ResetOnSpawn = false
		tagGui.DisplayOrder = 40
		tagGui.Parent = localPlayer:WaitForChild("PlayerGui")
		local tag = Instance.new("TextLabel")
		tag.AnchorPoint = Vector2.new(0.5, 0)
		tag.Position = UDim2.new(0.5, 0, 0, 70)
		tag.Size = UDim2.fromOffset(460, 34)
		tag.BackgroundColor3 = Color3.fromRGB(40, 30, 10)
		tag.BackgroundTransparency = 0.35
		tag.Font = Enum.Font.GothamBold
		tag.TextSize = 18
		tag.TextColor3 = GOLD
		tag.Text = "LÃNH ĐỊA THỜI GIAN  •  Không tốn năng lượng  •  Hồi chiêu nhanh"
		tag.Parent = tagGui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = tag
		z.Tag = tagGui
	end
	if not zoneConn then
		zoneConn = RunService.Heartbeat:Connect(updateZones)
	end

	ball(center, 4, radius * 1.2, WHITE, 0.5, 0.2)
	ring(groundAt(center) + V3(0, 0.3, 0), 6, radius * 2, GOLD, 0.7, 0.4)

	local lroot = charRoot(localPlayer.Character)
	if isLocal(char) or (lroot and (lroot.Position - center).Magnitude <= radius) then
		local sg = Instance.new("ScreenGui")
		sg.Name = "ChronoFreezeTitle"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 50
		sg.Parent = localPlayer:WaitForChild("PlayerGui")
		local title = Instance.new("TextLabel")
		title.AnchorPoint = Vector2.new(0.5, 0.5)
		title.Position = UDim2.fromScale(0.5, 0.26)
		title.Size = UDim2.fromOffset(700, 70)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 50
		title.TextColor3 = GOLD
		title.TextStrokeColor3 = Color3.fromRGB(60, 40, 10)
		title.TextStrokeTransparency = 0.2
		title.TextTransparency = 1
		title.Text = if isLocal(char) then "THỜI GIAN NGƯNG ĐỌNG" else "THỜI GIAN BỊ NGƯNG ĐỌNG"
		title.Parent = sg
		tw(title, 0.4, { TextTransparency = 0 })
		task.delay(2.2, function()
			tw(title, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 })
			Debris:AddItem(sg, 0.7)
		end)
		if isLocal(char) then
			CameraController.AddShake(0.5)
		end
	end
end

local function markTarget(target)
	if typeof(target) ~= "Instance" or marked[target] then
		return
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = GOLD
	hl.FillTransparency = 0.65
	hl.OutlineColor = WHITE
	hl.OutlineTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = target
	marked[target] = hl
	local root = charRoot(target)
	if root then
		ring(root.Position, 2, 9, GOLD, 0.4, 0.2)
	end
end

local function unmarkTarget(target)
	local hl = marked[target]
	if hl then
		hl:Destroy()
		marked[target] = nil
	end
end

function ChronoVfx.Freeze(data)
	local phase = data.Phase
	if phase == "Start" then
		startZone(data)
	elseif phase == "Tick" then
		local z = zones[data.Character]
		if z then
			if typeof(data.Position) == "Vector3" then
				z.Center = data.Position
			end
			z.EndsAt = os.clock() + (data.Remaining or 1) + 1.5
		end
	elseif phase == "Target" then
		markTarget(data.Target)
	elseif phase == "Hit" then
		local root = charRoot(data.Target)
		if root then
			ball(root.Position, 1, 4, GOLD, 0.2, 0.2)
			floatText(root.Position + V3(0, 4, 0), string.format("%d", math.floor(data.Stored or 0)), GOLD, 26, 0.7)
		end
	elseif phase == "Release" then
		local z = zones[data.Character]
		local c = (z and z.Center) or data.Position
		if typeof(c) == "Vector3" then
			ring(groundAt(c) + V3(0, 0.3, 0), 6, (data.Radius or 60) * 2, WHITE, 0.6, 0.4)
			ball(c, 4, (data.Radius or 60) * 1.4, GOLD, 0.5, 0.3)
			local lroot = charRoot(localPlayer.Character)
			if lroot and (lroot.Position - c).Magnitude <= (data.Radius or 60) then
				CameraController.AddShake(0.5)
			end
		end
		clearZone(data.Character)
	elseif phase == "End" then
		clearZone(data.Character)
	end
end

function ChronoVfx.Burst(data)
	local target = data.Target
	unmarkTarget(target)
	local root = charRoot(target)
	if not root or (data.Damage or 0) <= 0 then
		return
	end
	local pos = root.Position
	ball(pos, 2, 12, GOLD, 0.35, 0.1)
	ring(pos, 3, 20, WHITE, 0.4, 0.3)
	floatText(pos + V3(0, 4, 0), string.format("-%d", math.floor(data.Damage)), RED, 40, 1.1)
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
local handlers = {
	ChPunch = ChronoVfx.Punch,
	ChBarrage = ChronoVfx.Barrage,
	ChStep = ChronoVfx.Step,
	ChPierce = ChronoVfx.Pierce,
	ChFreeze = ChronoVfx.Freeze,
	ChBurst = ChronoVfx.Burst,
}

function ChronoVfx.HandleEffect(data)
	local h = handlers[data.Type]
	if not h then
		return false
	end
	local ok, err = pcall(h, data)
	if not ok then
		warn("[ChronoVfx]", data.Type, err)
	end
	return true
end

return ChronoVfx
