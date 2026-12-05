--!nonstrict
-- GunslingerAnimations: pose procedural cho Tay Súng Cao Bồi (dùng cùng hệ Motor6D của AnimationController)

local GunslingerAnimations = {}

local rad = math.rad
local A = CFrame.Angles
local CF = CFrame.new
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp

local function pose(root, neck, ls, rs, lh, rh)
	return {
		Root = root or CF(),
		Neck = neck or CF(),
		LeftShoulder = ls or CF(),
		RightShoulder = rs or CF(),
		LeftHip = lh or CF(),
		RightHip = rh or CF(),
	}
end

local function ease(x)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

local function seg(p, a, b)
	return clamp((p - a) / (b - a), 0, 1)
end

-- Khóa keyframe: ry/rz = dịch gốc, rp/rw/rr = gập/xoay/nghiêng thân, np/nw = cổ,
-- lsx/lsy/lsz = vai trái, rsx/rsy/rsz = vai phải (tay súng), lhx/lhz = hông trái, rhx/rhz = hông phải
local KEYS = { "ry", "rz", "rp", "rw", "rr", "np", "nw", "lsx", "lsy", "lsz", "rsx", "rsy", "rsz", "lhx", "lhz", "rhx", "rhz" }

local function build(v)
	return pose(
		CF(0, v.ry, v.rz) * A(rad(v.rp), rad(v.rw), rad(v.rr)),
		A(rad(v.np), rad(v.nw), 0),
		A(rad(v.lsx), rad(v.lsy), rad(v.lsz)),
		A(rad(v.rsx), rad(v.rsy), rad(v.rsz)),
		A(rad(v.lhx), 0, rad(v.lhz)),
		A(rad(v.rhx), 0, rad(v.rhz))
	)
end

-- Tư thế chân (tay súng giơ thẳng phía trước, tay trái thả gần bao súng)
local BASE = { rw = -8, nw = 8, lsx = -8, lsz = -14, rsx = 84, rsy = 6, rsz = 4, lhx = -8, lhz = -6, rhx = 10, rhz = 6 }

local function F(t, over)
	local v = { t = t }
	for _, k in KEYS do
		v[k] = BASE[k] or 0
	end
	for k, val in over do
		v[k] = val
		if k == "out" then
			v.out = val
		end
	end
	return v
end

local function sample(frames, p, add)
	p = clamp(p, 0, 1)
	local v = {}
	for i = 2, #frames do
		if p <= frames[i].t then
			local a, b = frames[i - 1], frames[i]
			local k = (p - a.t) / math.max(b.t - a.t, 1e-4)
			k = if b.out then 1 - (1 - k) ^ 3 else ease(k)
			for _, key in KEYS do
				v[key] = (a[key] or 0) + ((b[key] or 0) - (a[key] or 0)) * k
			end
			break
		end
	end
	if next(v) == nil then
		local last = frames[#frames]
		for _, key in KEYS do
			v[key] = last[key] or 0
		end
	end
	if add then
		for key, val in add do
			v[key] += val
		end
	end
	return build(v)
end

-- Tư thế giữ (kênh) với đoạn vào/ra mượt: pha trộn từ tư thế chân BASE đến tư thế mới
local function hold(target, m, add)
	local o = {}
	for _, key in KEYS do
		local b = BASE[key] or 0
		local tv = (target[key] or b) + ((add and add[key]) or 0)
		o[key] = b + (tv - b) * m
	end
	return build(o)
end

----------------------------------------------------------------
-- Di chuyển / đứng yên
----------------------------------------------------------------
function GunslingerAnimations.ComputeLocomotion(character, t)
	if character:GetAttribute("ClassId") ~= "Gunslinger" then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
		return nil
	end
	local vel = root.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude

	if speed > 1.5 then
		local freq = clamp(speed * 0.55, 7, 14)
		local swing = sin(t * freq)
		local stride = clamp(speed / 18, 0.4, 1.2)
		return pose(
			CF(0, abs(cos(t * freq)) * 0.14 * stride, 0) * A(rad(10 * stride), rad(-10 + swing * 5), 0),
			A(rad(-6 * stride), rad(10), 0),
			A(rad(-swing * 40 * stride + 10), 0, rad(-10)),
			A(rad(80 + swing * 2), rad(4), rad(6)),
			A(rad(swing * 46 * stride), 0, 0),
			A(rad(-swing * 46 * stride), 0, 0)
		)
	end

	-- Thế đối đầu (duel stance): nghiêng người, tay súng hướng phía trước, tay trái sát bao súng
	local breath = sin(t * 2.4)
	return pose(
		CF(0, breath * 0.04, 0) * A(rad(2), rad(-8), 0),
		A(rad(-2 + breath), rad(8), 0),
		A(rad(-8 + breath * 2), 0, rad(-14)),
		A(rad(84 + breath * 2), rad(6), rad(4)),
		A(rad(-8), 0, rad(-6)),
		A(rad(10), 0, rad(6))
	)
end

----------------------------------------------------------------
-- Chiêu thức
----------------------------------------------------------------
local SHOT = {
	F(0, {}),
	F(0.15, { out = true, rsx = 108, rp = -5, np = 3 }),
	F(0.5, { rsx = 92, rp = -2 }),
	F(1, {}),
}

local AIM = {
	F(0, {}),
	F(0.1, { out = true, rp = -3, np = 2 }),
	F(0.8, { rp = -2, np = 1 }),
	F(1, {}),
}

local ROLL = {
	F(0, {}),
	F(0.15, { rp = -10, ry = -0.25, lhx = 40, rhx = 40, lsx = 40, rsx = 60 }),
	F(0.7, { out = true, rp = 300, ry = 0.25, lhx = 85, rhx = 85, lsx = 120, rsx = 120 }),
	F(0.95, { rp = 360, ry = 0.05, lhx = 30, rhx = 30, lsx = 20, rsx = 90 }),
	F(1, { rp = 360 }),
}

local THROW = {
	F(0, {}),
	F(0.3, { rp = -8, rw = 22, rsx = -70, rsy = 0, rsz = 10, lsx = 40 }),
	F(0.5, { out = true, rp = 14, rw = -16, rsx = 150, rsy = 0, rsz = 4, lsx = -20 }),
	F(0.75, { rp = 4, rsx = 110 }),
	F(1, {}),
}

function GunslingerAnimations.ComputeAction(name, p, t, _side, _intensity)
	if name == "G_Aim" then
		return sample(AIM, p)
	elseif name == "G_Shot" then
		return sample(SHOT, p)
	elseif name == "G_Roll" then
		return sample(ROLL, p)
	elseif name == "G_Throw" then
		return sample(THROW, p)
	end

	local m = ease(seg(p, 0, 0.12)) * ease(1 - seg(p, 0.88, 1))
	if name == "G_Fan" then
		-- Vỗ búa liên tục bằng tay trái, tay súng giữ chắc
		return hold(
			{ ry = -0.1, rp = 6, rw = -6, nw = 6, lsx = 72, lsy = 10, lsz = -6, rsx = 90, rsy = 2, rsz = 2, lhx = -14, lhz = -8, rhx = 16, rhz = 8 },
			m,
			{ lsx = sin(t * 34) * 30, rsx = sin(t * 34 + 1) * 3, rr = sin(t * 26) * 1.4 }
		)
	elseif name == "G_Judge" then
		-- Gồng: đứng thẳng, hạ mũ, nâng súng dần, căng thẳng tăng dần
		local tension = seg(p, 0.4, 1)
		return hold(
			{ ry = 0.12, rp = -4, rw = -4, np = -6 + tension * 6, nw = 4, lsx = -5, lsz = -18, rsx = 96 + tension * 8, rsy = 2, rsz = 2, lhx = -6, lhz = -8, rhx = 8, rhz = 8 },
			m,
			{ rr = sin(t * 40) * 0.8 * tension, ry = sin(t * 18) * 0.02 * tension }
		)
	end
	return nil
end

----------------------------------------------------------------
-- NGẮM TAY SÚNG: cánh tay chĩa thẳng tới điểm crosshair, súng bắn theo hướng khẩu súng
----------------------------------------------------------------
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local localPlayer = Players.LocalPlayer

local MUZZLE_DIST = 2.05 -- từ vai tới nòng súng dọc theo cánh tay

local function camAimPoint(character)
	local cam = Workspace.CurrentCamera
	if not cam then
		return nil, nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { character }
	local vfx = Workspace:FindFirstChild("CombatVFX")
	if vfx then
		table.insert(ex, vfx)
	end
	params.FilterDescendantsInstances = ex
	local look = cam.CFrame.LookVector
	local res = Workspace:Raycast(cam.CFrame.Position, look * 500, params)
	local pt = if res then res.Position else cam.CFrame.Position + look * 500
	return pt, look
end

local function minimalRotation(from, to)
	local dot = from:Dot(to)
	if dot > 0.99999 then
		return CF()
	end
	if dot < -0.99999 then
		return A(math.pi, 0, 0)
	end
	return CFrame.fromAxisAngle(from:Cross(to).Unit, math.acos(clamp(dot, -1, 1)))
end

-- Giải hướng ngắm: trả về (vị trí vai, hướng ngắm trong hệ torso đã giới hạn không chĩa ra sau lưng, torso)
local function solveAim(character, baseC0)
	local torso = character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") or not baseC0 then
		return nil
	end
	local shoulder = torso.CFrame:PointToWorldSpace(baseC0.Position)
	local dir = nil
	if character == localPlayer.Character then
		local pt, look = camAimPoint(character)
		if pt and (pt - shoulder).Magnitude > 5 then
			dir = (pt - shoulder).Unit
		else
			dir = look
		end
	else
		local a = character:GetAttribute("GsAimDir")
		if typeof(a) == "Vector3" and a.Magnitude > 0.1 then
			dir = a.Unit
		end
	end
	dir = dir or torso.CFrame.LookVector
	local dT = torso.CFrame:VectorToObjectSpace(dir)
	if -dT.Z < 0.25 then
		local xy = Vector3.new(dT.X, dT.Y, 0)
		xy = if xy.Magnitude > 0.001 then xy.Unit else Vector3.new(0, 1, 0)
		dT = (xy * 0.968 + Vector3.new(0, 0, -0.25)).Unit
	end
	return shoulder, dT, torso
end

-- Vị trí nòng + hướng khẩu súng (thế giới) tại thời điểm này, dùng để gửi lên server khi bắn
function GunslingerAnimations.GetGunAim(character, baseC0)
	local shoulder, dT, torso = solveAim(character, baseC0)
	if not shoulder then
		return nil, nil
	end
	local dir = torso.CFrame:VectorToWorldSpace(dT)
	return shoulder + dir * MUZZLE_DIST, dir
end

-- Xoay vai phải thay cho pose (đã gồm độ dạng vai) khi đang ở hành động G_Aim; nil nếu không áp dụng
function GunslingerAnimations.AimedShoulder(character, baseC0, actionName, p, poseR)
	if actionName ~= "G_Aim" then
		return nil
	end
	local shoulder, dT = solveAim(character, baseC0)
	if not shoulder then
		return nil
	end
	-- Giật nòng lên khi nổ súng
	local kick = rad(12) * seg(p, 0, 0.05) * (1 - seg(p, 0.05, 0.3)) ^ 2
	dT = A(kick, 0, 0) * dT
	local dl = baseC0:VectorToObjectSpace(dT)
	local aimR = minimalRotation(Vector3.new(0, -1, 0), dl.Unit)
	local w = 1 - ease(seg(p, 0.8, 1))
	return poseR:Lerp(aimR, w)
end

return GunslingerAnimations
