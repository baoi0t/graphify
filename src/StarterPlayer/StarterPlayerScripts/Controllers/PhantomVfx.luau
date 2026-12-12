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

local function applyInstance(inst, on, alpha, absolute)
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
		if on and absolute then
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

-- level: "Passive" (mờ 0.85) | "Absolute" (biến mất 1.0, ẩn tên + thanh máu + hiệu ứng)
local function applyGhost(char, on, level, alpha)
	local st = PhantomConfig.Stealth
	local absolute = level == "Absolute"
	local a = alpha or (if absolute then st.AbsoluteAlpha else st.PassiveAlpha)
	if isLocal(char) then
		a = math.min(a, if absolute then st.SelfAbsoluteAlpha else st.SelfPassiveAlpha)
	end
	for _, d in char:GetDescendants() do
		applyInstance(d, on, a, absolute)
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and not isLocal(char) then
		hum.DisplayDistanceType = if on and absolute then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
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
		lb.Text = "TÀNG HÌNH TUYỆT ĐỐI  •  Đòn đầu = ÁM SÁT (x2.5 từ phía sau)"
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
	local level = data.Level or "Passive"
	ghosted[char] = if on then { Level = level, Alpha = data.Alpha } else nil
	applyGhost(char, on, level, data.Alpha)
	if isLocal(char) then
		setSelfIndicator(on and level == "Absolute")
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
	for char, info in ghosted do
		if not char.Parent then
			ghosted[char] = nil
			if char == localPlayer.Character then
				setSelfIndicator(false)
			end
		elseif not (info.RevealUntil and os.clock() < info.RevealUntil) then
			applyGhost(char, true, info.Level, info.Alpha)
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
	local dur = data.Dur or 0.3
	AnimationController.PlayAction(char, "P_Slash" .. step, dur)
	local cf = root.CFrame
	local color = if data.Ambush then GOLD else VIOLET
	-- Vệt dao mỏng, gọn như cắt lụa (Hidden Blade): mỗi đòn một đường riêng
	if step == 1 then
		-- Cắt ngang cổ họng
		local arc = part(V3(5.2, 0.1, 0.1), cf * CF(0.9, 1.1, -2.5) * ANG(0, rad(38), 0), WHITE, BLOCK, 0.05)
		tw(arc, 0.14, { CFrame = cf * CF(-0.9, 1.1, -2.8) * ANG(0, rad(-38), 0), Size = V3(6.4, 0.03, 0.03), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(arc, 0.2)
	elseif step == 2 then
		-- Đâm ngược từ dưới lên vào sườn
		local stab = part(V3(0.1, 0.1, 2.2), cf * CF(-0.7, -0.2, -2.0) * ANG(rad(32), 0, 0), WHITE, BLOCK, 0.05)
		tw(stab, 0.14, { Size = V3(0.03, 0.03, 4.8), CFrame = cf * CF(-0.4, 0.6, -3.3) * ANG(rad(32), 0, 0), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(stab, 0.2)
	elseif step == 3 then
		-- Rạch ngang tầm thấp (gân khoeo)
		local low = part(V3(5.6, 0.1, 0.1), cf * CF(1.0, -1.5, -2.2) * ANG(0, rad(42), 0), color, BLOCK, 0.05)
		tw(low, 0.16, { CFrame = cf * CF(-1.0, -1.5, -2.7) * ANG(0, rad(-52), 0), Size = V3(7.0, 0.03, 0.03), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(low, 0.22)
	else
		-- Đâm thẳng vào điểm mù (nhát kết)
		local stab = part(V3(0.12, 0.12, 2), cf * CF(0, 0.5, -2.6), WHITE, BLOCK, 0.03)
		tw(stab, 0.18, { Size = V3(0.03, 0.03, 8), CFrame = cf * CF(0, 0.5, -5.2), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(stab, 0.24)
		flash(cf.Position + cf.LookVector * 4, RED, 10, 0.25)
	end
	sparks(cf.Position + cf.LookVector * 4, cf.LookVector, 4, color, 1.0)
	if data.Ambush then
		ring(groundAt(root.Position) + V3(0, 0.3, 0), 3, 16, GOLD, 0.4, 0.25)
		flash(root.Position, GOLD, 16, 0.3)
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
			AnimationController.PlayAction(char, "P_Appear", 0.45)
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
	elseif kind == "HunterCut" then
		-- Lướt xuyên + đâm (Thợ Săn Bóng Đêm): luân phiên 3 tư thế chém
		if typeof(char) == "Instance" then
			AnimationController.PlayAction(char, "P_Slash" .. ((data.Index or 1) % 3 + 1), 0.28)
		end
		emit(pos, { Count = 10, Color = DARKP, Color2 = PURPLE, Size = 2.0, Life = 0.5, Speed = 8, Texture = TEX.smoke, T0 = 0.35, Light = 0.2 })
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
-- Chí mạng / Ám sát: chữ nổi trên đầu mục tiêu
----------------------------------------------------------------
function PhantomVfx.Crit(data)
	local pos = data.Position
	if typeof(pos) ~= "Vector3" then
		return
	end
	floatText(pos, data.Text or "CHÍ MẠNG!", if data.Backstab then GOLD else VIOLET, if data.Backstab then 30 else 24, 1.1)
	if data.Backstab then
		ring(groundAt(pos) + V3(0, 0.3, 0), 2, 12, GOLD, 0.35, 0.2)
		localShake(pos, 0.3)
	end
end

----------------------------------------------------------------
-- Trạng thái trên mục tiêu: Làm chậm / Chảy máu / Độc (Highlight lộ vị trí)
----------------------------------------------------------------
local POISON = Color3.fromRGB(110, 230, 140)
local BLOOD = Color3.fromRGB(190, 20, 40)
local marks = setmetatable({}, { __mode = "k" })

local function markTarget(target, fill, outline, dur)
	local old = marks[target]
	if old and old.Parent then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = fill
	hl.FillTransparency = 0.8
	hl.OutlineColor = outline
	hl.OutlineTransparency = 0.35
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = target
	marks[target] = hl
	Debris:AddItem(hl, dur)
end

function PhantomVfx.Status(data)
	local target = data.Target
	if typeof(target) ~= "Instance" then
		return
	end
	local root = charRoot(target)
	local dur = data.Duration or 3
	if data.Kind == "Poison" then
		markTarget(target, POISON, POISON, dur)
	elseif data.Kind == "Slow" and root then
		emit(groundAt(root.Position) + V3(0, 0.4, 0), { Count = 10, Color = DARKP, Color2 = PURPLE, Size = 1.6, Life = 0.6, Speed = 4, Texture = TEX.smoke, T0 = 0.4, Light = 0.1 })
	elseif data.Kind == "Bleed" and root then
		emit(root.Position, { Count = 12, Color = BLOOD, Color2 = RED, Size = 0.7, Life = 0.5, Speed = 9, Texture = TEX.sparkle, T0 = 0.1, Light = 0.2, Accel = V3(0, -30, 0) })
	end
end

function PhantomVfx.Tick(data)
	local root = charRoot(data.Target)
	if not root then
		return
	end
	if data.Kind == "Poison" then
		emit(root.Position, { Count = 8, Color = POISON, Color2 = Color3.fromRGB(40, 140, 70), Size = 0.8, Life = 0.6, Speed = 5, Texture = TEX.sparkle, T0 = 0.15, Light = 0.4, Accel = V3(0, 4, 0) })
	else
		emit(root.Position, { Count = 8, Color = BLOOD, Color2 = RED, Size = 0.6, Life = 0.45, Speed = 8, Texture = TEX.sparkle, T0 = 0.1, Light = 0.2, Accel = V3(0, -30, 0) })
	end
end

----------------------------------------------------------------
-- Bom Khói & Màn Sương Tử Thần: cụm khói + kẻ địch ngoài chủ trong vùng bị mất tầm nhìn
----------------------------------------------------------------
function PhantomVfx.Smoke(data)
	local pos, radius, dur = data.Position, data.Radius or 14, data.Duration or 4
	if typeof(pos) ~= "Vector3" then
		return
	end
	local char = data.Character
	if typeof(char) == "Instance" then
		AnimationController.PlayAction(char, "P_Smoke", 0.4)
	end
	local gp = groundAt(pos)
	local smokeColor = Color3.fromRGB(46, 40, 62)

	-- Nổ bom: vụ sáng nhỏ rồi khói bùng ra
	flash(pos, VIOLET, 18, 0.25)
	ring(gp + V3(0, 0.3, 0), 2, radius * 2, PURPLE, 0.5, 0.25)
	for k = 1, 6 do
		local a = (k / 6) * math.pi * 2
		local c = gp + V3(math.cos(a) * radius * 0.45, radius * 0.22, math.sin(a) * radius * 0.45)
		local b = part(V3(2, 2, 2), CF(gp + V3(0, 1.2, 0)), smokeColor, BALL, 0.35, Enum.Material.SmoothPlastic)
		tw(b, 0.6, { Size = V3(radius * 0.9, radius * 0.7, radius * 0.9), Position = c, Transparency = 0.55 })
		task.delay(dur, function()
			if b.Parent then
				tw(b, 0.8, { Transparency = 1 })
			end
		end)
		Debris:AddItem(b, dur + 1)
	end

	-- Khói liên tục trong suốt thời gian tồn tại
	local holder = part(V3(radius * 1.2, 1, radius * 1.2), CF(gp + V3(0, 2, 0)), WHITE, BLOCK, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = TEX.smoke
	em.Color = ColorSequence.new(smokeColor, Color3.fromRGB(70, 56, 96))
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 12) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(2, 3)
	em.Speed = NumberRange.new(1, 4)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rate = 38
	em.LightEmission = 0
	em.Rotation = NumberRange.new(0, 360)
	em.RotSpeed = NumberRange.new(-30, 30)
	em.Parent = holder
	task.delay(dur, function()
		em.Enabled = false
	end)
	Debris:AddItem(holder, dur + 3.2)
	localShake(pos, 0.25)

	-- Kẻ địch (người chơi local không phải chủ bàn) đứng trong khói: tầm nhìn tối đi
	if isLocal(char) then
		return
	end
	local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "PhSmokeGui"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 30
	sg.Parent = pg
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Parent = sg
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local r = charRoot(localPlayer.Character)
		local inside = r ~= nil and (r.Position - pos).Magnitude <= radius
		local want = if inside and os.clock() - t0 < dur then 0.35 else 1
		dim.BackgroundTransparency += (want - dim.BackgroundTransparency) * 0.2
		if os.clock() - t0 > dur + 0.6 then
			conn:Disconnect()
			sg:Destroy()
		end
	end)
end

----------------------------------------------------------------
-- Phi Đao Độc: 3 con hình quạt bay theo hướng server (chỉ là hình ảnh, trúng/ghim do server báo)
----------------------------------------------------------------
local knifeState = {}

function PhantomVfx.Knives(data)
	local char = data.Character
	if typeof(char) == "Instance" then
		AnimationController.PlayAction(char, "P_Throw", 0.3)
	end
	local origin, dirs = data.Origin, data.Dirs
	if typeof(origin) ~= "Vector3" or typeof(dirs) ~= "table" then
		return
	end
	local speed, range = data.Speed or 120, data.Range or 60
	local st = { Parts = {}, T0 = os.clock() }
	knifeState[data.Id] = st
	for i, dir in dirs do
		local k = part(V3(0.14, 0.14, 1.5), CFrame.lookAt(origin, origin + dir), POISON, BLOCK, 0.05)
		local a0 = Instance.new("Attachment")
		a0.Position = V3(0, 0.07, 0)
		a0.Parent = k
		local a1 = Instance.new("Attachment")
		a1.Position = V3(0, -0.07, 0)
		a1.Parent = k
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.2
		tr.Color = ColorSequence.new(POISON, DARKP)
		tr.Transparency = NumberSequence.new(0.1, 1)
		tr.LightEmission = 0.6
		tr.Parent = k
		st.Parts[i] = { Part = k, Dir = dir, Pos = origin }
	end
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local alive = false
		for _, kn in st.Parts do
			if kn.Part and kn.Part.Parent then
				alive = true
				kn.Pos += kn.Dir * speed * dt
				kn.Part.CFrame = CFrame.lookAt(kn.Pos, kn.Pos + kn.Dir)
			end
		end
		if not alive or os.clock() - st.T0 > range / speed + 0.3 then
			conn:Disconnect()
			for _, kn in st.Parts do
				if kn.Part then
					kn.Part:Destroy()
				end
			end
			knifeState[data.Id] = nil
		end
	end)
end

function PhantomVfx.KnifeHit(data)
	local pos = data.Position
	local st = knifeState[data.Id]
	if st and st.Parts[data.Index] and st.Parts[data.Index].Part then
		st.Parts[data.Index].Part:Destroy()
	end
	if typeof(pos) ~= "Vector3" then
		return
	end
	sparks(pos, V3(0, 1, 0), 8, POISON, 1.1)
	ball(pos, 0.8, 3.4, POISON, 0.25, 0.2)
	if not data.Wall then
		emit(pos, { Count = 10, Color = POISON, Color2 = Color3.fromRGB(40, 140, 70), Size = 0.9, Life = 0.6, Speed = 6, Texture = TEX.sparkle, T0 = 0.1, Light = 0.5 })
	end
end

----------------------------------------------------------------
-- Lướt xuyên (Thợ Săn Bóng Đêm) + bản thân lộ bóng mờ 0.2s lúc văng dao
----------------------------------------------------------------
function PhantomVfx.Dash(data)
	local from, to = data.From, data.To
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	local d = to - from
	if d.Magnitude < 0.5 then
		return
	end
	local mid = from + d * 0.5
	local bar = part(V3(0.5, 0.5, d.Magnitude), CFrame.lookAt(mid, to), DARKP, BLOCK, 0.2)
	tw(bar, 0.25, { Size = V3(0.05, 0.05, d.Magnitude), Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(bar, 0.3)
	local core = part(V3(0.12, 0.12, d.Magnitude), CFrame.lookAt(mid, to), WHITE, BLOCK, 0.1)
	tw(core, 0.18, { Transparency = 1 })
	Debris:AddItem(core, 0.22)
	emit(from, { Count = 12, Color = DARKP, Color2 = Color3.fromRGB(70, 40, 120), Size = 2.4, Life = 0.6, Speed = 8, Texture = TEX.smoke, T0 = 0.3, Light = 0.1 })
end

function PhantomVfx.Reveal(data)
	local char = data.Character
	if typeof(char) ~= "Instance" then
		return
	end
	local info = ghosted[char]
	if not info then
		return
	end
	local t = data.Time or 0.2
	info.RevealUntil = os.clock() + t
	applyGhost(char, false, info.Level, info.Alpha)
	task.delay(t, function()
		if ghosted[char] == info then
			info.RevealUntil = nil
			applyGhost(char, true, info.Level, info.Alpha)
		end
	end)
end

----------------------------------------------------------------
-- Lưỡi Hái Ngàn Năm: bắt đầu / kết thúc / cú kết liễu từ trên không
----------------------------------------------------------------
function PhantomVfx.Requiem(data)
	local char = data.Character
	local phase = data.Phase
	if phase == "Start" then
		local pos = data.Position
		if typeof(char) == "Instance" then
			AnimationController.PlayAction(char, "P_Vanish", 0.5)
		end
		if typeof(pos) == "Vector3" then
			ball(pos, 2, 12, DARKP, 0.5, 0.15)
			ring(groundAt(pos) + V3(0, 0.3, 0), 3, 26, PURPLE, 0.7, 0.3)
			emit(pos, { Count = 50, Color = DARKP, Color2 = Color3.fromRGB(70, 40, 120), Size = 4, Life = 1.2, Speed = 14, Texture = TEX.smoke, T0 = 0.25, Light = 0.1 })
			floatText(pos + V3(0, 4, 0), "THỢ SĂN BÓNG ĐÊM", VIOLET, 30, 1.4)
			localShake(pos, 0.4)
		end
	elseif phase == "Plunge" then
		local from, to = data.From, data.To
		if typeof(char) == "Instance" then
			AnimationController.PlayAction(char, "P_Air", 0.45)
		end
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local d = to - from
			local bar = part(V3(0.3, 0.3, d.Magnitude), CFrame.lookAt(from + d * 0.5, to), WHITE, BLOCK, 0.1)
			tw(bar, 0.3, { Size = V3(0.04, 0.04, d.Magnitude), Transparency = 1 }, Enum.EasingStyle.Quart)
			Debris:AddItem(bar, 0.35)
			task.delay(0.2, function()
				ring(groundAt(to) + V3(0, 0.3, 0), 3, 22, PURPLE, 0.5, 0.3)
				sparks(to + V3(0, 1, 0), V3(0, 1, 0), 18, VIOLET, 2.2)
				flash(to, WHITE, 22, 0.3)
				localShake(to, 0.7)
			end)
		end
	elseif phase == "End" then
		local root = charRoot(char)
		if root then
			ring(groundAt(root.Position) + V3(0, 0.3, 0), 2, 14, PURPLE, 0.4, 0.2)
		end
	end
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
local handlers = {
	PhCrit = PhantomVfx.Crit,
	PhStatus = PhantomVfx.Status,
	PhTick = PhantomVfx.Tick,
	PhSmoke = PhantomVfx.Smoke,
	PhKnives = PhantomVfx.Knives,
	PhKnifeHit = PhantomVfx.KnifeHit,
	PhDash = PhantomVfx.Dash,
	PhReveal = PhantomVfx.Reveal,
	PhRequiem = PhantomVfx.Requiem,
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
