--!strict

local Workspace = game:GetService("Workspace")

export type DummySpec = {
	Name: string,
	DisplayName: string,
	Position: Vector3,
	MaxHealth: number,
	Scale: number,
	BodyColor: Color3,
	ArmorColor: Color3,
	KnockbackResistance: number,
	Wander: { Center: Vector3, Radius: number, Speed: number }?,
}

local DummyService = {}

local DUMMY_SPECS: { DummySpec } = {
	{
		Name = "TrainingDummy_Normal",
		DisplayName = "Bao Cát Tập Đánh",
		Position = Vector3.new(-7, 3, -20),
		MaxHealth = 350,
		Scale = 1.0,
		BodyColor = Color3.fromRGB(224, 195, 148),
		ArmorColor = Color3.fromRGB(205, 85, 55),
		KnockbackResistance = 0,
	},
	{
		Name = "TrainingDummy_Heavy",
		DisplayName = "Thiết Giáp Võ Nhân",
		Position = Vector3.new(7, 3.6, -20),
		MaxHealth = 1000,
		Scale = 1.25,
		BodyColor = Color3.fromRGB(165, 175, 190),
		ArmorColor = Color3.fromRGB(58, 66, 82),
		KnockbackResistance = 0.65,
	},
	-- BOSS đi dạo quanh một điểm gần chỗ spawn (0,0.5,0)
	{
		Name = "Boss_Wanderer",
		DisplayName = "Quỷ Vương Hộ Pháp",
		Position = Vector3.new(25, 7, 15),
		MaxHealth = 4000,
		Scale = 2.2,
		BodyColor = Color3.fromRGB(120, 60, 150),
		ArmorColor = Color3.fromRGB(45, 20, 60),
		KnockbackResistance = 0.9,
		Wander = { Center = Vector3.new(25, 0, 15), Radius = 14, Speed = 9 },
	},
}

local function getDummiesFolder(): Folder
	local world = Workspace:FindFirstChild("World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "World"
		world.Parent = Workspace
	end

	local dummies = world:FindFirstChild("Dummies")
	if not dummies or not dummies:IsA("Folder") then
		local folder = Instance.new("Folder")
		folder.Name = "Dummies"
		folder.Parent = world
		return folder
	end

	return dummies
end

local function createLimb(
	parent: Model,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = canCollide
	part.Parent = parent
	return part
end

local function weldParts(part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame, jointName: string): Motor6D
	local motor = Instance.new("Motor6D")
	motor.Name = jointName
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.C1 = c1
	motor.Parent = part0
	return motor
end

local function createHealthBillboard(head: BasePart, displayName: string, humanoid: Humanoid): ()
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DummyHealthGui"
	billboard.Size = UDim2.fromOffset(170, 48)
	billboard.StudsOffset = Vector3.new(0, 2.8, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 80
	billboard.Parent = head

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	bg.BackgroundTransparency = 0.2
	bg.BorderSizePixel = 0
	bg.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 145, 55)
	stroke.Thickness = 1.5
	stroke.Parent = bg

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -10, 0, 20)
	nameLabel.Position = UDim2.fromOffset(5, 2)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 13
	nameLabel.TextColor3 = Color3.fromRGB(255, 240, 220)
	nameLabel.Text = displayName
	nameLabel.Parent = bg

	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(1, -16, 0, 12)
	barBack.Position = UDim2.new(0, 8, 0, 26)
	barBack.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	barBack.BorderSizePixel = 0
	barBack.Parent = bg

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 5)
	barCorner.Parent = barBack

	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(235, 78, 55)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 5)
	fillCorner.Parent = barFill

	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 10
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.Text = string.format("%d / %d", math.ceil(humanoid.Health), math.ceil(humanoid.MaxHealth))
	hpText.Parent = barBack

	local function refreshBar()
		local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		barFill.Size = UDim2.fromScale(ratio, 1)
		hpText.Text = string.format("%d / %d", math.max(0, math.ceil(humanoid.Health)), math.ceil(humanoid.MaxHealth))
	end

	humanoid.HealthChanged:Connect(refreshBar)
end

local function spawnDummy(spec: DummySpec): Model
	local s = spec.Scale
	local model = Instance.new("Model")
	model.Name = spec.Name

	local root = createLimb(model, "HumanoidRootPart", Vector3.new(2 * s, 2 * s, 1 * s), spec.ArmorColor, Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	root.CFrame = CFrame.new(spec.Position)

	local torso = createLimb(model, "Torso", Vector3.new(2 * s, 2 * s, 1 * s), spec.ArmorColor, Enum.Material.SmoothPlastic, true)
	local head = createLimb(model, "Head", Vector3.new(1.2 * s, 1.2 * s, 1.2 * s), spec.BodyColor, Enum.Material.SmoothPlastic, true)
	local leftArm = createLimb(model, "Left Arm", Vector3.new(1 * s, 2 * s, 1 * s), spec.BodyColor, Enum.Material.SmoothPlastic, false)
	local rightArm = createLimb(model, "Right Arm", Vector3.new(1 * s, 2 * s, 1 * s), spec.BodyColor, Enum.Material.SmoothPlastic, false)
	local leftLeg = createLimb(model, "Left Leg", Vector3.new(1 * s, 2 * s, 1 * s), spec.ArmorColor, Enum.Material.SmoothPlastic, false)
	local rightLeg = createLimb(model, "Right Leg", Vector3.new(1 * s, 2 * s, 1 * s), spec.ArmorColor, Enum.Material.SmoothPlastic, false)

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head

	-- Dải băng mắt võ sĩ để nhận diện hướng mặt
	local headband = createLimb(model, "Headband", Vector3.new(1.28 * s, 0.28 * s, 1.28 * s), Color3.fromRGB(255, 110, 40), Enum.Material.Neon, false)
	local bandWeld = Instance.new("WeldConstraint")
	bandWeld.Part0 = head
	bandWeld.Part1 = headband
	bandWeld.Parent = headband
	headband.CFrame = head.CFrame * CFrame.new(0, 0.25 * s, 0)

	weldParts(root, torso, CFrame.new(0, 0, 0), CFrame.new(0, 0, 0), "RootJoint")
	weldParts(torso, head, CFrame.new(0, 1.5 * s, 0), CFrame.new(0, 0, 0), "Neck")
	weldParts(torso, leftArm, CFrame.new(-1.5 * s, 0.5 * s, 0), CFrame.new(0, 0.5 * s, 0), "Left Shoulder")
	weldParts(torso, rightArm, CFrame.new(1.5 * s, 0.5 * s, 0), CFrame.new(0, 0.5 * s, 0), "Right Shoulder")
	-- khớp hông đặt ở đỉnh chân (vị trí chân không đổi) để vung chân được
	local leftHip = weldParts(torso, leftLeg, CFrame.new(-0.5 * s, -1 * s, 0), CFrame.new(0, 1 * s, 0), "Left Hip")
	local rightHip = weldParts(torso, rightLeg, CFrame.new(0.5 * s, -1 * s, 0), CFrame.new(0, 1 * s, 0), "Right Hip")

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = spec.MaxHealth
	humanoid.Health = spec.MaxHealth
	humanoid.WalkSpeed = 0
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = root
	model:SetAttribute("IsDummy", true)
	model:SetAttribute("KnockbackResistance", spec.KnockbackResistance)
	model:SetAttribute("LastHitTime", 0)
	model:PivotTo(CFrame.new(spec.Position) * CFrame.Angles(0, math.pi, 0))

	createHealthBillboard(head, spec.DisplayName, humanoid)

	model.Parent = getDummiesFolder()

	-- BOSS: đi dạo ngẫu nhiên quanh tâm, vung chân theo tốc độ
	if spec.Wander then
		local w = spec.Wander
		humanoid.WalkSpeed = w.Speed
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
		task.spawn(function()
			while model.Parent and humanoid.Health > 0 do
				local ang = math.random() * math.pi * 2
				local r = math.sqrt(math.random()) * w.Radius
				local goal = w.Center + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
				humanoid:MoveTo(goal)
				local t0 = os.clock()
				while model.Parent and humanoid.Health > 0 and os.clock() - t0 < 8 do
					local d = root.Position - goal
					if Vector3.new(d.X, 0, d.Z).Magnitude < 3 then
						break
					end
					task.wait(0.2)
				end
				humanoid:MoveTo(root.Position)
				task.wait(1 + math.random() * 2)
			end
		end)
		task.spawn(function()
			local phase = 0
			while model.Parent and humanoid.Health > 0 do
				local v = root.AssemblyLinearVelocity
				local speed = Vector3.new(v.X, 0, v.Z).Magnitude
				phase += 0.05 * speed * 0.7
				local amp = math.clamp(speed / w.Speed, 0, 1) * 0.7
				leftHip.Transform = CFrame.Angles(math.sin(phase) * amp, 0, 0)
				rightHip.Transform = CFrame.Angles(-math.sin(phase) * amp, 0, 0)
				task.wait(0.05)
			end
		end)
	end

	-- Tự hồi máu sau 4.5s không bị đánh
	task.spawn(function()
		while model.Parent and humanoid.Health > 0 do
			task.wait(0.5)
			local lastHit = (model:GetAttribute("LastHitTime") :: number?) or 0
			if os.clock() - lastHit >= 4.5 and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.2)
			end
		end
	end)

	-- Hồi sinh khi bị hạ gục
	humanoid.Died:Connect(function()
		task.delay(2.5, function()
			if model.Parent then
				model:Destroy()
			end
			spawnDummy(spec)
		end)
	end)

	return model
end

function DummyService.Init(): ()
	local dummiesFolder = getDummiesFolder()
	dummiesFolder:ClearAllChildren()

	for _, spec in DUMMY_SPECS do
		spawnDummy(spec)
	end
end

return DummyService
