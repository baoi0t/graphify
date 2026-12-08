--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local BrawlerConfig = require(ReplicatedStorage.Shared.Config.BrawlerConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local CharacterService = require(ServerScriptService.Server.Services.CharacterService)
local OmniService = require(ServerScriptService.Server.Services.OmniService)
local GunslingerService = require(ServerScriptService.Server.Services.GunslingerService)
local PhantomService = require(ServerScriptService.Server.Services.PhantomService)
local ChronoService = require(ServerScriptService.Server.Services.ChronoService)
local ManaService = require(ServerScriptService.Server.Services.ManaService)

local CombatService = {}

type PlayerCooldowns = {
	[string]: number,
}

local playerCooldowns: { [Player]: PlayerCooldowns } = {}
local lastSelectAt: { [Player]: number } = {}
local combatActionRemote: RemoteEvent
local combatEffectRemote: RemoteEvent

local function getCooldownTable(player: Player): PlayerCooldowns
	local tbl = playerCooldowns[player]
	if not tbl then
		tbl = {}
		playerCooldowns[player] = tbl
	end
	return tbl
end

local function isOnCooldown(player: Player, key: string): boolean
	local cds = getCooldownTable(player)
	local readyAt = cds[key]
	if not readyAt then
		return false
	end
	return os.clock() < readyAt
end

local function getEffectiveCooldown(baseCd: number, abilityHaste: number): number
	return baseCd * (100 / (100 + math.max(0, abilityHaste)))
end

local function setCooldown(player: Player, key: string, baseDuration: number): ()
	local stats = ShopService.GetPlayerStats(player)
	local duration = if key == "M1" then baseDuration else getEffectiveCooldown(baseDuration, stats.AbilityHaste)
	local cds = getCooldownTable(player)
	cds[key] = os.clock() + duration
	combatEffectRemote:FireClient(player, {
		Type = "Cooldown",
		Key = key,
		Duration = duration,
	})
end

local function applyVelocityImpulse(targetRoot: BasePart, velocity: Vector3, duration: number, maxForce: number?): ()
	local existingAtt = targetRoot:FindFirstChild("CombatImpulseAttachment")
	local attachment: Attachment
	if existingAtt and existingAtt:IsA("Attachment") then
		attachment = existingAtt
	else
		local newAtt = Instance.new("Attachment")
		newAtt.Name = "CombatImpulseAttachment"
		newAtt.Parent = targetRoot
		attachment = newAtt
	end

	local existing = targetRoot:FindFirstChild("CombatLinearVelocity")
	if existing then
		existing:Destroy()
	end

	local lv = Instance.new("LinearVelocity")
	lv.Name = "CombatLinearVelocity"
	lv.Attachment0 = attachment
	lv.MaxForce = maxForce or 65000
	lv.VectorVelocity = velocity
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = targetRoot

	task.delay(duration, function()
		if lv.Parent then
			lv:Destroy()
		end
	end)
end

local function setAuraIntensity(character: Model, active: boolean): ()
	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end
	local emitter = root:FindFirstChild("ChiAuraEmitter")
	if emitter and emitter:IsA("ParticleEmitter") then
		emitter.Rate = if active then 42 else 0
	end
end

local function getOverdriveMultiplier(character: Model): number
	local mult = 1
	local overdriveUntil = (character:GetAttribute("OverdriveUntil") :: number?) or 0
	if os.clock() < overdriveUntil then
		mult *= BrawlerConfig.Overdrive.DamageMultiplier
	end
	local dmUntil = (character:GetAttribute("DamageMultUntil") :: number?) or 0
	if os.clock() < dmUntil then
		mult *= ((character:GetAttribute("DamageMult") :: number?) or 1)
	end
	return mult
end

local function findTargetsInBox(attackerChar: Model, centerCFrame: CFrame, boxSize: Vector3): { Model }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attackerChar }

	local parts = Workspace:GetPartBoundsInBox(centerCFrame, boxSize, params)
	local seen: { [Model]: boolean } = {}
	local targets: { Model } = {}

	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not seen[model] and model ~= attackerChar then
			if CombatUtils.IsAlive(model) then
				seen[model] = true
				table.insert(targets, model)
			end
		end
	end

	return targets
end

local function findTargetsInRadius(attackerChar: Model, origin: Vector3, radius: number): { Model }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attackerChar }

	local parts = Workspace:GetPartBoundsInRadius(origin, radius, params)
	local seen: { [Model]: boolean } = {}
	local targets: { Model } = {}

	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not seen[model] and model ~= attackerChar then
			if CombatUtils.IsAlive(model) then
				seen[model] = true
				table.insert(targets, model)
			end
		end
	end

	return targets
end

local function triggerSpellbladeWindow(character: Model, stats: ShopService.ComputedStats): ()
	if stats.Passives["TrinityForce"] then
		character:SetAttribute("SpellbladeUntil", os.clock() + 5.0)
	end
	if stats.Passives["IcebornGauntlet"] then
		character:SetAttribute("IcebornUntil", os.clock() + 5.0)
	end
end

local function dealDamageToTarget(
	attacker: Player,
	attackerChar: Model,
	targetChar: Model,
	baseDamage: number,
	knockDir: Vector3,
	knockbackForce: number,
	knockUpForce: number,
	hitstun: number,
	isHeavy: boolean,
	hitTypeOverride: string?,
	isBasicAttack: boolean?,
	flags: any?
): ()
	if targetChar:GetAttribute("IsInvulnerable") == true then
		return
	end

	local targetHumanoid = CombatUtils.GetHumanoid(targetChar)
	local targetRoot = CombatUtils.GetRoot(targetChar)
	if not targetHumanoid or not targetRoot or targetHumanoid.Health <= 0 then
		return
	end

	local stats = ShopService.GetPlayerStats(attacker)
	local now = os.clock()
	local totalDamage = baseDamage * getOverdriveMultiplier(attackerChar)
	local isCrit = false
	local passiveTags: { string } = {}

	-- Tỉ lệ chí mạng cho đòn M1 (và đòn kích hoạt Kiếm Phép)
	if isBasicAttack and math.random() < stats.CritChance then
		isCrit = true
		totalDamage *= BrawlerConfig.CritMultiplier
	end

	-- Nội tại Gươm Suy Vong (BOTRK): +6% máu hiện tại mục tiêu khi M1
	if isBasicAttack and stats.Passives["BladeOfRuinedKing"] then
		local botrkBonus = math.min(55, math.round(targetHumanoid.Health * 0.06))
		totalDamage += botrkBonus
		table.insert(passiveTags, "Botrk")
	end

	-- Nội tại Tam Hợp Kiếm (Kiếm Phép): +100% AD cho đòn M1 kế tiếp sau chiêu
	if isBasicAttack and stats.Passives["TrinityForce"] then
		local sbUntil = (attackerChar:GetAttribute("SpellbladeUntil") :: number?) or 0
		if now < sbUntil then
			attackerChar:SetAttribute("SpellbladeUntil", 0)
			totalDamage += stats.AD
			table.insert(passiveTags, "Spellblade")
		end
	end

	-- Nội tại Rìu Đen: Cộng dồn Phá Giáp tối đa 5 tầng (+6%/tầng)
	local cleaverExpire = (targetChar:GetAttribute("CleaverExpireAt") :: number?) or 0
	local cleaverStacks = if now < cleaverExpire then ((targetChar:GetAttribute("CleaverStacks") :: number?) or 0) else 0
	if cleaverStacks > 0 then
		totalDamage *= (1 + cleaverStacks * 0.06)
	end
	if stats.Passives["BlackCleaver"] then
		local nextStacks = math.min(5, cleaverStacks + 1)
		targetChar:SetAttribute("CleaverStacks", nextStacks)
		targetChar:SetAttribute("CleaverExpireAt", now + 4.0)
		table.insert(passiveTags, "Cleaver")
	end

	local drUntil = (targetChar:GetAttribute("DamageReductionUntil") :: number?) or 0
	if now < drUntil then
		totalDamage *= (1 - math.clamp((targetChar:GetAttribute("DamageReduction") :: number?) or 0, 0, 0.9))
	end

	local finalDamage = math.max(1, math.round(totalDamage))
	local wasAlive = targetHumanoid.Health > 0
	targetHumanoid:TakeDamage(finalDamage)
	targetChar:SetAttribute("LastHitTime", now)

	-- Thưởng Vàng khi đánh trúng / hạ gục Dummy
	if not (flags and flags.NoGold) then
		ShopService.AddGold(attacker, ItemConfig.GoldPerHit)
	end
	if wasAlive and targetHumanoid.Health <= 0 then
		ShopService.AddGold(attacker, ItemConfig.GoldPerDummyKill)
	end

	-- Nội tại Huyết Kiếm: Hút máu 14% sát thương gây ra
	if stats.Passives["Bloodthirster"] then
		local attackerHum = CombatUtils.GetHumanoid(attackerChar)
		if attackerHum and attackerHum.Health > 0 and attackerHum.Health < attackerHum.MaxHealth then
			local heal = math.max(1, math.round(finalDamage * 0.14))
			attackerHum.Health = math.min(attackerHum.MaxHealth, attackerHum.Health + heal)
			table.insert(passiveTags, "Lifesteal")
		end
	end

	-- Hút máu nhẹ: Nhẫn Hút Máu (6%) + hút máu từ buff alien
	do
		local lsFrac = 0
		if stats.Passives["VampiricRing"] then
			lsFrac += 0.06
		end
		if now < ((attackerChar:GetAttribute("OmniLifestealUntil") :: number?) or 0) then
			lsFrac += ((attackerChar:GetAttribute("OmniLifesteal") :: number?) or 0)
		end
		if lsFrac > 0 then
			local attackerHum2 = CombatUtils.GetHumanoid(attackerChar)
			if attackerHum2 and attackerHum2.Health > 0 and attackerHum2.Health < attackerHum2.MaxHealth then
				attackerHum2.Health = math.min(attackerHum2.MaxHealth, attackerHum2.Health + math.max(1, math.round(finalDamage * lsFrac)))
			end
		end
	end

	-- Nội tại Găng Tay Băng Giá: Tạo vùng băng AoE sau khi dùng chiêu
	if isBasicAttack and stats.Passives["IcebornGauntlet"] then
		local ibUntil = (attackerChar:GetAttribute("IcebornUntil") :: number?) or 0
		if now < ibUntil then
			attackerChar:SetAttribute("IcebornUntil", 0)
			local frostDmg = math.round(18 + stats.AP * 0.45)
			local frostTargets = findTargetsInRadius(attackerChar, targetRoot.Position, 10)
			for _, fTarget in frostTargets do
				local fHum = CombatUtils.GetHumanoid(fTarget)
				if fHum and fHum.Health > 0 then
					fHum:TakeDamage(frostDmg)
					fTarget:SetAttribute("LastHitTime", now)
				end
			end
			combatEffectRemote:FireAllClients({
				Type = "PassiveVfx",
				Passive = "Iceborn",
				Position = targetRoot.Position,
				Radius = 10,
			})
		end
	end

	if hitstun > 0 then
		targetChar:SetAttribute("StunnedUntil", math.max((targetChar:GetAttribute("StunnedUntil") :: number?) or 0, now + hitstun))
	end

	local resist = (targetChar:GetAttribute("KnockbackResistance") :: number?) or 0
	local scale = math.clamp(1 - resist, 0.1, 1)
	if knockbackForce > 0 or knockUpForce > 0 then
		local impulse = knockDir * (knockbackForce * scale) + Vector3.new(0, knockUpForce * scale, 0)
		applyVelocityImpulse(targetRoot, impulse, 0.16)
	end

	local hitType = hitTypeOverride or (if knockUpForce >= 40 then "Launch" elseif isHeavy or isCrit then "Heavy" else "Light")
	combatEffectRemote:FireAllClients({
		Type = "HitImpact",
		Target = targetChar,
		HitDir = knockDir,
		HitType = if flags and flags.Tick then "Tick" else hitType,
		Color = if flags then flags.Color else nil,
		Position = targetRoot.Position,
		Damage = finalDamage,
		IsHeavy = isHeavy or isCrit,
		IsCrit = isCrit,
		PassiveTags = passiveTags,
		Attacker = attacker,
		AttackerChar = attackerChar,
	})
end

local function canAct(character: Model): boolean
	if not CombatUtils.IsAlive(character) then
		return false
	end
	local now = os.clock()
	local stunnedUntil = (character:GetAttribute("StunnedUntil") :: number?) or 0
	local actionLockUntil = (character:GetAttribute("ActionLockUntil") :: number?) or 0
	return now >= stunnedUntil and now >= actionLockUntil
end

local function getAttackForward(root: BasePart, aimDir: any): Vector3
	if typeof(aimDir) == "Vector3" then
		local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
		if flat.Magnitude > 0.05 then
			return flat.Unit
		end
	end
	return CombatUtils.GetFlatLookVector(root)
end

local function handleM1(player: Player, character: Model, aimDir: any): ()
	if not canAct(character) or isOnCooldown(player, "M1") then
		return
	end

	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end

	local now = os.clock()
	local lastAttack = (character:GetAttribute("LastAttackTime") :: number?) or 0
	local step = (character:GetAttribute("ComboStep") :: number?) or 0

	if now - lastAttack > BrawlerConfig.ComboResetTime then
		step = 0
	end
	step = (step % #BrawlerConfig.ComboHits) + 1

	local hitCfg = BrawlerConfig.ComboHits[step]
	character:SetAttribute("ComboStep", step)
	character:SetAttribute("LastAttackTime", now)
	character:SetAttribute("ActionLockUntil", now + hitCfg.Cooldown * 0.72)
	setCooldown(player, "M1", hitCfg.Cooldown)

	local forward = getAttackForward(root, aimDir)
	local boxCF = CFrame.lookAt(root.Position + forward * hitCfg.ForwardOffset, root.Position + forward * (hitCfg.ForwardOffset + 1))

	combatEffectRemote:FireAllClients({
		Type = "AttackAnim",
		Character = character,
		Action = "M1",
		ComboStep = step,
		Origin = root.CFrame,
	})

	task.delay(0.08, function()
		if not CombatUtils.IsAlive(character) then
			return
		end
		local hitTargets = findTargetsInBox(character, boxCF, hitCfg.HitboxSize)
		local stats = ShopService.GetPlayerStats(player)
		local scaledDmg = hitCfg.Damage + stats.AD * hitCfg.AdRatio
		for _, target in hitTargets do
			local targetRoot = CombatUtils.GetRoot(target)
			local knockDir = forward
			if targetRoot then
				local delta = targetRoot.Position - root.Position
				local flatDelta = Vector3.new(delta.X, 0, delta.Z)
				if flatDelta.Magnitude > 0.1 then
					knockDir = flatDelta.Unit
				end
			end
			dealDamageToTarget(
				player,
				character,
				target,
				scaledDmg,
				knockDir,
				hitCfg.KnockbackForce,
				hitCfg.KnockUpForce,
				hitCfg.Hitstun,
				hitCfg.IsFinisher,
				nil,
				true
			)
		end
	end)
end

local function handleDash(player: Player, character: Model, moveDir: Vector3?): ()
	if not CombatUtils.IsAlive(character) or isOnCooldown(player, "Dash") then
		return
	end
	local now = os.clock()
	local stunnedUntil = (character:GetAttribute("StunnedUntil") :: number?) or 0
	if now < stunnedUntil then
		return
	end

	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end

	local classId = character:GetAttribute("ClassId")
	local dashCfg = OmniService.GetDashConfig(character)
	if classId == GunslingerConfig.ClassId then
		dashCfg = GunslingerConfig.Dash
	elseif classId == PhantomConfig.ClassId then
		dashCfg = PhantomConfig.Dash
	elseif classId == ChronoConfig.ClassId then
		dashCfg = ChronoConfig.Dash
	elseif classId ~= "Omni" then
		dashCfg = BrawlerConfig.Dash
	end

	-- Kiểu lướt theo bản chất nhân vật: Slide (Brawler/mặc định), Roll (Gunslinger lộn 1 vòng), Flash (Phantom/Chrono chớp 2-3 frame)
	local dashStyle = "Slide"
	local dashForce: number? = nil
	if classId == GunslingerConfig.ClassId then
		dashStyle = "Roll"
		dashCfg = { Name = dashCfg.Name, Cooldown = dashCfg.Cooldown, Speed = 36, Duration = 0.55, IFrameDuration = 0.42 }
	elseif classId == PhantomConfig.ClassId or classId == ChronoConfig.ClassId then
		dashStyle = "Flash"
		dashForce = 400000
		dashCfg = { Name = dashCfg.Name, Cooldown = dashCfg.Cooldown, Speed = 250, Duration = 0.06, IFrameDuration = 0.25 }
	elseif classId ~= "Omni" then
		dashCfg = { Name = dashCfg.Name, Cooldown = dashCfg.Cooldown, Speed = 62, Duration = 0.3, IFrameDuration = 0.32 }
	end
	setCooldown(player, "Dash", dashCfg.Cooldown)
	local stats = ShopService.GetPlayerStats(player)
	triggerSpellbladeWindow(character, stats)

	if stats.Passives["YoumuusGhostblade"] then
		character:SetAttribute("GhostbladeUntil", os.clock() + 2.0)
		ShopService.ApplyStatsToCharacter(player, character)
		task.delay(2.05, function()
			if player.Parent and character.Parent then
				ShopService.ApplyStatsToCharacter(player, character)
			end
		end)
	end

	character:SetAttribute("IsInvulnerable", true)
	task.delay(dashCfg.IFrameDuration, function()
		if character.Parent then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)

	local dir = CombatUtils.GetFlatLookVector(root)
	if typeof(moveDir) == "Vector3" and moveDir.Magnitude > 0.1 then
		local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
		if flat.Magnitude > 0.1 then
			dir = flat.Unit
		end
	end

	-- Quay thân theo hướng lướt để pose lộn/chúi/chớp luôn đi về phía trước
	if classId ~= "Omni" then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	end
	applyVelocityImpulse(root, dir * dashCfg.Speed + Vector3.new(0, if dashStyle == "Flash" then 0 else 6, 0), dashCfg.Duration, dashForce)

	combatEffectRemote:FireAllClients({
		Type = if character:GetAttribute("ClassId") == "Omni" then "OmniDash" else "DashVfx",
		Style = dashStyle,
		Distance = dashCfg.Speed * dashCfg.Duration,
		Duration = dashCfg.Duration,
		AlienId = character:GetAttribute("AlienId"),
		Character = character,
		Direction = dir,
		Origin = root.Position,
	})
end

local function handleSkillQ(player: Player, character: Model, aimDir: any): ()
	if not canAct(character) or isOnCooldown(player, "Q") then
		return
	end
	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end

	local cfg = BrawlerConfig.Skills.Q
	setCooldown(player, "Q", cfg.Cooldown)
	triggerSpellbladeWindow(character, ShopService.GetPlayerStats(player))
	character:SetAttribute("ActionLockUntil", os.clock() + 0.8)
	local empowered = ((character:GetAttribute("OverdriveUntil") :: number?) or 0) > os.clock()
	local cityQ = BrawlerConfig.CityScale.Q

	combatEffectRemote:FireAllClients({
		Type = "SkillVfx",
		Character = character,
		SkillKey = "Q",
		Empowered = empowered,
		Origin = root.CFrame,
	})

	for i = 1, 6 do
		task.delay((i - 1) * 0.11, function()
			if not CombatUtils.IsAlive(character) then
				return
			end
			local curRoot = CombatUtils.GetRoot(character)
			if not curRoot then
				return
			end
			local forward = getAttackForward(curRoot, aimDir)
			local reach = if empowered then cityQ.Forward else 3.8
			local boxCF = CFrame.lookAt(curRoot.Position + forward * reach, curRoot.Position + forward * (reach + 1))
			local targets = findTargetsInBox(character, boxCF, if empowered then cityQ.Box else Vector3.new(6.2, 5.5, 6.8))
			local isLast = i == 6
			local stats = ShopService.GetPlayerStats(player)
			local scaledDmg = cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * cfg.ApRatio
			for _, target in targets do
				dealDamageToTarget(
					player,
					character,
					target,
					scaledDmg,
					forward,
					if isLast then 38 else 4,
					if isLast then 12 else 0,
					0.2,
					isLast
				)
			end
		end)
	end
end

local function handleSkillE(player: Player, character: Model, aimDir: any): ()
	if not canAct(character) or isOnCooldown(player, "E") then
		return
	end
	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end

	local cfg = BrawlerConfig.Skills.E
	setCooldown(player, "E", cfg.Cooldown)
	triggerSpellbladeWindow(character, ShopService.GetPlayerStats(player))
	character:SetAttribute("ActionLockUntil", os.clock() + 0.55)

	local empowered = ((character:GetAttribute("OverdriveUntil") :: number?) or 0) > os.clock()
	local cityE = BrawlerConfig.CityScale.E
	local forward = getAttackForward(root, aimDir)
	applyVelocityImpulse(root, forward * 34 + Vector3.new(0, 26, 0), 0.24)

	combatEffectRemote:FireAllClients({
		Type = "SkillVfx",
		Character = character,
		SkillKey = "E",
		Empowered = empowered,
		Origin = root.CFrame,
	})

	task.delay(0.12, function()
		if not CombatUtils.IsAlive(character) then
			return
		end
		local curRoot = CombatUtils.GetRoot(character)
		if not curRoot then
			return
		end
		local curForward = getAttackForward(curRoot, aimDir)
		local reach = if empowered then cityE.Forward else 4.0
		local boxCF = CFrame.lookAt(curRoot.Position + curForward * reach, curRoot.Position + curForward * (reach + 1))
		local targets = findTargetsInBox(character, boxCF, if empowered then cityE.Box else Vector3.new(7, 8, 7.5))
		local stats = ShopService.GetPlayerStats(player)
		local scaledDmg = cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * cfg.ApRatio
		for _, target in targets do
			dealDamageToTarget(player, character, target, scaledDmg, curForward, 14, 52, 0.7, true)
		end
	end)
end

local function handleSkillR(player: Player, character: Model, aimDir: any): ()
	if not canAct(character) or isOnCooldown(player, "R") then
		return
	end
	local root = CombatUtils.GetRoot(character)
	if not root then
		return
	end

	local cfg = BrawlerConfig.Skills.R
	setCooldown(player, "R", cfg.Cooldown)
	triggerSpellbladeWindow(character, ShopService.GetPlayerStats(player))
	character:SetAttribute("ActionLockUntil", os.clock() + 0.65)
	local empowered = ((character:GetAttribute("OverdriveUntil") :: number?) or 0) > os.clock()
	local slamRadius: number = if empowered then BrawlerConfig.CityScale.R.Radius else 14

	local forward = getAttackForward(root, aimDir)
	applyVelocityImpulse(root, forward * 22 + Vector3.new(0, 18, 0), 0.18)

	combatEffectRemote:FireAllClients({
		Type = "SkillVfx",
		Character = character,
		SkillKey = "R",
		Origin = root.CFrame,
	})

	task.delay(0.24, function()
		if not CombatUtils.IsAlive(character) then
			return
		end
		local curRoot = CombatUtils.GetRoot(character)
		if not curRoot then
			return
		end
		local impactOrigin = curRoot.Position
		combatEffectRemote:FireAllClients({
			Type = "GroundSlamImpact",
			Position = impactOrigin,
			Radius = slamRadius,
		})

		local stats = ShopService.GetPlayerStats(player)
		local scaledDmg = cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * cfg.ApRatio + stats.BonusHP * cfg.HpRatio
		local targets = findTargetsInRadius(character, impactOrigin, slamRadius)
		for _, target in targets do
			local targetRoot = CombatUtils.GetRoot(target)
			local radialDir = forward
			if targetRoot then
				local diff = targetRoot.Position - impactOrigin
				local flat = Vector3.new(diff.X, 0, diff.Z)
				if flat.Magnitude > 0.1 then
					radialDir = flat.Unit
				end
			end
			local dmg = scaledDmg
			if empowered and targetRoot then
				local d = (targetRoot.Position - impactOrigin).Magnitude
				dmg = scaledDmg * (1 - (1 - BrawlerConfig.CityScale.EdgeDamageMul) * math.clamp(d / slamRadius, 0, 1))
			end
			dealDamageToTarget(player, character, target, dmg, radialDir, if empowered then 110 else 56, if empowered then 40 else 26, 0.75, true, "Slam")
		end
	end)
end

local function handleSkillF(player: Player, character: Model): ()
	if not canAct(character) or isOnCooldown(player, "F") then
		return
	end
	local root = CombatUtils.GetRoot(character)
	local humanoid = CombatUtils.GetHumanoid(character)
	if not root or not humanoid then
		return
	end

	local cfg = BrawlerConfig.Skills.F
	setCooldown(player, "F", cfg.Cooldown)
	triggerSpellbladeWindow(character, ShopService.GetPlayerStats(player))
	character:SetAttribute("ActionLockUntil", os.clock() + 0.6)
	character:SetAttribute("IsInvulnerable", true)

	combatEffectRemote:FireAllClients({
		Type = "SkillVfx",
		Character = character,
		SkillKey = "F",
		Radius = BrawlerConfig.CityScale.NovaRadius,
		Origin = root.CFrame,
	})

	task.delay(0.28, function()
		if not CombatUtils.IsAlive(character) then
			return
		end
		character:SetAttribute("IsInvulnerable", false)
		local curRoot = CombatUtils.GetRoot(character)
		local curHumanoid = CombatUtils.GetHumanoid(character)
		if not curRoot or not curHumanoid then
			return
		end

		local novaOrigin = curRoot.Position
		local stats = ShopService.GetPlayerStats(player)
		local scaledDmg = cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * cfg.ApRatio
		local targets = findTargetsInRadius(character, novaOrigin, BrawlerConfig.CityScale.NovaRadius)
		for _, target in targets do
			local targetRoot = CombatUtils.GetRoot(target)
			local radialDir = Vector3.new(0, 0, -1)
			if targetRoot then
				local diff = targetRoot.Position - novaOrigin
				local flat = Vector3.new(diff.X, 0, diff.Z)
				if flat.Magnitude > 0.1 then
					radialDir = flat.Unit
				end
			end
			local dmg = scaledDmg
			if targetRoot then
				local d = (targetRoot.Position - novaOrigin).Magnitude
				dmg = scaledDmg * (1 - (1 - BrawlerConfig.CityScale.EdgeDamageMul) * math.clamp(d / BrawlerConfig.CityScale.NovaRadius, 0, 1))
			end
			dealDamageToTarget(player, character, target, dmg, radialDir, 130, 50, 0.9, true, "Slam")
		end

		-- Kích hoạt trạng thái Cường hóa Chân Khí (Overdrive)
		local expireAt = os.clock() + BrawlerConfig.Overdrive.Duration
		character:SetAttribute("OverdriveUntil", expireAt)
		ShopService.ApplyStatsToCharacter(player, character)
		ShopService.SyncPlayer(player)
		setAuraIntensity(character, true)

		combatEffectRemote:FireClient(player, {
			Type = "OverdriveState",
			Active = true,
			Duration = BrawlerConfig.Overdrive.Duration,
		})

		task.delay(BrawlerConfig.Overdrive.Duration, function()
			if character.Parent and ((character:GetAttribute("OverdriveUntil") :: number?) or 0) <= os.clock() + 0.05 then
				setAuraIntensity(character, false)
				if player.Parent then
					ShopService.ApplyStatsToCharacter(player, character)
					ShopService.SyncPlayer(player)
				end
				combatEffectRemote:FireClient(player, {
					Type = "OverdriveState",
					Active = false,
					Duration = 0,
				})
			end
		end)
	end)
end

-- Chuột phải: đỡ (Parry) hoặc lướt né (Evade) theo từng nhân vật (<X>Config.RightClick)
local function getRightClickConfig(character: Model): any?
	local classId = character:GetAttribute("ClassId")
	if classId == OmniConfig.ClassId then
		return (OmniConfig :: any).RightClick
	elseif classId == GunslingerConfig.ClassId then
		return (GunslingerConfig :: any).RightClick
	elseif classId == PhantomConfig.ClassId then
		return (PhantomConfig :: any).RightClick
	elseif classId == ChronoConfig.ClassId then
		return (ChronoConfig :: any).RightClick
	end
	return (BrawlerConfig :: any).RightClick
end

local function handleGuard(player: Player, character: Model, moveDir: any): ()
	if not canAct(character) or isOnCooldown(player, "Guard") then
		return
	end
	local cfg = getRightClickConfig(character)
	local root = CombatUtils.GetRoot(character)
	if not cfg or not root then
		return
	end
	setCooldown(player, "Guard", cfg.Cooldown)

	local now = os.clock()
	local token = ((character:GetAttribute("GuardToken") :: number?) or 0) + 1
	character:SetAttribute("GuardToken", token)
	character:SetAttribute("IsInvulnerable", true)
	task.delay(cfg.Invuln, function()
		if character.Parent and character:GetAttribute("GuardToken") == token then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)

	if cfg.Reduction > 0 then
		local curUntil = (character:GetAttribute("DamageReductionUntil") :: number?) or 0
		local curVal = (character:GetAttribute("DamageReduction") :: number?) or 0
		if now >= curUntil or cfg.Reduction > curVal then
			character:SetAttribute("DamageReduction", cfg.Reduction)
			character:SetAttribute("DamageReductionUntil", now + cfg.Invuln + cfg.ReductionTime)
		end
	end

	local dir = CombatUtils.GetFlatLookVector(root)
	if cfg.Kind == "Evade" then
		local d = -dir
		if typeof(moveDir) == "Vector3" and moveDir.Magnitude > 0.1 then
			local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
			if flat.Magnitude > 0.1 then
				d = flat.Unit
			end
		end
		applyVelocityImpulse(root, d * cfg.Speed + Vector3.new(0, 2, 0), cfg.Duration)
		dir = d
	end

	combatEffectRemote:FireAllClients({
		Type = "GuardVfx",
		Character = character,
		Kind = cfg.Kind,
		Color = cfg.Color,
		Direction = dir,
		Origin = root.Position,
		Duration = cfg.Invuln + (if cfg.Kind == "Parry" then cfg.ReductionTime else 0),
	})
end

local function onCombatAction(player: Player, payload: any): ()
	if type(payload) ~= "table" then
		return
	end

	if payload.Action == "SelectCharacter" then
		local classId = payload.ClassId
		if classId ~= "Brawler" and classId ~= OmniConfig.ClassId and classId ~= GunslingerConfig.ClassId and classId ~= PhantomConfig.ClassId and classId ~= ChronoConfig.ClassId then
			return
		end
		local t = os.clock()
		if t - (lastSelectAt[player] or 0) < 1.0 then
			return
		end
		lastSelectAt[player] = t
		CharacterService.SpawnCustomCharacter(player, classId)
		return
	end

	local character = player.Character
	if not character or not CombatUtils.IsAlive(character) then
		return
	end
	-- Chưa chọn nhân vật (avatar mặc định): không có hành động chiến đấu
	if character:GetAttribute("ClassId") == nil then
		return
	end

	if payload.Action == "Guard" then
		handleGuard(player, character, payload.MoveDir)
		return
	end

	if character:GetAttribute("ClassId") == "Omni" and payload.Action ~= "Dash" then
		OmniService.HandleAction(player, character, payload)
		return
	end
	if character:GetAttribute("ClassId") == GunslingerConfig.ClassId and payload.Action ~= "Dash" then
		GunslingerService.HandleAction(player, character, payload)
		return
	end
	if character:GetAttribute("ClassId") == PhantomConfig.ClassId and payload.Action ~= "Dash" then
		PhantomService.HandleAction(player, character, payload)
		return
	end
	if character:GetAttribute("ClassId") == ChronoConfig.ClassId and payload.Action ~= "Dash" then
		ChronoService.HandleAction(player, character, payload)
		return
	end

	local action = payload.Action
	if action == "M1" then
		handleM1(player, character, payload.AimDir)
	elseif action == "Dash" then
		handleDash(player, character, payload.MoveDir)
	elseif action == "Skill" then
		local key = payload.SkillKey
		if (key == "Q" or key == "E" or key == "R" or key == "F") and not isOnCooldown(player, key) and canAct(character) then
			if not ManaService.Spend(player, ManaService.GetCost(character, key)) then
				combatEffectRemote:FireClient(player, { Type = "OmniToast", Text = "Không đủ năng lượng!", IsError = true })
				return
			end
		end
		if key == "Q" then
			handleSkillQ(player, character, payload.AimDir)
		elseif key == "E" then
			handleSkillE(player, character, payload.AimDir)
		elseif key == "R" then
			handleSkillR(player, character, payload.AimDir)
		elseif key == "F" then
			handleSkillF(player, character)
		end
	end
end

function CombatService.Init(): ()
	local remoteFolder = ReplicatedStorage:WaitForChild("Remote", 10)
	assert(remoteFolder, "[CombatService] Không tìm thấy ReplicatedStorage.Remote")

	local actionObj = remoteFolder:WaitForChild("CombatAction", 10)
	local effectObj = remoteFolder:WaitForChild("CombatEffect", 10)
	assert(actionObj and actionObj:IsA("RemoteEvent"), "[CombatService] Thiếu RemoteEvent CombatAction")
	assert(effectObj and effectObj:IsA("RemoteEvent"), "[CombatService] Thiếu RemoteEvent CombatEffect")

	combatActionRemote = actionObj
	combatEffectRemote = effectObj

	local combatCtx = {
		Deal = dealDamageToTarget,
		FindBox = findTargetsInBox,
		FindRadius = findTargetsInRadius,
		CanAct = canAct,
		ApplyImpulse = applyVelocityImpulse,
		SetCooldown = setCooldown,
		IsOnCooldown = isOnCooldown,
		TriggerSpellblade = triggerSpellbladeWindow,
		FireAll = function(data)
			combatEffectRemote:FireAllClients(data)
		end,
		FireClient = function(p, data)
			combatEffectRemote:FireClient(p, data)
		end,
		GetStats = ShopService.GetPlayerStats,
		SpendMana = ManaService.Spend,
		GetManaCost = ManaService.GetCost,
	}
	OmniService.Init(combatCtx)
	GunslingerService.Init(combatCtx)
	PhantomService.Init(combatCtx)
	ChronoService.Init(combatCtx)
	ManaService.Init(ShopService.GetPlayerStats)

	combatActionRemote.OnServerEvent:Connect(onCombatAction)

	-- Vòng lặp nội tại Khiên Thái Dương (Sunfire Aegis) mỗi 1s
	task.spawn(function()
		while true do
			task.wait(1.0)
			for _, player in Players:GetPlayers() do
				local char = player.Character
				if char and CombatUtils.IsAlive(char) then
					local stats = ShopService.GetPlayerStats(player)
					if stats.Passives["SunfireAegis"] then
						local root = CombatUtils.GetRoot(char)
						if root then
							local burnDmg = math.round(10 + stats.BonusHP * 0.07)
							local targets = findTargetsInRadius(char, root.Position, 9)
							for _, target in targets do
								dealDamageToTarget(player, char, target, burnDmg, Vector3.zero, 0, 0, 0, false, "Light", false)
							end
							combatEffectRemote:FireAllClients({
								Type = "PassiveVfx",
								Passive = "Sunfire",
								Position = root.Position,
								Radius = 9,
							})
						end
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		playerCooldowns[player] = nil
		lastSelectAt[player] = nil
	end)
end

return CombatService
