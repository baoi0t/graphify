--!strict
-- Khóa mục tiêu kiểu Dark Souls: phím O / ButtonR3 bật-tắt, con lăn chuột đổi mục tiêu.
-- Script này chỉ lo CHỌN mục tiêu + biểu tượng + điều kiện nhả; camera do CameraController xử lý.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LockOnController = {}

local localPlayer = Players.LocalPlayer

local MAX_RANGE = 60
local BREAK_RANGE = 80
local LOS_TIMEOUT = 2
local AIM_HEIGHT = Vector3.new(0, 0.8, 0)

type Candidate = {
	model: Model,
	screen: Vector2,
	score: number,
}

local currentTarget: Model? = nil
local lostSightSince: number? = nil
local marker: BillboardGui? = nil
local initialized = false

local function getRoot(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return model.PrimaryPart
end

local function isValid(model: Model?): boolean
	if not model or not model.Parent then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end
	return getRoot(model) ~= nil
end

local function hasLineOfSight(model: Model): boolean
	local camera = Workspace.CurrentCamera
	local char = localPlayer.Character
	local root = getRoot(model)
	if not camera or not char or not root then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { char, model }
	local vfx = Workspace:FindFirstChild("CombatVFX")
	if vfx then
		table.insert(exclude, vfx)
	end
	params.FilterDescendantsInstances = exclude
	local origin = camera.CFrame.Position
	local hit = Workspace:Raycast(origin, (root.Position + AIM_HEIGHT) - origin, params)
	return hit == nil
end

local function destroyMarker(): ()
	if marker then
		marker:Destroy()
		marker = nil
	end
end

local function createMarker(model: Model): ()
	destroyMarker()
	local root = getRoot(model)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not root or not playerGui then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "LockOnMarker"
	gui.Adornee = root
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(46, 46)
	gui.StudsOffsetWorldSpace = AIM_HEIGHT
	gui.ResetOnSpawn = false

	local ring = Instance.new("Frame")
	ring.Size = UDim2.fromScale(1, 1)
	ring.BackgroundTransparency = 1
	ring.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 70, 70)
	stroke.Thickness = 3
	stroke.Parent = ring

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
	dot.BorderSizePixel = 0
	dot.Parent = ring
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = dot

	gui.Parent = playerGui
	marker = gui
end

local function setTarget(model: Model?): ()
	currentTarget = model
	lostSightSince = nil
	if model then
		createMarker(model)
	else
		destroyMarker()
	end
end

local function gatherCandidates(relaxed: boolean?): { Candidate }
	local out: { Candidate } = {}
	local camera = Workspace.CurrentCamera
	local char = localPlayer.Character
	local myRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not camera or not char or not myRoot or not myRoot:IsA("BasePart") then
		return out
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local parts = Workspace:GetPartBoundsInRadius(myRoot.Position, MAX_RANGE, params)

	local seen: { [Model]: boolean } = {}
	local viewport = camera.ViewportSize
	local center = viewport / 2

	for _, part in parts do
		local model: Model? = part:FindFirstAncestorOfClass("Model")
		while model and not model:FindFirstChildOfClass("Humanoid") do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and not seen[model] then
			seen[model] = true
			if isValid(model) then
				local root = getRoot(model) :: BasePart
				local aimPos = root.Position + AIM_HEIGHT
				local sp, onScreen = camera:WorldToViewportPoint(aimPos)
				-- relaxed: không cần nằm trong màn hình/thấy thẳng, chọn theo khoảng cách gần nhất
				local visible = (onScreen and sp.Z > 0 and hasLineOfSight(model))
				if visible or relaxed then
					local screen = Vector2.new(sp.X, sp.Y)
					local dist = (root.Position - myRoot.Position).Magnitude
					local score = (screen - center).Magnitude / viewport.Y + dist * 0.004
					if not visible then
						score = 100 + dist
					end
					table.insert(out, { model = model, screen = screen, score = score })
				end
			end
		end
	end

	table.sort(out, function(a: Candidate, b: Candidate)
		return a.score < b.score
	end)
	return out
end

local function acquire(): ()
	local list = gatherCandidates()
	if #list == 0 then
		-- Không có ai trong khung hình → khóa mục tiêu gần nhất (camera tự xoay tới)
		list = gatherCandidates(true)
	end
	if #list > 0 then
		setTarget(list[1].model)
	end
end

local function switchTarget(direction: number): ()
	local cur = currentTarget
	if not cur then
		return
	end
	local list = gatherCandidates()
	local curScreen: Vector2? = nil
	for _, c in list do
		if c.model == cur then
			curScreen = c.screen
		end
	end
	if not curScreen then
		return
	end
	local best: Model? = nil
	local bestDx = math.huge
	for _, c in list do
		if c.model ~= cur then
			local dx = (c.screen.X - (curScreen :: Vector2).X) * direction
			if dx > 0 and dx < bestDx then
				bestDx = dx
				best = c.model
			end
		end
	end
	if best then
		setTarget(best)
	end
end

function LockOnController.GetTarget(): Model?
	if currentTarget and isValid(currentTarget) then
		return currentTarget
	end
	return nil
end

function LockOnController.GetTargetPos(): Vector3?
	local target = LockOnController.GetTarget()
	if not target then
		return nil
	end
	local root = getRoot(target)
	if not root then
		return nil
	end
	return root.Position + AIM_HEIGHT
end

function LockOnController.Toggle(): ()
	if currentTarget then
		setTarget(nil)
	else
		acquire()
	end
end

function LockOnController.Init(): ()
	if initialized then
		return
	end
	initialized = true

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Y or input.KeyCode == Enum.KeyCode.ButtonR3 then
			LockOnController.Toggle()
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not currentTarget then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			switchTarget(if input.Position.Z > 0 then 1 else -1)
		end
	end)

	localPlayer.CharacterAdded:Connect(function()
		setTarget(nil)
	end)

	RunService.Heartbeat:Connect(function()
		local target = currentTarget
		if not target then
			return
		end
		local char = localPlayer.Character
		local myRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local myHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if not myRoot or not myRoot:IsA("BasePart") or not myHum or myHum.Health <= 0 then
			setTarget(nil)
			return
		end
		local root = getRoot(target)
		if not isValid(target) or not root then
			-- Mục tiêu chết/biến mất: tự chuyển sang mục tiêu gần nhất (kiểu Souls), không có thì nhả khóa
			setTarget(nil)
			local nextList = gatherCandidates(true)
			if #nextList > 0 then
				setTarget(nextList[1].model)
			end
			return
		end
		if (root.Position - myRoot.Position).Magnitude > BREAK_RANGE then
			setTarget(nil)
			return
		end
		if hasLineOfSight(target) then
			lostSightSince = nil
		else
			local now = os.clock()
			if not lostSightSince then
				lostSightSince = now
			elseif now - (lostSightSince :: number) > LOS_TIMEOUT then
				setTarget(nil)
			end
		end
	end)
end

return LockOnController
