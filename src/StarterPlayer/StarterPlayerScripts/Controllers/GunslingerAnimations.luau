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

-- Ánh xạ ngữ nghĩa bảng pose -> trục R6 thật (đã đo trên rig):
--  Root: joint Y = lùi(+)/tiến(-), Z = lên(+)/xuống(-); xoay X = ngả trước, Y = roll nghiêng ngang, Z = yaw trái(+)
--  Vai/hông: joint Z = tiến/lùi (TRÁI tiến = Z âm, PHẢI tiến = Z dương), joint X = ngang (X âm = dạng ra ngoài)
-- Nhãn bảng: ry lên(+)/xuống(-), rz tiến(+)/lùi(-), rp ngả trước, rw yaw trái(+), rr roll, nw yaw đầu;
--  lsx/rsx/lhx/rhx = đà tiến(+)/lùi(-); lsz/rsz/lhz/rhz = dạng ngang (trái: âm = ra ngoài, phải: dương = ra ngoài)
local function build(v)
	return pose(
		CF(0, -v.rz, v.ry) * A(rad(v.rp), rad(v.rr), rad(v.rw)),
		A(rad(v.np), 0, rad(v.nw)),
		A(rad(v.lsz), rad(v.lsy), -rad(v.lsx)),
		A(-rad(v.rsz), rad(v.rsy), rad(v.rsx)),
		A(rad(v.lhz), 0, -rad(v.lhx)),
		A(-rad(v.rhz), 0, rad(v.rhx))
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
		return build({
			ry = abs(cos(t * freq)) * 0.14 * stride, rz = 0, rp = 10 * stride, rw = -10 + swing * 5, rr = 0,
			np = -6 * stride, nw = 10,
			lsx = -swing * 40 * stride + 10, lsy = 0, lsz = -10,
			rsx = 80 + swing * 2, rsy = 4, rsz = 6,
			lhx = swing * 46 * stride, lhz = 0, rhx = -swing * 46 * stride, rhz = 0,
		})
	end

	-- Thế đối đầu (duel stance): nghiêng người, tay súng hướng phía trước, tay trái sát bao súng
	local breath = sin(t * 2.4)
	return build({
		ry = breath * 0.04, rz = 0, rp = 2, rw = -8, rr = 0,
		np = -2 + breath, nw = 8,
		lsx = -8 + breath * 2, lsy = 0, lsz = -14,
		rsx = 84 + breath * 2, rsy = 6, rsz = 4,
		lhx = -8, lhz = -6, rhx = 10, rhz = 6,
	})
end

----------------------------------------------------------------
-- Chiêu thức
----------------------------------------------------------------

-- Phát bắn M1: vào thế khụy (KNEEL) rồi giữ vững, giật tay súng nhẹ ở đầu
-- Thứ tự: GIÓNG tay thẳng ra trước (0 -> 0.2) -> BẮN giật (0.2 -> 0.3) -> giữ ngắn -> THẢ LỎG tay về tư thế nghỉ (0.6 -> 1)
local REST = { rw = 0, nw = 0, lsx = 0, lsz = 0, rsx = 0, rsy = 0, rsz = 0, lhx = 0, lhz = 0, rhx = 0, rhz = 0 }
local SHOT = {
	F(0, REST),
	F(0.2, { out = true }),
	F(0.28, { out = true, rsx = 98, rp = 2, np = -2 }),
	F(0.42, { rsx = 86 }),
	F(0.6, {}),
	F(1, REST),
}

-- Phát bắn TAY TRÁI (đối xứng G_Shot): tay trái gióng, tay phải thả lỏng; trục vai trái: Z âm = tiến, lsz âm = dạng ra ngoài
local LBASE = { rw = 8, nw = -8, lsx = 84, lsy = -6, lsz = -4, rsx = -8, rsy = 0, rsz = 14, lhx = 10, lhz = -6, rhx = -8, rhz = 6 }
local function FL(t, over)
	local o = table.clone(LBASE)
	for k, val in over do
		o[k] = val
	end
	return F(t, o)
end
local SHOTL = {
	F(0, REST),
	FL(0.2, { out = true }),
	FL(0.28, { out = true, lsx = 98, rp = 2, np = -2 }),
	FL(0.42, { lsx = 86 }),
	FL(0.6, {}),
	F(1, REST),
}

-- Nạp đạn 2 súng: hạ 2 tay xuống thân, gật đầu nhìn súng, giật nòng (nạp) rồi nâng lên lại
local RELOAD = {
	F(0, REST),
	F(0.18, { lsx = 38, rsx = 38, lsz = -8, rsz = 8, np = 16, rp = 5, lhx = -6, rhx = 6 }),
	F(0.42, { lsx = 52, rsx = 52, lsz = -10, rsz = 10, np = 22, rp = 7, lhx = -8, rhx = 8 }),
	F(0.55, { lsx = 44, rsx = 44, lsz = -10, rsz = 10, np = 20, rp = 6 }),
	F(0.68, { out = true, lsx = 60, rsx = 60, lsz = -6, rsz = 6, np = 8, rp = 3 }),
	F(0.82, { lsx = 30, rsx = 30, np = 2 }),
	F(1, REST),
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
	if name == "G_Shot" then
		return sample(SHOT, p)
	elseif name == "G_ShotL" then
		return sample(SHOTL, p)
	elseif name == "G_Reload" then
		return sample(RELOAD, p)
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

return GunslingerAnimations
