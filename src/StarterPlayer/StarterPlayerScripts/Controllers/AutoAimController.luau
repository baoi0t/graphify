--!strict
-- Tự ngắm: khi bấm M1 / chiêu, nhân vật tự quay về mục tiêu phù hợp nhất.
-- Mục tiêu = gần nhất, nhưng mục tiêu mình đánh trúng nhiều trong một khoảng thời gian được ưu tiên (đang giao tranh).
-- Khóa mục tiêu (phím O) luôn được ưu tiên: khi đang khóa thì không can thiệp.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LockOnController = require(script.Parent:WaitForChild("LockOnController") :: ModuleScript)

local AutoAimController = {}

local localPlayer = Players.LocalPlayer

local CONFIG = {
	Enabled = true,
	Range = 45, -- chỉ tự ngắm mục tiêu trong tầm này (studs)
	Window = 5, -- cửa sổ thời gian tính "giao tranh" (giây)
	HitBonus = 8, -- mỗi đòn trúng trong cửa sổ trừ bấy nhiêu studs khỏi điểm khoảng cách
	MaxHitsCounted = 6, -- tối đa số đòn tính bonus (tránh một mục tiêu đè hết)
	StickTime = 0.6, -- giữ mục tiêu cũ tối thiểu bấy lâu để không giật qua lại
	StickBonus = 6, -- thưởng cho mục tiêu đang được chọn
	AimHeight = Vector3.new(0, 0.8, 0),
}

local hitLog: { [Model]: { number } } = {}
local lastPick: Model? = nil
local lastPickAt = 0
local activeModel: Model? = nil -- mục tiêu của lần Resolve gần nhất (để tay súng gióng theo)
local activeAt = 0
local ACTIVE_TTL = 1.2

local function getRoot(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return model.PrimaryPart
end

local function isAlive(model: Model?): boolean
	if not model or not model.Parent then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and getRoot(model) ~= nil
end

-- Số đòn đã đánh trúng model trong cửa sổ thời gian (đồng thời dọn mốc cũ)
local function recentHits(model: Model, now: number): number
	local list = hitLog[model]
	if not list then
		return 0
	end
	local kept: { number } = {}
	for _, t in list do
		if now - t <= CONFIG.Window then
			table.insert(kept, t)
		end
	end
	if #kept == 0 then
		hitLog[model] = nil
	else
		hitLog[model] = kept
	end
	return math.min(#kept, CONFIG.MaxHitsCounted)
end

-- Ghi nhận mình vừa đánh trúng model (gọi từ HitImpact có Attacker == localPlayer)
function AutoAimController.RecordHit(model: Model?): ()
	if not model or model == localPlayer.Character then
		return
	end
	local list = hitLog[model]
	if not list then
		list = {}
		hitLog[model] = list
	end
	table.insert(list :: { number }, os.clock())
end

-- Chọn mục tiêu tốt nhất quanh nhân vật, nil nếu không có
function AutoAimController.PickTarget(): Model?
	local char = localPlayer.Character
	local myRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not char or not myRoot or not myRoot:IsA("BasePart") then
		return nil
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { char }
	local vfx = Workspace:FindFirstChild("CombatVFX")
	if vfx then
		table.insert(exclude, vfx)
	end
	params.FilterDescendantsInstances = exclude
	local parts = Workspace:GetPartBoundsInRadius(myRoot.Position, CONFIG.Range, params)

	local now = os.clock()
	local seen: { [Model]: boolean } = {}
	local best: Model? = nil
	local bestScore = math.huge

	for _, part in parts do
		local model: Model? = part:FindFirstAncestorOfClass("Model")
		while model and not model:FindFirstChildOfClass("Humanoid") do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and not seen[model] then
			seen[model] = true
			if isAlive(model) then
				local root = getRoot(model) :: BasePart
				local dist = (root.Position - myRoot.Position).Magnitude
				if dist <= CONFIG.Range then
					local score = dist - recentHits(model, now) * CONFIG.HitBonus
					if model == lastPick and now - lastPickAt <= CONFIG.StickTime then
						score -= CONFIG.StickBonus
					end
					if score < bestScore then
						bestScore = score
						best = model
					end
				end
			end
		end
	end

	if best ~= lastPick then
		lastPick = best
	end
	if best then
		lastPickAt = now
	end
	return best
end

-- Hướng ngắm cuối cùng: có mục tiêu thì hướng từ nhân vật tới mục tiêu, không thì giữ hướng camera
function AutoAimController.Resolve(fallbackDir: Vector3): Vector3
	if not CONFIG.Enabled or LockOnController.GetTarget() ~= nil then
		return fallbackDir
	end
	local char = localPlayer.Character
	local myRoot = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not myRoot or not myRoot:IsA("BasePart") then
		return fallbackDir
	end
	local target = AutoAimController.PickTarget()
	if not target then
		activeModel = nil
		return fallbackDir
	end
	local root = getRoot(target)
	if not root then
		activeModel = nil
		return fallbackDir
	end
	activeModel = target
	activeAt = os.clock()
	local delta = (root.Position + CONFIG.AimHeight) - myRoot.Position
	if delta.Magnitude < 0.5 then
		return fallbackDir
	end
	return delta.Unit
end

-- Điểm ngắm thế giới của mục tiêu tự ngắm vừa chọn (nil nếu không có / hết hạn / đang khóa O)
function AutoAimController.GetAimPoint(): Vector3?
	if not CONFIG.Enabled or LockOnController.GetTarget() ~= nil then
		return nil
	end
	if not activeModel or os.clock() - activeAt > ACTIVE_TTL or not isAlive(activeModel) then
		return nil
	end
	local root = getRoot(activeModel)
	if not root then
		return nil
	end
	return root.Position + CONFIG.AimHeight
end

-- Có mục tiêu tự ngắm đang hiệu lực không (để các hệ khác biết mà không dùng hướng camera)
function AutoAimController.HasTarget(): boolean
	if not CONFIG.Enabled or LockOnController.GetTarget() ~= nil then
		return false
	end
	return AutoAimController.PickTarget() ~= nil
end

function AutoAimController.SetEnabled(on: boolean): ()
	CONFIG.Enabled = on
end

function AutoAimController.Init(): ()
	localPlayer.CharacterAdded:Connect(function()
		table.clear(hitLog)
		lastPick = nil
	end)
end

return AutoAimController
