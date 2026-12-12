--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)
local ManaConfig = require(ReplicatedStorage.Shared.Config.ManaConfig)

local HudController = {}

type SlotVisual = {
	Button: TextButton,
	Overlay: Frame,
	TimerLabel: TextLabel,
	ReadyAt: number,
	Duration: number,
	NameLabel: TextLabel,
	Stroke: UIStroke,
	Badge: TextLabel,
	CostLabel: TextLabel,
}

local localPlayer = Players.LocalPlayer
local slots: { [string]: SlotVisual } = {}
local hpFill: Frame
local hpText: TextLabel
local overdriveLabel: TextLabel
local cursorHintLabel: TextLabel
local statsHudLabel: TextLabel
local goldHudLabel: TextLabel
local classTitleLabel: TextLabel
local classCardStroke: UIStroke
local hintBarLabel: TextLabel
local manaFill: Frame
local manaText: TextLabel
local manaDisplay = 100
local tooltipFrame: Frame
local tooltipTitle: TextLabel
local tooltipMeta: TextLabel
local tooltipDesc: TextLabel
local tooltipScale: TextLabel
local tooltipStroke: UIStroke
local tooltipKey: string? = nil
local rangeParts: { Part } = {}

-- ===== Vùng phạm vi chiêu (hiện dưới chân khi rê chuột lên nút chiêu) =====
local MAX_RANGE_VIS = 120 -- giới hạn vẽ để chiêu tầm cực xa (vd. F Cao Bồi 400) không phủ cả bản đồ

type RangeSpec = {
	Shape: string, -- "Circle" (quanh người) | "Line" (phía trước) | "Cone" (hình quạt) | "Landing" (điểm rơi phía trước)
	Radius: number?,
	Length: number?,
	Width: number?,
	HalfAngle: number?,
	Distance: number?,
}

-- Brawler không có số liệu tầm trong config: lấy theo vùng đánh thật trong CombatService
local BRAWLER_AREAS: { [string]: RangeSpec } = {
	Q = { Shape = "Line", Length = 7.2, Width = 6.2 },
	E = { Shape = "Line", Length = 7.8, Width = 7 },
	R = { Shape = "Circle", Radius = 14 },
	F = { Shape = "Circle", Radius = 20 },
}

-- Suy ra hình dạng vùng từ dữ liệu chiêu (Omni dùng sk.P, class khác dùng trực tiếp sk)
local function getRangeSpec(info: any): RangeSpec?
	if not info then
		return nil
	end
	if info.Area then
		return info.Area
	end
	local dash = info.DashCfg
	if dash then
		return { Shape = "Line", Length = (dash.Speed or 0) * (dash.Duration or 0), Width = 4 }
	end
	local sk = info.Skill
	if not sk then
		return nil
	end
	local p: any = sk.P or sk
	local kind = sk.Kind
	if kind == "Buff" or kind == "Vanish" then
		return nil
	elseif kind == "Fan" then
		return { Shape = "Cone", Length = p.Range, HalfAngle = (p.Spread or 20) / 2 }
	elseif kind == "Cone" then
		return { Shape = "Cone", Length = p.Range, HalfAngle = p.HalfAngle or 30 }
	elseif kind == "Judgement" then
		return { Shape = "Line", Length = p.Range, Width = (p.LockRadius or 2.6) * 2 }
	elseif kind == "Roll" then
		return { Shape = "Line", Length = p.Range, Width = (p.Radius or 1.6) * 2 }
	elseif kind == "Projectile" or kind == "Chain" or kind == "Beam" or kind == "Rush" then
		return { Shape = "Line", Length = p.Range, Width = p.Width or (p.Radius or 1.5) * 2 }
	elseif kind == "Dash" and p.Distance then
		return { Shape = "Line", Length = p.Distance, Width = p.Width or 6 }
	elseif kind == "Dynamite" then
		return { Shape = "Landing", Distance = p.Distance, Radius = p.Radius }
	elseif kind == "Decoy" then
		return { Shape = "Landing", Distance = p.RunDistance, Radius = p.Radius }
	elseif kind == "Blink" and p.Distance then
		return { Shape = "Landing", Distance = p.Distance, Radius = p.Radius or 6 }
	elseif kind == "Slam" or kind == "Zone" then
		local r = p.Radius or (p.Zone and p.Zone.Radius) or (p.Blast and p.Blast.Radius) or 10
		return { Shape = "Landing", Distance = p.Dist or p.Distance or 14, Radius = r }
	elseif kind == "Storm" and not p.CenterSelf then
		return { Shape = "Landing", Distance = p.Dist or p.Distance or 20, Radius = p.Radius }
	elseif kind == "Appear" then
		return { Shape = "Circle", Radius = p.Range }
	end
	local r = p.Radius
	if r and r > 0 then
		return { Shape = "Circle", Radius = r }
	end
	if p.Range and p.Range > 0 then
		return { Shape = "Line", Length = p.Range, Width = 3 }
	end
	return nil
end

-- 3 phần tử dùng chung: [1] đĩa (Cylinder), [2] và [3] thanh (Block)
local function getRangeParts(): (Part, Part, Part)
	if #rangeParts == 0 then
		for i = 1, 3 do
			local p = Instance.new("Part")
			p.Name = "SkillRangeIndicator"
			p.Shape = if i == 1 then Enum.PartType.Cylinder else Enum.PartType.Block
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Transparency = 0.78
			rangeParts[i] = p
		end
	end
	return rangeParts[1], rangeParts[2], rangeParts[3]
end

local function hideRange(): ()
	for _, p in rangeParts do
		if p.Parent then
			p.Parent = nil
		end
	end
end

local function drawRange(spec: RangeSpec, origin: Vector3, forward: Vector3, color: Color3): ()
	local disc, box1, box2 = getRangeParts()
	local flat = Vector3.new(forward.X, 0, forward.Z)
	local fwd = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local useDisc, useBox1, useBox2 = false, false, false

	local function placeDisc(center: Vector3, radius: number)
		local d = math.max(math.min(radius, MAX_RANGE_VIS), 0.5) * 2
		disc.Size = Vector3.new(0.12, d, d)
		disc.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
		useDisc = true
	end
	local function placeBox(part: Part, dir: Vector3, length: number, width: number)
		local len = math.max(math.min(length, MAX_RANGE_VIS), 0.5)
		local center = origin + dir * (len / 2)
		part.Size = Vector3.new(math.max(width, 0.3), 0.12, len)
		part.CFrame = CFrame.lookAt(center, center + dir)
	end

	if spec.Shape == "Circle" then
		placeDisc(origin, spec.Radius or 0)
	elseif spec.Shape == "Line" then
		placeBox(box1, fwd, spec.Length or 0, spec.Width or 3)
		useBox1 = true
	elseif spec.Shape == "Cone" then
		local h = math.rad(spec.HalfAngle or 30)
		local len = spec.Length or 0
		placeBox(box1, CFrame.Angles(0, h, 0):VectorToWorldSpace(fwd), len, 0.5)
		placeBox(box2, CFrame.Angles(0, -h, 0):VectorToWorldSpace(fwd), len, 0.5)
		useBox1, useBox2 = true, true
	elseif spec.Shape == "Landing" then
		local dist = math.min(spec.Distance or 0, MAX_RANGE_VIS)
		placeDisc(origin + fwd * dist, spec.Radius or 0)
		placeBox(box1, fwd, dist, 0.6)
		useBox1 = true
	end

	disc.Color = color
	box1.Color = color
	box2.Color = color
	disc.Parent = if useDisc then Workspace else nil
	box1.Parent = if useBox1 then Workspace else nil
	box2.Parent = if useBox2 then Workspace else nil
end
local slotInfo: { [string]: any } = {}
local lastStats: any = nil
local miniItemSlots: { TextLabel } = {}
local overdriveExpireAt = 0
local onTriggerCallback: ((string) -> ())? = nil
local onShopToggleCallback: (() -> ())? = nil

-- Crosshair elements
local crosshairContainer: Frame
local crosshairTicks: { Frame } = {}
local crosshairDot: Frame
local hitmarkerTicks: { Frame } = {}
local crosshairSpread = 10
local targetSpread = 10
local isTargetHovered = false
local hitmarkerExpireAt = 0

local function createSkillSlot(
	parent: Frame,
	key: string,
	title: string,
	accentColor: Color3,
	layoutOrder: number
): SlotVisual
	local button = Instance.new("TextButton")
	button.Name = "Slot_" .. key
	button.LayoutOrder = layoutOrder
	button.Size = UDim2.fromOffset(78, 78)
	button.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
	button.BackgroundTransparency = 0.1
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = true
	button.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 2
	stroke.Parent = button

	local keyBadge = Instance.new("TextLabel")
	keyBadge.Size = UDim2.fromOffset(38, 20)
	keyBadge.Position = UDim2.fromOffset(5, 5)
	keyBadge.BackgroundColor3 = accentColor
	keyBadge.BorderSizePixel = 0
	keyBadge.Font = Enum.Font.GothamBlack
	keyBadge.TextSize = 11
	keyBadge.TextColor3 = Color3.fromRGB(15, 15, 20)
	keyBadge.Text = key
	keyBadge.Parent = button

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 5)
	badgeCorner.Parent = keyBadge

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -8, 0, 38)
	nameLabel.Position = UDim2.new(0, 4, 1, -42)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 11
	nameLabel.TextWrapped = true
	nameLabel.TextColor3 = Color3.fromRGB(240, 242, 248)
	nameLabel.Text = title
	nameLabel.Parent = button

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 0)
	overlay.Position = UDim2.fromScale(0, 1)
	overlay.AnchorPoint = Vector2.new(0, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
	overlay.BackgroundTransparency = 0.3
	overlay.BorderSizePixel = 0
	overlay.Visible = false
	overlay.ZIndex = 3
	overlay.Parent = button

	local overlayCorner = Instance.new("UICorner")
	overlayCorner.CornerRadius = UDim.new(0, 10)
	overlayCorner.Parent = overlay

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Size = UDim2.fromScale(1, 1)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Font = Enum.Font.GothamBlack
	timerLabel.TextSize = 18
	timerLabel.TextColor3 = Color3.new(1, 1, 1)
	timerLabel.Text = ""
	timerLabel.Visible = false
	timerLabel.ZIndex = 4
	timerLabel.Parent = button

	button.MouseButton1Click:Connect(function()
		if onTriggerCallback then
			onTriggerCallback(key)
		end
	end)

	local costLabel = Instance.new("TextLabel")
	costLabel.Size = UDim2.fromOffset(30, 16)
	costLabel.Position = UDim2.new(1, -34, 0, 6)
	costLabel.BackgroundTransparency = 1
	costLabel.Font = Enum.Font.GothamBlack
	costLabel.TextSize = 12
	costLabel.TextXAlignment = Enum.TextXAlignment.Right
	costLabel.TextColor3 = Color3.fromRGB(120, 200, 255)
	costLabel.Text = ""
	costLabel.ZIndex = 2
	costLabel.Parent = button

	return {
		Button = button,
		Overlay = overlay,
		TimerLabel = timerLabel,
		ReadyAt = 0,
		Duration = 0,
		NameLabel = nameLabel,
		Stroke = stroke,
		Badge = keyBadge,
		CostLabel = costLabel,
	}
end

local function bindCharacterHealth(character: Model): ()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end

	local function refresh()
		local maxHp = math.max(humanoid.MaxHealth, 1)
		local ratio = math.clamp(humanoid.Health / maxHp, 0, 1)
		hpFill.Size = UDim2.fromScale(ratio, 1)
		hpText.Text = string.format("%d / %d HP", math.max(0, math.ceil(humanoid.Health)), math.ceil(maxHp))
	end

	refresh()
	humanoid.HealthChanged:Connect(refresh)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refresh)
end

function HudController.SetCooldown(key: string, duration: number): ()
	local slot = slots[key]
	if not slot then
		return
	end
	slot.Duration = duration
	slot.ReadyAt = os.clock() + duration
end

function HudController.SetOverdrive(active: boolean, duration: number): ()
	if active then
		overdriveExpireAt = os.clock() + duration
		overdriveLabel.Visible = true
	else
		overdriveExpireAt = 0
		overdriveLabel.Visible = false
	end
end

function HudController.SetTargetHovered(hovered: boolean): ()
	isTargetHovered = hovered
end

function HudController.TriggerCrosshairBloom(extraSpread: number): ()
	crosshairSpread = math.min(28, crosshairSpread + extraSpread)
end

function HudController.TriggerHitmarker(isHeavy: boolean): ()
	hitmarkerExpireAt = os.clock() + (if isHeavy then 0.2 else 0.14)
	for _, tickFrame in hitmarkerTicks do
		tickFrame.BackgroundColor3 = if isHeavy then Color3.fromRGB(255, 215, 65) else Color3.new(1, 1, 1)
		tickFrame.Visible = true
	end
	HudController.TriggerCrosshairBloom(if isHeavy then 10 else 6)
end

function HudController.SetCursorLocked(locked: boolean): ()
	if cursorHintLabel then
		cursorHintLabel.Text = if locked then "Chuột: Đã khóa (Ctrl hiện)" else "Chuột: Đang hiện (Ctrl khóa)"
		cursorHintLabel.TextColor3 = if locked then Color3.fromRGB(160, 235, 190) else Color3.fromRGB(255, 205, 110)
	end
	if crosshairContainer then
		crosshairContainer.Visible = false -- đã bỏ crosshair
	end
end

local refreshTooltip: () -> ()

function HudController.UpdateLoadout(gold: number, items: { string }, stats: any): ()
	if type(stats) == "table" then
		lastStats = stats
		refreshTooltip()
	end
	if goldHudLabel then
		goldHudLabel.Text = string.format("Vàng: %dg", gold)
	end
	if statsHudLabel and type(stats) == "table" then
		statsHudLabel.Text = string.format(
			"AD %d • AP %d • Hồi chiêu %d • Crit %d%%",
			stats.AD or 0,
			stats.AP or 0,
			stats.AbilityHaste or 0,
			math.round((stats.CritChance or 0) * 100)
		)
	end
	for i = 1, ItemConfig.MaxSlots do
		local slotLbl = miniItemSlots[i]
		if slotLbl then
			local itemId = items[i]
			local def = if itemId then ItemConfig.ById[itemId] else nil
			local stroke = slotLbl:FindFirstChildOfClass("UIStroke")
			if def then
				slotLbl.Text = def.Name
				slotLbl.TextColor3 = def.Color
				if stroke then
					stroke.Color = def.Color
				end
			else
				slotLbl.Text = string.format("Ô %d", i)
				slotLbl.TextColor3 = Color3.fromRGB(115, 122, 140)
				if stroke then
					stroke.Color = Color3.fromRGB(58, 64, 80)
				end
			end
		end
	end
end

local KIND_NAMES = {
	Projectile = "Đạn năng lượng", Cone = "Phun hình quạt", Nova = "Nổ vòng", Dash = "Lao tới", Slam = "Dập đất",
	Beam = "Tia năng lượng", Pull = "Hút mục tiêu", Buff = "Cường hóa", Chain = "Sét chuyền", Zone = "Vùng tồn tại",
	Blink = "Dịch chuyển", Rush = "Liên hoàn tốc độ", Storm = "Mưa chiêu",
}

local function pct(v: number): string
	return string.format("%d%%", math.round(v * 100))
end

-- Dạng "14 + 45% AD + 35% AP = 22" theo chỉ số hiện tại
local function scalingText(skill: any, stats: any): string
	local ad, ap, hp = stats.AD or 0, stats.AP or 0, stats.BonusHP or 0
	local parts = { tostring(skill.Damage or 0) }
	local total = (skill.Damage or 0) :: number
	if (skill.AdRatio or 0) > 0 then
		table.insert(parts, pct(skill.AdRatio) .. " AD")
		total += ad * skill.AdRatio
	end
	if (skill.ApRatio or 0) > 0 then
		table.insert(parts, pct(skill.ApRatio) .. " AP")
		total += ap * skill.ApRatio
	end
	if (skill.HpRatio or 0) > 0 then
		table.insert(parts, pct(skill.HpRatio) .. " Máu cộng thêm")
		total += hp * skill.HpRatio
	end
	return string.format("%s = %d", table.concat(parts, " + "), math.round(total))
end

local function omniExtraLines(skill: any): { string }
	local P = skill.P or {}
	local ex: { string } = {}
	table.insert(ex, "Loại chiêu: " .. (KIND_NAMES[skill.Kind] or skill.Kind))
	if P.UltReq then
		table.insert(ex, "Điều kiện Ult: " .. P.UltReq)
	end
	if P.Count and P.Count > 1 then
		table.insert(ex, string.format("Số phát / lần: %d", P.Count))
	end
	if P.Range then
		table.insert(ex, string.format("Tầm: %d studs", P.Range))
	end
	local radius = P.Radius or P.Explode or (P.Zone and P.Zone.Radius) or (P.Final and P.Final.Radius)
	if radius then
		table.insert(ex, string.format("Bán kính: %d studs", radius))
	end
	local stun = P.Stun or P.FinalStun or (P.Final and P.Final.Stun) or (P.Blast and P.Blast.Stun)
	if stun and stun > 0 then
		table.insert(ex, string.format("Choáng: %.1fs", stun))
	end
	local slow = P.Slow
	if type(slow) == "table" then
		table.insert(ex, string.format("Làm chậm %s trong %.1fs", pct(slow.Amount), slow.Duration))
	end
	if P.Dot then
		table.insert(ex, string.format("Sát thương theo thời gian: %d/s trong %ds", P.Dot.Dps, P.Dot.Duration))
	end
	local zone = P.Zone or P.Trail or P.ZoneOnHit
	if zone then
		table.insert(ex, string.format("Vùng tồn tại %ds, mỗi %.1fs gây %s", zone.Duration, zone.Tick or 0.5, scalingText({ Damage = zone.Damage or 0, AdRatio = zone.AdRatio, ApRatio = zone.ApRatio }, lastStats or {})))
		if zone.Heal then
			table.insert(ex, string.format("Hồi %d máu mỗi nhịp khi đứng trong vùng", zone.Heal))
		end
	end
	local buff = if skill.Kind == "Buff" then P else P.Buff
	if buff and buff.Duration then
		local bp: { string } = {}
		if buff.AD then table.insert(bp, "+" .. buff.AD .. " AD") end
		if buff.AP then table.insert(bp, "+" .. buff.AP .. " AP") end
		if buff.Speed then table.insert(bp, "+" .. buff.Speed .. " tốc độ") end
		if buff.DamageMult then table.insert(bp, string.format("+%d%% sát thương", math.round((buff.DamageMult - 1) * 100))) end
		if buff.DamageReduction then table.insert(bp, string.format("-%d%% sát thương nhận", math.round(buff.DamageReduction * 100))) end
		if buff.Lifesteal then table.insert(bp, string.format("hút máu %d%%", math.round(buff.Lifesteal * 100))) end
		if buff.M1Speed then table.insert(bp, "đánh thường nhanh hơn") end
		if buff.Invis then table.insert(bp, "tàng hình") end
		table.insert(ex, string.format("Cường hóa %ds: %s", buff.Duration, if #bp > 0 then table.concat(bp, ", ") else "hiệu ứng đặc biệt"))
	end
	return ex
end

local function setSlot(key: string, info: any): ()
	slotInfo[key] = info
	local slot = slots[key]
	if not slot then
		return
	end
	slot.NameLabel.Text = info.Title
	slot.Stroke.Color = info.Color
	slot.Badge.BackgroundColor3 = info.Color
	slot.NameLabel.TextColor3 = if info.Locked then Color3.fromRGB(125, 130, 145) else Color3.fromRGB(240, 242, 248)
	slot.CostLabel.Text = if info.Mana and info.Mana > 0 then tostring(info.Mana) else ""
end

function refreshTooltip(): ()
	if not tooltipFrame or not tooltipKey then
		return
	end
	local info = slotInfo[tooltipKey]
	if not info then
		tooltipFrame.Visible = false
		return
	end
	local stats = lastStats or { AD = 0, AP = 0, BonusHP = 0, AbilityHaste = 0 }
	tooltipTitle.Text = string.format("[%s]  %s", info.KeyLabel or tooltipKey, info.FullName or info.Title)
	tooltipTitle.TextColor3 = info.Color
	tooltipStroke.Color = info.Color

	local meta: { string } = {}
	if info.Cooldown then
		local haste = math.max(0, stats.AbilityHaste or 0)
		local eff = info.Cooldown * (100 / (100 + haste))
		if haste > 0 then
			table.insert(meta, string.format("Hồi chiêu: %.1fs (gốc %.1fs)", eff, info.Cooldown))
		else
			table.insert(meta, string.format("Hồi chiêu: %.1fs", info.Cooldown))
		end
	end
	if info.Mana and info.Mana > 0 then
		table.insert(meta, string.format("Năng lượng: %d", info.Mana))
	end
	tooltipMeta.Text = table.concat(meta, "   •   ")
	tooltipMeta.Visible = #meta > 0
	tooltipDesc.Text = info.Desc or ""

	local lines: { string } = {}
	if info.Skill then
		local head = if info.Multi then string.format("Sát thương (mỗi cú, x%d)", info.Multi) else "Sát thương"
		table.insert(lines, head .. ": " .. scalingText(info.Skill, stats))
	end
	if info.Hits then
		for i, h in info.Hits do
			table.insert(lines, string.format("%d. %s: %s", i, h.Name, scalingText(h, stats)))
		end
	end
	if info.ExtraFn then
		for _, l in info.ExtraFn() do
			table.insert(lines, l)
		end
	end
	if info.Extra then
		for _, l in info.Extra do
			table.insert(lines, l)
		end
	end
	tooltipScale.Text = table.concat(lines, "\n")
	tooltipScale.Visible = #lines > 0
end

function HudController.ShowTooltip(key: string, button: GuiObject): ()
	tooltipKey = key
	refreshTooltip()
	if not tooltipFrame then
		return
	end
	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local x = math.clamp(button.AbsolutePosition.X + button.AbsoluteSize.X / 2, 180, vp.X - 180)
	tooltipFrame.Position = UDim2.fromOffset(x, button.AbsolutePosition.Y - 10)
	tooltipFrame.Visible = true
end

function HudController.HideTooltip(key: string?): ()
	if key == nil or tooltipKey == key then
		tooltipKey = nil
		if tooltipFrame then
			tooltipFrame.Visible = false
		end
	end
end

function HudController.SetClassInfo(name: string, color: Color3): ()
	if classTitleLabel then
		classTitleLabel.Text = name
		classTitleLabel.TextColor3 = color
	end
	if classCardStroke then
		classCardStroke.Color = color
	end
end

function HudController.ApplyBrawlerLoadout(): ()
	HudController.SetClassInfo(BrawlerConfig.ClassName, Color3.fromRGB(255, 195, 95))
	local combo = {}
	for _, h in BrawlerConfig.ComboHits do
		table.insert(combo, { Name = h.Name, Damage = h.Damage, AdRatio = h.AdRatio })
	end
	setSlot("M1", {
		Title = "Liên Đấm", FullName = "Liên Đấm (Chuột trái)", KeyLabel = "M1", Color = Color3.fromRGB(235, 235, 245),
		Desc = "Combo 4 đòn liên tiếp, đòn cuối hất tung mạnh. Giữ nhịp đánh để không bị ngắt combo.",
		Hits = combo,
		Extra = { string.format("Nội tại (%s): %s", BrawlerConfig.Passive.Name, BrawlerConfig.Passive.Desc) },
	})
	setSlot("Dash", {
		Title = "Thân Pháp", FullName = BrawlerConfig.Dash.Name, KeyLabel = "Shift", Color = Color3.fromRGB(115, 215, 255),
		Desc = "Lướt nhanh theo hướng di chuyển.", Cooldown = BrawlerConfig.Dash.Cooldown, DashCfg = BrawlerConfig.Dash,
		Extra = { string.format("Bất tử trong %.2fs khi lướt", BrawlerConfig.Dash.IFrameDuration) },
	})
	for _, k in { "Q", "E", "R", "F" } do
		local c = BrawlerConfig.Skills[k]
		setSlot(k, {
			Title = c.Name, KeyLabel = k, Color = c.Color, Desc = c.Subtitle, Cooldown = c.Cooldown,
			Mana = ManaConfig.GetCost("Brawler", k), Skill = c, Multi = if k == "Q" then 6 else nil, Area = BRAWLER_AREAS[k],
			Extra = if k == "F" then { string.format("Cường hóa Chân Khí %ds: +%d%% sát thương, +%d AD, +%d AP", BrawlerConfig.Overdrive.Duration, math.round((BrawlerConfig.Overdrive.DamageMultiplier - 1) * 100), BrawlerConfig.Overdrive.BonusAD, BrawlerConfig.Overdrive.BonusAP) } else nil,
		})
	end
	if hintBarLabel then
		hintBarLabel.Text = "M1: Combo 4 đòn  •  Shift: Lướt  •  Q/E/R/F: Chiêu  •  Ctrl: Hiện chuột  •  G/B: Cửa hàng  •  M: Đổi nhân vật"
	end
	refreshTooltip()
end

function HudController.ApplyChronoLoadout(): ()
	local C: any = ChronoConfig
	HudController.SetClassInfo(C.ClassName, C.Color)
	local hits = {}
	for _, h in C.Combo do
		table.insert(hits, { Name = h.Name, Damage = h.Damage, AdRatio = h.AdRatio })
	end
	setSlot("M1", {
		Title = "Đấm Hộ Thể", FullName = "Liên Quyền Hộ Thể (Chuột trái)", KeyLabel = "M1", Color = Color3.fromRGB(235, 235, 245),
		Desc = "Thực thể hộ vệ đấm combo 4 đòn cực nhanh, đòn cuối hất tung mạnh.",
		Hits = hits,
	})
	setSlot("Dash", {
		Title = "Lướt Thực Thể", FullName = C.Dash.Name, KeyLabel = "Shift", Color = Color3.fromRGB(115, 215, 255),
		Desc = "Lướt nhanh theo hướng di chuyển.", Cooldown = C.Dash.Cooldown, DashCfg = C.Dash,
		Extra = { string.format("Bất tử trong %.2fs khi lướt", C.Dash.IFrameDuration) },
	})
	local areas: any = {
		Q = { Shape = "Line", Length = C.Skills.Q.Forward + C.Skills.Q.Box.Z / 2, Width = C.Skills.Q.Box.X },
		E = { Shape = "Line", Length = C.Skills.E.Distance, Width = C.Skills.E.Width },
		R = { Shape = "Line", Length = C.Skills.R.Range, Width = C.Skills.R.Width },
		F = { Shape = "Circle", Radius = C.Skills.F.Radius },
	}
	for _, k in { "Q", "E", "R", "F" } do
		local c = C.Skills[k]
		local extra: { string }? = nil
		if k == "Q" then
			extra = { string.format("%d nhát trong %.1fs, nhát cuối x2 sát thương và hất tung", c.Hits, c.Duration) }
		elseif k == "E" then
			extra = { string.format("Bất tử %.1fs; kẻ trúng đòn chậm còn %d%% tốc độ trong %ds", c.IFrame, math.round(c.SlowMult * 100), c.SlowTime) }
		elseif k == "R" then
			extra = { string.format("Dồn lực %.1fs, xuyên mọi mục tiêu, choáng %.1fs", c.Windup, c.Stun) }
		elseif k == "F" then
			extra = {
				string.format("Cầu thời gian bán kính %d, kéo dài %ds: mọi thực thể bị đóng băng (kể cả kẻ mới bước vào)", c.Radius, c.Duration),
				string.format("Sát thương bạn gây ra được TÍCH TRỮ, hết giờ bùng nổ x%.1f", c.StoreMult),
				string.format("LÃNH ĐỊA: không tốn năng lượng, hồi chiêu còn %d%%", math.round(c.DomainCooldownMult * 100)),
			}
		end
		setSlot(k, {
			Title = c.Name, KeyLabel = k, Color = c.Color, Desc = c.Subtitle, Cooldown = c.Cooldown,
			Mana = ManaConfig.GetCost("Chrono", k, c), Skill = c, Extra = extra, Area = areas[k],
		})
	end
	if hintBarLabel then
		hintBarLabel.Text = "M1: Đấm liên hoàn  •  Shift: Lướt  •  Q: Loạt đấm  •  E: Bước thời gian  •  R: Đấm xuyên  •  F: Ngưng đọng thời gian  •  Ctrl: Hiện chuột  •  M: Đổi nhân vật"
	end
	refreshTooltip()
end

function HudController.ApplyPhantomLoadout(): ()
	local P: any = PhantomConfig
	HudController.SetClassInfo(P.ClassName, P.Color)
	local hits = {}
	for _, h in P.Combo do
		table.insert(hits, { Name = h.Name, Damage = h.Damage, AdRatio = h.AdRatio })
	end
	setSlot("M1", {
		Title = "Đoản Đao Ẩn", FullName = "Hidden Blade (Chuột trái)", KeyLabel = "M1", Color = Color3.fromRGB(225, 215, 255),
		Desc = string.format("Combo 4 đòn Hidden Blade. Đòn đầu khi thoát tàng hình luôn chí mạng (x%.1f), ÁM SÁT x%.1f nếu đánh từ phía sau.", P.StealthCritMult, P.BackstabMult),
		Hits = hits,
	})
	setSlot("Dash", {
		Title = "Lướt Bóng", FullName = P.Dash.Name, KeyLabel = "Shift", Color = Color3.fromRGB(150, 120, 255),
		Desc = "Lướt nhanh và không làm lộ ẩn thân.", Cooldown = P.Dash.Cooldown, DashCfg = P.Dash,
		Extra = { string.format("Bất tử trong %.2fs khi lướt", P.Dash.IFrameDuration) },
	})
	for _, k in { "Q", "E", "R", "F" } do
		local c = P.Skills[k]
		local extra: { string }? = nil
		if k == "Q" then
			extra = {
				string.format("Tự chọn mục tiêu gần nhất trong tầm %d, hiện ra sau lưng rồi đâm (choáng %.2fs)", c.Range, c.Stun),
				string.format("Mục tiêu đang quay lưng: hồi ngay %d%% thời gian hồi chiêu", math.round(c.BackRefund * 100)),
				string.format("Nội tại: %ds ngoài giao tranh (hoặc ngay sau khi hạ gục) tự hòa vào bóng tối", P.Stealth.PassiveDelay),
			}
		elseif k == "E" then
			extra = {
				string.format("Vùng mù bán kính %d trong %ds: kẻ địch bị làm chậm %d%% và mất tầm nhìn", c.Radius, c.Duration, math.round(c.Slow * 100)),
				"Bản thân tàng hình tuyệt đối (ẩn tên + thanh máu), đòn đầu = ÁM SÁT",
			}
		elseif k == "R" then
			extra = {
				string.format("%d phi đao hình quạt (%d°), tầm %d studs, mỗi con %d + %.2f AD", c.Count, c.FanDeg, c.Range, c.Damage, c.AdRatio),
				string.format("Độc %ds: %d + %.2f AD mỗi %ds, lộ vị trí mục tiêu", c.Poison.Time, c.Poison.Dmg, c.Poison.AdRatio, c.Poison.Tick),
			}
		elseif k == "F" then
			extra = {
				string.format("Thợ Săn Bóng Đêm %ds: tàng hình hoàn toàn, chỉ lộ bóng mờ %.1fs lúc văng dao", c.Duration, c.RevealTime),
				string.format("Mỗi M1 tự lướt xuyên mục tiêu trong tầm %d từ góc khuất (%d + %.1f AD)", c.Range, c.Damage, c.AdRatio),
				string.format("Mỗi nhát thứ %d: nhảy lên cắm dao từ trên không xuống gáy (%d + %.1f AD)", c.FinalEvery, c.FinalDamage, c.FinalAdRatio),
			}
		end
		setSlot(k, {
			Title = c.Name, KeyLabel = k, Color = c.Color, Desc = c.Subtitle, Cooldown = c.Cooldown,
			Mana = ManaConfig.GetCost("Phantom", k, c), Skill = c, Extra = extra,
		})
	end
	if hintBarLabel then
		hintBarLabel.Text = "M1: Hidden Blade  •  Shift: Lướt  •  Q: Lướt bóng  •  E: Bom khói  •  R: Phi đao độc  •  F: Lưỡi hái ngàn năm  •  Ctrl: Hiện chuột  •  M: Đổi nhân vật"
	end
	refreshTooltip()
end

function HudController.ApplyGunslingerLoadout(): ()
	local G: any = GunslingerConfig
	HudController.SetClassInfo(G.ClassName, G.Color)
	setSlot("M1", {
		Title = "Súng Lục", FullName = "Súng Lục Sáu Viên (Chuột trái)", KeyLabel = "M1", Color = Color3.fromRGB(235, 235, 245),
		Desc = string.format("Bắn tia đạn tầm %d. Mỗi phát trúng cộng Dấu Tử Thần; phát thứ 6 gây x%.1f sát thương và hất đẩy.", G.Shot.Range, G.SixthShot.DamageMult),
		Hits = {
			{ Name = "Phát 1-5 (mỗi phát)", Damage = G.Shot.Damage, AdRatio = G.Shot.AdRatio },
			{ Name = G.SixthShot.Name, Damage = G.Shot.Damage * G.SixthShot.DamageMult, AdRatio = G.Shot.AdRatio * G.SixthShot.DamageMult },
		},
		Extra = { string.format("Nội tại (%s): %s", G.Passive.Name, G.Passive.Desc) },
		Area = { Shape = "Line", Length = G.Shot.Range, Width = G.Shot.Radius * 2 },
	})
	setSlot("Dash", {
		Title = "Lăn Né", FullName = G.Dash.Name, KeyLabel = "Shift", Color = Color3.fromRGB(115, 215, 255),
		Desc = "Lăn nhanh theo hướng di chuyển.", Cooldown = G.Dash.Cooldown, DashCfg = G.Dash,
		Extra = { string.format("Bất tử trong %.2fs khi lăn", G.Dash.IFrameDuration) },
	})
	for _, k in { "Q", "E", "R", "F" } do
		local c = G.Skills[k]
		local extra: { string }? = nil
		if k == "F" then
			extra = {
				string.format("Bấm F: vào chế độ ngắm %ds (giảm %d%% sát thương nhận, di chuyển chậm)", c.AimWindow, math.round(c.WindupReduction * 100)),
				string.format("Đưa tâm ngắm lên mục tiêu %.1fs để KHÓA (tối đa %d, tầm %d)", c.LockTime, c.MaxTargets, c.Range),
				"Bấm F lần nữa hoặc chuột trái để XẢ ĐẠN (không khóa được ai: hoàn lại năng lượng)",
				string.format("%d phát liên thanh (mỗi phát %d + %.1f AD) rồi Viên Đạn Định Mệnh", c.Rapid.Shots, c.Rapid.Damage, c.Rapid.AdRatio),
				string.format("+%d%% mỗi Dấu Tử Thần; +%d%% nếu mục tiêu dưới %d%% máu", math.round(c.MarkBonus * 100), math.round(c.ExecuteBonus * 100), math.round(c.ExecuteBelow * 100)),
				string.format("Nổ lan bán kính %d (%d%% sát thương)", c.Splash.Radius, math.round(c.Splash.Ratio * 100)),
			}
		end
		setSlot(k, {
			Title = c.Name, KeyLabel = k, Color = c.Color, Desc = c.Subtitle, Cooldown = c.Cooldown,
			Mana = ManaConfig.GetCost("Gunslinger", k, c), Skill = c, Multi = if k == "Q" then c.Shots else nil,
			Extra = extra,
		})
	end
	if hintBarLabel then
		hintBarLabel.Text = "M1: Súng lục 6 viên  •  Shift: Lăn  •  Q/E/R/F: Chiêu  •  F: Phán Quyết Giờ Ngọ  •  Ctrl: Hiện chuột  •  G/B: Cửa hàng  •  M: Đổi nhân vật"
	end
	refreshTooltip()
end

-- alien = nil: dạng người (chưa biến hình)
function HudController.ApplyOmniLoadout(alien: any?): ()
	local form: any = alien or OmniConfig.BaseForm
	HudController.SetClassInfo(if alien then (alien.Name .. " • " .. alien.Title) else OmniConfig.ClassName, if alien then alien.Color else OmniConfig.BaseForm.Color)
	local combo = {}
	for _, h in form.Combo do
		table.insert(combo, { Name = h.Name, Damage = h.Damage, AdRatio = h.AdRatio })
	end
	setSlot("M1", {
		Title = "Liên Đòn", FullName = "Liên Đòn (Chuột trái)", KeyLabel = "M1", Color = Color3.fromRGB(235, 235, 245),
		Desc = if alien then string.format("Combo %d đòn kiểu %s, đòn cuối mạnh nhất.", #combo, alien.Element) else "Combo 3 đòn của dạng người.",
		Hits = combo,
		Extra = { string.format("Nội tại (%s): %s", OmniConfig.Passive.Name, OmniConfig.Passive.Desc) },
	})
	setSlot("Dash", {
		Title = "Lướt", FullName = form.Dash.Name, KeyLabel = "Shift", Color = if alien then alien.Accent else Color3.fromRGB(115, 215, 255),
		Desc = "Lướt nhanh theo hướng di chuyển.", Cooldown = form.Dash.Cooldown, DashCfg = form.Dash,
		Extra = { string.format("Bất tử trong %.2fs khi lướt", form.Dash.IFrameDuration) },
	})
	for _, k in { "Q", "E", "R", "F" } do
		if alien then
			local sk = alien.Skills[k]
			setSlot(k, {
				Title = sk.Name, KeyLabel = k, Color = sk.Color, Desc = sk.Subtitle, Cooldown = sk.Cooldown,
				Mana = ManaConfig.GetCost("Omni", k, sk), Skill = sk, ExtraFn = function()
					return omniExtraLines(sk)
				end,
			})
		else
			setSlot(k, {
				Title = "Chưa biến hình", KeyLabel = k, Color = Color3.fromRGB(90, 96, 112), Locked = true,
				Desc = "Biến hình thành alien (phím 1-0 hoặc T) để mở khóa chiêu này.",
			})
		end
	end
	if hintBarLabel then
		hintBarLabel.Text = "M1: Combo  •  Shift: Lướt  •  Q/E/R/F: Chiêu alien  •  1-0: Biến hình  •  T: Đồng hồ Prism  •  X: Trở về  •  M: Đổi nhân vật"
	end
	refreshTooltip()
end

local function buildCrosshair(parent: ScreenGui): ()
	crosshairContainer = Instance.new("Frame")
	crosshairContainer.Name = "Crosshair"
	crosshairContainer.Size = UDim2.fromOffset(80, 80)
	crosshairContainer.Position = UDim2.fromScale(0.5, 0.5)
	crosshairContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshairContainer.BackgroundTransparency = 1
	crosshairContainer.ZIndex = 10
	crosshairContainer.Parent = parent

	crosshairDot = Instance.new("Frame")
	crosshairDot.Size = UDim2.fromOffset(4, 4)
	crosshairDot.Position = UDim2.fromScale(0.5, 0.5)
	crosshairDot.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshairDot.BackgroundColor3 = Color3.new(1, 1, 1)
	crosshairDot.BorderSizePixel = 0
	crosshairDot.Parent = crosshairContainer

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = crosshairDot

	local tickConfigs = {
		{ Size = UDim2.fromOffset(2, 9), Anchor = Vector2.new(0.5, 1) }, -- Top
		{ Size = UDim2.fromOffset(2, 9), Anchor = Vector2.new(0.5, 0) }, -- Bottom
		{ Size = UDim2.fromOffset(9, 2), Anchor = Vector2.new(1, 0.5) }, -- Left
		{ Size = UDim2.fromOffset(9, 2), Anchor = Vector2.new(0, 0.5) }, -- Right
	}

	crosshairTicks = {}
	for _, cfg in tickConfigs do
		local t = Instance.new("Frame")
		t.Size = cfg.Size
		t.AnchorPoint = cfg.Anchor
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.BackgroundColor3 = Color3.new(1, 1, 1)
		t.BorderSizePixel = 0
		t.Parent = crosshairContainer

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(15, 15, 20)
		stroke.Thickness = 1
		stroke.Transparency = 0.35
		stroke.Parent = t

		table.insert(crosshairTicks, t)
	end

	-- Hitmarker X-ticks
	hitmarkerTicks = {}
	local hitAngles = { 45, -45, 135, -135 }
	for _, deg in hitAngles do
		local rad = math.rad(deg)
		local ht = Instance.new("Frame")
		ht.Size = UDim2.fromOffset(10, 2)
		ht.AnchorPoint = Vector2.new(0.5, 0.5)
		ht.Position = UDim2.new(0.5, math.cos(rad) * 11, 0.5, math.sin(rad) * 11)
		ht.Rotation = deg
		ht.BackgroundColor3 = Color3.new(1, 1, 1)
		ht.BorderSizePixel = 0
		ht.Visible = false
		ht.Parent = crosshairContainer
		table.insert(hitmarkerTicks, ht)
	end
end

function HudController.Init(triggerAction: (string) -> (), onShopToggle: (() -> ())?): ()
	onTriggerCallback = triggerAction
	onShopToggleCallback = onShopToggle

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("BrawlerCombatHud")
	if old then
		old:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "BrawlerCombatHud"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	buildCrosshair(screenGui)

	-- Thanh hướng dẫn điều khiển phía trên (theo % màn hình)
	local hintLabel = Instance.new("TextLabel")
	hintLabel.AnchorPoint = Vector2.new(0.5, 0)
	hintLabel.Size = UDim2.fromScale(0.46, 0.038)
	hintLabel.Position = UDim2.fromScale(0.5, 0.068)
	hintLabel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	hintLabel.BackgroundTransparency = 0.25
	hintLabel.BorderSizePixel = 0
	hintLabel.Font = Enum.Font.GothamMedium
	hintLabel.TextScaled = true
	hintLabel.TextColor3 = Color3.fromRGB(245, 235, 220)
	hintLabel.Text = "M1: Combo 4 đòn  •  Shift: Lướt  •  Q/E/R/F: Chiêu  •  Ctrl: Hiện chuột  •  G/B: Cửa hàng"
	hintLabel.Parent = screenGui
	hintBarLabel = hintLabel
	local hintConstraint = Instance.new("UITextSizeConstraint")
	hintConstraint.MaxTextSize = 12
	hintConstraint.Parent = hintLabel

	local hintCorner = Instance.new("UICorner")
	hintCorner.CornerRadius = UDim.new(0, 8)
	hintCorner.Parent = hintLabel

	-- Nhãn đạn Gunslinger (12 viên = 2 súng x 6): chỉ hiện khi nhân vật có attr GsAmmoR
	local ammoLabel = Instance.new("TextLabel")
	ammoLabel.Name = "AmmoLabel"
	ammoLabel.AnchorPoint = Vector2.new(0.5, 1)
	ammoLabel.Size = UDim2.fromOffset(190, 30)
	ammoLabel.Position = UDim2.new(0.5, 0, 1, -150)
	ammoLabel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	ammoLabel.BackgroundTransparency = 0.25
	ammoLabel.BorderSizePixel = 0
	ammoLabel.Font = Enum.Font.GothamBold
	ammoLabel.TextSize = 15
	ammoLabel.TextColor3 = Color3.fromRGB(255, 225, 140)
	ammoLabel.Visible = false
	ammoLabel.Parent = screenGui
	local ammoCorner = Instance.new("UICorner")
	ammoCorner.CornerRadius = UDim.new(0, 8)
	ammoCorner.Parent = ammoLabel
	game:GetService("RunService").Heartbeat:Connect(function()
		local ch = localPlayer.Character
		local r = if ch then ch:GetAttribute("GsAmmoR") else nil
		if r == nil or not ch then
			ammoLabel.Visible = false
			return
		end
		ammoLabel.Visible = true
		local l = ch:GetAttribute("GsAmmoL") or 0
		-- Server giữ đạn: hết cả 2 khẩu = đang nạp (server nạp đầy lại sau ReloadTime)
		if r + l <= 0 then
			ammoLabel.Text = "ĐANG NẠP ĐẠN..."
			ammoLabel.TextColor3 = Color3.fromRGB(255, 130, 110)
		else
			ammoLabel.Text = string.format("P %d  |  T %d   (%d/12)", r, l, r + l)
			ammoLabel.TextColor3 = if r + l <= 3 then Color3.fromRGB(255, 160, 110) else Color3.fromRGB(255, 225, 140)
		end
	end)

	cursorHintLabel = Instance.new("TextLabel")
	cursorHintLabel.AnchorPoint = Vector2.new(1, 0)
	cursorHintLabel.Size = UDim2.fromScale(0.18, 0.035)
	cursorHintLabel.Position = UDim2.fromScale(0.985, 0.068)
	cursorHintLabel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	cursorHintLabel.BackgroundTransparency = 0.25
	cursorHintLabel.BorderSizePixel = 0
	cursorHintLabel.Font = Enum.Font.GothamBold
	cursorHintLabel.TextSize = 11
	cursorHintLabel.TextColor3 = Color3.fromRGB(160, 235, 190)
	cursorHintLabel.Text = "Chuột: Đã khóa (Ctrl hiện)"
	cursorHintLabel.Parent = screenGui

	local cursorCorner = Instance.new("UICorner")
	cursorCorner.CornerRadius = UDim.new(0, 6)
	cursorCorner.Parent = cursorHintLabel

	-- Vàng & Nút mở cửa hàng góc trên phải
	goldHudLabel = Instance.new("TextLabel")
	goldHudLabel.Size = UDim2.fromOffset(115, 28)
	goldHudLabel.Position = UDim2.new(1, -245, 0, 78)
	goldHudLabel.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
	goldHudLabel.BackgroundTransparency = 0.12
	goldHudLabel.BorderSizePixel = 0
	goldHudLabel.Font = Enum.Font.GothamBlack
	goldHudLabel.TextSize = 13
	goldHudLabel.TextColor3 = Color3.fromRGB(255, 220, 85)
	goldHudLabel.Text = string.format("Vàng: %dg", ItemConfig.StartingGold)
	goldHudLabel.Parent = screenGui
	local gCorner = Instance.new("UICorner")
	gCorner.CornerRadius = UDim.new(0, 7)
	gCorner.Parent = goldHudLabel

	local shopBtn = Instance.new("TextButton")
	shopBtn.Size = UDim2.fromOffset(105, 28)
	shopBtn.Position = UDim2.new(1, -120, 0, 78)
	shopBtn.BackgroundColor3 = Color3.fromRGB(195, 125, 35)
	shopBtn.BorderSizePixel = 0
	shopBtn.Font = Enum.Font.GothamBlack
	shopBtn.TextSize = 12
	shopBtn.TextColor3 = Color3.new(1, 1, 1)
	shopBtn.Text = "Cửa Hàng [B]"
	shopBtn.Parent = screenGui
	local sBtnCorner = Instance.new("UICorner")
	sBtnCorner.CornerRadius = UDim.new(0, 7)
	sBtnCorner.Parent = shopBtn
	shopBtn.MouseButton1Click:Connect(function()
		if onShopToggleCallback then
			onShopToggleCallback()
		end
	end)

	-- 4 ô trang bị thu gọn phía trên thẻ nhân vật
	miniItemSlots = {}
	for i = 1, ItemConfig.MaxSlots do
		local slotLbl = Instance.new("TextLabel")
		slotLbl.Size = UDim2.fromOffset(64, 34)
		slotLbl.Position = UDim2.new(0, 18 + (i - 1) * 68, 1, -178)
		slotLbl.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
		slotLbl.BackgroundTransparency = 0.1
		slotLbl.BorderSizePixel = 0
		slotLbl.Font = Enum.Font.GothamBold
		slotLbl.TextSize = 10
		slotLbl.TextWrapped = true
		slotLbl.TextColor3 = Color3.fromRGB(115, 122, 140)
		slotLbl.Text = string.format("Ô %d", i)
		slotLbl.Parent = screenGui

		local slotCor = Instance.new("UICorner")
		slotCor.CornerRadius = UDim.new(0, 6)
		slotCor.Parent = slotLbl
		local slotStr = Instance.new("UIStroke")
		slotStr.Color = Color3.fromRGB(58, 64, 80)
		slotStr.Thickness = 1.2
		slotStr.Parent = slotLbl

		table.insert(miniItemSlots, slotLbl)
	end

	-- Thẻ nhân vật & HP góc dưới trái
	local statusCard = Instance.new("Frame")
	statusCard.AnchorPoint = Vector2.new(0, 1)
	statusCard.Size = UDim2.fromScale(0.23, 0.16)
	statusCard.Position = UDim2.fromScale(0.015, 0.98)
	statusCard.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	statusCard.BackgroundTransparency = 0.12
	statusCard.BorderSizePixel = 0
	statusCard.Parent = screenGui

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 10)
	cardCorner.Parent = statusCard

	local cardStroke = Instance.new("UIStroke")
	classCardStroke = cardStroke
	cardStroke.Color = Color3.fromRGB(255, 130, 45)
	cardStroke.Thickness = 1.5
	cardStroke.Parent = statusCard

	local classTitle = Instance.new("TextLabel")
	classTitle.Size = UDim2.new(1, -16, 0, 22)
	classTitle.Position = UDim2.fromOffset(10, 6)
	classTitle.BackgroundTransparency = 1
	classTitle.Font = Enum.Font.GothamBlack
	classTitle.TextSize = 14
	classTitle.TextXAlignment = Enum.TextXAlignment.Left
	classTitle.TextColor3 = Color3.fromRGB(255, 195, 95)
	classTitle.Text = BrawlerConfig.ClassName
	classTitle.Parent = statusCard
	classTitleLabel = classTitle

	local hpBack = Instance.new("Frame")
	hpBack.Size = UDim2.new(1, -20, 0, 20)
	hpBack.Position = UDim2.fromOffset(10, 32)
	hpBack.BackgroundColor3 = Color3.fromRGB(40, 42, 52)
	hpBack.BorderSizePixel = 0
	hpBack.Parent = statusCard

	local hpBackCorner = Instance.new("UICorner")
	hpBackCorner.CornerRadius = UDim.new(0, 6)
	hpBackCorner.Parent = hpBack

	hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(65, 205, 110)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack

	local hpFillCorner = Instance.new("UICorner")
	hpFillCorner.CornerRadius = UDim.new(0, 6)
	hpFillCorner.Parent = hpFill

	hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 12
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.Text = string.format("%d / %d HP", BrawlerConfig.MaxHealth, BrawlerConfig.MaxHealth)
	hpText.Parent = hpBack

	-- Thanh năng lượng (mana) hồi dần
	local manaBack = Instance.new("Frame")
	manaBack.Size = UDim2.new(1, -20, 0, 16)
	manaBack.Position = UDim2.fromOffset(10, 56)
	manaBack.BackgroundColor3 = Color3.fromRGB(26, 30, 48)
	manaBack.BorderSizePixel = 0
	manaBack.Parent = statusCard
	local manaBackCorner = Instance.new("UICorner")
	manaBackCorner.CornerRadius = UDim.new(0, 6)
	manaBackCorner.Parent = manaBack

	manaFill = Instance.new("Frame")
	manaFill.Size = UDim2.fromScale(1, 1)
	manaFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	manaFill.BorderSizePixel = 0
	manaFill.Parent = manaBack
	local manaFillCorner = Instance.new("UICorner")
	manaFillCorner.CornerRadius = UDim.new(0, 6)
	manaFillCorner.Parent = manaFill
	local manaGrad = Instance.new("UIGradient")
	manaGrad.Color = ColorSequence.new(Color3.fromRGB(55, 105, 255), Color3.fromRGB(110, 225, 255))
	manaGrad.Parent = manaFill

	manaText = Instance.new("TextLabel")
	manaText.Size = UDim2.fromScale(1, 1)
	manaText.BackgroundTransparency = 1
	manaText.Font = Enum.Font.GothamBold
	manaText.TextSize = 11
	manaText.TextColor3 = Color3.new(1, 1, 1)
	manaText.Text = "100 / 100 MP"
	manaText.ZIndex = 2
	manaText.Parent = manaBack

	overdriveLabel = Instance.new("TextLabel")
	overdriveLabel.Size = UDim2.new(1, -20, 0, 16)
	overdriveLabel.Position = UDim2.fromOffset(10, 76)
	overdriveLabel.BackgroundTransparency = 1
	overdriveLabel.Font = Enum.Font.GothamBold
	overdriveLabel.TextSize = 11
	overdriveLabel.TextXAlignment = Enum.TextXAlignment.Left
	overdriveLabel.TextColor3 = Color3.fromRGB(255, 225, 95)
	overdriveLabel.Text = "CHÂN KHÍ CƯỜNG HÓA"
	overdriveLabel.Visible = false
	overdriveLabel.Parent = statusCard

	statsHudLabel = Instance.new("TextLabel")
	statsHudLabel.Size = UDim2.new(1, -20, 0, 18)
	statsHudLabel.Position = UDim2.fromOffset(10, 98)
	statsHudLabel.BackgroundTransparency = 1
	statsHudLabel.Font = Enum.Font.GothamMedium
	statsHudLabel.TextSize = 11
	statsHudLabel.TextXAlignment = Enum.TextXAlignment.Left
	statsHudLabel.TextColor3 = Color3.fromRGB(175, 215, 255)
	statsHudLabel.Text = string.format("AD %d • AP 0 • Hồi chiêu 0 • Crit 5%%", BrawlerConfig.BaseAD)
	statsHudLabel.Parent = statusCard

	-- Thanh kỹ năng phía dưới giữa
	local hotbar = Instance.new("Frame")
	hotbar.AnchorPoint = Vector2.new(0.5, 1)
	hotbar.Size = UDim2.fromScale(0.46, 0.12)
	hotbar.Position = UDim2.fromScale(0.56, 0.98)
	hotbar.BackgroundTransparency = 1
	hotbar.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 10)
	layout.Parent = hotbar

	slots["M1"] = createSkillSlot(hotbar, "M1", "Liên Đấm", Color3.fromRGB(235, 235, 245), 1)
	slots["Dash"] = createSkillSlot(hotbar, "Shift", "Thân Pháp", Color3.fromRGB(115, 215, 255), 2)
	slots["Q"] = createSkillSlot(hotbar, "Q", BrawlerConfig.Skills.Q.Name, BrawlerConfig.Skills.Q.Color, 3)
	slots["E"] = createSkillSlot(hotbar, "E", BrawlerConfig.Skills.E.Name, BrawlerConfig.Skills.E.Color, 4)
	slots["R"] = createSkillSlot(hotbar, "R", BrawlerConfig.Skills.R.Name, BrawlerConfig.Skills.R.Color, 5)
	slots["F"] = createSkillSlot(hotbar, "F", BrawlerConfig.Skills.F.Name, BrawlerConfig.Skills.F.Color, 6)

	-- Tooltip mô tả chiêu + scaling khi rê chuột
	tooltipFrame = Instance.new("Frame")
	tooltipFrame.Name = "SkillTooltip"
	tooltipFrame.Size = UDim2.fromOffset(340, 0)
	tooltipFrame.AutomaticSize = Enum.AutomaticSize.Y
	tooltipFrame.AnchorPoint = Vector2.new(0.5, 1)
	tooltipFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
	tooltipFrame.BackgroundTransparency = 0.03
	tooltipFrame.BorderSizePixel = 0
	tooltipFrame.Visible = false
	tooltipFrame.ZIndex = 50
	tooltipFrame.Parent = screenGui
	local ttCorner = Instance.new("UICorner")
	ttCorner.CornerRadius = UDim.new(0, 10)
	ttCorner.Parent = tooltipFrame
	tooltipStroke = Instance.new("UIStroke")
	tooltipStroke.Thickness = 1.6
	tooltipStroke.Parent = tooltipFrame
	local ttPad = Instance.new("UIPadding")
	ttPad.PaddingTop = UDim.new(0, 10)
	ttPad.PaddingBottom = UDim.new(0, 10)
	ttPad.PaddingLeft = UDim.new(0, 12)
	ttPad.PaddingRight = UDim.new(0, 12)
	ttPad.Parent = tooltipFrame
	local ttLayout = Instance.new("UIListLayout")
	ttLayout.Padding = UDim.new(0, 5)
	ttLayout.SortOrder = Enum.SortOrder.LayoutOrder
	ttLayout.Parent = tooltipFrame

	local function ttLabel(order: number, font: Enum.Font, size: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Font = font
		l.TextSize = size
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.ZIndex = 51
		l.Parent = tooltipFrame
		return l
	end
	tooltipTitle = ttLabel(1, Enum.Font.GothamBlack, 15, Color3.new(1, 1, 1))
	tooltipMeta = ttLabel(2, Enum.Font.GothamBold, 11, Color3.fromRGB(255, 220, 120))
	tooltipDesc = ttLabel(3, Enum.Font.Gotham, 12, Color3.fromRGB(225, 228, 238))
	tooltipScale = ttLabel(4, Enum.Font.GothamMedium, 11, Color3.fromRGB(150, 215, 255))

	for slotName, slot in slots do
		slot.Button.MouseEnter:Connect(function()
			HudController.ShowTooltip(slotName, slot.Button)
		end)
		slot.Button.MouseLeave:Connect(function()
			HudController.HideTooltip(slotName)
		end)
	end
	HudController.ApplyBrawlerLoadout()

	if localPlayer.Character then
		task.spawn(bindCharacterHealth, localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(bindCharacterHealth)

	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		-- Vùng phạm vi chiêu: hiện dưới chân khi rê chuột lên nút chiêu
		local rangeChar = localPlayer.Character
		local rangeRoot = if rangeChar then rangeChar:FindFirstChild("HumanoidRootPart") else nil
		local rangeInfo = if tooltipKey then slotInfo[tooltipKey] else nil
		local spec = getRangeSpec(rangeInfo)
		if spec and rangeChar and rangeRoot and rangeRoot:IsA("BasePart") then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { rangeChar }
			local hit = Workspace:Raycast(rangeRoot.Position, Vector3.new(0, -12, 0), rp)
			local groundY = if hit then hit.Position.Y + 0.12 else rangeRoot.Position.Y - 2.8
			local cam = Workspace.CurrentCamera
			local look = if cam then cam.CFrame.LookVector else rangeRoot.CFrame.LookVector
			drawRange(
				spec,
				Vector3.new(rangeRoot.Position.X, groundY, rangeRoot.Position.Z),
				look,
				rangeInfo.Color or Color3.fromRGB(255, 200, 90)
			)
		else
			hideRange()
		end

		-- Mana: lấy từ attribute của nhân vật, nội suy mượt
		local manaChar = localPlayer.Character
		if manaChar and manaFill then
			local mx = (manaChar:GetAttribute("MaxMana") :: number?) or ManaConfig.MaxMana
			local cur = (manaChar:GetAttribute("Mana") :: number?) or mx
			manaDisplay += (cur - manaDisplay) * (1 - math.exp(-12 * dt))
			manaFill.Size = UDim2.fromScale(math.clamp(manaDisplay / math.max(mx, 1), 0, 1), 1)
			manaText.Text = string.format("%d / %d MP", math.floor(manaDisplay + 0.5), mx)
			for key, sl in slots do
				local info = slotInfo[key]
				local lacking = info ~= nil and info.Mana ~= nil and info.Mana > cur + 0.01
				sl.Button.BackgroundColor3 = if lacking then Color3.fromRGB(38, 20, 34) else Color3.fromRGB(22, 24, 32)
				sl.CostLabel.TextColor3 = if lacking then Color3.fromRGB(255, 110, 110) else Color3.fromRGB(120, 200, 255)
			end
		end

		for _, slot in slots do
			local remaining = slot.ReadyAt - now
			if remaining > 0 and slot.Duration > 0 then
				local ratio = math.clamp(remaining / slot.Duration, 0, 1)
				slot.Overlay.Visible = true
				slot.Overlay.Size = UDim2.fromScale(1, ratio)
				slot.TimerLabel.Visible = true
				slot.TimerLabel.Text = if remaining >= 1 then string.format("%.0f", math.ceil(remaining)) else string.format("%.1f", remaining)
			else
				slot.Overlay.Visible = false
				slot.TimerLabel.Visible = false
			end
		end

		if overdriveExpireAt > now then
			overdriveLabel.Visible = true
			overdriveLabel.Text = string.format("CHÂN KHÍ CƯỜNG HÓA (%.1fs)", overdriveExpireAt - now)
		else
			overdriveLabel.Visible = false
		end

		-- Cập nhật Crosshair động theo tốc độ & mục tiêu ngắm
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local moveSpread = 0
		if root and root:IsA("BasePart") then
			local flatSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			moveSpread = math.clamp(flatSpeed * 0.32, 0, 8)
		end
		targetSpread = 8 + moveSpread
		crosshairSpread += (targetSpread - crosshairSpread) * (1 - math.exp(-14 * dt))

		local reticleColor = if isTargetHovered then Color3.fromRGB(255, 115, 55) else Color3.new(1, 1, 1)
		if crosshairDot then
			crosshairDot.BackgroundColor3 = reticleColor
		end
		if #crosshairTicks == 4 then
			crosshairTicks[1].Position = UDim2.new(0.5, 0, 0.5, -crosshairSpread)
			crosshairTicks[2].Position = UDim2.new(0.5, 0, 0.5, crosshairSpread)
			crosshairTicks[3].Position = UDim2.new(0.5, -crosshairSpread, 0.5, 0)
			crosshairTicks[4].Position = UDim2.new(0.5, crosshairSpread, 0.5, 0)
			for _, t in crosshairTicks do
				t.BackgroundColor3 = reticleColor
			end
		end

		if hitmarkerExpireAt > 0 and now >= hitmarkerExpireAt then
			hitmarkerExpireAt = 0
			for _, ht in hitmarkerTicks do
				ht.Visible = false
			end
		end
	end)
end

return HudController
