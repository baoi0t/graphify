--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local controllersFolder = script.Parent
local AnimationController = require(controllersFolder:WaitForChild("AnimationController") :: ModuleScript)
local CameraController = require(controllersFolder:WaitForChild("CameraController") :: ModuleScript)
local OmniVfx = require(controllersFolder:WaitForChild("OmniVfx") :: ModuleScript)
local GunslingerVfx = require(controllersFolder:WaitForChild("GunslingerVfx") :: ModuleScript)
local PhantomVfx = require(controllersFolder:WaitForChild("PhantomVfx") :: ModuleScript)
local ChronoVfx = require(controllersFolder:WaitForChild("ChronoVfx") :: ModuleScript)

local VfxController = {}

local localPlayer = Players.LocalPlayer

local function getVfxFolder(): Folder
	local existing = Workspace:FindFirstChild("CombatVFX")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "CombatVFX"
	folder.Parent = Workspace
	return folder
end

local function createEffectPart(size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?, transparency: number?): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = transparency or 0.15
	if shape then
		part.Shape = shape
	end
	part.Parent = getVfxFolder()
	return part
end

local function spawnShockwaveRing(cframe: CFrame, startSize: Vector3, endSize: Vector3, color: Color3, duration: number): ()
	local ring = createEffectPart(startSize, cframe, color, Enum.PartType.Cylinder, 0.2)
	ring.CFrame = cframe * CFrame.Angles(0, 0, math.rad(90))
	local tween = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = endSize,
		Transparency = 1,
	})
	tween:Play()
	Debris:AddItem(ring, duration + 0.05)
end

local function spawnSparks(origin: Vector3, dir: Vector3?, count: number, color: Color3, speedScale: number?): ()
	local baseDir = if typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 1, 0)
	local s = speedScale or 1
	for _ = 1, count do
		local spread = Vector3.new(
			(math.random() * 2 - 1) * 1.1,
			math.random(10, 100) / 100,
			(math.random() * 2 - 1) * 1.1
		)
		local travel = (baseDir + spread).Unit * (math.random(25, 65) / 10) * s
		local spark = createEffectPart(Vector3.new(0.22, 0.22, 1.1), CFrame.lookAt(origin, origin + travel), color, Enum.PartType.Block, 0.05)
		TweenService:Create(spark, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(origin + travel, origin + travel * 2),
			Size = Vector3.new(0.05, 0.05, 0.2),
			Transparency = 1,
		}):Play()
		Debris:AddItem(spark, 0.28)
	end
end

local function spawnDashAfterimage(character: Model): ()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local hasGhostblade = character:GetAttribute("GhostbladeUntil") ~= nil and ((character:GetAttribute("GhostbladeUntil") :: number) > os.clock())
	local color = if hasGhostblade then Color3.fromRGB(195, 95, 255) else Color3.fromRGB(255, 165, 70)

	for _, partName in { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local src = character:FindFirstChild(partName)
		if src and src:IsA("BasePart") then
			local ghost = createEffectPart(src.Size, src.CFrame, color, nil, 0.45)
			TweenService:Create(ghost, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
				Size = src.Size * 1.08,
			}):Play()
			Debris:AddItem(ghost, 0.3)
		end
	end
end

-- Chớp (Flash): dư ảnh dọc đường đi + vệt neon nối điểm xuất phát → điểm đến
local function spawnFlashAfterimages(character: Model, origin: Vector3?, dir: Vector3?, dist: number, color: Color3): ()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or typeof(dir) ~= "Vector3" then
		return
	end
	local startPos = if typeof(origin) == "Vector3" then origin else root.Position
	local shift = startPos - root.Position
	local steps = 5
	for k = 0, steps do
		local frac = k / steps
		local offset = shift + dir * (dist * frac)
		local life = 0.2 + 0.14 * (1 - frac)
		for _, partName in { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local src = character:FindFirstChild(partName)
			if src and src:IsA("BasePart") then
				local ghost = createEffectPart(src.Size, src.CFrame + offset, color, nil, 0.4 + 0.25 * frac)
				TweenService:Create(ghost, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
					Size = src.Size * 1.06,
				}):Play()
				Debris:AddItem(ghost, life + 0.03)
			end
		end
	end
	local mid = startPos + dir * (dist * 0.5)
	local streak = createEffectPart(Vector3.new(0.9, 0.9, dist), CFrame.lookAt(mid, mid + dir), color, Enum.PartType.Block, 0.2)
	TweenService:Create(streak, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 0.05, dist),
		Transparency = 1,
	}):Play()
	Debris:AddItem(streak, 0.23)
	-- Lớp 2: lõi trắng chớp ở điểm đi và điểm đến
	for _, p in { startPos, startPos + dir * dist } do
		local core = createEffectPart(Vector3.new(2.4, 2.4, 2.4), CFrame.new(p), Color3.new(1, 1, 1), Enum.PartType.Ball, 0.1)
		TweenService:Create(core, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(6, 6, 6),
			Transparency = 1,
		}):Play()
		Debris:AddItem(core, 0.17)
	end
end

-- VFX nhiều lớp cho mọi chiêu (Q/E/R/F): lõi sáng, vòng đất, vòng đứng, cột sáng, tia lửa, vòng trễ
local CLASS_VFX_COLORS: { [string]: { Color3 } } = {
	Brawler = { Color3.fromRGB(255, 150, 55), Color3.fromRGB(255, 225, 120) },
	Gunslinger = { Color3.fromRGB(255, 205, 70), Color3.fromRGB(255, 245, 190) },
	Phantom = { Color3.fromRGB(165, 110, 255), Color3.fromRGB(225, 200, 255) },
	Chrono = { Color3.fromRGB(95, 220, 255), Color3.fromRGB(215, 250, 255) },
	Omni = { Color3.fromRGB(110, 255, 140), Color3.fromRGB(215, 255, 225) },
}

local function spawnLayeredSkillBurst(character: Model, skillKey: any): ()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local palette = CLASS_VFX_COLORS[tostring(character:GetAttribute("ClassId"))] or CLASS_VFX_COLORS.Brawler
	local main, accent = palette[1], palette[2]
	local big = skillKey == "R" or skillKey == "F"
	local k = if big then 1.7 else 1
	local cf = root.CFrame
	local groundCF = CFrame.new(cf.Position - Vector3.new(0, 2.8, 0))
	local flat = groundCF * CFrame.Angles(0, 0, math.rad(90))

	-- Lớp 1: lõi trắng chớp rất nhanh
	local core = createEffectPart(Vector3.new(2, 2, 2) * k, cf, Color3.new(1, 1, 1), Enum.PartType.Ball, 0.05)
	TweenService:Create(core, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(7, 7, 7) * k,
		Transparency = 1,
	}):Play()
	Debris:AddItem(core, 0.19)

	-- Lớp 2: quầng màu bao quanh lõi (chậm hơn, mờ hơn)
	local halo = createEffectPart(Vector3.new(3, 3, 3) * k, cf, main, Enum.PartType.Ball, 0.45)
	TweenService:Create(halo, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(11, 11, 11) * k,
		Transparency = 1,
	}):Play()
	Debris:AddItem(halo, 0.37)

	-- Lớp 3: vòng sốc lan trên mặt đất
	spawnShockwaveRing(flat, Vector3.new(0.3, 2, 2), Vector3.new(0.2, 15, 15) * k, main, 0.38)

	-- Lớp 4: vòng đứng lao tới trước
	spawnShockwaveRing(cf * CFrame.new(0, 0, -2.5) * CFrame.Angles(math.rad(90), 0, 0), Vector3.new(0.3, 2, 2), Vector3.new(0.2, 9, 9) * k, accent, 0.28)

	-- Lớp 5: cột sáng vút lên
	local pillar = createEffectPart(Vector3.new(2.4, 1, 2.4) * k, groundCF * CFrame.new(0, 0.5, 0), accent, Enum.PartType.Cylinder, 0.3)
	pillar.CFrame = groundCF * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Size = Vector3.new(1, 2.4 * k, 2.4 * k)
	TweenService:Create(pillar, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(14 * k, 0.4, 0.4),
		Transparency = 1,
	}):Play()
	Debris:AddItem(pillar, 0.4)

	-- Lớp 6: tia lửa tỏa ra
	spawnSparks(cf.Position, cf.LookVector, if big then 14 else 8, accent, 1.2 * k)

	-- Lớp 7: vòng trễ lớn hơn, mờ hơn
	task.delay(0.1, function()
		spawnShockwaveRing(flat, Vector3.new(0.2, 2, 2), Vector3.new(0.12, 22, 22) * k, main, 0.5)
	end)
	if big then
		task.delay(0.2, function()
			spawnShockwaveRing(flat, Vector3.new(0.2, 2, 2), Vector3.new(0.1, 30, 30), accent, 0.6)
			spawnSparks(cf.Position, Vector3.new(0, 1, 0), 10, main, 1.6)
		end)
	end
end

local function spawnDamageNumber(position: Vector3, damage: number, isHeavy: boolean, isCrit: boolean?, passiveTags: { string }?): ()
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Position = position + Vector3.new(math.random(-16, 16) / 10, 2.3, math.random(-16, 16) / 10)
	anchor.Parent = getVfxFolder()

	local gui = Instance.new("BillboardGui")
	gui.Size = if isCrit then UDim2.fromOffset(150, 56) elseif isHeavy then UDim2.fromOffset(120, 48) else UDim2.fromOffset(88, 36)
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.72)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	if isCrit then
		label.Text = string.format("CRIT -%d!", damage)
		label.TextColor3 = Color3.fromRGB(255, 70, 70)
	elseif isHeavy then
		label.Text = string.format("-%d!", damage)
		label.TextColor3 = Color3.fromRGB(255, 215, 65)
	else
		label.Text = string.format("-%d", damage)
		label.TextColor3 = Color3.fromRGB(255, 130, 65)
	end
	label.TextStrokeTransparency = 0.12
	label.TextStrokeColor3 = Color3.fromRGB(20, 8, 8)
	label.Parent = gui

	if passiveTags and #passiveTags > 0 then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.fromScale(1, 0.28)
		sub.Position = UDim2.fromScale(0, 0.72)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamBold
		sub.TextScaled = true
		local tagMap = {
			Spellblade = "KIẾM PHÉP",
			Botrk = "SUY VONG",
			Cleaver = "PHÁ GIÁP",
			Lifesteal = "HÚT MÁU",
		}
		local tagName = tagMap[passiveTags[1]] or passiveTags[1]
		sub.Text = tagName
		sub.TextColor3 = Color3.fromRGB(255, 235, 130)
		sub.TextStrokeTransparency = 0.2
		sub.Parent = gui
		TweenService:Create(sub, TweenInfo.new(0.75), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end

	local riseTween = TweenService:Create(anchor, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 3.4, 0),
	})
	local fadeTween = TweenService:Create(label, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	riseTween:Play()
	fadeTween:Play()
	Debris:AddItem(anchor, 0.8)
end

local function flashHitTarget(target: Model, isHeavy: boolean): ()
	local existing = target:FindFirstChild("HitFlashHighlight")
	if existing then
		existing:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HitFlashHighlight"
	hl.FillColor = if isHeavy then Color3.fromRGB(255, 210, 75) else Color3.fromRGB(255, 110, 55)
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 0.25
	hl.OutlineTransparency = 0.2
	hl.Parent = target

	TweenService:Create(hl, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FillTransparency = 1,
		OutlineTransparency = 1,
	}):Play()
	Debris:AddItem(hl, 0.18)
end

function VfxController.HandleEffect(data: any): ()
	if type(data) ~= "table" then
		return
	end

	local effectType = data.Type
	if effectType == "SkillVfx" and typeof(data.Character) == "Instance" and data.Character:IsA("Model") then
		spawnLayeredSkillBurst(data.Character, data.SkillKey)
	end
	if OmniVfx.HandleEffect(data) then
		return
	end
	if GunslingerVfx.HandleEffect(data) then
		return
	end
	if PhantomVfx.HandleEffect(data) then
		return
	end
	if ChronoVfx.HandleEffect(data) then
		return
	end
	if effectType == "AttackAnim" then
		local character = data.Character
		local step = data.ComboStep
		if typeof(character) == "Instance" and character:IsA("Model") then
			local actionName = "M1_" .. tostring(step)
			if step == 1 or step == 2 then
				AnimationController.PlayAction(character, actionName, 0.34)
			elseif step == 3 then
				AnimationController.PlayAction(character, actionName, 0.42)
			elseif step == 4 then
				AnimationController.PlayAction(character, actionName, 0.5)
			end
			local origin = data.Origin
			if typeof(origin) == "CFrame" then
				if step == 1 or step == 2 then
					local arc = createEffectPart(Vector3.new(2.2, 0.3, 3.2), origin * CFrame.new(0, 0.2, -2.5), Color3.fromRGB(255, 155, 65), Enum.PartType.Ball, 0.25)
					TweenService:Create(arc, TweenInfo.new(0.18), {
						Size = Vector3.new(4.2, 0.2, 5.2),
						Transparency = 1,
					}):Play()
					Debris:AddItem(arc, 0.2)
				elseif step == 3 then
					spawnShockwaveRing(origin * CFrame.new(0, -0.3, 0), Vector3.new(0.25, 2, 2), Vector3.new(0.15, 9.5, 9.5), Color3.fromRGB(255, 185, 75), 0.28)
				elseif step == 4 then
					local forwardCF = origin * CFrame.new(0, 0, -3.5) * CFrame.Angles(math.rad(90), 0, 0)
					spawnShockwaveRing(forwardCF, Vector3.new(0.4, 2, 2), Vector3.new(0.2, 12, 12), Color3.fromRGB(255, 145, 45), 0.34)
					spawnShockwaveRing(forwardCF, Vector3.new(0.3, 1.5, 1.5), Vector3.new(0.15, 8, 8), Color3.fromRGB(255, 225, 110), 0.24)
					spawnSparks((origin * CFrame.new(0, 0, -3)).Position, origin.LookVector, 8, Color3.fromRGB(255, 190, 75), 1.2)
				end
			end
			if character == localPlayer.Character then
				CameraController.TriggerSkillCamera(actionName)
			end
		end
	elseif effectType == "HitImpact" then
		local target = data.Target
		if typeof(target) == "Instance" and target:IsA("Model") and data.HitType ~= "Tick" then
			AnimationController.PlayHitReaction(target, data.HitType or "Light", data.HitDir)
			flashHitTarget(target, data.IsHeavy == true)
		end

		local pos = data.Position
		if typeof(pos) == "Vector3" then
			local isHeavy = data.IsHeavy == true
			local isCrit = data.IsCrit == true
			if data.HitType == "Tick" then
				-- Sát thương theo thời gian: chỉ hiện số nhỏ, không phản ứng/rung camera
				spawnDamageNumber(pos, data.Damage or 0, false, false, nil)
				return
			end
			local baseColor = if typeof(data.Color) == "Color3" then data.Color else Color3.fromRGB(255, 110, 45)
			local color = if isCrit then Color3.fromRGB(255, 80, 80) elseif isHeavy then Color3.fromRGB(255, 200, 60) else baseColor
			local burst = createEffectPart(
				if isHeavy then Vector3.new(2, 2, 2) else Vector3.new(1.2, 1.2, 1.2),
				CFrame.new(pos),
				color,
				Enum.PartType.Ball,
				0.15
			)
			local targetSize = if isCrit then Vector3.new(8.5, 8.5, 8.5) elseif isHeavy then Vector3.new(7, 7, 7) else Vector3.new(4, 4, 4)
			TweenService:Create(burst, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = targetSize,
				Transparency = 1,
			}):Play()
			Debris:AddItem(burst, 0.25)

			spawnSparks(pos, data.HitDir, if isHeavy then 8 else 4, color, if isHeavy then 1.3 else 0.9)
			spawnDamageNumber(pos, data.Damage or 0, isHeavy, isCrit, data.PassiveTags)
			if data.Attacker == localPlayer then
				CameraController.AddShake(if isHeavy then 0.55 else 0.22)
				CameraController.TriggerSkillCamera("HitKick")
			end
		end
	elseif effectType == "DashVfx" then
		local character = data.Character
		local style = data.Style or "Slide"
		local origin = data.Origin
		local dir = data.Direction
		local dist = data.Distance or 14
		local dashDur = data.Duration or 0.22
		local flashColor = if typeof(character) == "Instance" and character:GetAttribute("ClassId") == "Chrono" then Color3.fromRGB(110, 225, 255) else Color3.fromRGB(165, 120, 255)
		if typeof(character) == "Instance" and character:IsA("Model") then
			if style == "Roll" then
				AnimationController.PlayAction(character, "DashRoll", dashDur + 0.08)
			elseif style == "Flash" then
				AnimationController.PlayAction(character, "DashFlash", 0.1)
				spawnFlashAfterimages(character, origin, dir, dist, flashColor)
			else
				AnimationController.PlayAction(character, "Dash", dashDur + 0.2)
				spawnDashAfterimage(character)
				task.delay(0.09, function()
					if character.Parent then
						spawnDashAfterimage(character)
					end
				end)
			end
			if character == localPlayer.Character then
				CameraController.TriggerSkillCamera("Dash")
			end
		end
		if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
			local cf = CFrame.lookAt(origin, origin + dir) * CFrame.Angles(math.rad(90), 0, 0)
			if style == "Flash" then
				spawnShockwaveRing(cf, Vector3.new(0.3, 2, 2), Vector3.new(0.15, 8, 8), flashColor, 0.2)
				local endPos = origin + dir * dist
				spawnShockwaveRing(CFrame.lookAt(endPos, endPos + dir) * CFrame.Angles(math.rad(90), 0, 0), Vector3.new(0.3, 2, 2), Vector3.new(0.15, 8, 8), flashColor, 0.2)
			elseif style == "Roll" then
				spawnShockwaveRing(cf, Vector3.new(0.3, 2, 2), Vector3.new(0.15, 5, 5), Color3.fromRGB(200, 185, 150), 0.3)
			else
				spawnShockwaveRing(cf, Vector3.new(0.3, 2, 2), Vector3.new(0.15, 7, 7), Color3.fromRGB(255, 175, 80), 0.25)
			end
		end
	elseif effectType == "SkillVfx" then
		local character = data.Character
		local skillKey = data.SkillKey
		local origin = data.Origin
		if typeof(character) ~= "Instance" or not character:IsA("Model") then
			return
		end
		local isLocal = character == localPlayer.Character

		if skillKey == "Q" then
			AnimationController.PlayAction(character, "Q", 0.78)
			local qk = if data.Empowered then 7 else 1
			-- Dư ảnh nắm đấm KHỔNG LỒ (kiểu stand nhưng to hơn hẳn), chỉ hiệu ứng client
			local fistScale = if data.Empowered then 1.2 else 0.8 -- nắm đấm ≈ 1.5 lần đầu (R6 đầu ≈ 1.25 stud)
			-- 6 vị trí tản quanh thân (stud) để nhìn rõ từng cú đấm
			local fistSlots = {
				{x = 1.6, y = 0.8}, {x = -1.6, y = 0.1}, {x = 0.5, y = 1.7},
				{x = -2.4, y = 1.4}, {x = 2.5, y = -0.3}, {x = -0.6, y = -0.7},
			}
			local function spawnGiantFist(sideSign: number, layer: number, sl: any)
				local root = character:FindFirstChild("HumanoidRootPart")
				if not root or not root:IsA("BasePart") then
					return
				end
				local s = fistScale
				local startT = ({0.08, 0.5, 0.72})[layer]
				-- bắt đầu sau lưng ~25cm (z=+1.4 stud), đấm ra trước 1.5m (~5.4 stud)
				local base = root.CFrame * CFrame.new(sl.x, sl.y, 1.4)
				local goal = root.CFrame * CFrame.new(sl.x, sl.y, 1.4 - 5.4)
				local holder = Instance.new("Model")
				holder.Name = "BrawlerGiantFist"
				local anchor = Instance.new("Part")
				anchor.Name = "FistRoot"
				anchor.Size = Vector3.new(0.2, 0.2, 0.2)
				anchor.Transparency = 1
				anchor.Anchored = true
				anchor.CanCollide = false
				anchor.CanQuery = false
				anchor.CanTouch = false
				anchor.CFrame = base
				anchor.Parent = holder
				-- {kích thước, vị trí cục bộ, màu}: thân nắm đấm, 4 ngón, ngón cái, cổ tay, cẳng tay
				local gold = Color3.fromRGB(255, 170, 55)
				local hot = Color3.fromRGB(255, 95, 35)
				local specs = {
					{Vector3.new(2.4, 2.0, 2.2), Vector3.new(0, 0, 0), gold},
					{Vector3.new(0.55, 0.95, 0.9), Vector3.new(-0.9, 0.15, -1.4), hot},
					{Vector3.new(0.55, 0.95, 0.9), Vector3.new(-0.3, 0.15, -1.4), hot},
					{Vector3.new(0.55, 0.95, 0.9), Vector3.new(0.3, 0.15, -1.4), hot},
					{Vector3.new(0.55, 0.95, 0.9), Vector3.new(0.9, 0.15, -1.4), hot},
					{Vector3.new(0.7, 0.7, 1.5), Vector3.new(-sideSign * 1.35, 0.55, -0.4), gold},
					{Vector3.new(1.7, 1.5, 1.2), Vector3.new(0, 0, 1.5), hot},
					{Vector3.new(1.9, 1.8, 3.2), Vector3.new(0, 0, 3.2), gold},
				}
				local parts = {}
				for _, sp in specs do
					local p = Instance.new("Part")
					p.Size = sp[1] * s
					p.Color = if layer == 1 then (if sp[3] == hot then Color3.fromRGB(255, 228, 205) else Color3.fromRGB(255, 252, 245)) else sp[3]
					p.Material = if layer == 1 then Enum.Material.SmoothPlastic else Enum.Material.Neon
					p.Transparency = startT
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
					p.Massless = true
					p.CastShadow = false
					p.CFrame = base * CFrame.new(sp[2] * s)
					p.Parent = holder
					local w = Instance.new("WeldConstraint")
					w.Part0 = anchor
					w.Part1 = p
					w.Parent = p
					table.insert(parts, p)
				end
				if layer == 1 then
					local hl = Instance.new("Highlight")
					hl.FillTransparency = 1
					hl.OutlineColor = Color3.fromRGB(20, 15, 15)
					hl.OutlineTransparency = 0
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Adornee = holder
					hl.Parent = holder
					TweenService:Create(hl, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.22), {OutlineTransparency = 1}):Play()
				end
				holder.Parent = workspace
				TweenService:Create(anchor, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = goal}):Play()
				for _, p in parts do
					TweenService:Create(p, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.22), {Transparency = 1}):Play()
				end
				Debris:AddItem(holder, 0.6)
			end
			local function spawnQFists(i: number)
				local side = if i % 2 == 1 then 1 else -1
				local sl = fistSlots[i] or fistSlots[1]
				spawnGiantFist(side, 1, sl)
				task.delay(0.04, function()
					if character.Parent then
						spawnGiantFist(side, 2, sl)
					end
				end)
				task.delay(0.08, function()
					if character.Parent then
						spawnGiantFist(side, 3, sl)
					end
				end)
			end
			if isLocal then
				CameraController.TriggerSkillCamera("Q")
			end
			for i = 1, 6 do
				task.delay((i - 1) * 0.11, function()
					if not character.Parent then
						return
					end
					local root = character:FindFirstChild("HumanoidRootPart")
					if root and root:IsA("BasePart") then
						spawnQFists(i)
						local punchPos = root.CFrame * CFrame.new(math.random(-12, 12) / 10 * qk, math.random(-5, 8) / 10 * qk, -3.5 - (qk - 1) * 2.5)
						local orb = createEffectPart(Vector3.new(1.3, 1.3, 2.8) * qk, punchPos, Color3.fromRGB(255, 130, 40), Enum.PartType.Ball, 0.2)
						TweenService:Create(orb, TweenInfo.new(0.16), {
							Size = Vector3.new(2.2, 2.2, 5.2) * qk,
							Transparency = 1,
						}):Play()
						Debris:AddItem(orb, 0.18)
					end
				end)
			end
		elseif skillKey == "E" then
			AnimationController.PlayAction(character, "E", 0.55)
			local ek = if data.Empowered then 5 else 1
			if isLocal then
				CameraController.TriggerSkillCamera("E")
			end
			if typeof(origin) == "CFrame" then
				for k = 1, 3 do
					task.delay((k - 1) * 0.08, function()
						local ringCF = origin * CFrame.new(0, (k - 1) * 2.2, -1.5)
						spawnShockwaveRing(ringCF, Vector3.new(0.35, 2, 2), Vector3.new(0.2, (8 + k * 2) * ek, (8 + k * 2) * ek), Color3.fromRGB(255, 205, 55), 0.34)
					end)
				end
				local pillar = createEffectPart(Vector3.new(2.2, 10, 2.2), origin * CFrame.new(0, 4, -2), Color3.fromRGB(255, 190, 65), Enum.PartType.Cylinder, 0.35)
				pillar.CFrame = (origin * CFrame.new(0, 4, -2)) * CFrame.Angles(0, 0, math.rad(90))
				TweenService:Create(pillar, TweenInfo.new(0.32), {
					Size = Vector3.new(16 * ek, 0.4 * ek, 0.4 * ek),
					Transparency = 1,
				}):Play()
				Debris:AddItem(pillar, 0.35)
			end
		elseif skillKey == "R" then
			AnimationController.PlayAction(character, "R", 0.62)
			if isLocal then
				CameraController.TriggerSkillCamera("R")
			end
		elseif skillKey == "F" then
			AnimationController.PlayAction(character, "F", 0.68)
			if isLocal then
				CameraController.TriggerSkillCamera("F")
			end
			if typeof(origin) == "CFrame" then
				local fr: number = (data.Radius :: number?) or 20
				local chargeSphere = createEffectPart(Vector3.new(4, 4, 4), origin, Color3.fromRGB(255, 225, 95), Enum.PartType.Ball, 0.35)
				TweenService:Create(chargeSphere, TweenInfo.new(0.28), {
					Size = Vector3.new(1, 1, 1),
					Transparency = 0.05,
				}):Play()
				Debris:AddItem(chargeSphere, 0.3)

				task.delay(0.28, function()
					local nova = createEffectPart(Vector3.new(4, 4, 4), origin, Color3.fromRGB(255, 185, 55), Enum.PartType.Ball, 0.15)
					TweenService:Create(nova, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = Vector3.new(fr * 1.9, fr * 1.9, fr * 1.9),
						Transparency = 1,
					}):Play()
					Debris:AddItem(nova, 0.48)

					local pillar = createEffectPart(Vector3.new(28, 6, 6), origin * CFrame.new(0, 8, 0), Color3.fromRGB(255, 220, 100), Enum.PartType.Cylinder, 0.2)
					pillar.CFrame = (origin * CFrame.new(0, 8, 0)) * CFrame.Angles(0, 0, math.rad(90))
					TweenService:Create(pillar, TweenInfo.new(0.45), {
						Size = Vector3.new(36 * fr / 20, 12 * fr / 20, 12 * fr / 20),
						Transparency = 1,
					}):Play()
					Debris:AddItem(pillar, 0.48)

					spawnShockwaveRing(origin * CFrame.new(0, -2.5, 0), Vector3.new(0.5, 4, 4), Vector3.new(0.25, fr * 2.1, fr * 2.1), Color3.fromRGB(255, 100, 35), 0.52 + fr / 100)
					spawnShockwaveRing(origin * CFrame.new(0, -2.3, 0), Vector3.new(0.4, 3, 3), Vector3.new(0.2, fr * 1.5, fr * 1.5), Color3.fromRGB(255, 230, 110), 0.4 + fr / 150)
					spawnSparks(origin.Position, Vector3.new(0, 1, 0), 16, Color3.fromRGB(255, 210, 85), 2.0)
				end)
			end
		end
	elseif effectType == "GroundSlamImpact" then
		local pos = data.Position
		if typeof(pos) == "Vector3" then
			local groundCF = CFrame.new(pos.X, math.max(0.2, pos.Y - 2.6), pos.Z)
			local s: number = ((data.Radius :: number?) or 14) / 14
			spawnShockwaveRing(groundCF, Vector3.new(0.5, 3, 3), Vector3.new(0.25, 30 * s, 30 * s), Color3.fromRGB(255, 90, 45), 0.46 + s * 0.05)
			spawnShockwaveRing(groundCF * CFrame.new(0, 0.2, 0), Vector3.new(0.35, 2, 2), Vector3.new(0.2, 20 * s, 20 * s), Color3.fromRGB(255, 200, 70), 0.32 + s * 0.04)
			local craterGlow = createEffectPart(Vector3.new(0.2, 6, 6), groundCF, Color3.fromRGB(255, 110, 40), Enum.PartType.Cylinder, 0.25)
			craterGlow.CFrame = groundCF * CFrame.Angles(0, 0, math.rad(90))
			TweenService:Create(craterGlow, TweenInfo.new(0.65), {
				Size = Vector3.new(0.1, 22 * s, 22 * s),
				Transparency = 1,
			}):Play()
			Debris:AddItem(craterGlow, 0.68)

			for i = 1, 12 do
				local angle = (i / 12) * math.pi * 2
				local rockPos = groundCF.Position + Vector3.new(math.cos(angle) * 5.5 * s, 0.8, math.sin(angle) * 5.5 * s)
				local rock = createEffectPart(Vector3.new(1.9, 1.5, 1.9) * math.min(s, 3), CFrame.new(rockPos) * CFrame.Angles(angle, i, 0), Color3.fromRGB(95, 85, 80), Enum.PartType.Block, 0)
				rock.Material = Enum.Material.Slate
				TweenService:Create(rock, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = rockPos + Vector3.new(math.cos(angle) * 2.5, -1.8, math.sin(angle) * 2.5),
					Transparency = 1,
				}):Play()
				Debris:AddItem(rock, 0.7)
			end
			spawnSparks(groundCF.Position + Vector3.new(0, 0.6, 0), Vector3.new(0, 1, 0), 12, Color3.fromRGB(255, 145, 55), 1.6)
			CameraController.TriggerSkillCamera("R_Impact")
		end
	elseif effectType == "PassiveVfx" then
		local pos = data.Position
		if typeof(pos) == "Vector3" then
			local passive = data.Passive
			local radius = (data.Radius :: number?) or 9
			if passive == "Iceborn" then
				local groundCF = CFrame.new(pos.X, math.max(0.2, pos.Y - 2.3), pos.Z)
				spawnShockwaveRing(groundCF, Vector3.new(0.3, 3, 3), Vector3.new(0.2, radius * 2, radius * 2), Color3.fromRGB(95, 215, 255), 0.55)
				spawnSparks(pos, Vector3.new(0, 1, 0), 10, Color3.fromRGB(145, 235, 255), 1.2)
			elseif passive == "Sunfire" then
				local groundCF = CFrame.new(pos.X, math.max(0.2, pos.Y - 2.4), pos.Z)
				spawnShockwaveRing(groundCF, Vector3.new(0.2, 4, 4), Vector3.new(0.15, radius * 2, radius * 2), Color3.fromRGB(255, 125, 40), 0.45)
			end
		end
	end
end

return VfxController
