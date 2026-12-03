--!nonstrict
-- PhantomVfx: hiệu ứng của Bóng Ma Ám Sát (tàng hình, nhát chém, xuất hiện, ảo ảnh, Màn Đêm Tuyệt Đối)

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
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)

local PhantomVfx = {}

local localPlayer = Players.LocalPlayer
local rng = Random.new()
local rad = math.rad
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local TEX = {
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local WHITE = Color3.new(1, 1, 1)
local PURPLE = Color3.fromRGB(160, 110, 255)
local VIOLET = Color3.fromRGB(205, 175, 255)
local DARKP = Color3.fromRGB(38, 22, 70)
local GOLD = Color3.fromRGB(255, 205, 110)
local RED = Color3.fromRGB(255, 80, 90)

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
	thick = thick or 0.3
	local r = part(V3(thick, d0, d0), CF(pos) * ANG(0, 0, rad(90)), color, CYL, 0.2)
	tw(r, t, { Size = V3(thick, d1, d1), Transparency = 1 })
	Debris:AddItem(r, t + 0.05)
end

local function ball(pos, s0, s1, color, t, transp)
	local b = part(V3(s0, s0, s0), CF(pos), color, BALL, transp or 0.1)
	tw(b, t, { Size = V3(s1, s1, s1), Transparency = 1 })
	Debris:AddItem(b, t + 0.05)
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
	em.LightEmission = cfg.Light or 0.6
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
	params.FilterDescendantsInstances = ex
	local hit = Workspace:Raycast(pos + V3(0, 4, 0), V3(0, -40, 0), params)
	if hit then
		return hit.Position
	end
	return pos - V3(0, 2.9, 0)
end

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
	lb.TextSize = size or 28
	lb.TextColor3 = color
	lb.TextStrokeTransparency = 0.2
	lb.Text = text
	lb.Parent = bb
	tw(holder, life or 1.2, { Position = holder.Position + V3(0, 4, 0) })
	tw(lb, life or 1.2, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(holder, (life or 1.2) + 0.1)
end

----------------------------------------------------------------
-- Tàng hình: ẩn mô hình phía client (người khác thấy mất hẳn, bản thân thấy mờ)
----------------------------------------------------------------
local ghosted = {}
local savedDecal = setmetatable({}, { __mode = "k" })
local savedEnabled = setmetatable({}, { __mode = "k" })

local function applyInstance(inst, on, alpha)
	if inst:IsA("BasePart") then
		if inst.Name ~= "HumanoidRootPart" then
			inst.LocalTransparencyModifier = if on then alpha else 0
		end
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		if on then
			if savedDecal[inst] == nil then
				savedDecal[inst] = inst.Transparency
			end
			inst.Transparency = math.max(savedDecal[inst], alpha)
		elseif savedDecal[inst] ~= nil then
			inst.Transparency = savedDecal[inst]
			savedDecal[inst] = nil
		end
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("Highlight") or inst:IsA("BillboardGui") then
		if on then
			if savedEnabled[inst] == nil then
				savedEnabled[inst] = inst.Enabled
			end
			inst.Enabled = false
		elseif savedEnabled[inst] ~= nil then
			inst.Enabled = savedEnabled[inst]
			savedEnabled[inst] = nil
		end
	end
end

local function applyGhost(char, on)
	local alpha = if isLocal(char) then PhantomConfig.Stealth.SelfAlpha else 1
	for _, d in char:GetDescendants() do
		applyInstance(d, on, alpha)
	end
end

local selfUi = nil

local function setSelfIndicator(on)
	if on then
		if selfUi then
			return
		end
		local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		local sg = Instance.new("ScreenGui")
		sg.Name = "PhStealthGui"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 40
		sg.Parent = pg
		local lb = Instance.new("TextLabel")
		lb.AnchorPoint = Vector2.new(0.5, 1)
		lb.Position = UDim2.new(0.5, 0, 0.62, 0)
		lb.Size = UDim2.fromOffset(420, 30)
		lb.BackgroundTransparency = 1
		lb.Font = Enum.Font.GothamBlack
		lb.TextSize = 20
		lb.TextColor3 = VIOLET
		lb.TextStrokeTransparency = 0.4
		lb.TextTransparency = 1
		lb.Text = "ẨN THÂN  •  Đòn đánh đầu tiên = PHỤC KÍCH x2.2"
		lb.Parent = sg
		tw(lb, 0.3, { TextTransparency = 0 })
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "PhStealthCC"
		cc.Parent = Lighting
		tw(cc, 0.4, { TintColor = Color3.fromRGB(215, 205, 255), Saturation = -0.2, Contrast = 0.08 })
		selfUi = { Gui = sg, CC = cc }
	elseif selfUi then
		local ui = selfUi
		selfUi = nil
		tw(ui.CC, 0.3, { TintColor = WHITE, Saturation = 0, Contrast = 0 })
		Debris:AddItem(ui.CC, 0.4)
		Debris:AddItem(ui.Gui, 0.1)
	end
end

function PhantomVfx.Stealth(data)
	local char = data.Character
	if typeof(char) ~= "Instance" then
		return
	end
	local on = data.On == true
	ghosted[char] = if on then true else nil
	applyGhost(char, on)
	if isLocal(char) then
		setSelfIndicator(on)
	end
	local root = charRoot(char)
	if root then
		if on then
			emit(root.Position, { Count = 14, Color = DARKP, Color2 = PURPLE, Size = 2.4, Life = 0.7, Speed = 7, Texture = TEX.smoke, T0 = 0.4, Light = 0.2 })
		else
			sparks(root.Position, V3(0, 1, 0), 6, VIOLET, 1.1)
			ring(groundAt(root.Position) + V3(0, 0.25, 0), 2, 9, PURPLE, 0.35, 0.2)
		end
	end
end

-- Quét lại đều đặn để áp cho các bộ phận mới thêm vào nhân vật khi đang tàng hình
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.3 then
		return
	end
	acc = 0
	for char in ghosted do
		if not char.Parent then
			ghosted[char] = nil
			if char == localPlayer.Character then
				setSelfIndicator(false)
			end
		else
			applyGhost(char, true)
		end
	end
	if selfUi and not ghosted[localPlayer.Character] then
		setSelfIndicator(false)
	end
end)

----------------------------------------------------------------
-- Đòn đánh thường
----------------------------------------------------------------
function PhantomVfx.Slash(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	local step = data.Step or 1
	AnimationController.PlayAction(char, "P_Slash" .. step, if data.Finisher then 0.55 else 0.4)
	local cf = root.CFrame
	local color = if data.Ambush then GOLD else VIOLET
	if step == 3 then
		local stab = part(V3(0.35, 0.35, 2), cf * CF(0, 0.4, -3), color, BLOCK, 0.05)
		tw(stab, 0.2, { Size = V3(0.12, 0.12, 9), CFrame = cf * CF(0, 0.4, -6.5), Transparency = 1 })
		Debris:AddItem(stab, 0.25)
	else
		local a0 = if step == 1 then 50 else -50
		local arc = part(V3(6.5, 0.22, 0.22), cf * CF(0, 0.6, -3.6) * ANG(0, 0, rad(a0)), color, BLOCK, 0.05)
		tw(arc, 0.2, { CFrame = cf * CF(0, 0.6, -4.6) * ANG(0, 0, rad(-a0)), Size = V3(8.5, 0.05, 0.05), Transparency = 1 })
		Debris:AddItem(arc, 0.25)
	end
	sparks(cf.Position + cf.LookVector * 4, cf.LookVector, 4, color, 1.0)
	if data.Ambush then
		ring(groundAt(root.Position) + V3(0, 0.3, 0), 3, 16, GOLD, 0.4, 0.25)
		flash(root.Position, GOLD, 16, 0.3)
		floatText(root.Position + cf.LookVector * 3 + V3(0, 3, 0), "PHỤC KÍCH!", GOLD, 30, 1.2)
		if isLocal(char) then
			CameraController.AddShake(0.3)
		end
	end
end

----------------------------------------------------------------
-- Biến mất / xuất hiện
----------------------------------------------------------------
function PhantomVfx.Skill(data)
	local char = data.Character
	local pos = data.Position
	if typeof(pos) ~= "Vector3" then
		return
	end
	local kind = data.Kind
	local gp = groundAt(pos)
	if kind == "Vanish" then
		if typeof(char) == "Instance" then
			AnimationController.PlayAction(char, "P_Vanish", 0.5)
		end
		ball(pos, 2, 9, DARKP, 0.4, 0.2)
		ring(gp + V3(0, 0.3, 0), 2, 14, PURPLE, 0.45, 0.25)
		emit(pos, { Count = 40, Color = DARKP, Color2 = Color3.fromRGB(70, 40, 120), Size = 4, Life = 1.0, Speed = 12, Texture = TEX.smoke, T0 = 0.25, Light = 0.1 })
		sparks(pos, V3(0, 1, 0), 10, VIOLET, 1.5)
		flash(pos, PURPLE, 14, 0.3)
	elseif kind == "Disappear" then
		ring(pos, 12, 1, PURPLE, 0.3, 0.2)
		ball(pos, 3, 7, DARKP, 0.3, 0.2)
		emit(pos, { Count = 26, Color = DARKP, Color2 = Color3.fromRGB(70, 40, 120), Size = 3, Life = 0.8, Speed = 9, Texture = TEX.smoke, T0 = 0.3, Light = 0.1 })
		sparks(pos, V3(0, 1, 0), 8, PURPLE, 1.3)
	elseif kind == "Appear" then
		if typeof(char) == "Instance" then
			AnimationController.PlayAction(char, "P_Appear", 0.5)
		end
		ring(gp + V3(0, 0.3, 0), 2, 16, VIOLET, 0.4, 0.25)
		flash(pos, VIOLET, 16, 0.3)
		for k = 0, 1 do
			local bar = part(V3(7, 0.18, 0.18), CF(pos + V3(0, 0.5, 0)) * ANG(0, 0, rad(45 + k * 90)), WHITE, BLOCK, 0.05)
			tw(bar, 0.25, { Size = V3(11, 0.04, 0.04), Transparency = 1 })
			Debris:AddItem(bar, 0.3)
		end
		emit(pos, { Count = 20, Color = DARKP, Color2 = PURPLE, Size = 2.6, Life = 0.7, Speed = 10, Texture = TEX.smoke, T0 = 0.3, Light = 0.2 })
		if isLocal(char) then
			CameraController.AddShake(0.12)
		end
	end
end

----------------------------------------------------------------
-- Nhát chém lên mục tiêu (Xuất Hiện Sau Lưng / Màn Đêm)
----------------------------------------------------------------
function PhantomVfx.Strike(data)
	local tpos = data.TargetPos
	if typeof(tpos) ~= "Vector3" then
		return
	end
	local heavy = data.Heavy == true
	local color = if data.Ambush then GOLD else VIOLET
	local center = tpos + V3(0, 0.8, 0)
	local n = if heavy then 5 else 3
	for k = 1, n do
		local len = if heavy then 11 else 7
		local bar = part(V3(len, 0.2, 0.2), CF(center) * ANG(rad(rng:NextNumber(-25, 25)), rad(rng:NextNumber(-60, 60)), rad(k * (180 / n))), if heavy then WHITE else color, BLOCK, 0.03)
		tw(bar, 0.28, { Size = V3(len * 1.5, 0.03, 0.03), Transparency = 1 })
		Debris:AddItem(bar, 0.32)
	end
	sparks(center, V3(0, 1, 0), if heavy then 18 else 8, color, if heavy then 2.2 else 1.3)
	ball(center, 1.5, if heavy then 9 else 4, color, 0.25, 0.15)
	flash(center, color, if heavy then 24 else 14, 0.3)
	if heavy then
		ring(groundAt(tpos) + V3(0, 0.3, 0), 3, 26, PURPLE, 0.5, 0.3)
		floatText(center + V3(0, 2, 0), if data.Ambush then "PHỤC KÍCH!" else "NHÁT CẮT CUỐI!", GOLD, 32, 1.4)
		localShake(tpos, 0.8)
	else
		localShake(tpos, 0.25)
	end
end

----------------------------------------------------------------
-- Ảo Ảnh Mồi Nhử
----------------------------------------------------------------
function PhantomVfx.Decoy(data)
	local char = data.Character
	local from, to = data.From, data.To
	if typeof(char) ~= "Instance" or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	local fuse = data.Fuse or 2
	char.Archivable = true
	local clone = char:Clone()
	if not clone then
		return
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Humanoid") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = PURPLE
	hl.FillTransparency = 0.75
	hl.OutlineColor = VIOLET
	hl.Parent = clone
	clone.Parent = vfxFolder()

	local run = 0.9
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local el = os.clock() - t0
		if not clone.Parent or el > fuse + 0.05 then
			conn:Disconnect()
			clone:Destroy()
			return
		end
		local a = math.clamp(el / run, 0, 1)
		local pos = from:Lerp(to, a) + V3(0, math.abs(math.sin(el * 14)) * 0.25 * (1 - a), 0)
		clone:PivotTo(CFrame.lookAt(pos, V3(to.X, pos.Y, to.Z) + (to - from)))
		if a >= 1 then
			local blink = math.sin((el - run) * (18 + (el - run) * 40))
			hl.FillColor = if blink > 0 then RED else PURPLE
			hl.FillTransparency = if blink > 0 then 0.35 else 0.75
		end
	end)
	Debris:AddItem(clone, fuse + 0.5)
end

function PhantomVfx.Explosion(data)
	local pos, r = data.Position, data.Radius or 11
	if typeof(pos) ~= "Vector3" then
		return
	end
	local gp = groundAt(pos)
	ball(pos, 2, r * 1.5, DARKP, 0.35, 0.1)
	ball(pos, 1.5, r * 1.0, VIOLET, 0.25, 0.1)
	ring(gp + V3(0, 0.3, 0), 3, r * 2.4, PURPLE, 0.45)
	ring(gp + V3(0, 0.6, 0), 2, r * 1.6, WHITE, 0.35)
	emit(pos, { Count = 50, Color = VIOLET, Color2 = PURPLE, Size = 1.2, Life = 0.9, Speed = r * 2, Texture = TEX.sparkle })
	emit(pos, { Count = 30, Color = DARKP, Color2 = Color3.fromRGB(60, 36, 110), Size = 4.5, Life = 1.2, Speed = r * 0.9, Texture = TEX.smoke, T0 = 0.25, Light = 0.1 })
	sparks(pos, V3(0, 1, 0), 16, VIOLET, 2.2)
	flash(pos, PURPLE, r * 1.8, 0.4)
	localShake(pos, 0.6)
end

----------------------------------------------------------------
-- MÀN ĐÊM TUYỆT ĐỐI
----------------------------------------------------------------
local eclipse = {} -- [char] = { Dome, Moon, Gui, CC, Token }

local function clearEclipse(char)
	local st = eclipse[char]
	if not st then
		return
	end
	eclipse[char] = nil
	if st.Dome then
		tw(st.Dome, 0.6, { Transparency = 1 })
		Debris:AddItem(st.Dome, 0.7)
	end
	if st.Moon then
		tw(st.Moon, 0.6, { Transparency = 1 })
		Debris:AddItem(st.Moon, 0.7)
	end
	if st.Dim then
		tw(st.Dim, 0.5, { BackgroundTransparency = 1 })
	end
	if st.Title then
		tw(st.Title, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end
	if st.Gui then
		Debris:AddItem(st.Gui, 0.6)
	end
	if st.CC then
		tw(st.CC, 0.5, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 })
		Debris:AddItem(st.CC, 0.6)
	end
end

function PhantomVfx.Eclipse(data)
	local char = data.Character
	if typeof(char) ~= "Instance" then
		return
	end
	if data.Phase == "End" then
		clearEclipse(char)
		return
	end
	if data.Phase ~= "Start" then
		return
	end

	clearEclipse(char)
	local st = { Token = os.clock() }
	eclipse[char] = st
	local pos = if typeof(data.Position) == "Vector3" then data.Position else (charRoot(char) and charRoot(char).Position or V3(0, 0, 0))
	local radius = data.Radius or 45
	local dur = data.Duration or 3.5

	-- Mái vòm bóng tối bao quanh khu vực (nhìn từ ngoài), mặt trăng tím trên cao
	local dome = part(V3(radius * 2, radius * 2, radius * 2), CF(pos), Color3.fromRGB(8, 4, 20), BALL, 1, Enum.Material.SmoothPlastic)
	tw(dome, 0.5, { Transparency = 0.4 })
	st.Dome = dome
	local moon = part(V3(10, 10, 10), CF(pos + V3(60, 130, -90)), Color3.fromRGB(235, 228, 255), BALL, 1)
	tw(moon, 0.8, { Transparency = 0.05, Size = V3(46, 46, 46) })
	st.Moon = moon
	ring(groundAt(pos) + V3(0, 0.3, 0), 6, radius * 2, PURPLE, 0.8, 0.3)

	local root = charRoot(char)
	if root then
		AnimationController.PlayAction(char, "P_Eclipse", dur)
	end

	local lroot = charRoot(localPlayer.Character)
	if lroot and (lroot.Position - pos).Magnitude <= radius * 1.1 then
		local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			local old = pg:FindFirstChild("PhEclipseGui")
			if old then
				old:Destroy()
			end
			local sg = Instance.new("ScreenGui")
			sg.Name = "PhEclipseGui"
			sg.ResetOnSpawn = false
			sg.IgnoreGuiInset = true
			sg.DisplayOrder = 55
			sg.Parent = pg
			local dim = Instance.new("Frame")
			dim.Size = UDim2.fromScale(1, 1)
			dim.BackgroundColor3 = Color3.fromRGB(10, 5, 28)
			dim.BackgroundTransparency = 1
			dim.BorderSizePixel = 0
			dim.Parent = sg
			tw(dim, 0.5, { BackgroundTransparency = 0.5 })
			local title = Instance.new("TextLabel")
			title.AnchorPoint = Vector2.new(0.5, 0)
			title.Position = UDim2.fromScale(0.5, 0.14)
			title.Size = UDim2.fromOffset(700, 70)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBlack
			title.TextSize = 50
			title.TextColor3 = VIOLET
			title.TextStrokeColor3 = Color3.fromRGB(20, 8, 50)
			title.TextStrokeTransparency = 0.2
			title.TextTransparency = 1
			title.Text = "MÀN ĐÊM TUYỆT ĐỐI"
			title.Parent = sg
			tw(title, 0.5, { TextTransparency = 0 })
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "PhEclipseCC"
			cc.Parent = Lighting
			tw(cc, 0.6, { TintColor = Color3.fromRGB(170, 150, 255), Saturation = -0.55, Contrast = 0.2, Brightness = -0.2 })
			st.Gui, st.Dim, st.Title, st.CC = sg, dim, title, cc
			CameraController.AddShake(0.3)
		end
	end

	-- An toàn: dọn hiệu ứng nếu mất gói End
	task.delay(dur + 3, function()
		if eclipse[char] == st then
			clearEclipse(char)
		end
	end)
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
local handlers = {
	PhStealth = PhantomVfx.Stealth,
	PhSlash = PhantomVfx.Slash,
	PhSkill = PhantomVfx.Skill,
	PhStrike = PhantomVfx.Strike,
	PhDecoy = PhantomVfx.Decoy,
	PhExplosion = PhantomVfx.Explosion,
	PhEclipse = PhantomVfx.Eclipse,
}

function PhantomVfx.HandleEffect(data)
	local h = handlers[data.Type]
	if not h then
		return false
	end
	local ok, err = pcall(h, data)
	if not ok then
		warn("[PhantomVfx]", data.Type, err)
	end
	return true
end

return PhantomVfx
