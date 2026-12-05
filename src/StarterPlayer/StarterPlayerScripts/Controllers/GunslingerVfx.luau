--!nonstrict
-- GunslingerVfx: hiệu ứng hình ảnh của Tay Súng Cao Bồi (tia đạn, thuốc nổ, Dấu Tử Thần, đại chiêu Phán Quyết Giờ Ngọ)

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local controllersFolder = script.Parent
local AnimationController = require(controllersFolder:WaitForChild("AnimationController"))
local CameraController = require(controllersFolder:WaitForChild("CameraController"))

local GunslingerVfx = {}

local localPlayer = Players.LocalPlayer
local rng = Random.new()
local rad = math.rad
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local TEX = {
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 205, 90)
local ORANGE = Color3.fromRGB(255, 140, 50)
local RED = Color3.fromRGB(255, 70, 60)
local PALE = Color3.fromRGB(255, 240, 170)

----------------------------------------------------------------
-- Tiện ích cơ bản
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

local function cylFlat(pos, d, thick, color, transp)
	return part(V3(thick, d, d), CF(pos) * ANG(0, 0, rad(90)), color, CYL, transp)
end

local function ring(pos, d0, d1, color, t, thick)
	thick = thick or 0.3
	local r = cylFlat(pos, d0, thick, color, 0.2)
	tw(r, t, { Size = V3(thick, d1, d1), Transparency = 1 })
	Debris:AddItem(r, t + 0.05)
	return r
end

local function ball(pos, s0, s1, color, t, transp)
	local b = part(V3(s0, s0, s0), CF(pos), color, BALL, transp or 0.1)
	tw(b, t, { Size = V3(s1, s1, s1), Transparency = 1 })
	Debris:AddItem(b, t + 0.05)
	return b
end

local function pillar(pos, h, w, color, t)
	local p = part(V3(h, w, w), CF(pos + V3(0, h / 2, 0)) * ANG(0, 0, rad(90)), color, CYL, 0.25)
	tw(p, t, { Size = V3(h, w * 0.1, w * 0.1), Transparency = 1 })
	Debris:AddItem(p, t + 0.05)
end

local function sparks(origin, dir, count, color, speedScale)
	local baseDir = if typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then dir.Unit else V3(0, 1, 0)
	local s = speedScale or 1
	for _ = 1, count do
		local spread = V3((rng:NextNumber() * 2 - 1) * 1.1, rng:NextNumber(0.1, 1), (rng:NextNumber() * 2 - 1) * 1.1)
		local travel = (baseDir + spread).Unit * rng:NextNumber(2.5, 6.5) * s
		local sp = part(V3(0.2, 0.2, 1.0), CFrame.lookAt(origin, origin + travel), color, BLOCK, 0.05)
		tw(sp, 0.3, { CFrame = CFrame.lookAt(origin + travel, origin + travel * 2), Size = V3(0.05, 0.05, 0.2), Transparency = 1 })
		Debris:AddItem(sp, 0.33)
	end
end

-- Speed có thể âm: NumberRange yêu cầu min <= max
local function emit(pos, cfg)
	local holder = part(V3(0.2, 0.2, 0.2), CF(pos), WHITE, BLOCK, 1)
	local life = cfg.Life or 0.6
	local em = Instance.new("ParticleEmitter")
	em.Texture = cfg.Texture or TEX.sparkle
	em.Color = ColorSequence.new(cfg.Color or WHITE, cfg.Color2 or cfg.Color or WHITE)
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, cfg.Size or 1), NumberSequenceKeypoint.new(1, cfg.EndSize or 0) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, cfg.T0 or 0.1), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(life, life * 1.3)
	local sp = cfg.Speed or 12
	em.Speed = NumberRange.new(math.min(sp * 0.5, sp), math.max(sp * 0.5, sp))
	em.SpreadAngle = Vector2.new(cfg.Spread or 180, cfg.Spread or 180)
	em.Acceleration = cfg.Accel or V3(0, 0, 0)
	em.LightEmission = cfg.Light or 0.8
	em.RotSpeed = NumberRange.new(-180, 180)
	em.Rotation = NumberRange.new(0, 360)
	em.Drag = cfg.Drag or 0
	em.EmissionDirection = cfg.Dir or Enum.NormalId.Top
	em.Rate = 0
	em.Parent = holder
	em:Emit(cfg.Count or 20)
	Debris:AddItem(holder, life * 1.4 + 0.3)
end

local function flash(pos, color, range, t)
	local holder = part(V3(0.2, 0.2, 0.2), CF(pos), WHITE, BLOCK, 1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 4
	l.Parent = holder
	tw(l, t, { Brightness = 0 })
	Debris:AddItem(holder, t + 0.05)
end

local function groundAt(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { vfxFolder() }
	if localPlayer.Character then
		table.insert(ex, localPlayer.Character)
	end
	local world = Workspace:FindFirstChild("World")
	if world then
		table.insert(ex, world)
	end
	params.FilterDescendantsInstances = ex
	local hit = Workspace:Raycast(pos + V3(0, 4, 0), V3(0, -40, 0), params)
	if hit then
		return hit.Position
	end
	return pos - V3(0, 2.9, 0)
end

-- Rung camera theo khoảng cách tới người chơi cục bộ
local function localShake(pos, amount)
	local c = localPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local d = (r.Position - pos).Magnitude
	if d < 90 then
		CameraController.AddShake(amount * (1 - d / 90))
	end
end

local function isLocal(char)
	return char ~= nil and char == localPlayer.Character
end

local function charRoot(char)
	if typeof(char) ~= "Instance" then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart")
end

-- Vị trí nòng súng (theo cánh tay phải khi giơ lên)
local function muzzlePos(char, fallbackOrigin, dir)
	local arm = if typeof(char) == "Instance" then char:FindFirstChild("Right Arm") else nil
	if arm and arm:IsA("BasePart") then
		return (arm.CFrame * CF(0, -2.05, -0.06)).Position
	end
	return fallbackOrigin + dir * 1.6
end

local function floatText(pos, text, color, size, life)
	local holder = part(V3(0.2, 0.2, 0.2), CF(pos), WHITE, BLOCK, 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(320, 60)
	bb.AlwaysOnTop = true
	bb.Adornee = holder
	bb.Parent = holder
	local lb = Instance.new("TextLabel")
	lb.Size = UDim2.fromScale(1, 1)
	lb.BackgroundTransparency = 1
	lb.Font = Enum.Font.GothamBlack
	lb.TextSize = size or 30
	lb.TextColor3 = color
	lb.TextStrokeTransparency = 0.2
	lb.Text = text
	lb.Parent = bb
	tw(holder, life or 1.4, { Position = holder.Position + V3(0, 4.5, 0) })
	tw(lb, life or 1.4, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(holder, (life or 1.4) + 0.1)
end

----------------------------------------------------------------
-- Phát bắn (tia đạn)
----------------------------------------------------------------
function GunslingerVfx.Shot(data)
	local char = data.Character
	local dir = data.Dir
	if typeof(dir) ~= "Vector3" then
		return
	end
	local origin = if typeof(data.Origin) == "Vector3" then data.Origin else V3(0, 0, 0)
	local from = if data.FromMuzzle == true then origin else muzzlePos(char, origin, dir)
	local to = if typeof(data.HitPos) == "Vector3" then data.HitPos else (from + dir * 60)
	local color = data.Color or GOLD
	local big = data.Sixth == true or data.Heavy == true

	local len = (to - from).Magnitude
	if len > 0.5 then
		local cf = CFrame.lookAt(from, to) * CF(0, 0, -len / 2)
		local th = if big then 0.32 else 0.15
		local tr = part(V3(th, th, len), cf, if big then WHITE else PALE, BLOCK, 0.05)
		tw(tr, if big then 0.24 else 0.14, { Transparency = 1, Size = V3(th * 0.2, th * 0.2, len) })
		Debris:AddItem(tr, 0.3)
		if big then
			local glow = part(V3(th * 3, th * 3, len), cf, color, BLOCK, 0.7)
			tw(glow, 0.26, { Transparency = 1 })
			Debris:AddItem(glow, 0.3)
		end
	end

	ball(from, if big then 1.6 else 1.0, if big then 4.2 else 2.6, PALE, 0.12, 0.05)
	sparks(from, dir, if big then 7 else 3, color, 1.1)
	flash(from, color, if big then 14 else 9, 0.12)

	if data.Hit then
		sparks(to, -dir, if big then 9 else 4, Color3.fromRGB(255, 170, 80), 1.0)
		ball(to, 0.6, if big then 3.4 else 2.0, Color3.fromRGB(255, 190, 100), 0.14, 0.1)
	else
		sparks(to, -dir, 3, Color3.fromRGB(190, 180, 160), 0.8)
		emit(to, { Count = 6, Color = Color3.fromRGB(190, 175, 150), Size = 1.4, Life = 0.5, Speed = 5, Texture = TEX.smoke, T0 = 0.4, Light = 0 })
	end

	if data.NoAnim ~= true and typeof(char) == "Instance" then
		-- Nhân vật cục bộ đã gióng tay lúc nhấn chuột: không khởi động lại; người khác bắt đầu từ đoạn đã gióng xong
		if typeof(dir) == "Vector3" then
			char:SetAttribute("GsAimPitch", math.asin(math.clamp(dir.Unit.Y, -1, 1)))
		end
		local shotName = if data.Hand == "L" then "G_ShotL" else "G_Shot"
		local prog = AnimationController.GetActionProgress(char, shotName)
		if prog == nil or (prog > 0.45 and not isLocal(char)) then
			AnimationController.PlayAction(char, shotName, 0.55, if isLocal(char) then 0.05 else 0.1)
		end
	end
	if isLocal(char) then
		CameraController.AddShake(if big then 0.35 else 0.1)
	end
end

-- Nạp đạn: server gửi Delay (chờ khẩu cuối bắn xong) + Duration
function GunslingerVfx.Reload(data)
	local char = data.Character
	print("[GsReloadDbg] recv", typeof(char), char and char.Name, data.Delay, data.Duration)
	if typeof(char) ~= "Instance" then
		return
	end
	task.delay(data.Delay or 0, function()
		print("[GsReloadDbg] fire", char.Parent ~= nil)
		if char.Parent then
			AnimationController.PlayAction(char, "G_Reload", math.max(data.Duration or 1.6, 0.6), 0.1)
		end
	end)
end

----------------------------------------------------------------
-- Chiêu thức: animation + hiệu ứng khởi đầu
----------------------------------------------------------------
function GunslingerVfx.Skill(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	local kind = data.Kind
	if kind == "Fan" then
		AnimationController.PlayAction(char, "G_Fan", (data.Duration or 0.9) + 0.15)
	elseif kind == "Roll" then
		AnimationController.PlayAction(char, "G_Roll", 0.5)
		local gp = groundAt(root.Position)
		ring(gp + V3(0, 0.2, 0), 2, 8, Color3.fromRGB(210, 190, 150), 0.35)
		emit(gp + V3(0, 0.5, 0), { Count = 22, Color = Color3.fromRGB(210, 190, 150), Color2 = Color3.fromRGB(150, 130, 100), Size = 2.6, Life = 0.7, Speed = 10, Texture = TEX.smoke, T0 = 0.35, Light = 0, Spread = 80 })
	elseif kind == "Throw" then
		AnimationController.PlayAction(char, "G_Throw", 0.55)
	end
end

----------------------------------------------------------------
-- Thuốc nổ Dynamite
----------------------------------------------------------------
function GunslingerVfx.Dynamite(data)
	local from, to = data.From, data.To
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	local flight = 0.7
	local fuse = data.Fuse or 1.1
	local stick = part(V3(0.5, 0.5, 1.6), CF(from), Color3.fromRGB(190, 50, 40), BLOCK, 0, Enum.Material.SmoothPlastic)
	local band = part(V3(0.56, 0.56, 0.25), CF(from), PALE, BLOCK, 0, Enum.Material.SmoothPlastic)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = stick
	weld.Part1 = band
	weld.Parent = stick
	local em = Instance.new("ParticleEmitter")
	em.Texture = TEX.sparkle
	em.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 120, 40))
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	em.Lifetime = NumberRange.new(0.2, 0.4)
	em.Speed = NumberRange.new(4, 9)
	em.SpreadAngle = Vector2.new(180, 180)
	em.LightEmission = 1
	em.Rate = 60
	em.Parent = stick
	local light = Instance.new("PointLight")
	light.Color = ORANGE
	light.Range = 10
	light.Brightness = 2
	light.Parent = stick

	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local el = os.clock() - t0
		if not stick.Parent or el > fuse + 0.1 then
			conn:Disconnect()
			stick:Destroy()
			band:Destroy()
			return
		end
		if el < flight then
			local a = el / flight
			local pos = from:Lerp(to, a) + V3(0, 12 * 4 * a * (1 - a) / 4 * 1, 0)
			stick.CFrame = CF(pos) * ANG(el * 14, el * 9, 0)
		else
			stick.CFrame = CF(to) * ANG(0.3, 0.8, 0)
			local blink = math.sin((el - flight) * (24 + (el - flight) * 60))
			stick.Color = if blink > 0 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(190, 50, 40)
			light.Brightness = 2 + blink * 2
		end
	end)
	Debris:AddItem(stick, fuse + 0.4)
	Debris:AddItem(band, fuse + 0.4)
end

function GunslingerVfx.Explosion(data)
	local pos, r = data.Position, data.Radius or 12
	if typeof(pos) ~= "Vector3" then
		return
	end
	local gp = groundAt(pos)
	ball(pos, 3, r * 1.5, Color3.fromRGB(255, 180, 70), 0.28, 0.05)
	ball(pos, 2, r * 1.0, WHITE, 0.2, 0)
	ring(gp + V3(0, 0.3, 0), 3, r * 2.6, ORANGE, 0.45)
	ring(gp + V3(0, 0.6, 0), 2, r * 1.8, PALE, 0.35)
	pillar(gp, r * 2.2, r * 0.35, ORANGE, 0.5)
	emit(pos, { Count = 60, Color = Color3.fromRGB(255, 190, 80), Color2 = Color3.fromRGB(255, 80, 30), Size = 3.2, Life = 0.7, Speed = r * 1.6, Texture = TEX.fire })
	emit(pos, { Count = 30, Color = Color3.fromRGB(90, 80, 70), Color2 = Color3.fromRGB(50, 46, 42), Size = 4.5, Life = 1.2, Speed = r * 0.8, Texture = TEX.smoke, T0 = 0.3, Light = 0 })
	sparks(pos, V3(0, 1, 0), 16, ORANGE, 2.4)
	flash(pos, ORANGE, r * 1.8, 0.4)
	localShake(pos, 0.7)
end

----------------------------------------------------------------
-- Dấu Tử Thần trên mục tiêu
----------------------------------------------------------------
local marks = setmetatable({}, { __mode = "k" })

function GunslingerVfx.Mark(data)
	local target = data.Target
	if typeof(target) ~= "Instance" or not target.Parent then
		return
	end
	local stacks = data.Stacks or 0
	local rec = marks[target]
	if stacks <= 0 then
		if rec and rec.Gui then
			rec.Gui:Destroy()
		end
		marks[target] = nil
		return
	end
	local head = target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart")
	if not head then
		return
	end
	if not rec or not rec.Gui or not rec.Gui.Parent then
		local bb = Instance.new("BillboardGui")
		bb.Name = "GsMarkGui"
		bb.Size = UDim2.fromOffset(130, 26)
		bb.StudsOffset = V3(0, 3.4, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = head
		bb.Parent = head
		local lb = Instance.new("TextLabel")
		lb.Size = UDim2.fromScale(1, 1)
		lb.BackgroundTransparency = 1
		lb.Font = Enum.Font.GothamBlack
		lb.TextSize = 16
		lb.TextColor3 = RED
		lb.TextStrokeTransparency = 0.3
		lb.Parent = bb
		rec = { Gui = bb, Label = lb, Token = 0 }
		marks[target] = rec
	end
	rec.Token += 1
	local tok = rec.Token
	rec.Label.Text = string.format("DẤU TỬ THẦN x%d", stacks)
	rec.Label.TextSize = 20
	tw(rec.Label, 0.15, { TextSize = 16 })
	task.delay((data.Duration or 6) + 0.1, function()
		if rec.Token == tok and rec.Gui and rec.Gui.Parent then
			rec.Gui:Destroy()
			marks[target] = nil
		end
	end)
end

----------------------------------------------------------------
-- ĐẠI CHIÊU: PHÁN QUYẾT GIỜ NGỌO
----------------------------------------------------------------
local judge = {} -- [Model] = { Gui, CC, Sun, Reticles, Token }

local function clearJudgement(char)
	local st = judge[char]
	if not st then
		return
	end
	judge[char] = nil
	if st.Gui then
		local gui = st.Gui
		if st.Dim then
			tw(st.Dim, 0.4, { BackgroundTransparency = 1 })
		end
		if st.Top then
			tw(st.Top, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
		end
		if st.Bottom then
			tw(st.Bottom, 0.4, { Size = UDim2.new(1, 0, 0, 0) })
		end
		if st.Title then
			tw(st.Title, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		Debris:AddItem(gui, 0.5)
	end
	if st.CC then
		local cc = st.CC
		tw(cc, 0.5, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
		Debris:AddItem(cc, 0.6)
	end
	if st.Sun then
		tw(st.Sun, 0.6, { Transparency = 1 })
		Debris:AddItem(st.Sun, 0.7)
	end
	for _, g in st.Reticles or {} do
		if g.Parent then
			g:Destroy()
		end
	end
end

local function createOverlay(st)
	local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local old = pg:FindFirstChild("GsJudgementGui")
	if old then
		old:Destroy()
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "GsJudgementGui"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 60
	sg.Parent = pg

	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(20, 8, 0)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Parent = sg
	tw(dim, 0.5, { BackgroundTransparency = 0.62 })

	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 0)
	top.BackgroundColor3 = Color3.new(0, 0, 0)
	top.BorderSizePixel = 0
	top.Parent = sg
	tw(top, 0.5, { Size = UDim2.new(1, 0, 0.09, 0) })

	local bottom = Instance.new("Frame")
	bottom.AnchorPoint = Vector2.new(0, 1)
	bottom.Position = UDim2.fromScale(0, 1)
	bottom.Size = UDim2.new(1, 0, 0, 0)
	bottom.BackgroundColor3 = Color3.new(0, 0, 0)
	bottom.BorderSizePixel = 0
	bottom.Parent = sg
	tw(bottom, 0.5, { Size = UDim2.new(1, 0, 0.09, 0) })

	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.16)
	title.Size = UDim2.fromOffset(600, 70)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 52
	title.TextColor3 = GOLD
	title.TextStrokeColor3 = Color3.fromRGB(60, 20, 0)
	title.TextStrokeTransparency = 0.2
	title.TextTransparency = 1
	title.Text = "GIỜ NGỌO"
	title.Parent = sg
	tw(title, 0.6, { TextTransparency = 0 })

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 0.9, -80)
	hint.Size = UDim2.fromOffset(900, 30)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.GothamBlack
	hint.TextSize = 20
	hint.TextColor3 = PALE
	hint.TextStrokeColor3 = Color3.fromRGB(40, 15, 0)
	hint.TextStrokeTransparency = 0.3
	hint.Text = ""
	hint.Parent = sg
	st.Hint = hint

	st.Gui, st.Dim, st.Top, st.Bottom, st.Title = sg, dim, top, bottom, title
end

local function screenFlash(st, color, startT, duration)
	if not st or not st.Gui or not st.Gui.Parent then
		return
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = startT
	f.BorderSizePixel = 0
	f.ZIndex = 20
	f.Parent = st.Gui
	tw(f, duration, { BackgroundTransparency = 1 })
	Debris:AddItem(f, duration + 0.05)
end

local function reticle(target, duration)
	local root = charRoot(target)
	if not root then
		return nil
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "GsReticle"
	bb.Size = UDim2.fromOffset(120, 120)
	bb.AlwaysOnTop = true
	bb.Adornee = root
	bb.Parent = root
	local scale = Instance.new("UIScale")
	scale.Scale = 3
	scale.Parent = bb
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(0.8, 0.8)
	circle.BackgroundTransparency = 1
	circle.Parent = bb
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Color = RED
	stroke.Thickness = 4
	stroke.Parent = circle
	for _, spec in { { UDim2.fromScale(0.5, 0.02), UDim2.fromOffset(4, 26) }, { UDim2.fromScale(0.5, 0.98), UDim2.fromOffset(4, 26) }, { UDim2.fromScale(0.02, 0.5), UDim2.fromOffset(26, 4) }, { UDim2.fromScale(0.98, 0.5), UDim2.fromOffset(26, 4) } } do
		local tick = Instance.new("Frame")
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = spec[1]
		tick.Size = spec[2]
		tick.BackgroundColor3 = RED
		tick.BorderSizePixel = 0
		tick.Parent = bb
	end
	tw(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	tw(circle, duration, { Rotation = 180 }, Enum.EasingStyle.Linear)
	return bb
end

local function megaBlast(pos, attackerIsLocal)
	local gp = groundAt(pos)
	ball(pos, 4, 30, WHITE, 0.4, 0)
	ball(pos, 3, 22, Color3.fromRGB(255, 205, 90), 0.5, 0.1)
	ball(pos, 2, 15, Color3.fromRGB(255, 120, 40), 0.6, 0.25)
	ring(gp + V3(0, 0.3, 0), 4, 56, GOLD, 0.6)
	ring(gp + V3(0, 0.6, 0), 3, 40, WHITE, 0.45)
	ring(gp + V3(0, 0.9, 0), 2, 26, ORANGE, 0.4)
	pillar(gp, 46, 7, GOLD, 0.7)
	pillar(gp, 60, 3, WHITE, 0.55)
	emit(pos, { Count = 90, Color = PALE, Color2 = ORANGE, Size = 1.1, Life = 1.0, Speed = 46, Texture = TEX.sparkle })
	emit(pos, { Count = 36, Color = Color3.fromRGB(255, 170, 70), Color2 = Color3.fromRGB(200, 60, 20), Size = 5, Life = 0.9, Speed = 24, Texture = TEX.fire })
	emit(pos, { Count = 24, Color = Color3.fromRGB(80, 70, 60), Color2 = Color3.fromRGB(40, 36, 32), Size = 6, Life = 1.5, Speed = 14, Texture = TEX.smoke, T0 = 0.3, Light = 0 })
	sparks(pos, V3(0, 1, 0), 26, GOLD, 3.2)
	flash(pos, GOLD, 40, 0.6)
	localShake(pos, 1.2)
	if attackerIsLocal then
		CameraController.AddShake(0.9)
	end
end

function GunslingerVfx.Judgement(data)
	local phase = data.Phase
	local char = data.Character
	if typeof(char) ~= "Instance" then
		return
	end
	local root = charRoot(char)
	local localChar = isLocal(char)

	if phase == "Aim" then
		if not root then
			return
		end
		clearJudgement(char)
		local st = { Reticles = {}, Token = os.clock() }
		judge[char] = st
		local dur = data.Duration or 1.5
		-- Tầm thật rất xa (400); vòng/chữ thập trên mặt đất chỉ vẽ tối đa 120 studs cho gọn
		local range = math.min(data.Range or 70, 120)
		local aim = if typeof(data.Aim) == "Vector3" then data.Aim else root.CFrame.LookVector
		AnimationController.PlayAction(char, "G_Judge", dur + 0.1)

		local gp = groundAt(root.Position)
		local rg = cylFlat(gp + V3(0, 0.25, 0), range * 2, 0.3, GOLD, 0.2)
		tw(rg, dur, { Size = V3(0.3, 6, 6), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(rg, dur + 0.1)
		for i = 0, 1 do
			local bar = part(V3(0.4, 0.12, range * 2), CF(gp + V3(0, 0.3, 0)) * ANG(0, rad(i * 90), 0), RED, BLOCK, 0.35)
			tw(bar, dur, { Size = V3(0.4, 0.12, 6), CFrame = CF(gp + V3(0, 0.3, 0)) * ANG(0, rad(i * 90 + 180), 0), Transparency = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(bar, dur + 0.1)
		end

		-- Mặt trời hoàng hôn phía trước
		local sunPos = root.Position + aim * 140 + V3(0, 34, 0)
		local sun = part(V3(50, 50, 50), CF(sunPos), Color3.fromRGB(255, 170, 60), BALL, 0.85)
		tw(sun, 1.2, { Transparency = 0.2, Size = V3(110, 110, 110) })
		st.Sun = sun
		Debris:AddItem(sun, dur + 6)

		-- Tia lửa tụ quanh chân
		for i = 0, 5 do
			task.delay(i * dur / 6, function()
				local r2 = charRoot(char)
				if r2 and judge[char] == st then
					emit(r2.Position - V3(0, 2.4, 0), { Count = 10, Color = GOLD, Color2 = ORANGE, Size = 0.7, Life = 0.9, Speed = 8, Texture = TEX.sparkle, Accel = V3(0, 8, 0), Spread = 60 })
					ring(groundAt(r2.Position) + V3(0, 0.3, 0), 10, 2, GOLD, 0.3, 0.2)
				end
			end)
		end

		if localChar then
			createOverlay(st)
			st.Count, st.Max = 0, data.Max or 8
			local endsAt = os.clock() + dur
			task.spawn(function()
				while judge[char] == st and not st.Firing and st.Hint and st.Hint.Parent do
					st.Hint.Text = string.format("Đưa tâm ngắm lên mục tiêu để KHÓA (%d/%d)   •   F / Chuột trái: XẢ ĐẠN   •   %.1fs", st.Count or 0, st.Max, math.max(0, endsAt - os.clock()))
					task.wait(0.1)
				end
			end)
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "GsJudgementCC"
			cc.Parent = Lighting
			tw(cc, 0.6, { TintColor = Color3.fromRGB(255, 205, 150), Saturation = -0.25, Contrast = 0.15, Brightness = -0.05 })
			st.CC = cc
			CameraController.AddShake(0.3)
		end
		-- An toàn: luôn dọn hiệu ứng sau tối đa vài giây
		task.delay(dur + 7, function()
			if judge[char] == st then
				clearJudgement(char)
			end
		end)

	elseif phase == "Locked" then
		-- Một mục tiêu vừa bị khóa bởi tâm ngắm
		local st = judge[char]
		local t = data.Target
		if st and typeof(t) == "Instance" and t.Parent then
			local g = reticle(t, 10)
			if g then
				table.insert(st.Reticles, g)
			end
			local tr = charRoot(t)
			if tr then
				ring(groundAt(tr.Position) + V3(0, 0.3, 0), 22, 6, RED, 0.45, 0.2)
				flash(tr.Position, RED, 14, 0.3)
				sparks(tr.Position, V3(0, 1, 0), 8, RED, 1.4)
			end
			st.Count = data.Count or st.Count
			if localChar then
				CameraController.AddShake(0.12)
			end
		end

	elseif phase == "Fire" then
		local st = judge[char]
		AnimationController.PlayAction(char, "G_Fan", (data.Duration or 2) + 0.1)
		if st and st.Title then
			st.Title.Text = "PHÁN QUYẾT"
			st.Title.TextColor3 = RED
		end
		if st then
			st.Firing = true
			if st.Hint then
				st.Hint.Visible = false
			end
		end
		for _, t in data.Targets or {} do
			if typeof(t) == "Instance" and t.Parent then
				local tr = charRoot(t)
				if tr then
					ring(groundAt(tr.Position) + V3(0, 0.3, 0), 22, 6, RED, 0.45, 0.2)
				end
			end
		end

	elseif phase == "Final" then
		local from, to = data.From, data.To
		if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
			return
		end
		local muzzle = muzzlePos(char, from, (to - from).Unit)
		local len = (to - muzzle).Magnitude
		if len > 1 then
			local cf = CFrame.lookAt(muzzle, to) * CF(0, 0, -len / 2)
			local core = part(V3(1.1, 1.1, len), cf, WHITE, BLOCK, 0)
			local halo = part(V3(3.6, 3.6, len), cf, GOLD, BLOCK, 0.55)
			local outer = part(V3(7, 7, len), cf, ORANGE, BLOCK, 0.82)
			for _, p in { core, halo, outer } do
				tw(p, 0.4, { Transparency = 1, Size = V3(0.2, 0.2, len) })
				Debris:AddItem(p, 0.45)
			end
		end
		ball(muzzle, 2, 8, WHITE, 0.2, 0)
		flash(muzzle, GOLD, 20, 0.25)
		sparks(muzzle, (to - muzzle), 10, GOLD, 2)
		AnimationController.PlayAction(char, "G_Shot", 0.3)
		task.delay(0.18, function()
			megaBlast(to, localChar)
			local label = if data.Execute then "XỬ TỬ!  -" else "PHÁN QUYẾT  -"
			floatText(to + V3(0, 2, 0), label .. tostring(data.Damage or 0), if data.Execute then RED else GOLD, 34, 1.6)
			if localChar then
				screenFlash(judge[char], Color3.fromRGB(255, 244, 210), 0.35, 0.5)
			end
		end)

	elseif phase == "Miss" or phase == "End" then
		clearJudgement(char)
	end
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
local handlers = {
	GsShot = GunslingerVfx.Shot,
	GsReload = GunslingerVfx.Reload,
	GsSkill = GunslingerVfx.Skill,
	GsDynamite = GunslingerVfx.Dynamite,
	GsExplosion = GunslingerVfx.Explosion,
	GsMark = GunslingerVfx.Mark,
	GsJudgement = GunslingerVfx.Judgement,
}

function GunslingerVfx.HandleEffect(data)
	local h = handlers[data.Type]
	if not h then
		return false
	end
	local ok, err = pcall(h, data)
	if not ok then
		warn("[GunslingerVfx]", data.Type, err)
	end
	return true
end

return GunslingerVfx
