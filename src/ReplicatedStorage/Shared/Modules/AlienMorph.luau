--!nonstrict
-- AlienMorph: dựng rig R6 và áp ngoại hình (người / 10 alien). Dùng chung server + client (preview).

local OmniConfig = require(script.Parent.Parent.Config.OmniConfig)

local AlienMorph = {}

local V = Vector3.new

local TEX = {
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
AlienMorph.Textures = TEX

local COLOR_KEYS = { B = "Skin", D = "Skin2", A = "Accent", G = "Glow" }

local function resolveColor(def, key)
	if typeof(key) == "Color3" then
		return key
	end
	return def[COLOR_KEYS[key] or "Skin"] or def.Skin
end

local function resolveMaterial(m, fallback)
	if typeof(m) == "EnumItem" then
		return m
	end
	if type(m) == "string" then
		local ok, mat = pcall(function()
			return Enum.Material[m]
		end)
		if ok and mat then
			return mat
		end
	end
	return fallback or Enum.Material.SmoothPlastic
end

function AlienMorph.BuildRig(name)
	local model = Instance.new("Model")
	model.Name = name

	local function limb(partName, size, pos)
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 0, 0))
	root.Transparency = 1
	root.CanCollide = false
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0))
	local head = limb("Head", V(1.2, 1.2, 1.2), V(0, 1.5, 0))
	local la = limb("Left Arm", V(1, 2, 1), V(-1.5, 0, 0))
	local ra = limb("Right Arm", V(1, 2, 1), V(1.5, 0, 0))
	local ll = limb("Left Leg", V(1, 2, 1), V(-0.5, -2, 0))
	local rl = limb("Right Leg", V(1, 2, 1), V(0.5, -2, 0))
	la.CanCollide = false
	ra.CanCollide = false
	ll.CanCollide = false
	rl.CanCollide = false

	local function joint(jName, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = jName
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.C1 = c1
		m.Parent = p0
		return m
	end

	joint("RootJoint", root, torso, CFrame.new(), CFrame.new())
	joint("Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
	joint("Left Shoulder", torso, la, CFrame.new(-1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
	joint("Right Shoulder", torso, ra, CFrame.new(1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
	joint("Left Hip", torso, ll, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	joint("Right Hip", torso, rl, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.HipHeight = 0
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.UseJumpPower = true
	humanoid.Parent = model

	model.PrimaryPart = root
	return model
end

local function clearOld(model)
	local old = model:FindFirstChild("AlienDecor")
	if old then
		old:Destroy()
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		local em = root:FindFirstChild("AlienAura")
		if em then
			em:Destroy()
		end
	end
	local torso = model:FindFirstChild("Torso")
	if torso then
		local l = torso:FindFirstChild("AlienLight")
		if l then
			l:Destroy()
		end
	end
end

local function makeAura(root, aura)
	local em = Instance.new("ParticleEmitter")
	em.Name = "AlienAura"
	em.Texture = TEX[aura.Texture] or TEX.sparkle
	em.Color = ColorSequence.new(aura.Color, aura.Color2 or aura.Color)
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, aura.Size or 1), NumberSequenceKeypoint.new(1, 0) })
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	em.Lifetime = NumberRange.new(aura.Life or 0.8)
	em.Rate = aura.Rate or 20
	em.Speed = NumberRange.new((aura.Speed or 2) * 0.5, aura.Speed or 2)
	em.SpreadAngle = Vector2.new(25, 25)
	em.EmissionDirection = Enum.NormalId.Top
	em.Acceleration = aura.Accel or Vector3.new(0, 1, 0)
	em.LightEmission = 0.8
	em.RotSpeed = NumberRange.new(-90, 90)
	em.Rotation = NumberRange.new(0, 360)
	em.Parent = root
end

-- Áp ngoại hình (def = alien hoặc OmniConfig.Human). preview=true: model nằm trong ViewportFrame (neo cứng, không hiệu ứng).
function AlienMorph.Apply(model, def, preview)
	clearOld(model)

	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("Torso")
	if not head or not torso then
		return
	end

	local isHuman = def.IsHuman == true
	local baseMat = def.Material or Enum.Material.SmoothPlastic

	local colors = {
		Head = def.Skin,
		["Left Arm"] = def.Skin,
		["Right Arm"] = def.Skin,
		Torso = def.Skin2,
		["Left Leg"] = def.LegColor or def.Skin2,
		["Right Leg"] = def.LegColor or def.Skin2,
	}
	for partName, color in colors do
		local p = model:FindFirstChild(partName)
		if p then
			p.Color = color
			if isHuman then
				local skinPart = partName == "Head" or partName == "Left Arm" or partName == "Right Arm"
				p.Material = if skinPart then Enum.Material.SmoothPlastic else Enum.Material.Fabric
			else
				p.Material = baseMat
			end
		end
	end

	local mesh = head:FindFirstChildOfClass("SpecialMesh")
	if mesh then
		mesh:Destroy()
	end
	local face = head:FindFirstChild("face")
	if face then
		face:Destroy()
	end
	local neck = torso:FindFirstChild("Neck")
	if isHuman then
		head.Shape = Enum.PartType.Block
		head.Size = V(1.2, 1.2, 1.2)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Head
		m.Scale = Vector3.new(1.25, 1.25, 1.25)
		m.Parent = head
		local d = Instance.new("Decal")
		d.Name = "face"
		d.Face = Enum.NormalId.Front
		d.Texture = "rbxasset://textures/face.png"
		d.Parent = head
		if neck then
			neck.C1 = CFrame.new(0, -0.5, 0)
		end
	else
		local s = def.HeadSize or 1.3
		head.Shape = if def.HeadShape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
		head.Size = V(s, s, s)
		if neck then
			neck.C1 = CFrame.new(0, -s / 2, 0)
		end
	end
	if preview then
		head.CFrame = torso.CFrame * CFrame.new(0, 1 + (if isHuman then 0.5 else head.Size.Y / 2), 0)
	end

	local folder = Instance.new("Folder")
	folder.Name = "AlienDecor"
	local lastDecor = nil
	for _, d in def.Decor or {} do
		local parent = if d.Link and lastDecor then lastDecor else model:FindFirstChild(d.P)
		if parent then
			local part = Instance.new("Part")
			lastDecor = part
			part.Name = "Decor"
			if d.Sh == "Ball" then
				part.Shape = Enum.PartType.Ball
			elseif d.Sh == "Cyl" then
				part.Shape = Enum.PartType.Cylinder
			else
				part.Shape = Enum.PartType.Block
			end
			part.Size = d.S
			part.Color = resolveColor(def, d.C)
			part.Material = if d.N then Enum.Material.Neon else resolveMaterial(d.M, baseMat)
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			part.CastShadow = false
			local offset = CFrame.new(d.O) * CFrame.Angles(math.rad(d.R.X), math.rad(d.R.Y), math.rad(d.R.Z))
			if preview then
				part.Anchored = true
				part.CFrame = parent.CFrame * offset
				part.Parent = folder
			else
				part.Parent = folder
				local w = Instance.new("Weld")
				if d.Sway or d.N or ((d.P == "Torso" or d.P == "Head") and d.O and d.O.Z > 0.45) then
					w.Name = "DynamicDecorWeld"
					w:SetAttribute("SwayAmp", d.SwayAmp or (if d.N then 0.08 else 0.05))
					w:SetAttribute("SwaySpeed", d.SwaySpeed or (if d.N then 3.2 else 2.4))
					w:SetAttribute("Phase", d.Phase or ((d.O and (d.O.X + d.O.Y) or 0) * 1.3))
					if d.Hinge then
						w:SetAttribute("Hinge", d.Hinge)
					end
					if d.Follow then
						w:SetAttribute("Follow", d.Follow)
					end
				end
				w.Part0 = parent
				w.Part1 = part
				w.C0 = offset
				w.Parent = part
			end
		end
	end
	folder.Parent = model

	if preview then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		return
	end

	if def.Aura then
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			makeAura(root, def.Aura)
		end
	end
	if not isHuman then
		local light = Instance.new("PointLight")
		light.Name = "AlienLight"
		light.Color = def.Accent
		light.Range = 12
		light.Brightness = 0.9
		light.Parent = torso
	end
end

-- Chắp "mảnh ghép" (giáp/phụ kiện + hào quang + đèn) lên AVATAR THẬT: KHÔNG đổi màu da/đầu của avatar gốc.
-- assemble=true: từng mảnh bay từ khoảng không tới đúng vị trí rồi hàn vào (hiệu ứng chắp vá).
-- Trả về thời gian (giây) hoàn tất ghép để nơi gọi chờ nếu cần.
function AlienMorph.ApplyOverlay(model, def, assemble)
	clearOld(model)
	local TweenService = game:GetService("TweenService")
	local folder = Instance.new("Folder")
	folder.Name = "AlienDecor"
	folder.Parent = model

	local baseMat = def.Material or Enum.Material.SmoothPlastic
	local index = 0
	local finishAt = 0
	local rng = Random.new()
	local lastDecor = nil
	for _, d in def.Decor or {} do
		local parent = if d.Link and lastDecor then lastDecor else model:FindFirstChild(d.P)
		if parent and parent:IsA("BasePart") then
			local part = Instance.new("Part")
			lastDecor = part
			part.Name = "Decor"
			if d.Sh == "Ball" then
				part.Shape = Enum.PartType.Ball
			elseif d.Sh == "Cyl" then
				part.Shape = Enum.PartType.Cylinder
			else
				part.Shape = Enum.PartType.Block
			end
			part.Size = d.S
			part.Color = resolveColor(def, d.C)
			part.Material = if d.N then Enum.Material.Neon else resolveMaterial(d.M, baseMat)
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			part.CastShadow = false

			local offset = CFrame.new(d.O) * CFrame.Angles(math.rad(d.R.X), math.rad(d.R.Y), math.rad(d.R.Z))
			local dynamic = d.Sway or d.N or ((d.P == "Torso" or d.P == "Head") and d.O and d.O.Z > 0.45)

			local w = Instance.new("Weld")
			w.Name = "DecorWeld"
			w.Part0 = parent
			w.Part1 = part
			w.C0 = offset
			if dynamic then
				w:SetAttribute("SwayAmp", d.SwayAmp or (if d.N then 0.08 else 0.05))
				w:SetAttribute("SwaySpeed", d.SwaySpeed or (if d.N then 3.2 else 2.4))
				w:SetAttribute("Phase", d.Phase or ((d.O and (d.O.X + d.O.Y) or 0) * 1.3))
				if d.Hinge then
					w:SetAttribute("Hinge", d.Hinge)
				end
				if d.Follow then
					w:SetAttribute("Follow", d.Follow)
				end
			end

			if assemble then
				local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1))
				if dir.Magnitude < 0.2 then
					dir = Vector3.new(0, 1, 0)
				end
				local far = dir.Unit * rng:NextNumber(14, 24)
				local spin = CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3))
				w.C0 = CFrame.new(far) * offset * spin
				part.Transparency = 1
				index += 1
				local delayT = index * 0.07
				local dur = 0.75
				finishAt = math.max(finishAt, delayT + dur)
				task.delay(delayT, function()
					if not part.Parent then
						return
					end
					local info = TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					TweenService:Create(w, info, { C0 = offset }):Play()
					TweenService:Create(part, TweenInfo.new(dur * 0.5), { Transparency = 0 }):Play()
				end)
				task.delay(delayT + dur + 0.05, function()
					if w.Parent and dynamic then
						w.Name = "DynamicDecorWeld"
					end
				end)
			elseif dynamic then
				w.Name = "DynamicDecorWeld"
			end

			part.Parent = folder
			w.Parent = part
		end
	end

	local function late(fn)
		if assemble then
			task.delay(finishAt, fn)
		else
			fn()
		end
	end
	late(function()
		if def.Aura then
			local root = model:FindFirstChild("HumanoidRootPart")
			if root and not root:FindFirstChild("AlienAura") then
				makeAura(root, def.Aura)
			end
		end
		local torso = model:FindFirstChild("Torso")
		if def.IsHuman ~= true and torso and not torso:FindFirstChild("AlienLight") then
			local light = Instance.new("PointLight")
			light.Name = "AlienLight"
			light.Color = def.Accent or Color3.new(1, 1, 1)
			light.Range = 12
			light.Brightness = 0.9
			light.Parent = torso
		end
	end)
	return finishAt
end

function AlienMorph.ApplyHuman(model, preview)
	AlienMorph.Apply(model, OmniConfig.Human, preview)
end

return AlienMorph
