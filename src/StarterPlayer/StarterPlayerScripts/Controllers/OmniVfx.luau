--!nonstrict
-- OmniVfx: hiệu ứng hình ảnh cho Người Hóa Thân (10 alien)

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local controllersFolder = script.Parent
local AnimationController = require(controllersFolder:WaitForChild("AnimationController"))
local CameraController = require(controllersFolder:WaitForChild("CameraController"))
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)

local OmniVfx = {}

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

local function cylFlat(pos, d, thick, color, transp, mat)
	return part(V3(thick, d, d), CF(pos) * ANG(0, 0, rad(90)), color, CYL, transp, mat)
end

local function ring(pos, d0, d1, color, t, thick)
	thick = thick or 0.3
	local r = cylFlat(pos, d0, thick, color, 0.2)
	tw(r, t, { Size = V3(thick, d1, d1), Transparency = 1 })
	Debris:AddItem(r, t + 0.05)
	return r
end

local function ball(pos, s0, s1, color, t, transp, mat)
	local b = part(V3(s0, s0, s0), CF(pos), color, BALL, transp or 0.1, mat)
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
		local sp = part(V3(0.22, 0.22, 1.1), CFrame.lookAt(origin, origin + travel), color, BLOCK, 0.05)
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
	-- Speed có thể âm (hạt hút vào tâm): NumberRange yêu cầu min <= max
	local speedMax = cfg.Speed or 12
	local speedMin = speedMax * 0.5
	em.Speed = NumberRange.new(math.min(speedMin, speedMax), math.max(speedMin, speedMax))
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

local function localShake(pos, amount)
	local c = localPlayer.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local d = (r.Position - pos).Magnitude
	if d < 70 then
		CameraController.AddShake(amount * (1 - d / 70))
	end
end

local function bolt(a, b, color, thick, segs, jitter, life)
	local dir = b - a
	local len = dir.Magnitude
	if len < 0.1 then
		return
	end
	local unit = dir.Unit
	local up = if math.abs(unit.Y) > 0.9 then V3(1, 0, 0) else V3(0, 1, 0)
	local right = unit:Cross(up).Unit
	local up2 = right:Cross(unit)
	local pts = { a }
	for i = 1, segs - 1 do
		local base = a + dir * (i / segs)
		table.insert(pts, base + right * rng:NextNumber(-jitter, jitter) + up2 * rng:NextNumber(-jitter, jitter))
	end
	table.insert(pts, b)
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local d = (p1 - p0).Magnitude
		if d > 0.05 then
			local seg = part(V3(thick, thick, d), CFrame.lookAt(p0, p1) * CF(0, 0, -d / 2), color, BLOCK, 0)
			tw(seg, life, { Transparency = 1, Size = V3(thick * 0.3, thick * 0.3, d) })
			Debris:AddItem(seg, life + 0.05)
		end
	end
end

local function chunks(pos, r, count, color, mat, smin, smax, neonBall)
	local gp = groundAt(pos)
	for _ = 1, count do
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(r * 0.25, r * 0.85)
		local size = rng:NextNumber(smin, smax)
		local p
		if neonBall then
			p = part(V3(size, size, size), CF(gp + V3(0, 0.6, 0)), color, BALL, 0.05)
		else
			p = part(V3(size, size * rng:NextNumber(0.6, 1.1), size), CF(gp + V3(0, 0.6, 0)) * ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), color, BLOCK, 0, mat)
		end
		local peak = gp + V3(math.cos(ang) * dist * 0.6, rng:NextNumber(4, 9), math.sin(ang) * dist * 0.6)
		local land = gp + V3(math.cos(ang) * dist, size * 0.3, math.sin(ang) * dist)
		tw(p, 0.22, { Position = peak })
		task.delay(0.22, function()
			if p.Parent then
				tw(p, 0.3, { Position = land }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tw(p, 0.5, { Transparency = 1 }).Completed:Connect(function()
					p:Destroy()
				end)
			end
		end)
		Debris:AddItem(p, 1.2)
	end
end

local function spikes(pos, r, count, color, mat, h, w, neon)
	local gp = groundAt(pos)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local dist = r * rng:NextNumber(0.35, 0.95)
		local base = gp + V3(math.cos(ang) * dist, 0.1, math.sin(ang) * dist)
		local hh = h * rng:NextNumber(0.7, 1.2)
		local sp = part(V3(w, 0.2, w), CF(base) * ANG(0, rng:NextNumber(0, 6), rad(rng:NextNumber(-12, 12))), color, BLOCK, if neon then 0.1 else 0, mat)
		tw(sp, 0.18, { Size = V3(w * 0.6, hh, w * 0.6), Position = base + V3(0, hh / 2, 0) })
		task.delay(0.45, function()
			if sp.Parent then
				tw(sp, 0.4, { Transparency = 1, Position = base + V3(0, hh * 0.2, 0) }).Completed:Connect(function()
					sp:Destroy()
				end)
			end
		end)
		Debris:AddItem(sp, 1.2)
	end
end

local function rays(pos, count, len, color, t, thick)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2
		local dir = V3(math.cos(ang), rng:NextNumber(-0.1, 0.5), math.sin(ang)).Unit
		local ray = part(V3(thick or 0.3, thick or 0.3, len), CFrame.lookAt(pos, pos + dir) * CF(0, 0, -len / 2), color, BLOCK, 0)
		tw(ray, t, { Transparency = 1, Size = V3(0.05, 0.05, len * 1.4), CFrame = CFrame.lookAt(pos, pos + dir) * CF(0, 0, -len * 0.9) })
		Debris:AddItem(ray, t + 0.05)
	end
end

local function afterimage(character, color)
	for _, partName in { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local src = character:FindFirstChild(partName)
		if src and src:IsA("BasePart") then
			local ghost = part(src.Size, src.CFrame, color, nil, 0.45)
			if src.Shape == Enum.PartType.Ball then
				ghost.Shape = BALL
			end
			tw(ghost, 0.3, { Transparency = 1, Size = src.Size * 1.1 })
			Debris:AddItem(ghost, 0.33)
		end
	end
end

local function charRoot(character)
	if typeof(character) == "Instance" and character:IsA("Model") then
		local r = character:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			return r
		end
	end
	return nil
end

local function isLocal(character)
	return character == localPlayer.Character
end

----------------------------------------------------------------
-- Hiệu ứng nổ theo từng nguyên tố (10 alien)
----------------------------------------------------------------
local Bursts = {}

Bursts.Pyrovex = function(pos, r, a)
	local gp = groundAt(pos)
	ball(pos, 2, r * 1.5, a.Accent, 0.45, 0.1)
	ball(pos, 1.5, r * 0.9, a.Glow, 0.3, 0)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Accent, 0.5)
	ring(gp + V3(0, 0.4, 0), 2, r * 1.4, a.Glow, 0.35)
	emit(pos, { Count = 45, Color = a.Accent, Color2 = Color3.fromRGB(255, 60, 20), Size = 3.2, Life = 0.9, Speed = r * 1.2, Texture = TEX.fire, Accel = V3(0, 10, 0) })
	emit(pos, { Count = 25, Color = a.Glow, Size = 0.8, Life = 0.7, Speed = r * 1.6, Texture = TEX.sparkle })
	chunks(pos, r, 8, Color3.fromRGB(46, 32, 30), Enum.Material.Slate, 0.7, 1.5)
	sparks(pos, V3(0, 1, 0), 10, a.Glow, 1.6)
	flash(pos, a.Accent, r * 1.5, 0.35)
end

Bursts.Boulderon = function(pos, r, a)
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, Color3.fromRGB(150, 120, 80), 0.5)
	spikes(pos, r, 11, Color3.fromRGB(122, 108, 92), Enum.Material.Granite, r * 0.45, 2.2, false)
	chunks(pos, r, 12, Color3.fromRGB(122, 108, 92), Enum.Material.Granite, 0.9, 2.2)
	emit(pos, { Count = 40, Color = Color3.fromRGB(190, 165, 120), Color2 = Color3.fromRGB(120, 100, 80), Size = 4, Life = 1.0, Speed = r * 0.9, Texture = TEX.smoke, T0 = 0.3, Light = 0, Accel = V3(0, 3, 0) })
	emit(pos, { Count = 12, Color = a.Glow, Size = 0.7, Life = 0.5, Speed = r, Texture = TEX.sparkle })
	flash(pos, a.Accent, r, 0.25)
end

Bursts.Voltaris = function(pos, r, a)
	local gp = groundAt(pos)
	ball(pos, 2, r * 0.9, a.Accent, 0.25, 0.1)
	ring(gp + V3(0, 0.2, 0), 2, r * 2, a.Glow, 0.4)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local e = pos + V3(math.cos(ang) * r, rng:NextNumber(-1, 3), math.sin(ang) * r)
		bolt(pos, e, a.Accent, 0.4, 6, 1.4, 0.3)
		bolt(pos, e, WHITE, 0.15, 6, 1.0, 0.22)
	end
	sparks(pos, V3(0, 1, 0), 22, a.Accent, 2.0)
	emit(pos, { Count = 30, Color = a.Glow, Color2 = a.Accent, Size = 0.8, Life = 0.5, Speed = r * 1.8, Texture = TEX.sparkle })
	flash(pos, a.Glow, r * 1.4, 0.3)
end

Bursts.Glacius = function(pos, r, a)
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Glow, 0.55)
	spikes(pos, r, 13, a.Accent, Enum.Material.Ice, r * 0.55, 1.6, false)
	local frost = cylFlat(gp + V3(0, 0.1, 0), r * 1.6, 0.1, a.Glow, 0.4)
	tw(frost, 1.4, { Transparency = 1 })
	Debris:AddItem(frost, 1.5)
	emit(pos, { Count = 45, Color = WHITE, Color2 = a.Accent, Size = 0.7, Life = 1.1, Speed = r * 0.9, Texture = TEX.sparkle, Accel = V3(0, -4, 0) })
	emit(pos, { Count = 14, Color = a.Glow, Size = 3, Life = 0.7, Speed = r * 0.6, Texture = TEX.smoke, T0 = 0.5, Light = 0.4 })
	flash(pos, a.Accent, r * 1.2, 0.3)
end

Bursts.Zephyron = function(pos, r, a)
	local gp = groundAt(pos)
	for i = 1, 3 do
		task.delay((i - 1) * 0.08, function()
			ring(gp + V3(0, 0.3 + i * 1.4, 0), 2, r * (1.1 + i * 0.3), a.Glow, 0.45, 0.2)
		end)
	end
	ball(pos, 2, r * 1.2, a.Glow, 0.35, 0.6)
	emit(pos, { Count = 40, Color = WHITE, Color2 = a.Accent, Size = 2.4, Life = 0.8, Speed = r * 1.3, Texture = TEX.smoke, T0 = 0.4, Light = 0.5, Accel = V3(0, 6, 0) })
	emit(pos, { Count = 30, Color = a.Accent, Size = 0.7, Life = 0.7, Speed = r * 1.8, Texture = TEX.sparkle })
	sparks(pos, V3(0, 1, 0), 12, a.Glow, 2.2)
	flash(pos, a.Accent, r, 0.25)
end

Bursts.Toxar = function(pos, r, a)
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Accent, 0.5)
	chunks(pos, r, 11, a.Glow, nil, 0.7, 1.5, true)
	local puddle = cylFlat(gp + V3(0, 0.1, 0), r * 1.4, 0.1, a.Accent, 0.45)
	tw(puddle, 1.3, { Transparency = 1 })
	Debris:AddItem(puddle, 1.4)
	emit(pos, { Count = 40, Color = a.Glow, Color2 = Color3.fromRGB(70, 150, 60), Size = 1.0, Life = 1.0, Speed = r * 0.8, Texture = TEX.sparkle, Accel = V3(0, 5, 0) })
	emit(pos, { Count = 20, Color = Color3.fromRGB(90, 170, 60), Size = 3.5, Life = 0.9, Speed = r * 0.6, Texture = TEX.smoke, T0 = 0.4, Light = 0.3 })
	flash(pos, a.Accent, r, 0.3)
end

Bursts.Gravitor = function(pos, r, a)
	local gp = groundAt(pos)
	for i = 1, 2 do
		local rg = cylFlat(gp + V3(0, 0.2 * i, 0), r * 2.2, 0.3, a.Accent, 0.3)
		tw(rg, 0.3, { Size = V3(0.3, 2, 2), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(rg, 0.35)
	end
	local core = part(V3(2, 2, 2), CF(pos), Color3.fromRGB(10, 5, 20), BALL, 0, Enum.Material.SmoothPlastic)
	tw(core, 0.3, { Size = V3(r * 0.5, r * 0.5, r * 0.5) })
	task.delay(0.3, function()
		tw(core, 0.25, { Size = V3(r * 1.6, r * 1.6, r * 1.6), Transparency = 1 })
		ring(gp + V3(0, 0.3, 0), 3, r * 2.4, a.Accent, 0.5)
		ring(gp + V3(0, 0.6, 0), 2, r * 1.6, a.Glow, 0.4)
		emit(pos, { Count = 50, Color = a.Glow, Color2 = a.Accent, Size = 0.9, Life = 0.8, Speed = r * 1.4, Texture = TEX.sparkle })
		sparks(pos, V3(0, 1, 0), 12, a.Accent, 1.8)
		flash(pos, a.Accent, r * 1.4, 0.3)
	end)
	Debris:AddItem(core, 0.7)
	emit(pos, { Count = 30, Color = a.Accent, Size = 0.7, Life = 0.4, Speed = -r * 1.2, Texture = TEX.sparkle })
end

Bursts.Spectrix = function(pos, r, a)
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Accent, 0.45)
	for _ = 1, 6 do
		local dir = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 0.8), rng:NextNumber(-1, 1)).Unit
		local sl = part(V3(0.18, 0.18, r * 1.7), CFrame.lookAt(pos, pos + dir), a.Glow, BLOCK, 0)
		tw(sl, 0.3, { Transparency = 1, Size = V3(0.04, 0.04, r * 2.2) })
		Debris:AddItem(sl, 0.35)
	end
	emit(pos, { Count = 45, Color = Color3.fromRGB(70, 40, 120), Color2 = Color3.fromRGB(20, 10, 40), Size = 4, Life = 1.0, Speed = r * 0.9, Texture = TEX.smoke, T0 = 0.25, Light = 0.2 })
	emit(pos, { Count = 25, Color = a.Accent, Size = 0.7, Life = 0.6, Speed = r * 1.5, Texture = TEX.sparkle })
	flash(pos, a.Accent, r, 0.3)
end

Bursts.Aquarion = function(pos, r, a)
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Accent, 0.55)
	task.delay(0.1, function()
		ring(gp + V3(0, 0.3, 0), 2, r * 1.6, WHITE, 0.45, 0.2)
	end)
	chunks(pos, r, 14, a.Glow, nil, 0.5, 1.1, true)
	local col = part(V3(r * 0.9, r * 0.6, r * 0.6), CF(gp + V3(0, r * 0.45, 0)) * ANG(0, 0, rad(90)), a.Accent, CYL, 0.35)
	tw(col, 0.5, { Size = V3(r * 1.2, r * 0.9, r * 0.9), Transparency = 1 })
	Debris:AddItem(col, 0.55)
	emit(pos, { Count = 40, Color = a.Glow, Color2 = a.Accent, Size = 0.9, Life = 1.0, Speed = r * 0.9, Texture = TEX.sparkle, Accel = V3(0, -10, 0) })
	flash(pos, a.Accent, r, 0.3)
end

Bursts.Cosmotron = function(pos, r, a)
	local gp = groundAt(pos)
	ball(pos, 2.5, r * 0.8, WHITE, 0.3, 0)
	ring(gp + V3(0, 0.2, 0), 3, r * 2, a.Accent, 0.5)
	ring(gp + V3(0, 0.5, 0), 2, r * 1.5, a.Glow, 0.4)
	rays(pos, 8, r * 1.1, a.Accent, 0.4, 0.5)
	rays(pos + V3(0, 0.1, 0), 8, r * 0.8, a.Glow, 0.35, 0.3)
	emit(pos, { Count = 60, Color = a.Accent, Color2 = a.Glow, Size = 0.7, Life = 0.9, Speed = r * 1.5, Texture = TEX.sparkle })
	sparks(pos, V3(0, 1, 0), 14, a.Accent, 2.2)
	flash(pos, a.Accent, r * 1.6, 0.4)
end

local function burst(alienId, pos, r, a)
	local fn = Bursts[alienId]
	if fn then
		fn(pos, r, a)
	end
end

----------------------------------------------------------------
-- Đòn đánh thường
----------------------------------------------------------------
function OmniVfx.Attack(data)
	local char = data.Character
	local root = charRoot(char)
	if not root then
		return
	end
	local step = data.ComboStep or 1
	local set = data.AnimSet or "Fist"
	local alien = if data.AlienId then OmniConfig.ById[data.AlienId] else nil
	local color = data.Color or WHITE
	local acc = if alien then alien.Accent else color
	local glow = if alien then alien.Glow else color
	local last = data.Finisher == true
	local origin = data.Origin or root.CFrame

	local animName, dur
	if set == "Fist" then
		animName = "M1_" .. step
		dur = ({ 0.24, 0.24, 0.34, 0.45 })[step] or 0.3
	else
		animName = "O" .. set .. "_" .. step
		dur = if last then 0.55 else 0.3
	end
	AnimationController.PlayAction(char, animName, dur)

	if set == "Fist" then
		if step <= 2 then
			local arc = part(V3(2.2, 0.3, 3.2), origin * CF(0, 0.2, -2.5), acc, BALL, 0.25)
			tw(arc, 0.18, { Size = V3(4.2, 0.2, 5.2), Transparency = 1 })
			Debris:AddItem(arc, 0.2)
		elseif not last then
			ring(origin.Position + V3(0, -0.3, 0), 2, 9.5, acc, 0.28)
		end
		if last then
			local fwd = origin * CF(0, 0, -3.5) * ANG(rad(90), 0, 0)
			local c = fwd.Position
			ring(c, 2, 12, acc, 0.34)
			ring(c, 1.5, 8, glow, 0.24)
			sparks((origin * CF(0, 0, -3)).Position, origin.LookVector, 8, glow, 1.2)
			if alien then
				burst(alien.Id, (origin * CF(0, 0, -4)).Position, 6, alien)
			end
		end
	elseif set == "Heavy" then
		local gpos = (origin * CF(0, -2.8, -3.6)).Position
		ring(gpos, 3, if last then 16 else 10, acc, 0.35)
		chunks(gpos, if last then 9 else 5, if last then 8 else 4, Color3.fromRGB(120, 105, 90), Enum.Material.Granite, 0.5, 1.2)
		emit(gpos, { Count = if last then 30 else 14, Color = Color3.fromRGB(190, 165, 120), Size = 3, Life = 0.7, Speed = 8, Texture = TEX.smoke, T0 = 0.35, Light = 0, Accel = V3(0, 3, 0) })
		if last and alien then
			burst(alien.Id, gpos + V3(0, 2, 0), 9, alien)
			localShake(gpos, 0.5)
		end
	elseif set == "Palm" then
		local s = if last then 3.2 else 1.6
		local start = origin * CF(0, 0.4, -2)
		local orb = part(V3(s, s, s), start, glow, BALL, 0.05)
		local fin = start * CF(0, 0, if last then -9 else -5.5)
		tw(orb, if last then 0.25 else 0.17, { Position = fin.Position, Size = V3(s * 1.6, s * 1.6, s * 1.6), Transparency = 1 })
		Debris:AddItem(orb, 0.3)
		local halo = part(V3(s * 1.5, s * 1.5, s * 1.5), start, acc, BALL, 0.5)
		tw(halo, 0.2, { Position = fin.Position, Size = V3(s * 2.4, s * 2.4, s * 2.4), Transparency = 1 })
		Debris:AddItem(halo, 0.25)
		sparks(start.Position, origin.LookVector, if last then 12 else 5, acc, 1.2)
		if last and alien then
			task.delay(0.1, function()
				burst(alien.Id, fin.Position, 7, alien)
			end)
		end
	elseif set == "Fluid" then
		local side = if step % 2 == 1 then 1 else -1
		local base = origin * CF(0, 0.3, -2.4)
		local slash = part(V3(0.18, 0.45, if last then 7 else 5), base * ANG(0, 0, side * rad(40)), glow, BLOCK, 0)
		tw(slash, 0.2, { CFrame = base * ANG(0, 0, -side * rad(40)), Transparency = 1, Size = V3(0.05, 0.1, if last then 9 else 6.5) })
		Debris:AddItem(slash, 0.25)
		local slash2 = part(V3(0.3, 0.7, 4), base * ANG(0, 0, side * rad(40)), acc, BLOCK, 0.4)
		tw(slash2, 0.22, { CFrame = base * ANG(0, 0, -side * rad(40)), Transparency = 1 })
		Debris:AddItem(slash2, 0.25)
		sparks(base.Position, origin.LookVector, 5, acc, 1.3)
		if last then
			afterimage(char, acc)
			if alien then
				burst(alien.Id, (origin * CF(0, 0, -4)).Position, 6, alien)
			end
		end
	end

	if isLocal(char) then
		CameraController.TriggerSkillCamera("M1_" .. math.min(step, 4))
	end
end

----------------------------------------------------------------
-- Projectile (mục tiêu di chuyển)
----------------------------------------------------------------
local projectiles = {}

local function killProjectile(id)
	local pr = projectiles[id]
	if not pr then
		return
	end
	projectiles[id] = nil
	if pr.Conn then
		pr.Conn:Disconnect()
	end
	for _, p in pr.Parts do
		if p.Part and p.Part.Parent then
			p.Part:Destroy()
		end
	end
end

function OmniVfx.Projectile(data)
	local alien = OmniConfig.ById[data.AlienId]
	if not alien then
		return
	end
	local origin, dir = data.Origin, data.Dir
	local shape = data.Shape or "Ball"
	local size = data.Size or 2
	local parts = {} -- { Part, Offset }
	local spin = 0
	local main

	local function add(p, off)
		table.insert(parts, { Part = p, Offset = off or CF() })
		return p
	end
	local function trail(p, tex, c1, c2, rate, sz)
		local em = Instance.new("ParticleEmitter")
		em.Texture = tex
		em.Color = ColorSequence.new(c1, c2 or c1)
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, sz or 1), NumberSequenceKeypoint.new(1, 0) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		em.Lifetime = NumberRange.new(0.35, 0.55)
		em.Speed = NumberRange.new(1, 3)
		em.SpreadAngle = Vector2.new(180, 180)
		em.LightEmission = 0.8
		em.Rate = rate or 50
		em.Parent = p
	end

	local cf0 = CFrame.lookAt(origin, origin + dir)
	if shape == "Rock" then
		main = add(part(V3(size, size * 0.85, size), cf0, Color3.fromRGB(122, 108, 92), BLOCK, 0, Enum.Material.Granite))
		add(part(V3(size * 0.5, size * 0.5, size * 0.5), cf0, alien.Accent, BLOCK, 0.1), CF(0.3, 0.3, 0.2))
		trail(main, TEX.smoke, Color3.fromRGB(180, 155, 110), Color3.fromRGB(100, 85, 70), 30, 2.4)
		spin = 6
	elseif shape == "Shard" then
		main = add(part(V3(size * 0.3, size * 0.3, size * 2.4), cf0, alien.Glow, BLOCK, 0.05))
		add(part(V3(size * 0.7, size * 0.7, size * 3), cf0, alien.Accent, BLOCK, 0.6))
		trail(main, TEX.sparkle, alien.Accent, alien.Glow, 40, 0.6)
	elseif shape == "Disc" then
		main = add(part(V3(0.3, size, size), cf0 * ANG(0, 0, rad(90)), WHITE, CYL, 0.1))
		add(part(V3(0.5, size * 1.5, size * 1.5), cf0 * ANG(0, 0, rad(90)), alien.Accent, CYL, 0.6))
		trail(main, TEX.smoke, WHITE, alien.Accent, 30, 2)
		spin = 14
	elseif shape == "Void" then
		main = add(part(V3(size, size, size), cf0, Color3.fromRGB(12, 6, 24), BALL, 0, Enum.Material.SmoothPlastic))
		add(part(V3(size * 1.6, size * 1.6, size * 1.6), cf0, alien.Accent, BALL, 0.65))
		add(part(V3(0.2, size * 2.6, size * 2.6), cf0 * ANG(0, 0, rad(90)), alien.Glow, CYL, 0.5))
		trail(main, TEX.sparkle, alien.Glow, alien.Accent, 60, 0.8)
		spin = 5
	elseif shape == "Clone" then
		main = add(part(V3(1.3, 2.4, 0.7), cf0, alien.Accent, BLOCK, 0.35))
		add(part(V3(1.0, 1.0, 1.0), cf0, alien.Accent, BALL, 0.35), CF(0, 1.7, 0))
		add(part(V3(0.5, 1.8, 0.5), cf0, alien.Glow, BLOCK, 0.4), CF(-0.95, 0, 0))
		add(part(V3(0.5, 1.8, 0.5), cf0, alien.Glow, BLOCK, 0.4), CF(0.95, 0, 0))
		local hl = Instance.new("Highlight")
		hl.FillColor = alien.Accent
		hl.FillTransparency = 0.5
		hl.OutlineColor = alien.Glow
		hl.Adornee = main
		hl.Parent = main
		trail(main, TEX.smoke, Color3.fromRGB(70, 40, 120), Color3.fromRGB(20, 10, 40), 30, 2)
	elseif shape == "Wave" then
		local isRock = alien.Id == "Boulderon"
		main = add(part(V3(0.2, 0.2, 0.2), cf0, WHITE, BLOCK, 1))
		for k = -2, 2 do
			local h = size * 0.5 - math.abs(k) * 0.12
			local p = part(V3(size * 0.38, h, size * 0.3), cf0, if isRock then Color3.fromRGB(122, 108, 92) else alien.Accent, BLOCK, if isRock then 0 else 0.25, if isRock then Enum.Material.Granite else Enum.Material.Neon)
			add(p, CF(k * size * 0.42, h / 2 - 0.4, math.abs(k) * size * 0.16))
		end
		add(part(V3(size * 2.2, size * 0.15, size * 0.6), cf0, alien.Glow, BLOCK, 0.6), CF(0, -1.0, 0.6))
		trail(main, if isRock then TEX.smoke else TEX.sparkle, if isRock then Color3.fromRGB(190, 160, 110) else alien.Glow, alien.Accent, 70, size * 0.5)
	else
		main = add(part(V3(size, size, size), cf0, alien.Glow, BALL, 0))
		add(part(V3(size * 1.7, size * 1.7, size * 1.7), cf0, alien.Accent, BALL, 0.55))
		trail(main, if alien.Id == "Pyrovex" then TEX.fire else TEX.sparkle, alien.Accent, alien.Glow, 60, size * 0.7)
		local l = Instance.new("PointLight")
		l.Color = alien.Accent
		l.Range = 12
		l.Brightness = 2
		l.Parent = main
	end

	local pr = { Parts = parts }
	projectiles[data.Id] = pr
	local t0 = os.clock()
	local speed, range = data.Speed, data.Range
	pr.Conn = RunService.Heartbeat:Connect(function()
		local el = os.clock() - t0
		local traveled = speed * el
		if traveled > range + 6 or el > 6 then
			killProjectile(data.Id)
			return
		end
		local pos = origin + dir * traveled
		local base = CFrame.lookAt(pos, pos + dir)
		if spin ~= 0 then
			if shape == "Disc" then
				base = CF(pos) * ANG(0, el * spin, 0) * ANG(0, 0, 0)
			else
				base = base * ANG(el * spin, el * spin * 0.7, 0)
			end
		end
		for _, p in parts do
			if p.Part.Parent then
				local cf = base * p.Offset
				if shape == "Disc" and (p.Part.Shape == CYL) then
					cf = base * p.Offset * ANG(0, 0, rad(90))
				elseif (shape == "Void") and p.Part.Shape == CYL then
					cf = CF(pos) * ANG(0, el * 4, 0) * ANG(0, 0, rad(90))
				end
				p.Part.CFrame = cf
			end
		end
	end)
end

function OmniVfx.Impact(data)
	if data.Id then
		killProjectile(data.Id)
	end
	local alien = OmniConfig.ById[data.AlienId]
	local pos = data.Position
	if not alien or typeof(pos) ~= "Vector3" then
		return
	end
	if data.Exploded then
		local r = math.max(data.Radius or 6, 4)
		burst(alien.Id, pos, r, alien)
		if data.Kind == "Blast" then
			ring(groundAt(pos) + V3(0, 0.3, 0), 2, r * 2.2, alien.Glow, 0.5)
			pillar(groundAt(pos), 22, r * 0.25, alien.Glow, 0.4)
		end
		localShake(pos, math.clamp(r / 22, 0.25, 0.8))
	else
		sparks(pos, V3(0, 1, 0), 5, alien.Accent, 1)
		ball(pos, 0.8, 2.5, alien.Glow, 0.2, 0.2)
	end
end

----------------------------------------------------------------
-- Vùng tồn tại (zone)
----------------------------------------------------------------
local ZoneStyle = {
	Pyrovex = { Tex = "fire", Rate = 1.0, Accel = V3(0, 6, 0), Size = 3 },
	Boulderon = { Tex = "smoke", Rate = 0.4, Accel = V3(0, 2, 0), Size = 3 },
	Voltaris = { Tex = "sparkle", Rate = 1.2, Accel = V3(0, 0, 0), Size = 0.7, Bolts = true },
	Glacius = { Tex = "sparkle", Rate = 1.2, Accel = V3(0, -3, 0), Size = 0.8 },
	Zephyron = { Tex = "smoke", Rate = 0.5, Accel = V3(0, 4, 0), Size = 3 },
	Toxar = { Tex = "sparkle", Rate = 1.0, Accel = V3(0, 5, 0), Size = 1.0 },
	Gravitor = { Tex = "sparkle", Rate = 1.0, Accel = V3(0, 0, 0), Size = 0.8, Orbit = "in" },
	Spectrix = { Tex = "smoke", Rate = 0.6, Accel = V3(0, 2, 0), Size = 3 },
	Aquarion = { Tex = "sparkle", Rate = 1.0, Accel = V3(0, 5, 0), Size = 0.9, Orbit = "out" },
	Cosmotron = { Tex = "sparkle", Rate = 1.0, Accel = V3(0, 3, 0), Size = 0.7 },
}

function OmniVfx.Zone(data)
	local alien = OmniConfig.ById[data.AlienId]
	local pos = data.Position
	if not alien or typeof(pos) ~= "Vector3" then
		return
	end
	local r, duration = data.Radius, data.Duration
	local style = ZoneStyle[alien.Id] or ZoneStyle.Pyrovex
	local gp = groundAt(pos)

	local edge = cylFlat(gp + V3(0, 0.1, 0), r * 2, 0.1, alien.Glow, 0.35)
	local disc = cylFlat(gp + V3(0, 0.16, 0), r * 1.86, 0.1, alien.Accent, 0.6)
	local inner = cylFlat(gp + V3(0, 0.2, 0), r * 1.1, 0.1, alien.Glow, 0.75)

	local holder = part(V3(r * 1.6, 0.4, r * 1.6), CF(gp + V3(0, 0.5, 0)), WHITE, BLOCK, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = TEX[style.Tex]
	em.Color = ColorSequence.new(alien.Accent, alien.Glow)
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, style.Size), NumberSequenceKeypoint.new(1, 0) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(0.8, 1.3)
	em.Speed = NumberRange.new(1, 4)
	em.SpreadAngle = Vector2.new(15, 15)
	em.Acceleration = style.Accel
	em.LightEmission = 0.7
	em.Rate = math.clamp(r * 3 * style.Rate, 10, 90)
	em.Parent = holder

	local light = Instance.new("PointLight")
	light.Color = alien.Accent
	light.Range = math.clamp(r * 1.3, 10, 40)
	light.Brightness = 1.5
	light.Parent = holder

	-- quỹ đạo xoáy
	local orbiters = {}
	if style.Orbit then
		for i = 1, 14 do
			local o = part(V3(0.5, 0.5, 0.5), CF(gp), alien.Glow, BALL, 0.2)
			table.insert(orbiters, { Part = o, Phase = i / 14, Ang = rng:NextNumber(0, math.pi * 2), Y = rng:NextNumber(0.4, 3) })
		end
	end

	local t0 = os.clock()
	local nextBolt = 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local el = os.clock() - t0
		if el >= duration or not holder.Parent then
			conn:Disconnect()
			return
		end
		for _, o in orbiters do
			local f = (el * 0.7 + o.Phase) % 1
			local rr = if style.Orbit == "in" then r * (1 - f) else r * f
			local a = o.Ang + el * (if style.Orbit == "in" then 4 else 3)
			o.Part.Position = gp + V3(math.cos(a) * rr, o.Y, math.sin(a) * rr)
			o.Part.Transparency = 0.1 + 0.8 * (if style.Orbit == "in" then (1 - f) * 0 + f * 0.2 else f)
		end
		light.Brightness = 1.4 + math.sin(el * 9) * 0.5
		if style.Bolts and el >= nextBolt then
			nextBolt = el + 0.35
			local ang = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(0, r * 0.9)
			local tgt = gp + V3(math.cos(ang) * d, 0.3, math.sin(ang) * d)
			bolt(tgt + V3(0, 14, 0), tgt, alien.Accent, 0.4, 6, 1.4, 0.25)
			sparks(tgt, V3(0, 1, 0), 4, alien.Glow, 1)
		end
	end)

	task.delay(math.max(0, duration - 0.4), function()
		em.Rate = 0
		for _, p in { edge, disc, inner } do
			tw(p, 0.4, { Transparency = 1 })
		end
		for _, o in orbiters do
			tw(o.Part, 0.4, { Transparency = 1 })
		end
	end)
	for _, p in { edge, disc, inner, holder } do
		Debris:AddItem(p, duration + 0.6)
	end
	for _, o in orbiters do
		Debris:AddItem(o.Part, duration + 0.6)
	end
end

----------------------------------------------------------------
-- Chuỗi sét
----------------------------------------------------------------
function OmniVfx.Chain(data)
	local alien = OmniConfig.ById[data.AlienId]
	local pts = data.Points
	if not alien or type(pts) ~= "table" or #pts < 2 then
		return
	end
	ball(pts[1], 1, 3.5, alien.Glow, 0.2, 0.1)
	for i = 1, #pts - 1 do
		task.delay((i - 1) * 0.07, function()
			bolt(pts[i], pts[i + 1], alien.Accent, 0.55, 7, 1.6, 0.3)
			bolt(pts[i], pts[i + 1], WHITE, 0.2, 7, 1.0, 0.25)
			ball(pts[i + 1], 1.2, 4.5, alien.Glow, 0.25, 0.1)
			sparks(pts[i + 1], V3(0, 1, 0), 7, alien.Accent, 1.5)
			flash(pts[i + 1], alien.Glow, 12, 0.25)
		end)
	end
end

----------------------------------------------------------------
-- Giáng sét / thiên thạch
----------------------------------------------------------------
function OmniVfx.Strike(data)
	local alien = OmniConfig.ById[data.AlienId]
	local pos = data.Position
	if not alien or typeof(pos) ~= "Vector3" then
		return
	end
	local r, delay = data.Radius or 5, data.Delay or 0.35
	local gp = groundAt(pos)

	local tele = cylFlat(gp + V3(0, 0.15, 0), r * 0.4, 0.1, alien.Glow, 0.55)
	tw(tele, delay, { Size = V3(0.1, r * 2, r * 2), Transparency = 0.3 }, Enum.EasingStyle.Linear)
	local edge = cylFlat(gp + V3(0, 0.12, 0), r * 2.1, 0.08, alien.Accent, 0.5)
	Debris:AddItem(tele, delay + 0.2)
	Debris:AddItem(edge, delay + 0.2)
	tw(tele, 0.2, { Transparency = 1 })

	if alien.Id == "Cosmotron" then
		local off = V3(rng:NextNumber(-14, 14), 0, rng:NextNumber(-14, 14))
		local startPos = gp + V3(0, 55, 0) + off
		local met = part(V3(3.6, 3.6, 3.6), CF(startPos), alien.Glow, BALL, 0)
		local halo = part(V3(6, 6, 6), CF(startPos), alien.Accent, BALL, 0.55)
		local em = Instance.new("ParticleEmitter")
		em.Texture = TEX.fire
		em.Color = ColorSequence.new(alien.Accent, Color3.fromRGB(255, 120, 40))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 0) })
		em.Lifetime = NumberRange.new(0.5)
		em.Rate = 80
		em.Speed = NumberRange.new(0, 2)
		em.LightEmission = 1
		em.Parent = met
		tw(met, delay, { Position = gp + V3(0, 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(halo, delay, { Position = gp + V3(0, 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(met, delay + 0.05)
		Debris:AddItem(halo, delay + 0.05)
		task.delay(delay, function()
			burst(alien.Id, gp + V3(0, 2, 0), r * 1.5, alien)
			localShake(gp, 0.35)
		end)
	else
		task.delay(delay, function()
			local top = gp + V3(rng:NextNumber(-3, 3), 70, rng:NextNumber(-3, 3))
			bolt(top, gp + V3(0, 0.3, 0), alien.Accent, 1.4, 10, 3, 0.3)
			bolt(top, gp + V3(0, 0.3, 0), WHITE, 0.5, 10, 2, 0.22)
			burst(alien.Id, gp + V3(0, 2, 0), r, alien)
			localShake(gp, 0.3)
		end)
	end
end

----------------------------------------------------------------
-- Dịch chuyển
----------------------------------------------------------------
function OmniVfx.Blink(data)
	local alien = OmniConfig.ById[data.AlienId]
	local char = data.Character
	local from, to = data.From, data.To
	if not alien or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	if typeof(char) == "Instance" and char.Parent then
		afterimage(char, alien.Accent)
		AnimationController.PlayAction(char, if data.Rush then "Dash" else "O_Cast", 0.3)
	end
	local d = (to - from).Magnitude
	if d > 0.5 then
		local line = part(V3(0.7, 0.7, d), CFrame.lookAt(from, to) * CF(0, 0, -d / 2), alien.Glow, BLOCK, 0.1)
		tw(line, 0.3, { Transparency = 1, Size = V3(0.1, 0.1, d) })
		Debris:AddItem(line, 0.33)
		local line2 = part(V3(1.6, 1.6, d), CFrame.lookAt(from, to) * CF(0, 0, -d / 2), alien.Accent, BLOCK, 0.6)
		tw(line2, 0.35, { Transparency = 1 })
		Debris:AddItem(line2, 0.4)
	end
	ring(from - V3(0, 2.7, 0), 2, 8, alien.Accent, 0.3)
	emit(from, { Count = 18, Color = alien.Accent, Color2 = alien.Glow, Size = 0.8, Life = 0.5, Speed = 12, Texture = TEX.sparkle })
	task.delay(0.1, function()
		ring(to - V3(0, 2.7, 0), 2, 9, alien.Glow, 0.35)
		emit(to, { Count = 20, Color = alien.Accent, Color2 = alien.Glow, Size = 0.9, Life = 0.5, Speed = 14, Texture = TEX.sparkle })
		sparks(to, V3(0, 1, 0), 8, alien.Glow, 1.4)
	end)
end

----------------------------------------------------------------
-- Lướt (Dash thường của Omni)
----------------------------------------------------------------
function OmniVfx.Dash(data)
	local char = data.Character
	local root = charRoot(char)
	local alien = if data.AlienId then OmniConfig.ById[data.AlienId] else nil
	local c1 = if alien then alien.Accent else OmniConfig.Human.Accent
	local c2 = if alien then alien.Glow else OmniConfig.Human.Glow
	if root then
		AnimationController.PlayAction(char, "Dash", 0.24)
		afterimage(char, c1)
		task.delay(0.09, function()
			if char.Parent then
				afterimage(char, c1)
			end
		end)
		if isLocal(char) then
			CameraController.TriggerSkillCamera("Dash")
		end
	end
	local origin, dir = data.Origin, data.Direction
	if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
		ring(origin - V3(0, 2.7, 0), 2, 8, c1, 0.28)
		emit(origin, { Count = 14, Color = c1, Color2 = c2, Size = 0.8, Life = 0.4, Speed = 10, Texture = TEX.sparkle })
		local streak = part(V3(0.5, 0.5, 9), CFrame.lookAt(origin, origin + dir) * CF(0, 0, 4.5), c2, BLOCK, 0.2)
		tw(streak, 0.25, { Transparency = 1, Size = V3(0.1, 0.1, 12) })
		Debris:AddItem(streak, 0.28)
	end
end

----------------------------------------------------------------
-- Dập đất
----------------------------------------------------------------
function OmniVfx.Slam(data)
	local alien = OmniConfig.ById[data.AlienId]
	local pos = data.Position
	if not alien or typeof(pos) ~= "Vector3" then
		return
	end
	local r = data.Radius or 12
	local gp = groundAt(pos)
	for k = 1, data.Rings or 2 do
		task.delay((k - 1) * 0.12, function()
			ring(gp + V3(0, 0.2 + k * 0.1, 0), 3, r * (2 - (k - 1) * 0.35), if k % 2 == 1 then alien.Accent else alien.Glow, 0.5)
		end)
	end
	burst(alien.Id, pos, r * 0.8, alien)
	pillar(gp, 26, r * 0.2, alien.Glow, 0.45)
	localShake(pos, 0.9)
	local c = localPlayer.Character
	local cr = c and c:FindFirstChild("HumanoidRootPart")
	if cr and (cr.Position - pos).Magnitude < r + 10 then
		CameraController.TriggerSkillCamera("O_Impact")
	end
end

----------------------------------------------------------------
-- Buff
----------------------------------------------------------------
function OmniVfx.Buff(data)
	local char = data.Character
	local root = charRoot(char)
	local alien = OmniConfig.ById[data.AlienId]
	if not root or not alien then
		return
	end
	local duration = data.Duration or 6
	local gp = groundAt(root.Position)
	ring(gp + V3(0, 0.2, 0), 2, 18, alien.Accent, 0.55)
	ring(gp + V3(0, 0.5, 0), 1, 11, alien.Glow, 0.4)
	pillar(gp, 14, 3.5, alien.Glow, 0.5)
	emit(root.Position, { Count = 45, Color = alien.Accent, Color2 = alien.Glow, Size = 0.9, Life = 0.9, Speed = 14, Texture = TEX.sparkle })
	sparks(root.Position, V3(0, 1, 0), 12, alien.Glow, 1.8)
	flash(root.Position, alien.Accent, 16, 0.4)

	if not data.Invis then
		local old = char:FindFirstChild("OmniBuffHL")
		if old then
			old:Destroy()
		end
		local hl = Instance.new("Highlight")
		hl.Name = "OmniBuffHL"
		hl.FillColor = alien.Accent
		hl.FillTransparency = 0.72
		hl.OutlineColor = alien.Glow
		hl.OutlineTransparency = 0.25
		hl.Parent = char
		TweenService:Create(hl, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { FillTransparency = 0.42 }):Play()
		Debris:AddItem(hl, duration)
	end
	local em = Instance.new("ParticleEmitter")
	em.Name = "OmniBuffAura"
	em.Texture = TEX.sparkle
	em.Color = ColorSequence.new(alien.Accent, alien.Glow)
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(0.7, 1.0)
	em.Speed = NumberRange.new(3, 7)
	em.SpreadAngle = Vector2.new(35, 35)
	em.Rate = 45
	em.LightEmission = 0.9
	em.Parent = root
	Debris:AddItem(em, duration)

	if isLocal(char) then
		CameraController.PulseFov(6, 0.4)
	end
end

----------------------------------------------------------------
-- Trạng thái trên mục tiêu
----------------------------------------------------------------
local STATUS = {
	Burn = { Color = Color3.fromRGB(255, 130, 40), Tex = TEX.fire, Up = 6 },
	Poison = { Color = Color3.fromRGB(150, 235, 70), Tex = TEX.sparkle, Up = 3 },
	Shock = { Color = Color3.fromRGB(255, 240, 90), Tex = TEX.sparkle, Up = 0 },
	Freeze = { Color = Color3.fromRGB(130, 220, 255), Tex = TEX.sparkle, Up = -2 },
	Slow = { Color = Color3.fromRGB(150, 210, 255), Tex = TEX.smoke, Up = 1 },
}

-- Vòng sáng bám chân mục tiêu bị làm chậm/đóng băng (gia hạn thay vì tạo mới khi bị áp lại)
local slowRings = setmetatable({}, { __mode = "k" })

local function slowGroundFx(target, root, st, duration)
	local untilT = os.clock() + duration
	local rec = slowRings[target]
	if rec and rec.Disc.Parent then
		rec.Until = untilT
		return
	end
	local base = root.Position - V3(0, 2.9, 0)
	local disc = cylFlat(base, 5.4, 0.12, st.Color, 0.55)
	local edge = cylFlat(base, 6.4, 0.08, WHITE, 0.4)
	rec = { Disc = disc, Edge = edge, Until = untilT }
	slowRings[target] = rec
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now >= rec.Until or not root.Parent or not target.Parent then
			conn:Disconnect()
			slowRings[target] = nil
			disc:Destroy()
			edge:Destroy()
			return
		end
		local c = CF(root.Position - V3(0, 2.9, 0)) * ANG(0, 0, rad(90))
		disc.CFrame = c
		edge.CFrame = c
		disc.Transparency = 0.55 + 0.12 * math.sin(now * 6)
		edge.Transparency = 0.4 + 0.15 * math.sin(now * 6 + 1)
	end)
end

function OmniVfx.Status(data)
	local target = data.Target
	if typeof(target) ~= "Instance" or not target.Parent then
		return
	end
	local st = STATUS[data.Status] or STATUS.Slow
	local name = "OmniStatus_" .. tostring(data.Status)
	local old = target:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local duration = data.Duration or 2
	local hl = Instance.new("Highlight")
	hl.Name = name
	hl.FillColor = st.Color
	hl.FillTransparency = 0.7
	hl.OutlineColor = st.Color
	hl.OutlineTransparency = 0.5
	hl.Parent = target
	Debris:AddItem(hl, duration)
	local root = target:FindFirstChild("HumanoidRootPart")
	if root and (data.Status == "Slow" or data.Status == "Freeze") then
		slowGroundFx(target, root, st, duration)
	end
	if root then
		local em = Instance.new("ParticleEmitter")
		em.Name = name
		em.Texture = st.Tex
		em.Color = ColorSequence.new(st.Color, data.Color or st.Color)
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		em.Lifetime = NumberRange.new(0.6, 0.9)
		em.Speed = NumberRange.new(1, 3)
		em.SpreadAngle = Vector2.new(60, 60)
		em.Acceleration = V3(0, st.Up, 0)
		em.Rate = 14
		em.LightEmission = 0.7
		em.Parent = root
		Debris:AddItem(em, duration)
	end
end

----------------------------------------------------------------
-- Biến hình
----------------------------------------------------------------
function OmniVfx.Transform(data)
	local char = data.Character
	local root = charRoot(char)
	local pos = data.Position or (root and root.Position)
	if not pos then
		return
	end
	local alien = if data.AlienId then OmniConfig.ById[data.AlienId] else nil
	local c = data.Color or OmniConfig.Human.Accent
	local glow = if alien then alien.Glow else OmniConfig.Human.Glow
	local gp = groundAt(pos)

	if root then
		AnimationController.PlayAction(char, "O_Transform", 0.75)
		local hl = Instance.new("Highlight")
		hl.FillColor = WHITE
		hl.FillTransparency = 0
		hl.OutlineColor = c
		hl.OutlineTransparency = 0
		hl.Parent = char
		tw(hl, 0.6, { FillTransparency = 1, OutlineTransparency = 1 })
		Debris:AddItem(hl, 0.7)
	end

	if data.Revert then
		-- thu nƒÉng lượng về đồng hồ
		for i = 1, 3 do
			local rg = cylFlat(gp + V3(0, 0.2 * i, 0), 16, 0.3, c, 0.3)
			task.delay((i - 1) * 0.08, function()
				tw(rg, 0.4, { Size = V3(0.3, 2, 2), Transparency = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			Debris:AddItem(rg, 0.6)
		end
		emit(pos, { Count = 40, Color = c, Color2 = WHITE, Size = 0.8, Life = 0.6, Speed = -14, Texture = TEX.sparkle })
		emit(pos, { Count = 20, Color = glow, Size = 2.5, Life = 0.7, Speed = 6, Texture = TEX.smoke, T0 = 0.5 })
		flash(pos, c, 14, 0.4)
	else
		local col = part(V3(60, 4.5, 4.5), CF(gp + V3(0, 30, 0)) * ANG(0, 0, rad(90)), c, CYL, 0.2)
		tw(col, 0.6, { Size = V3(60, 0.4, 0.4), Transparency = 1 })
		Debris:AddItem(col, 0.65)
		for i = 1, 4 do
			task.delay((i - 1) * 0.07, function()
				ring(gp + V3(0, i * 1.6, 0), 2, 12, if i % 2 == 0 then glow else c, 0.4, 0.25)
			end)
		end
		ring(gp + V3(0, 0.2, 0), 3, 28, glow, 0.65)
		ring(gp + V3(0, 0.4, 0), 2, 18, c, 0.5)
		emit(pos, { Count = 90, Color = c, Color2 = WHITE, Size = 1.2, Life = 0.9, Speed = 26, Texture = TEX.sparkle })
		emit(pos, { Count = 25, Color = glow, Size = 4, Life = 0.9, Speed = 10, Texture = TEX.smoke, T0 = 0.4, Light = 0.5 })
		sparks(pos, V3(0, 1, 0), 20, glow, 2.2)
		flash(pos, c, 24, 0.6)
		if alien then
			task.delay(0.25, function()
				burst(alien.Id, pos, 8, alien)
			end)
		end
	end

	if isLocal(char) then
		CameraController.TriggerSkillCamera("O_Transform")
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Brightness = 0.35
		cc.Contrast = 0.2
		cc.Parent = Lighting
		tw(cc, 0.45, { Brightness = 0, Contrast = 0 })
		Debris:AddItem(cc, 0.5)
	end
	localShake(pos, 0.5)
end

----------------------------------------------------------------
-- Chiêu thức: hoạt ảnh + hiệu ứng khởi đầu theo loại
----------------------------------------------------------------
local CONE_TEX = { Pyrovex = "fire", Toxar = "smoke", Glacius = "smoke", Gravitor = "sparkle" }

local function coneStream(char, alien, P)
	local root = charRoot(char)
	if not root then
		return
	end
	local holder = part(V3(1, 1, 1), root.CFrame, WHITE, BLOCK, 1)
	local range = P.Range or 18
	local function makeEm(tex, c1, c2, size, rate, tr0)
		local em = Instance.new("ParticleEmitter")
		em.Texture = tex
		em.Color = ColorSequence.new(c1, c2)
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, tr0), NumberSequenceKeypoint.new(1, 1) })
		em.Lifetime = NumberRange.new(0.4, 0.55)
		em.Speed = NumberRange.new(range * 1.7, range * 2.1)
		em.SpreadAngle = Vector2.new(P.HalfAngle or 30, P.HalfAngle or 30)
		em.EmissionDirection = Enum.NormalId.Front
		em.LightEmission = 1
		em.Rotation = NumberRange.new(0, 360)
		em.RotSpeed = NumberRange.new(-120, 120)
		em.Rate = 0
		em.Parent = holder
		return em
	end
	local aura = alien.Aura or {}
	local e1 = makeEm(TEX[CONE_TEX[alien.Id] or aura.Texture or "sparkle"] or TEX.sparkle, aura.Color or alien.Accent, aura.Color2 or alien.Glow, 4.5, 0, 0.15)
	local e2 = makeEm(TEX.sparkle, alien.Glow, alien.Accent, 1.2, 0, 0)
	local light = Instance.new("PointLight")
	light.Color = alien.Accent
	light.Range = 22
	light.Brightness = 2
	light.Parent = holder

	local duration = (P.Duration or 1) + 0.05
	task.delay(P.Windup or 0.1, function()
		local t0 = os.clock()
		e1.Rate = 200
		e2.Rate = 90
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local r = charRoot(char)
			local el = os.clock() - t0
			if not r or el > duration then
				e1.Rate = 0
				e2.Rate = 0
				conn:Disconnect()
				Debris:AddItem(holder, 1.2)
				return
			end
			holder.CFrame = r.CFrame * CF(0, 0.5, -2.2)
			light.Brightness = 1.8 + math.sin(el * 30) * 0.8
		end)
	end)
	Debris:AddItem(holder, duration + 2)
end

local function conePulse(char, alien, P, origin)
	task.delay(P.Windup or 0.2, function()
		for k = 1, 3 do
			task.delay((k - 1) * 0.06, function()
				local cf = origin * CF(0, 0.2, -(2 + k * 3))
				local wave = part(V3(0.3, 3 + k, 3 + k), cf * ANG(0, rad(90), 0), alien.Accent, CYL, 0.25)
				tw(wave, 0.35, { Size = V3(0.3, (P.Range or 16) * 0.9, (P.Range or 16) * 0.9), Position = (origin * CF(0, 0.2, -(8 + k * 4))).Position, Transparency = 1 })
				Debris:AddItem(wave, 0.4)
			end)
		end
		emit((origin * CF(0, 0.5, -4)).Position, { Count = 40, Color = alien.Accent, Color2 = alien.Glow, Size = 1, Life = 0.5, Speed = (P.Range or 16) * 2.4, Texture = TEX.sparkle, Spread = 50, Dir = Enum.NormalId.Front })
		localShake(origin.Position, 0.35)
	end)
end

function OmniVfx.Skill(data)
	local char = data.Character
	local root = charRoot(char)
	local alien = OmniConfig.ById[data.AlienId]
	if not root or not alien then
		return
	end
	local P = data.P or {}
	local kind = data.Kind
	local origin = data.Origin or root.CFrame
	local local_ = isLocal(char)

	local function cam(name)
		if local_ then
			CameraController.TriggerSkillCamera(name)
		end
	end

	local function muzzle()
		local mp = (origin * CF(0, 0.5, -2.4)).Position
		ball(mp, 1.2, 4, alien.Glow, 0.2, 0.1)
		ring(mp, 1, 5, alien.Accent, 0.22)
		sparks(mp, origin.LookVector, 6, alien.Accent, 1.3)
	end

	if kind == "Projectile" or kind == "Chain" or kind == "Blink" then
		AnimationController.PlayAction(char, "O_Cast", 0.45)
		muzzle()
		cam("O_Cast")
	elseif kind == "Cone" then
		if (P.Ticks or 1) <= 2 then
			AnimationController.PlayAction(char, "O_Cast", 0.5)
			conePulse(char, alien, P, origin)
			cam("O_Cast")
		else
			AnimationController.PlayAction(char, "O_Channel", (P.Duration or 1) + (P.Windup or 0.1))
			coneStream(char, alien, P)
			cam("O_Channel")
		end
	elseif kind == "Nova" then
		local delay = P.Delay or 0.25
		AnimationController.PlayAction(char, "O_Nova", delay + 0.45)
		local gp = groundAt(root.Position)
		local core = part(V3(5, 5, 5), CF(root.Position), alien.Glow, BALL, 0.1)
		tw(core, delay, { Size = V3(1, 1, 1), Transparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(core, delay + 0.05)
		for i = 1, 3 do
			local rg = cylFlat(gp + V3(0, 0.2 * i, 0), (P.Radius or 16) * 1.3, 0.2, alien.Accent, 0.4)
			tw(rg, delay, { Size = V3(0.2, 3, 3), Transparency = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(rg, delay + 0.05)
		end
		emit(root.Position, { Count = 30, Color = alien.Accent, Color2 = alien.Glow, Size = 0.8, Life = delay, Speed = -(P.Radius or 16) * 1.2 / math.max(delay, 0.2), Texture = TEX.sparkle })
		cam("O_Nova")
		task.delay(delay, function()
			local r = charRoot(char)
			local c = if r then r.Position else root.Position
			local rr = P.Radius or 16
			burst(alien.Id, c, rr * 0.8, alien)
			local g2 = groundAt(c)
			ring(g2 + V3(0, 0.3, 0), 3, rr * 2, alien.Glow, 0.55)
			ring(g2 + V3(0, 0.6, 0), 2, rr * 1.4, alien.Accent, 0.4)
			pillar(g2, 30, rr * 0.18, alien.Glow, 0.5)
			localShake(c, math.clamp(rr / 22, 0.4, 1))
		end)
	elseif kind == "Dash" then
		local dur = P.Duration or 0.25
		AnimationController.PlayAction(char, "Dash", dur + 0.15)
		for i = 0, 3 do
			task.delay(i * dur / 4, function()
				if char.Parent then
					afterimage(char, alien.Accent)
				end
			end)
		end
		local dist = P.Distance or 24
		local aim = data.Aim or origin.LookVector
		local start = root.Position
		local streak = part(V3(1.2, 1.2, dist), CFrame.lookAt(start, start + aim) * CF(0, 0, -dist / 2), alien.Glow, BLOCK, 0.15)
		tw(streak, dur + 0.25, { Transparency = 1, Size = V3(0.2, 0.2, dist) })
		Debris:AddItem(streak, dur + 0.3)
		local wide = part(V3((P.Width or 6), 0.6, dist), CFrame.lookAt(start - V3(0, 2.5, 0), start - V3(0, 2.5, 0) + aim) * CF(0, 0, -dist / 2), alien.Accent, BLOCK, 0.5)
		tw(wide, dur + 0.3, { Transparency = 1 })
		Debris:AddItem(wide, dur + 0.35)
		for i = 0, 5 do
			task.delay(i * dur / 5, function()
				emit(start + aim * (dist * i / 5), { Count = 10, Color = alien.Accent, Color2 = alien.Glow, Size = 1.2, Life = 0.5, Speed = 6, Texture = if alien.Id == "Pyrovex" then TEX.fire else TEX.sparkle })
			end)
		end
		ring(start - V3(0, 2.7, 0), 2, 10, alien.Accent, 0.3)
		cam("O_Dash")
	elseif kind == "Slam" then
		AnimationController.PlayAction(char, "O_Slam", 0.9)
		afterimage(char, alien.Accent)
		ring(groundAt(root.Position) + V3(0, 0.2, 0), 2, 9, alien.Accent, 0.3)
		cam("O_Slam")
	elseif kind == "Beam" then
		local windup, dur = P.Windup or 0.15, P.Duration or 0.8
		AnimationController.PlayAction(char, "O_Beam", windup + dur + 0.15)
		local aim = data.Aim or origin.LookVector
		local range, width = P.Range or 30, P.Width or 3
		task.delay(windup, function()
			local core = part(V3(width * 0.45, width * 0.45, range), CF(), WHITE, BLOCK, 0)
			local outer = part(V3(width, width, range), CF(), alien.Accent, BLOCK, 0.4)
			local glowB = part(V3(width * 1.8, width * 1.8, range), CF(), alien.Glow, BLOCK, 0.78)
			local tip = part(V3(2, 2, 2), CF(), alien.Glow, BALL, 0.1)
			local l = Instance.new("PointLight")
			l.Color = alien.Accent
			l.Range = 20
			l.Brightness = 3
			l.Parent = core
			local t0 = os.clock()
			local conn
			conn = RunService.Heartbeat:Connect(function()
				local r = charRoot(char)
				local el = os.clock() - t0
				if not r or el > dur then
					conn:Disconnect()
					for _, p in { core, outer, glowB, tip } do
						tw(p, 0.15, { Transparency = 1 })
						Debris:AddItem(p, 0.2)
					end
					return
				end
				local o = r.Position + V3(0, 0.6, 0) + aim * 1.6
				local cf = CFrame.lookAt(o, o + aim) * CF(0, 0, -range / 2)
				local fl = 1 + math.sin(el * 55) * 0.12
				core.CFrame = cf
				outer.CFrame = cf
				glowB.CFrame = cf
				core.Size = V3(width * 0.45 * fl, width * 0.45 * fl, range)
				outer.Size = V3(width * fl, width * fl, range)
				tip.Position = o + aim * range
				if math.floor(el * 20) % 2 == 0 then
					sparks(o + aim * range, -aim, 2, alien.Glow, 1.4)
				end
			end)
		end)
		cam("O_Beam")
	elseif kind == "Pull" then
		AnimationController.PlayAction(char, "O_Pull", (P.Duration or 1) + 0.4)
		local gp = groundAt(root.Position)
		local rr = P.Radius or 16
		for i = 0, math.floor((P.Duration or 1) / 0.25) do
			task.delay(i * 0.25, function()
				local rg = cylFlat(gp + V3(0, 0.2, 0), rr * 2, 0.25, alien.Accent, 0.35)
				tw(rg, 0.5, { Size = V3(0.25, 3, 3), Transparency = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(rg, 0.55)
			end)
		end
		emit(root.Position, { Count = 60, Color = alien.Glow, Color2 = alien.Accent, Size = 1.0, Life = 0.6, Speed = -rr * 1.6, Texture = if alien.Id == "Zephyron" then TEX.smoke else TEX.sparkle, Spread = 180 })
		cam("O_Pull")
	elseif kind == "Buff" then
		AnimationController.PlayAction(char, "O_Buff", 0.75)
		cam("O_Buff")
	elseif kind == "Zone" then
		AnimationController.PlayAction(char, "O_Slam", 0.7)
		muzzle()
		cam("O_Slam")
	elseif kind == "Rush" then
		AnimationController.PlayAction(char, "Dash", 0.5)
		cam("O_Dash")
	elseif kind == "Storm" then
		AnimationController.PlayAction(char, "O_Summon", (P.Duration or 2) + 0.5)
		local gp = groundAt(root.Position)
		ring(gp + V3(0, 0.2, 0), 3, 14, alien.Glow, 0.5)
		pillar(root.Position - V3(0, 2.5, 0), 20, 2.5, alien.Accent, 0.6)
		emit(root.Position + V3(0, 3, 0), { Count = 30, Color = alien.Glow, Color2 = alien.Accent, Size = 0.9, Life = 0.8, Speed = 12, Texture = TEX.sparkle })
		cam("O_Summon")
	end
end

----------------------------------------------------------------
----------------------------------------------------------------
-- Hồi máu / hồi năng lượng / hất tung
----------------------------------------------------------------
local HEAL_COLOR, HEAL_GLOW = Color3.fromRGB(110, 255, 160), Color3.fromRGB(225, 255, 230)
local MANA_COLOR, MANA_GLOW = Color3.fromRGB(90, 170, 255), Color3.fromRGB(205, 235, 255)
local lastFx = setmetatable({}, { __mode = "k" })

-- Chống spam khi hiệu ứng lặp theo nhịp (vùng hồi máu mỗi 0.5s)
local function throttled(key, char, gap)
	local now = os.clock()
	local rec = lastFx[char]
	if not rec then
		rec = {}
		lastFx[char] = rec
	end
	if rec[key] and now - rec[key] < gap then
		return true
	end
	rec[key] = now
	return false
end

local function floatText(pos, text, color)
	local holder = part(V3(0.2, 0.2, 0.2), CF(pos + V3(rng:NextNumber(-1, 1), 3.4, rng:NextNumber(-1, 1))), WHITE, BLOCK, 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 30)
	bb.AlwaysOnTop = true
	bb.Adornee = holder
	bb.Parent = holder
	local lb = Instance.new("TextLabel")
	lb.Size = UDim2.fromScale(1, 1)
	lb.BackgroundTransparency = 1
	lb.Font = Enum.Font.GothamBlack
	lb.TextSize = 22
	lb.TextColor3 = color
	lb.TextStrokeTransparency = 0.3
	lb.Text = text
	lb.Parent = bb
	tw(holder, 0.9, { Position = holder.Position + V3(0, 3.5, 0) })
	tw(lb, 0.9, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(holder, 1)
end

function OmniVfx.Heal(data)
	local char = data.Character
	if typeof(char) ~= "Instance" or not char.Parent then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or throttled("Heal", char, 0.35) then
		return
	end
	local pos = root.Position
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.2, 0), 1.5, 8, HEAL_COLOR, 0.5, 0.2)
	pillar(gp, 7, 3.2, HEAL_COLOR, 0.6)
	emit(pos - V3(0, 1, 0), { Count = 10, Color = HEAL_COLOR, Color2 = HEAL_GLOW, Size = 0.7, Life = 0.9, Speed = 4, Spread = 40, Accel = V3(0, 6, 0), Texture = TEX.sparkle })
	flash(pos, HEAL_COLOR, 14, 0.4)
	local n = math.floor((data.Amount or 0) + 0.5)
	if n > 0 then
		floatText(pos, "+" .. n, HEAL_COLOR)
	end
end

function OmniVfx.Mana(data)
	local char = data.Character
	if typeof(char) ~= "Instance" or not char.Parent then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or throttled("Mana", char, 0.35) then
		return
	end
	local pos = root.Position
	-- các hạt năng lượng hội tụ về phía nhân vật
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2 + rng:NextNumber(0, 0.6)
		local start = pos + V3(math.cos(ang) * 6, rng:NextNumber(-1, 3), math.sin(ang) * 6)
		local orb = part(V3(0.5, 0.5, 0.5), CF(start), MANA_GLOW, BALL, 0.1)
		tw(orb, 0.45, { Position = pos, Size = V3(0.15, 0.15, 0.15), Transparency = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(orb, 0.5)
	end
	ball(pos, 5, 1.5, MANA_COLOR, 0.35, 0.5)
	flash(pos, MANA_COLOR, 12, 0.35)
	local n = math.floor((data.Amount or 0) + 0.5)
	if n > 0 then
		floatText(pos, "+" .. n .. " NL", MANA_COLOR)
	end
end

function OmniVfx.KnockUp(data)
	local target = data.Target
	if typeof(target) ~= "Instance" or not target.Parent then
		return
	end
	local root = target:FindFirstChild("HumanoidRootPart")
	if not root or throttled("KnockUp", target, 0.25) then
		return
	end
	local power = data.Power or 12
	local color = data.Color or WHITE
	local pos = root.Position
	local gp = groundAt(pos)
	ring(gp + V3(0, 0.25, 0), 2, 7 + power * 0.18, color, 0.4, 0.25)
	ring(gp + V3(0, 0.3, 0), 1, 4 + power * 0.12, WHITE, 0.28, 0.15)
	pillar(gp, 4 + power * 0.16, 2.2, color, 0.35)
	emit(gp + V3(0, 0.6, 0), { Count = 12 + math.floor(power * 0.4), Color = WHITE, Color2 = color, Size = 1.4, Life = 0.6, Speed = 9 + power * 0.25, Spread = 35, Accel = V3(0, -20, 0), Texture = TEX.smoke, Light = 0.2 })
	sparks(pos, V3(0, 1, 0), 6, color, 0.9)
	if power >= 30 then
		localShake(pos, 0.25)
	end
	-- vệt khí thu hẹp dưới chân khi bị nhấc lên
	task.spawn(function()
		for _ = 1, 4 do
			task.wait(0.1)
			if not root.Parent then
				return
			end
			ring(root.Position - V3(0, 2.6, 0), 4, 1.2, color, 0.3, 0.12)
		end
	end)
end

local handlers = {
	OmniHeal = OmniVfx.Heal,
	OmniMana = OmniVfx.Mana,
	OmniKnockUp = OmniVfx.KnockUp,
	OmniAttack = OmniVfx.Attack,
	OmniSkill = OmniVfx.Skill,
	OmniProjectile = OmniVfx.Projectile,
	OmniImpact = OmniVfx.Impact,
	OmniZone = OmniVfx.Zone,
	OmniChain = OmniVfx.Chain,
	OmniStrike = OmniVfx.Strike,
	OmniBlink = OmniVfx.Blink,
	OmniDash = OmniVfx.Dash,
	OmniBuff = OmniVfx.Buff,
	OmniTransform = OmniVfx.Transform,
	OmniStatus = OmniVfx.Status,
	OmniSlam = OmniVfx.Slam,
}

function OmniVfx.HandleEffect(data)
	local h = handlers[data.Type]
	if not h then
		return false
	end
	local ok, err = pcall(h, data)
	if not ok then
		warn("[OmniVfx]", data.Type, err)
	end
	return true
end

return OmniVfx
