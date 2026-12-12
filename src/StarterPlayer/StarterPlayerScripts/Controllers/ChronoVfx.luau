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
local StandAnims = require(controllersFolder:WaitForChild("ChronoStandAnims"))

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
--[==[ (STAND CŨ - đã thay bằng rig người bên dưới)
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
	st.ArmTrails = {
		addWindTrail(J["Right Shoulder"].Part1),
		addWindTrail(J["Left Shoulder"].Part1),
	}
	stands[char] = st
	if not standConn then
		standConn = RunService.RenderStepped:Connect(updateStands)
	end
	return st
end
]==]

-- STAND MỚI: rig người đủ đầu/mặt/thân/tay 3 khúc/chân 3 khúc, ghim theo mục tiêu
local LockOnController = require(controllersFolder:WaitForChild("LockOnController"))
local stands = {}
local standConn = nil
local UP = V3(0, 1, 0)
local sin, cos, abs = math.sin, math.cos, math.abs
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude

local function newStandPart(size, color, transp)
	return part(size, CF(0, -500, 0), color, BLOCK, transp or 0.5)
end

local function flat(v, fallback)
	local f = V3(v.X, 0, v.Z)
	if f.Magnitude < 1e-3 then
		return fallback
	end
	return f.Unit
end

local function destroyStand(char)
	local st = stands[char]
	if not st then
		return
	end
	stands[char] = nil
	if st.Model then
		st.Model:Destroy()
	end
	for _, g in st.Ghost do
		g.P:Destroy()
	end
end

-- Đặt 1 khúc nối a→b
local function seg(p, a, b, thick)
	local v = b - a
	local len = v.Magnitude
	if len < 0.01 then
		return
	end
	local u = v / len
	local upv = if abs(u.Y) > 0.97 then V3(1, 0, 0) else UP
	p.Size = V3(thick, thick, len)
	p.CFrame = CFrame.lookAt((a + b) / 2, b, upv)
end

-- IK 2 khúc: trả về (khớp giữa, đầu mút đã kẹp tầm với)
local function solveLimb(origin, goal, l1, l2, pole)
	local d = goal - origin
	local dist = math.clamp(d.Magnitude, 0.05, (l1 + l2) * 0.999)
	local dir = d.Magnitude > 1e-3 and d.Unit or V3(0, -1, 0)
	local a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
	local h = math.sqrt(math.max(l1 * l1 - a * a, 0))
	local side = pole - dir * pole:Dot(dir)
	if side.Magnitude < 1e-3 then
		side = V3(0, 0, 1) - dir * dir.Z
	end
	side = side.Unit
	return origin + dir * a + side * h, origin + dir * dist
end

local function modelRoot(m)
	if typeof(m) ~= "Instance" or not m.Parent then
		return nil
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	if h and h.Health > 0 and r then
		return r
	end
	return nil
end

-- Chọn mục tiêu (chỉ chủ local): lock-on ưu tiên, không thì gần tâm màn hình trong TargetRange
local function pickTarget(char, root, st, now, rangeMul)
	if not isLocal(char) then
		return nil
	end
	local lock = LockOnController.GetTarget()
	if lock then
		local r = modelRoot(lock)
		if r then
			return r
		end
	end
	if now - st.PickAt < 0.1 then
		return modelRoot(st.Target)
	end
	st.PickAt = now
	st.Target = nil
	overlap.FilterDescendantsInstances = { char, vfxFolder() }
	local range = (ChronoConfig.Stand.TargetRange or 9) * (rangeMul or 1)
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or root.Position
	local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
	local best, bestScore = nil, -2
	local seen = {}
	for _, p in Workspace:GetPartBoundsInRadius(root.Position, range, overlap) do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and not seen[m] then
			seen[m] = true
			local r = modelRoot(m)
			if r and (r.Position - root.Position).Magnitude <= range + 2 then
				local score = (r.Position - camPos).Unit:Dot(look)
				if score > bestScore then
					best, bestScore = r, score
				end
			end
		end
	end
	st.Target = best and best.Parent or nil
	return best
end

-- Dựng rig R6 THẬT (Model + Humanoid + 6 Motor6D chuẩn R6), chỉ client, HRP anchored
local function buildR6Stand(S, color)
	local model = Instance.new("Model")
	model.Name = "ChronoStand"
	model:SetAttribute("IsStand", true)
	local list = {}

	local function mk(name, size)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Transparency = 1
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CF(0, -500, 0)
		p.Parent = model
		return p
	end

	local hrp = mk("HumanoidRootPart", V3(2 * S, 2 * S, 1 * S))
	hrp.Anchored = true
	local torso = mk("Torso", V3(2 * S, 2 * S, 1 * S))
	local head = mk("Head", V3(2 * S, 1 * S, 1 * S))
	local armR = mk("Right Arm", V3(1 * S, 2 * S, 1 * S))
	local armL = mk("Left Arm", V3(1 * S, 2 * S, 1 * S))
	local legR = mk("Right Leg", V3(1 * S, 2 * S, 1 * S))
	local legL = mk("Left Leg", V3(1 * S, 2 * S, 1 * S))
	for _, p in { torso, head, armR, armL, legR, legL } do
		table.insert(list, p)
	end

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = V3(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Transparency = 1
	face.Parent = head

	local function C(x, y, z, a, b, c, d, e, f, g, h, i)
		return CFrame.new(x * S, y * S, z * S, a, b, c, d, e, f, g, h, i)
	end
	local J = {}
	local function motor(name, p0, p1, c0, c1)
		p1.CFrame = p0.CFrame * c0 * c1:Inverse()
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0, m.Part1 = p0, p1
		m.C0, m.C1 = c0, c1
		m.Parent = p0
		J[name] = m
	end
	local rootC = C(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	motor("RootJoint", hrp, torso, rootC, rootC)
	motor("Neck", torso, head, C(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), C(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	motor("Right Shoulder", torso, armR, C(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), C(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Shoulder", torso, armL, C(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), C(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	motor("Right Hip", torso, legR, C(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), C(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	motor("Left Hip", torso, legL, C(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), C(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))

	-- emblem vàng trên ngực (Weld vào Torso)
	local chest = mk("Chest", V3(0.8 * S, 0.8 * S, 0.1 * S))
	chest.Color = GOLD
	chest.CFrame = torso.CFrame * CF(0, 0.35 * S, -0.55 * S)
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = torso, chest
	w.C0 = CF(0, 0.35 * S, -0.55 * S)
	w.Parent = chest
	table.insert(list, chest)

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.PlatformStand = true
	pcall(function()
		hum.EvaluateStateMachine = false
	end)
	hum.Parent = model

	model.PrimaryPart = hrp
	model.Parent = vfxFolder()
	return model, J, list, face, chest
end

-- vệt XÉ GIÓ trắng gắn ở đầu nắm đấm (Trail giữa 2 Attachment), mặc định tắt
local function addWindTrail(part)
	local hy = part.Size.Y / 2 - 0.1
	local hx = part.Size.X / 2
	local a0 = Instance.new("Attachment")
	a0.Name = "WindA0"
	a0.Position = V3(-hx * 1.6, -hy, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Name = "WindA1"
	a1.Position = V3(hx * 1.6, -hy, 0)
	a1.Parent = part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(Color3.new(1, 1, 1))
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	t.Lifetime = 0.22
	t.LightEmission = 1
	t.FaceCamera = true
	t.MinLength = 0.05
	t.Enabled = false
	t.Parent = part
	return t
end

local GHOST_REACH = 0.75 -- studs mỗi bậc ảo ảnh phóng ra trước (chỉnh nếu muốn xa/gần hơn)

local function ensureGhosts(st)
	if #st.Ghost > 0 then
		return
	end
	-- ảo ảnh tay mờ: mỗi tay thật có 3 bản trễ 2/4/6 khung hình, bám theo tay (không bay rời cơ thể)
	local S = ChronoConfig.Stand.Scale or 1.25
	for _, key in { "L", "R" } do
		for rank, delay in { 2, 4, 6 } do
			table.insert(st.Ghost, {
				P = newStandPart(V3(1 * S, 2 * S, 1 * S), ChronoConfig.Stand.Color),
				Key = key,
				Delay = delay,
				Rank = rank,
			})
		end
		-- dư ảnh nắm đấm TẢN QUANH thân stand (10 mỗi tay), so le góc/độ trễ/bán kính
		for i = 1, 10 do
			table.insert(st.Ghost, {
				P = newStandPart(V3(0.9 * S, 1.8 * S, 0.9 * S), ChronoConfig.Stand.Color),
				Key = key,
				Delay = 1 + (i % 8),
				Rank = 1 + (i % 3),
				Scatter = true,
				Ang = i * 2.399 + (if key == "L" then 0 else 1.7),
				Rad = 1.1 + (i % 4) * 0.4,
				Spd = 4 + (i % 5),
			})
		end
	end
	for _, g in st.Ghost do
		g.Trail = addWindTrail(g.P)
	end
end

-- vị trí stand khi đánh M1 theo từng đòn: { khoảng cách tới mục tiêu, lệch ngang (nhân pside; đòn 4 dùng trực tiếp), độ cao }
local STAND_PIN = {
	{ 4.0, 0.7, 1.0 }, -- 1 Jab phải
	{ 3.8, 0.7, 1.0 }, -- 2 Móc trái
	{ 2.4, 0.7, 0.8 }, -- 3 Uppercut
	{ 4.4, -0.6, 0.6 }, -- 4 Đá tống
	{ 5.0, 0.5, 1.0 }, -- 5 ORA finisher
}

-- Ora Ora: chu kỳ 0.4s (24 frame), mỗi tay đấm 2 lần/chu kỳ (nhịp 12 frame), tay trái lệch pha 6 frame
local BARRAGE_SUB = 0.2
local function bHash(n, k)
	local x = sin(n * 12.9898 + k * 78.233) * 43758.5453
	return x - math.floor(x)
end
-- 0-4f vươn (expo out), 4-5f giữ, 5-8f thu giật (linear gắt), 8-12f nghỉ ở sườn
local function bCurve(ph)
	local f = ph * 12
	if f < 4 then
		return (1 - 2 ^ (-10 * f / 4)) / (1 - 2 ^ -10)
	elseif f < 5 then
		return 1
	elseif f < 8 then
		return 1 - (f - 5) / 3
	end
	return 0
end
-- Transform khớp vai khớp rời: tịnh tiến ra xa thân (forward = +X phải / -X trái, outward = +Z), hình nón ngẫu nhiên
local function bShoulder(side, now)
	local u = now / BARRAGE_SUB + (if side < 0 then 0.5 else 0)
	local n = math.floor(u)
	local e = bCurve(u - n)
	local ky, kx, kr = bHash(n, side), bHash(n, side * 3.7), bHash(n, side * 9.1)
	local reach = (2.3 + kr) * e
	local th = rad(30 + (90 + (ky - 0.5) * 40 - 30) * e)
	return CF(side * reach, (ky - 0.5) * 1.4 * e, (0.15 + 0.7 * kx) * e)
		* ANG(0, rad((kx - 0.5) * 32 * e), 0)
		* ANG(0, 0, side * th)
		* ANG(0, rad(side * 22 * e), 0), e
end

local function updateStands(dt)
	local now = os.clock()
	local cfg = ChronoConfig.Stand
	local S = cfg.Scale or 1.25
	for char, st in stands do
		local root = charRoot(char)
		if not char.Parent or not root or char:GetAttribute("ClassId") ~= "Chrono" then
			destroyStand(char)
			continue
		end
		local active = char:GetAttribute("ChDomain") == true or now - (char:GetAttribute("ChLastCombat") or 0) < cfg.IdleFade
		st.A += ((if active then 1 else 0) - st.A) * math.min(1, dt * 7)
		local P = st.P
		if st.A < 0.02 and not active then
			st.Pos = nil
			if not st.Hid then
				st.Hid = true
				for _, p in st.List do
					p.Transparency = 1
				end
				st.FaceDecal.Transparency = 1
				for _, t in st.ArmTrails do
					t.Enabled = false
				end
				for _, g in st.Ghost do
					g.Trail.Enabled = false
					g.P.Transparency = 1
				end
			end
			continue
		end
		st.Hid = false

		local barrage = now < st.BarrageUntil
		local sincePunch = now - st.PunchAt
		local attacking = barrage or sincePunch < (StandAnims.Dur[st.Step] or 0.3)
		local troot = pickTarget(char, root, st, now, if barrage then 1.8 else 1)
		local rp = root.Position
		local rlook = flat(root.CFrame.LookVector, V3(0, 0, -1))
		local tpos = if troot then troot.Position else rp + rlook * (if barrage then 8 else 5)
		local d0 = flat(tpos - rp, rlook)
		local pside = if st.Side == 2 then 1 else -1
		local step = st.Step
		local pinned = troot ~= nil and (attacking or sincePunch < 0.55)
		local bob = sin(now * math.pi) * 0.25 -- lơ lửng/thở chu kỳ 2.0s, biên độ 0.25 studs

		local goalPos, faceDir
		if pinned then
			local f = d0
			local dist, lateral, yoff = 2.8, 0, 1.0
			if barrage then
				dist = 3.0
			else
				-- khoảng cách/lệch ngang/độ cao theo từng đòn (tính cả tầm vươn khớp rời của tay-chân)
				local pin = STAND_PIN[step] or STAND_PIN[1]
				dist, yoff = pin[1], pin[3]
				lateral = if step == 4 then pin[2] else pside * pin[2]
			end
			goalPos = tpos - f * dist + f:Cross(UP) * lateral + V3(0, yoff, 0)
			faceDir = f
		elseif barrage then
			-- Q không có mục tiêu: vẫn lao ra phía trước tầm đánh, không đứng tại chỗ
			goalPos = rp + rlook * 3.4 + V3(0, 1.0, 0)
			faceDir = rlook
		else
			local o = cfg.Offset
			goalPos = rp + root.CFrame:VectorToWorldSpace(V3(o.X, o.Y + bob, o.Z))
			faceDir = if attacking then flat(tpos - goalPos, rlook) else rlook
		end
		if not st.Pos then
			st.Pos, st.Face = goalPos, faceDir
		end
		st.Pos = st.Pos:Lerp(goalPos, 1 - math.exp(-dt * (if pinned then 24 else 9)))
		st.Face = st.Face:Lerp(faceDir, 1 - math.exp(-dt * (if pinned then 20 else 8)))
		local face = flat(st.Face, faceDir)
		local base = CFrame.lookAt(st.Pos, st.Pos + face)

		-- tư thế: Stand_Idle / M1 5 đòn khớp rời (ChronoStandAnims) hoặc nhánh barrage Ora Ora cũ
		local T
		local yaw, lean = 0, 0
		if barrage then
			local _, eR0 = bShoulder(1, now)
			local _, eL0 = bShoulder(-1, now)
			yaw, lean = -(eR0 - eL0) * rad(5), rad(12 + (eR0 + eL0) * 1.6)
			st.LastCh = nil
		else
			if st.NewPunch then
				st.NewPunch = false
				st.From = st.LastCh -- trộn mượt từ pose đang có sang đòn mới
			end
			local ch = StandAnims.Compute(step, sincePunch, now, st.From)
			st.LastCh = ch
			T = StandAnims.Pose(ch, S, now)
		end
		local up = if T then base * T.Root else base * CF(0, -0.9 * S, 0) * ANG(-lean, yaw, 0) * CF(0, 0.9 * S, 0)

		-- thân: HumanoidRootPart của rig R6 thật (RootJoint C0=C1 nên Torso trùng HRP)
		local J = st.J
		st.Model.HumanoidRootPart.CFrame = up
		J.Neck.Transform = if T then T.Neck else CFrame.identity

		-- 2 tay: Motor6D vai R6 (khớp rời: Transform có tịnh tiến); barrage dùng bShoulder
		for _, side in { -1, 1 } do
			local name = if side < 0 then "Left Shoulder" else "Right Shoulder"
			if T then
				J[name].Transform = if side < 0 then T.LS else T.RS
			else
				J[name].Transform = (bShoulder(side, now))
			end
		end

		-- 2 chân: Motor6D hông R6
		for _, side in { -1, 1 } do
			local name = if side < 0 then "Left Hip" else "Right Hip"
			if T then
				J[name].Transform = if side < 0 then T.LH else T.RH
			else
				J[name].Transform = ANG(0, 0, side * (if side == 1 then rad(26) else rad(-22)))
			end
		end

		-- độ trong suốt
		local tr = 1 - st.A * 0.55
		for _, p in st.List do
			p.Transparency = tr
		end
		st.Chest.Transparency = math.max(tr, 0.2)
		st.FaceDecal.Transparency = tr
		-- xé gió trắng ở 2 nắm đấm thật khi đang đấm
		local windOn = barrage or sincePunch < 0.5
		for _, t in st.ArmTrails do
			t.Enabled = windOn
		end

		-- tay ma ORA ORA: chùm nắm đấm bay CÙNG 1 HƯỚNG (hướng đấm), so le cao/thấp/trái/phải,
		-- mỗi nắm có vệt tốc độ kéo dài phía sau (như ảnh tham khảo)
		-- lịch sử CFrame 2 tay thật (tính từ thân + Motor6D vai) để vẽ ảo ảnh trễ
		local hist = st.Hist
		if not hist then
			hist = { L = {}, R = {} }
			st.Hist = hist
		end
		for _, key in { "L", "R" } do
			local m = J[if key == "L" then "Left Shoulder" else "Right Shoulder"]
			local h = hist[key]
			table.insert(h, 1, up * m.C0 * m.Transform * m.C1:Inverse())
			if #h > 9 then
				table.remove(h)
			end
		end

		-- ảo ảnh tay mờ trễ vài khung hình khi ORA ORA (bám theo tay thật)
		st.GA += ((if barrage then 1 else 0) - st.GA) * math.min(1, dt * 12)
		if st.GA > 0.03 then
			ensureGhosts(st)
			st.GhostParked = false
			local fwd = up.LookVector
			for _, g in st.Ghost do
				local h = hist[g.Key]
				-- phóng ảo ảnh ra trước vừa phải (tối đa ~2.25 studs), xung theo nhịp đấm của từng tay
				local pulse = 0.5 + 0.5 * sin(now * 41 + (if g.Key == "L" then 0 else math.pi))
				local lead = GHOST_REACH * g.Rank * (0.4 + 0.6 * pulse) * st.GA
				local off = V3(0, 0, 0)
				if g.Scatter then
					-- quay tản quanh thân stand theo mặt phẳng ngang thân (phải/lên), mờ hơn bản trễ
					local a = g.Ang + now * g.Spd
					local r = g.Rad * S
					off = up.RightVector * (cos(a) * r) + up.UpVector * (sin(a * 1.3) * r * 0.9)
				end
				g.P.CFrame = CF(fwd * lead + off) * h[math.min(g.Delay + 1, #h)]
				g.Trail.Enabled = true
				g.P.Transparency = 1 - (if g.Scatter then 0.4 - 0.03 * g.Delay else 0.6 - 0.08 * g.Delay) * st.GA
			end
		elseif not st.GhostParked then
			st.GhostParked = true
			for _, g in st.Ghost do
				g.Trail.Enabled = false
				g.P.CFrame = CF(0, -500, 0)
				g.P.Transparency = 1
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
	local S = ChronoConfig.Stand.Scale or 1.25
	local c = ChronoConfig.Stand.Color
	local model, J, list, face, chest = buildR6Stand(S, c)
	st = {
		A = 0, GA = 0, PunchAt = 0, Side = 1, Step = 1, Heavy = false, BarrageUntil = 0,
		PickAt = 0, Model = model, J = J, List = list, FaceDecal = face, Chest = chest, Ghost = {},
	}
	st.ArmTrails = {
		addWindTrail(J["Right Shoulder"].Part1),
		addWindTrail(J["Left Shoulder"].Part1),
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
	AnimationController.PlayAction(char, "C_Punch" .. step, StandAnims.Dur[step] or 0.4)
	local st = getStand(char)
	st.PunchAt = os.clock()
	st.NewPunch = true
	st.Side = if step % 2 == 1 then 2 else 1
	st.Step = step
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
