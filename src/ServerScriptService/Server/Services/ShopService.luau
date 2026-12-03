--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local BagConfig = require(ReplicatedStorage.Shared.Config.BagConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)

export type ComputedStats = {
	AD: number,
	AP: number,
	MaxHP: number,
	BonusHP: number,
	AbilityHaste: number,
	CritChance: number,
	WalkSpeed: number,
	Passives: { [string]: boolean },
}

type PlayerInventory = {
	Gold: number,
	Items: { string },
	Bag: { [string]: number }, -- Quà tặng / Đồ ăn / Vật phẩm / Nguyên liệu: [itemId] = số lượng
}

local ShopService = {}

local inventories: { [Player]: PlayerInventory } = {}
local shopActionRemote: RemoteEvent
local shopSyncRemote: RemoteEvent

local function getOrCreateInventory(player: Player): PlayerInventory
	local inv = inventories[player]
	if not inv then
		inv = {
			Gold = ItemConfig.StartingGold,
			Items = {},
			Bag = table.clone(BagConfig.StartingBag),
		}
		inventories[player] = inv
	end
	return inv
end

-- Chỉ số gốc theo nhân vật (Võ Sư hoặc Người Hóa Thân – theo alien đang biến)
local function getBaseStats(player: Player): any
	local char = player.Character
	if char and char:GetAttribute("ClassId") == "Omni" then
		local alienId = char:GetAttribute("AlienId")
		local b: any = if alienId then OmniConfig.ById[alienId] else nil
		b = b or OmniConfig.BaseForm
		return { MaxHealth = b.MaxHealth, AD = b.AD, AP = b.AP, Haste = b.Haste or 0, Crit = b.Crit or 0.05, WalkSpeed = b.WalkSpeed }
	end
	if char and char:GetAttribute("ClassId") == PhantomConfig.ClassId then
		return {
			MaxHealth = PhantomConfig.MaxHealth,
			AD = PhantomConfig.AD,
			AP = PhantomConfig.AP,
			Haste = PhantomConfig.Haste,
			Crit = PhantomConfig.Crit,
			WalkSpeed = PhantomConfig.WalkSpeed,
		}
	end
	if char and char:GetAttribute("ClassId") == ChronoConfig.ClassId then
		return {
			MaxHealth = ChronoConfig.MaxHealth,
			AD = ChronoConfig.AD,
			AP = ChronoConfig.AP,
			Haste = ChronoConfig.Haste,
			Crit = ChronoConfig.Crit,
			WalkSpeed = ChronoConfig.WalkSpeed,
		}
	end
	if char and char:GetAttribute("ClassId") == GunslingerConfig.ClassId then
		return {
			MaxHealth = GunslingerConfig.MaxHealth,
			AD = GunslingerConfig.AD,
			AP = GunslingerConfig.AP,
			Haste = GunslingerConfig.Haste,
			Crit = GunslingerConfig.Crit,
			WalkSpeed = GunslingerConfig.WalkSpeed,
		}
	end
	return {
		MaxHealth = BrawlerConfig.MaxHealth,
		AD = BrawlerConfig.BaseAD,
		AP = BrawlerConfig.BaseAP,
		Haste = BrawlerConfig.BaseAbilityHaste,
		Crit = BrawlerConfig.BaseCritChance,
		WalkSpeed = BrawlerConfig.BaseWalkSpeed,
	}
end

function ShopService.GetPlayerStats(player: Player): ComputedStats
	local inv = getOrCreateInventory(player)

	local base = getBaseStats(player)
	local ad = base.AD
	local ap = base.AP
	local bonusHp = 0
	local haste = base.Haste
	local crit = base.Crit
	local speed = base.WalkSpeed
	local passives: { [string]: boolean } = {}

	for _, itemId in inv.Items do
		local def = ItemConfig.ById[itemId]
		if def then
			passives[itemId] = true
			local st = def.Stats
			ad += st.AD or 0
			ap += st.AP or 0
			bonusHp += st.HP or 0
			haste += st.AbilityHaste or 0
			crit += st.CritChance or 0
			speed += st.MoveSpeed or 0
		end
	end

	-- Mũ Phù Thủy Rabadon: +35% tổng AP
	if passives["RabadonsDeathcap"] then
		ap = math.round(ap * 1.35)
	end

	-- Overdrive buff từ chiêu F
	local char = player.Character
	local overdriveUntil = if char then ((char:GetAttribute("OverdriveUntil") :: number?) or 0) else 0
	if os.clock() < overdriveUntil then
		ad += BrawlerConfig.Overdrive.BonusAD
		ap += BrawlerConfig.Overdrive.BonusAP
		speed += BrawlerConfig.Overdrive.SpeedBonus
	end

	-- Bước Chân Bóng Ma từ Kiếm Ma Youmuu
	local ghostUntil = if char then ((char:GetAttribute("GhostbladeUntil") :: number?) or 0) else 0
	if os.clock() < ghostUntil then
		speed += 8
	end

	-- Buff từ chiêu alien (Người Hóa Thân)
	if char and os.clock() < ((char:GetAttribute("OmniBuffUntil") :: number?) or 0) then
		ad += (char:GetAttribute("OmniBuffAD") :: number?) or 0
		ap += (char:GetAttribute("OmniBuffAP") :: number?) or 0
		speed += (char:GetAttribute("OmniBuffSpeed") :: number?) or 0
		haste += (char:GetAttribute("OmniBuffHaste") :: number?) or 0
	end

	return {
		AD = ad,
		AP = ap,
		MaxHP = base.MaxHealth + bonusHp,
		BonusHP = bonusHp,
		AbilityHaste = haste,
		CritChance = math.clamp(crit, 0, 1),
		WalkSpeed = speed,
		Passives = passives,
	}
end

function ShopService.ApplyStatsToCharacter(player: Player, character: Model?): ()
	local char = character or player.Character
	if not char or not char.Parent then
		return
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local stats = ShopService.GetPlayerStats(player)
	local oldMax = math.max(humanoid.MaxHealth, 1)
	local hpDelta = stats.MaxHP - oldMax
	humanoid.MaxHealth = stats.MaxHP
	if hpDelta > 0 then
		humanoid.Health = math.min(stats.MaxHP, humanoid.Health + hpDelta)
	elseif humanoid.Health > stats.MaxHP then
		humanoid.Health = stats.MaxHP
	end
	humanoid.WalkSpeed = stats.WalkSpeed

	char:SetAttribute("StatAD", stats.AD)
	char:SetAttribute("StatAP", stats.AP)
	char:SetAttribute("StatHaste", stats.AbilityHaste)
	char:SetAttribute("StatCrit", stats.CritChance)
	char:SetAttribute("HasSunfire", stats.Passives["SunfireAegis"] == true)
end

function ShopService.SyncPlayer(player: Player): ()
	if not shopSyncRemote then
		return
	end
	local inv = getOrCreateInventory(player)
	local stats = ShopService.GetPlayerStats(player)
	shopSyncRemote:FireClient(player, {
		Gold = inv.Gold,
		Items = inv.Items,
		Bag = inv.Bag,
		Stats = stats,
	})
end

function ShopService.AddGold(player: Player, amount: number): ()
	if amount <= 0 or not player.Parent then
		return
	end
	local inv = getOrCreateInventory(player)
	inv.Gold += math.round(amount)
	ShopService.SyncPlayer(player)
end

function ShopService.GetInventory(player: Player): PlayerInventory
	return getOrCreateInventory(player)
end

-- Thêm vật phẩm vào túi phụ (dùng cho nhặt đồ, phần thưởng, quà tặng...). Trả về số lượng thực sự đã thêm.
function ShopService.AddBagItem(player: Player, itemId: string, amount: number): number
	local def = BagConfig.ById[itemId]
	if not def or amount < 1 or not player.Parent then
		return 0
	end
	local inv = getOrCreateInventory(player)
	local current = inv.Bag[itemId] or 0
	local newCount = math.min(current + math.floor(amount), def.StackMax)
	inv.Bag[itemId] = newCount
	ShopService.SyncPlayer(player)
	return newCount - current
end

local function sendToast(player: Player, text: string, isError: boolean): ()
	if shopSyncRemote then
		shopSyncRemote:FireClient(player, { Toast = text, IsError = isError })
	end
end

local function useBagItem(player: Player, inv: PlayerInventory, itemId: string): ()
	local def = BagConfig.ById[itemId]
	if not def then
		return
	end
	local count = inv.Bag[itemId] or 0
	if count <= 0 then
		return
	end

	local use = def.Use
	if not use then
		sendToast(player, string.format("%s không thể dùng trực tiếp.", def.Name), true)
		return
	end

	local message: string
	if use.Kind == "Heal" then
		local char = player.Character
		local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if not humanoid or humanoid.Health <= 0 then
			sendToast(player, "Không thể dùng lúc này!", true)
			return
		end
		if humanoid.Health >= humanoid.MaxHealth then
			sendToast(player, "Máu đã đầy!", true)
			return
		end
		local before = humanoid.Health
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + use.Amount)
		message = string.format("Đã dùng %s (+%d máu)", def.Name, math.round(humanoid.Health - before))
	elseif use.Kind == "Gold" then
		inv.Gold += use.Amount
		message = string.format("Đã mở %s (+%dg)", def.Name, use.Amount)
	else
		return
	end

	if count - 1 <= 0 then
		inv.Bag[itemId] = nil
	else
		inv.Bag[itemId] = count - 1
	end
	ShopService.SyncPlayer(player)
	sendToast(player, message, false)
end

local function spawnMerchantNpc(): ()
	local world = Workspace:FindFirstChild("World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "World"
		world.Parent = Workspace
	end

	local existing = world:FindFirstChild("ShopMerchant")
	if existing then
		existing:Destroy()
	end

	local npc = Instance.new("Model")
	npc.Name = "ShopMerchant"

	local basePos = Vector3.new(-15, 3, -7)
	local lookTarget = Vector3.new(0, 3, 0)
	local baseCF = CFrame.lookAt(basePos, lookTarget)

	local function makePart(name: string, size: Vector3, offsetCF: CFrame, color: Color3, material: Enum.Material, canCollide: boolean): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material
		p.Anchored = true
		p.CanCollide = canCollide
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = baseCF * offsetCF
		p.Parent = npc
		return p
	end

	-- Quầy hàng & bệ đá
	makePart("Pedestal", Vector3.new(6.5, 0.5, 4.5), CFrame.new(0, -2.75, -1.2), Color3.fromRGB(58, 62, 74), Enum.Material.Slate, true)
	makePart("Counter", Vector3.new(5.2, 2.2, 1.5), CFrame.new(0, -1.5, -2.4), Color3.fromRGB(82, 54, 34), Enum.Material.WoodPlanks, true)
	makePart("CounterTrim", Vector3.new(5.3, 0.2, 1.6), CFrame.new(0, -0.45, -2.4), Color3.fromRGB(255, 190, 65), Enum.Material.Metal, false)
	local orb = makePart("ShopCrystal", Vector3.new(0.85, 0.85, 0.85), CFrame.new(1.8, 0.3, -2.4) * CFrame.Angles(math.rad(45), math.rad(45), 0), Color3.fromRGB(95, 220, 255), Enum.Material.Neon, false)
	local orbLight = Instance.new("PointLight")
	orbLight.Color = Color3.fromRGB(115, 225, 255)
	orbLight.Range = 10
	orbLight.Brightness = 1.2
	orbLight.Parent = orb

	-- Thân NPC Thương Nhân
	local torso = makePart("Torso", Vector3.new(2.1, 2.1, 1.1), CFrame.new(0, 0, 0), Color3.fromRGB(48, 36, 86), Enum.Material.Fabric, true)
	local head = makePart("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), Color3.fromRGB(238, 200, 168), Enum.Material.SmoothPlastic, true)
	local hMesh = Instance.new("SpecialMesh")
	hMesh.MeshType = Enum.MeshType.Head
	hMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	hMesh.Parent = head

	makePart("EyeL", Vector3.new(0.16, 0.14, 0.08), CFrame.new(-0.22, 1.65, -0.6), Color3.fromRGB(95, 220, 255), Enum.Material.Neon, false)
	makePart("EyeR", Vector3.new(0.16, 0.14, 0.08), CFrame.new(0.22, 1.65, -0.6), Color3.fromRGB(95, 220, 255), Enum.Material.Neon, false)
	makePart("HatBrim", Vector3.new(2.5, 0.18, 2.5), CFrame.new(0, 2.2, 0), Color3.fromRGB(64, 45, 110), Enum.Material.Fabric, false)
	makePart("HatTop", Vector3.new(1.3, 1.0, 1.3), CFrame.new(0, 2.75, 0.05) * CFrame.Angles(math.rad(10), 0, 0), Color3.fromRGB(78, 55, 130), Enum.Material.Fabric, false)
	makePart("RobeGoldTrim", Vector3.new(2.18, 0.28, 1.18), CFrame.new(0, -0.75, 0), Color3.fromRGB(255, 195, 65), Enum.Material.Neon, false)
	makePart("LeftArm", Vector3.new(0.95, 1.9, 0.95), CFrame.new(-1.55, 0.05, -0.2) * CFrame.Angles(math.rad(25), 0, 0), Color3.fromRGB(58, 44, 102), Enum.Material.Fabric, false)
	makePart("RightArm", Vector3.new(0.95, 1.9, 0.95), CFrame.new(1.55, 0.05, -0.2) * CFrame.Angles(math.rad(25), 0, 0), Color3.fromRGB(58, 44, 102), Enum.Material.Fabric, false)
	makePart("LeftLeg", Vector3.new(0.95, 1.9, 0.95), CFrame.new(-0.5, -1.9, 0), Color3.fromRGB(28, 26, 38), Enum.Material.Fabric, false)
	makePart("RightLeg", Vector3.new(0.95, 1.9, 0.95), CFrame.new(0.5, -1.9, 0), Color3.fromRGB(28, 26, 38), Enum.Material.Fabric, false)

	-- BillboardGui tên NPC
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "MerchantLabel"
	billboard.Size = UDim2.fromOffset(220, 54)
	billboard.StudsOffset = Vector3.new(0, 2.6, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 70
	billboard.Parent = head

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	bg.BackgroundTransparency = 0.15
	bg.BorderSizePixel = 0
	bg.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 195, 65)
	stroke.Thickness = 1.6
	stroke.Parent = bg

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 0, 26)
	title.Position = UDim2.fromOffset(5, 3)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(255, 210, 90)
	title.Text = "THƯƠNG NHÂN TRANG BỊ"
	title.Parent = bg

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -10, 0, 20)
	sub.Position = UDim2.fromOffset(5, 28)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 11
	sub.TextColor3 = Color3.fromRGB(145, 225, 255)
	sub.Text = "Nhấn [G] hoặc [B] để mở Cửa Hàng"
	sub.Parent = bg

	-- ProximityPrompt (dùng phím G để không trùng chiêu E)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenShopPrompt"
	prompt.ActionText = "Mở Cửa Hàng Trang Bị"
	prompt.ObjectText = "Thương Nhân LoL"
	prompt.KeyboardKeyCode = Enum.KeyCode.G
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso

	prompt.Triggered:Connect(function(player: Player)
		ShopService.SyncPlayer(player)
		shopSyncRemote:FireClient(player, {
			OpenShop = true,
			Gold = getOrCreateInventory(player).Gold,
			Items = getOrCreateInventory(player).Items,
			Stats = ShopService.GetPlayerStats(player),
		})
	end)

	npc.PrimaryPart = torso
	npc.Parent = world
end

local function onShopAction(player: Player, payload: any): ()
	if type(payload) ~= "table" then
		return
	end

	local inv = getOrCreateInventory(player)
	local action = payload.Action

	if action == "RequestSync" then
		ShopService.SyncPlayer(player)
	elseif action == "Buy" then
		local itemId = payload.ItemId
		if type(itemId) ~= "string" then
			return
		end
		local def = ItemConfig.ById[itemId]
		if not def then
			return
		end
		if #inv.Items >= ItemConfig.MaxSlots then
			shopSyncRemote:FireClient(player, {
				Toast = "Đã đủ 4 món trang bị! Hãy bán bớt trước khi mua.",
				IsError = true,
			})
			return
		end
		if inv.Gold < def.Price then
			shopSyncRemote:FireClient(player, {
				Toast = string.format("Không đủ Vàng! Cần %dg.", def.Price),
				IsError = true,
			})
			return
		end

		inv.Gold -= def.Price
		table.insert(inv.Items, itemId)
		ShopService.ApplyStatsToCharacter(player, player.Character)
		ShopService.SyncPlayer(player)
		shopSyncRemote:FireClient(player, {
			Toast = string.format("Đã mua %s!", def.Name),
			IsError = false,
		})
	elseif action == "Sell" then
		local slotIndex = payload.SlotIndex
		if type(slotIndex) ~= "number" then
			return
		end
		local idx = math.floor(slotIndex)
		local itemId = inv.Items[idx]
		if not itemId then
			return
		end
		local def = ItemConfig.ById[itemId]
		table.remove(inv.Items, idx)
		local refund = if def then math.round(def.Price * ItemConfig.SellRefundRatio) else 0
		inv.Gold += refund
		ShopService.ApplyStatsToCharacter(player, player.Character)
		ShopService.SyncPlayer(player)
		if def then
			shopSyncRemote:FireClient(player, {
				Toast = string.format("Đã bán %s (+%dg)", def.Name, refund),
				IsError = false,
			})
		end
	elseif action == "UseItem" then
		local itemId = payload.ItemId
		if type(itemId) ~= "string" then
			return
		end
		useBagItem(player, inv, itemId)
	end
end

function ShopService.Init(): ()
	local remoteFolder = ReplicatedStorage:WaitForChild("Remote", 10)
	assert(remoteFolder, "[ShopService] Không tìm thấy ReplicatedStorage.Remote")

	local actionObj = remoteFolder:WaitForChild("ShopAction", 10)
	local syncObj = remoteFolder:WaitForChild("ShopSync", 10)
	assert(actionObj and actionObj:IsA("RemoteEvent"), "[ShopService] Thiếu RemoteEvent ShopAction")
	assert(syncObj and syncObj:IsA("RemoteEvent"), "[ShopService] Thiếu RemoteEvent ShopSync")

	shopActionRemote = actionObj
	shopSyncRemote = syncObj

	shopActionRemote.OnServerEvent:Connect(onShopAction)
	spawnMerchantNpc()

	Players.PlayerRemoving:Connect(function(player: Player)
		inventories[player] = nil
	end)
end

return ShopService
