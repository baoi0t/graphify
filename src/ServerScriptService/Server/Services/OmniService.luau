--!nonstrict
-- OmniService: biến hình + toàn bộ chiêu thức của Người Hóa Thân Prism (10 alien)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local AlienMorph = require(ReplicatedStorage.Shared.Modules.AlienMorph)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local ManaService = require(ServerScriptService.Server.Services.ManaService)

local OmniService = {}

local ctx = nil
local states = {}
local projectileCounter = 0

local BUFF_ATTRS = {
	"OmniBuffUntil", "OmniBuffAD", "OmniBuffAP", "OmniBuffSpeed", "OmniBuffHaste",
	"DamageMultUntil", "DamageMult", "DamageReductionUntil", "DamageReduction",
	"OmniM1Speed", "OmniLifestealUntil", "OmniLifesteal",
}

local function getState(player)
	local st = states[player]
	if not st then
		st = { AlienId = nil, FormEndsAt = 0, RechargeUntil = 0, SwitchReadyAt = 0, Cds = {}, Token = 0, BuffToken = 0 }
		states[player] = st
	end
	return st
end

function OmniService.ResetPlayer(player)
	states[player] = nil
end

local function toast(player, text, isError)
	ctx.FireClient(player, { Type = "OmniToast", Text = text, IsError = isError == true })
end

local function alive(character)
	return CombatUtils.IsAlive(character)
end

local function getRoot(character)
	return CombatUtils.GetRoot(character)
end

local function getAim(root, aimDir)
	if typeof(aimDir) == "Vector3" then
		local f = Vector3.new(aimDir.X, 0, aimDir.Z)
		if f.Magnitude > 0.05 then
			return f.Unit
		end
	end
	return CombatUtils.GetFlatLookVector(root)
end

local function radialDir(fromPos, toPos, fallback)
	local d = toPos - fromPos
	local f = Vector3.new(d.X, 0, d.Z)
	if f.Magnitude > 0.1 then
		return f.Unit
	end
	return fallback or Vector3.new(0, 0, -1)
end

local function getAlienDef(character)
	local id = character:GetAttribute("AlienId")
	if id then
		return OmniConfig.ById[id]
	end
	return nil
end

function OmniService.GetDashConfig(character)
	local def = getAlienDef(character)
	if def then
		return def.Dash
	end
	return OmniConfig.BaseForm.Dash
end

local function scaled(def, stats)
	return def.Damage + stats.AD * (def.AdRatio or 0) + stats.AP * (def.ApRatio or 0) + stats.BonusHP * (def.HpRatio or 0)
end

local function overlapParams(character)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	return params
end

local function modelsAt(character, pos, radius)
	local parts = Workspace:GetPartBoundsInRadius(pos, radius, overlapParams(character))
	local seen, list = {}, {}
	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not seen[model] and model ~= character and CombatUtils.IsAlive(model) then
			seen[model] = true
			table.insert(list, model)
		end
	end
	return list
end

local function worldRay(character, from, to)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { character }
	rp.IgnoreWater = true
	local res = Workspace:Raycast(from, to - from, rp)
	if res and res.Instance and res.Instance.CanCollide then
		local m = res.Instance:FindFirstAncestorOfClass("Model")
		if m and m:FindFirstChildOfClass("Humanoid") then
			return nil
		end
		return res
	end
	return nil
end

----------------------------------------------------------------
-- Trạng thái: làm chậm, thiêu đốt/độc theo thời gian
----------------------------------------------------------------
local function statusFx(target, status, duration, color)
	ctx.FireAll({ Type = "OmniStatus", Target = target, Status = status, Duration = duration, Color = color })
end

-- Hiệu ứng phía client: hất tung / hồi máu / hồi năng lượng
local function knockFx(target, power, color)
	ctx.FireAll({ Type = "OmniKnockUp", Target = target, Power = power, Color = color })
end

local function healFx(character, amount)
	ctx.FireAll({ Type = "OmniHeal", Character = character, Amount = amount })
end

local function manaFx(character, amount)
	ctx.FireAll({ Type = "OmniMana", Character = character, Amount = amount })
end

local function applySlow(target, amount, duration, color)
	local hum = CombatUtils.GetHumanoid(target)
	if not hum or hum.Health <= 0 then
		return
	end
	local nowT = os.clock()
	local untilOld = target:GetAttribute("SlowUntil") or 0
	local base = target:GetAttribute("PreSlowSpeed")
	if not base or nowT >= untilOld then
		base = hum.WalkSpeed
		target:SetAttribute("PreSlowSpeed", base)
	end
	target:SetAttribute("SlowUntil", math.max(untilOld, nowT + duration))
	hum.WalkSpeed = base * (1 - math.clamp(amount, 0, 0.9))
	statusFx(target, "Slow", duration, color)
	task.delay(duration + 0.05, function()
		if target.Parent and os.clock() >= (target:GetAttribute("SlowUntil") or 0) then
			target:SetAttribute("SlowUntil", 0)
			local h = CombatUtils.GetHumanoid(target)
			if h then
				h.WalkSpeed = target:GetAttribute("PreSlowSpeed") or h.WalkSpeed
			end
		end
	end)
end

local function applyDot(player, character, target, dotDef, stats, alien)
	local dps = dotDef.Dps + stats.AP * (dotDef.ApRatio or 0) + stats.AD * (dotDef.AdRatio or 0)
	local duration = dotDef.Duration or 3
	local tick = 0.5
	local n = math.floor(duration / tick)
	local tok = (target:GetAttribute("OmniDotToken") or 0) + 1
	target:SetAttribute("OmniDotToken", tok)
	statusFx(target, alien.DotStatus or "Burn", duration, alien.Color)
	task.spawn(function()
		for _ = 1, n do
			task.wait(tick)
			if not CombatUtils.IsAlive(target) or target:GetAttribute("OmniDotToken") ~= tok then
				return
			end
			ctx.Deal(player, character, target, dps * tick, Vector3.zero, 0, 0, 0, false, "Tick", false, { NoGold = true, Tick = true, Color = alien.Color })
		end
	end)
end

-- Đánh một mục tiêu bằng chiêu + áp hiệu ứng trạng thái từ P
local function hitTarget(player, character, alien, P, target, dmg, dir, extra)
	extra = extra or {}
	local flags = { Color = alien.Color, NoGold = extra.NoGold, Tick = extra.Tick }
	ctx.Deal(
		player, character, target, dmg, dir,
		extra.Knock or 0, extra.KnockUp or 0, extra.Stun or 0,
		extra.Heavy ~= false, extra.HitType, false, flags
	)
	if (extra.KnockUp or 0) > 0 then
		knockFx(target, extra.KnockUp, alien.Color)
	end
	if not P then
		return
	end
	if P.Slow and not extra.NoStatus then
		applySlow(target, P.Slow.Amount, P.Slow.Duration, alien.Color)
	end
	if P.Dot and not extra.NoStatus then
		applyDot(player, character, target, P.Dot, ctx.GetStats(player), alien)
	end
end

local function healCharacter(character, amount)
	local hum = CombatUtils.GetHumanoid(character)
	if hum and hum.Health > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
		healFx(character, amount)
	end
end

local function pullToward(targetRoot, center, speed, duration)
	local delta = center - targetRoot.Position
	local f = Vector3.new(delta.X, 0, delta.Z)
	if f.Magnitude > 1.5 then
		ctx.ApplyImpulse(targetRoot, f.Unit * math.min(speed, f.Magnitude * 6), duration)
	end
end

----------------------------------------------------------------
-- Vùng tồn tại (zone)
----------------------------------------------------------------
local function spawnZone(player, character, alien, def, center, Z)
	ctx.FireAll({
		Type = "OmniZone", AlienId = alien.Id, SkillKey = def.Key, Position = center,
		Radius = Z.Radius, Duration = Z.Duration, Pull = Z.Pull, Heal = Z.Heal, Slow = Z.Slow, Color = alien.Color,
	})
	local tick = Z.Tick or 0.5
	local n = math.floor(Z.Duration / tick)
	task.spawn(function()
		for _ = 1, n do
			task.wait(tick)
			local stats = ctx.GetStats(player)
			local dmg = (Z.Damage or 0) + stats.AD * (Z.AdRatio or 0) + stats.AP * (Z.ApRatio or 0)
			for _, t in modelsAt(character, center, Z.Radius) do
				local tr = getRoot(t)
				if tr then
					if dmg > 0 then
						ctx.Deal(player, character, t, dmg, Vector3.zero, 0, 0, 0, false, "Tick", false, { NoGold = true, Tick = true, Color = alien.Color })
					end
					if Z.Slow then
						applySlow(t, Z.Slow, tick * 2 + 0.2, alien.Color)
					end
					if Z.Pull then
						pullToward(tr, center, Z.Pull, tick + 0.05)
					end
				end
			end
			if Z.Mana and alive(character) then
				local mr = getRoot(character)
				if mr and (mr.Position - center).Magnitude <= Z.Radius then
					ManaService.Add(player, Z.Mana)
					manaFx(character, Z.Mana)
				end
			end
			if Z.Heal and alive(character) then
				local r = getRoot(character)
				if r and (r.Position - center).Magnitude <= Z.Radius then
					healCharacter(character, Z.Heal)
				end
			end
		end
	end)
end

----------------------------------------------------------------
-- Buff
----------------------------------------------------------------
local function setAlpha(character, alpha)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if alpha then
				if d:GetAttribute("OrigT") == nil then
					d:SetAttribute("OrigT", d.Transparency)
				end
				d.Transparency = math.max(d:GetAttribute("OrigT"), alpha)
			else
				local o = d:GetAttribute("OrigT")
				if o ~= nil then
					d.Transparency = o
					d:SetAttribute("OrigT", nil)
				end
			end
		end
	end
end

local function clearBuff(character)
	for _, a in BUFF_ATTRS do
		character:SetAttribute(a, nil)
	end
	character:SetAttribute("KnockbackResistance", character:GetAttribute("BaseKnockResist") or 0)
	setAlpha(character, nil)
end

local function applyBuff(player, character, alien, def, B)
	local st = getState(player)
	st.BuffToken += 1
	local tok = st.BuffToken
	local t = os.clock()
	local duration = B.Duration or 6
	local untilT = t + duration
	character:SetAttribute("OmniBuffUntil", untilT)
	character:SetAttribute("OmniBuffAD", B.AD or 0)
	character:SetAttribute("OmniBuffAP", B.AP or 0)
	character:SetAttribute("OmniBuffSpeed", B.Speed or 0)
	character:SetAttribute("OmniBuffHaste", B.Haste or 0)
	if B.DamageMult then
		character:SetAttribute("DamageMultUntil", untilT)
		character:SetAttribute("DamageMult", B.DamageMult)
	end
	if B.DamageReduction then
		character:SetAttribute("DamageReductionUntil", untilT)
		character:SetAttribute("DamageReduction", B.DamageReduction)
	end
	if B.KnockResist then
		character:SetAttribute("KnockbackResistance", math.max(character:GetAttribute("BaseKnockResist") or 0, B.KnockResist))
	end
	if B.M1Speed then
		character:SetAttribute("OmniM1Speed", B.M1Speed)
	end
	if B.Lifesteal then
		character:SetAttribute("OmniLifestealUntil", untilT)
		character:SetAttribute("OmniLifesteal", B.Lifesteal)
	end
	if B.Invis then
		setAlpha(character, B.Invis)
	end
	ShopService.ApplyStatsToCharacter(player, character)
	ShopService.SyncPlayer(player)
	if B.Mana then
		ManaService.Add(player, B.Mana)
		manaFx(character, B.Mana)
	end
	ctx.FireAll({
		Type = "OmniBuff", Character = character, AlienId = alien.Id, SkillKey = def.Key,
		Duration = duration, Color = alien.Color, Invis = B.Invis,
	})

	if B.Aura then
		task.spawn(function()
			while os.clock() < untilT and st.BuffToken == tok and alive(character) do
				task.wait(B.Aura.Tick or 0.5)
				if st.BuffToken ~= tok or not alive(character) then
					break
				end
				local r = getRoot(character)
				local stats = ctx.GetStats(player)
				local dmg = (B.Aura.Damage or 0) + stats.AD * (B.Aura.AdRatio or 0) + stats.AP * (B.Aura.ApRatio or 0)
				for _, tgt in modelsAt(character, r.Position, B.Aura.Radius) do
					ctx.Deal(player, character, tgt, dmg, Vector3.zero, 0, 0, 0, false, "Tick", false, { NoGold = true, Tick = true, Color = alien.Color })
					if B.Aura.Slow then
						applySlow(tgt, B.Aura.Slow, 1, alien.Color)
					end
				end
			end
		end)
	end

	task.delay(duration + 0.05, function()
		if st.BuffToken == tok and character.Parent then
			clearBuff(character)
			if player.Parent then
				ShopService.ApplyStatsToCharacter(player, character)
				ShopService.SyncPlayer(player)
			end
		end
	end)
end

----------------------------------------------------------------
-- Projectile
----------------------------------------------------------------
local function launchProjectile(player, character, alien, def, origin, dir)
	local P = def.P
	projectileCounter += 1
	local id = projectileCounter
	local speed, range, radius = P.Speed, P.Range, P.Radius or 1.5
	local ground = P.Ground == true
	local pierce = P.Pierce == true

	ctx.FireAll({
		Type = "OmniProjectile", Id = id, AlienId = alien.Id, SkillKey = def.Key,
		Origin = origin, Dir = dir, Speed = speed, Range = range,
		Size = P.Size or radius * 2, Shape = P.Shape or "Ball", Ground = ground, Pierce = pierce, Color = alien.Color,
	})

	local pos = origin
	local traveled = 0
	local hitSet = {}
	local finished = false
	local conn = nil

	local function finish(hitPos, exploded)
		if finished then
			return
		end
		finished = true
		if conn then
			conn:Disconnect()
		end
		ctx.FireAll({
			Type = "OmniImpact", Id = id, AlienId = alien.Id, SkillKey = def.Key, Position = hitPos,
			Radius = if (P.Explode or 0) > 0 then P.Explode else radius * 2,
			Exploded = exploded, Color = alien.Color, Kind = "Projectile",
		})
	end

	local function damageOne(target, center)
		local stats = ctx.GetStats(player)
		local dmg = scaled(def, stats)
		local tr = getRoot(target)
		local d = if tr then radialDir(center, tr.Position, dir) else dir
		if P.Pull and tr then
			pullToward(tr, center, P.Pull, 0.35)
			d = Vector3.zero
		end
		hitTarget(player, character, alien, P, target, dmg, d, {
			Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true,
		})
	end

	local function explode(center, primary)
		if (P.Explode or 0) > 0 then
			for _, t in modelsAt(character, center, P.Explode) do
				damageOne(t, center)
			end
			if P.ZoneOnHit then
				spawnZone(player, character, alien, def, center, P.ZoneOnHit)
			end
		elseif primary then
			damageOne(primary, center)
		end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		if finished then
			return
		end
		local step = math.min(speed * dt, range - traveled)
		local nextPos = pos + dir * step

		if not ground then
			local wr = worldRay(character, pos, nextPos)
			if wr then
				explode(wr.Position, nil)
				finish(wr.Position, (P.Explode or 0) > 0)
				return
			end
		end

		local models = modelsAt(character, nextPos, radius)
		if pierce then
			for _, m in models do
				if not hitSet[m] then
					hitSet[m] = true
					damageOne(m, nextPos - dir * 2)
				end
			end
		elseif #models > 0 then
			explode(nextPos, models[1])
			finish(nextPos, true)
			return
		end

		pos = nextPos
		traveled += step
		if traveled >= range - 0.01 then
			if not pierce then
				explode(pos, nil)
			end
			finish(pos, (not pierce) and (P.Explode or 0) > 0)
		end
	end)
end

----------------------------------------------------------------
-- Các loại chiêu (Kind)
----------------------------------------------------------------
local Kinds = {}

Kinds.Projectile = function(player, character, alien, def, aim, root)
	local P = def.P
	local count = P.Count or 1
	local spread = P.Spread or 0
	local windup = P.Windup or 0.12
	for i = 1, count do
		task.delay(windup + (i - 1) * (P.Delay or 0), function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			if not r then
				return
			end
			local angle = 0
			if count > 1 and spread > 0 then
				angle = -spread / 2 + spread * (i - 1) / (count - 1)
			end
			local dir = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(aim)
			local origin = r.Position + dir * 2.2 + Vector3.new(0, if P.Ground then -1.6 else 0.6, 0)
			launchProjectile(player, character, alien, def, origin, dir)
		end)
	end
end

Kinds.Cone = function(player, character, alien, def, aim, root)
	local P = def.P
	local ticks = P.Ticks or 1
	local dur = P.Duration or 0.1
	local windup = P.Windup or 0.1
	local interval = dur / ticks
	character:SetAttribute("ActionLockUntil", os.clock() + windup + dur)
	for i = 1, ticks do
		task.delay(windup + (i - 1) * interval, function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			local origin = r.Position
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats)
			local isLast = i == ticks
			for _, t in modelsAt(character, origin, P.Range) do
				local tr = getRoot(t)
				if tr then
					local delta = tr.Position - origin
					local flatD = Vector3.new(delta.X, 0, delta.Z)
					local within = flatD.Magnitude < 3
					if not within and flatD.Magnitude <= P.Range then
						within = flatD.Unit:Dot(aim) >= math.cos(math.rad(P.HalfAngle or 30))
					end
					if within then
						local dir = if flatD.Magnitude > 0.1 then flatD.Unit else aim
						ctx.Deal(
							player, character, t, dmg, dir,
							if isLast then (P.Knock or 0) else (P.TickKnock or 0),
							if isLast then (P.KnockUp or 0) else 0,
							if isLast then (P.Stun or P.FinalStun or 0) else 0,
							isLast, nil, false,
							{ NoGold = i > 1, Tick = not isLast, Color = alien.Color }
						)
						if isLast and (P.KnockUp or 0) > 0 then
							knockFx(t, P.KnockUp, alien.Color)
						end
						if P.Slow and (i == 1 or isLast) then
							applySlow(t, P.Slow.Amount, P.Slow.Duration, alien.Color)
						end
						if P.Dot and i == 1 then
							applyDot(player, character, t, P.Dot, stats, alien)
						end
					end
				end
			end
		end)
	end
end

Kinds.Nova = function(player, character, alien, def, aim, root)
	local P = def.P
	local delay = P.Delay or 0.25
	character:SetAttribute("ActionLockUntil", os.clock() + delay + 0.3)
	task.delay(delay, function()
		if not alive(character) then
			return
		end
		local r = getRoot(character)
		local center = r.Position
		local stats = ctx.GetStats(player)
		local dmg = scaled(def, stats)
		for _, t in modelsAt(character, center, P.Radius) do
			local tr = getRoot(t)
			if tr then
				hitTarget(player, character, alien, P, t, dmg, radialDir(center, tr.Position, aim), {
					Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true, HitType = "Slam",
				})
			end
		end
		if P.Zone then
			spawnZone(player, character, alien, def, center, P.Zone)
		end
		if P.Buff then
			applyBuff(player, character, alien, def, P.Buff)
		end
	end)
end

Kinds.Dash = function(player, character, alien, def, aim, root)
	local P = def.P
	local dur = P.Duration or 0.25
	local dist = P.Distance or 24
	character:SetAttribute("ActionLockUntil", os.clock() + dur + 0.15)
	character:SetAttribute("IsInvulnerable", true)
	task.delay(dur + 0.12, function()
		if character.Parent then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)
	ctx.ApplyImpulse(root, aim * (dist / dur) + Vector3.new(0, 2, 0), dur)

	local steps = math.max(3, math.floor(dur / 0.035))
	local trailEvery = math.max(1, math.floor(steps / 5))
	local hit = {}
	for s = 1, steps do
		task.delay((s - 1) * (dur / steps), function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats)
			local boxCF = CFrame.lookAt(r.Position + aim * 2, r.Position + aim * 3)
			for _, t in ctx.FindBox(character, boxCF, Vector3.new(P.Width or 6, 6, 7)) do
				if not hit[t] then
					hit[t] = true
					local tr = getRoot(t)
					hitTarget(player, character, alien, P, t, dmg, if tr then radialDir(r.Position, tr.Position, aim) else aim, {
						Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true,
					})
				end
			end
			if P.Trail and s % trailEvery == 0 then
				spawnZone(player, character, alien, def, r.Position, P.Trail)
			end
		end)
	end
end

Kinds.Slam = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + 0.85)
	ctx.ApplyImpulse(root, aim * (P.Dist or 14) + Vector3.new(0, 26, 0), 0.22)
	task.delay(0.3, function()
		local r = getRoot(character)
		if alive(character) and r then
			ctx.ApplyImpulse(r, Vector3.new(0, -80, 0), 0.15)
		end
	end)
	task.delay(0.5, function()
		if not alive(character) then
			return
		end
		local r = getRoot(character)
		local center = r.Position
		ctx.FireAll({
			Type = "OmniSlam", AlienId = alien.Id, SkillKey = def.Key, Position = center,
			Radius = P.Radius, Rings = P.Rings or 2, Color = alien.Color,
		})
		local stats = ctx.GetStats(player)
		local dmg = scaled(def, stats)
		for _, t in modelsAt(character, center, P.Radius) do
			local tr = getRoot(t)
			if tr then
				hitTarget(player, character, alien, P, t, dmg, radialDir(center, tr.Position, aim), {
					Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true, HitType = "Slam",
				})
			end
		end
		if P.Zone then
			spawnZone(player, character, alien, def, center, P.Zone)
		end
	end)
end

Kinds.Beam = function(player, character, alien, def, aim, root)
	local P = def.P
	local ticks, dur, windup = P.Ticks or 5, P.Duration or 0.8, P.Windup or 0.15
	local interval = dur / ticks
	character:SetAttribute("ActionLockUntil", os.clock() + windup + dur)
	for i = 1, ticks do
		task.delay(windup + (i - 1) * interval, function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			local origin = r.Position
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats)
			local cf = CFrame.lookAt(origin + aim * (P.Range / 2), origin + aim * (P.Range / 2 + 1))
			local isLast = i == ticks
			for _, t in ctx.FindBox(character, cf, Vector3.new(P.Width, 6, P.Range)) do
				ctx.Deal(
					player, character, t, dmg, aim,
					if isLast then (P.Knock or 0) else (P.TickKnock or 0), 0, 0,
					isLast, nil, false,
					{ NoGold = i > 1, Tick = not isLast, Color = alien.Color }
				)
				if P.Slow and i == 1 then
					applySlow(t, P.Slow.Amount, P.Slow.Duration, alien.Color)
				end
			end
		end)
	end
end

Kinds.Pull = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + P.Duration + 0.3)
	local center = root.Position
	local interval = 0.1
	for i = 1, math.floor(P.Duration / interval) do
		task.delay(i * interval, function()
			if not alive(character) then
				return
			end
			for _, t in modelsAt(character, center, P.Radius) do
				local tr = getRoot(t)
				if tr then
					pullToward(tr, center, P.PullSpeed, interval + 0.04)
				end
			end
		end)
	end
	task.delay(P.Duration + 0.05, function()
		if not alive(character) then
			return
		end
		local F = P.Final
		local stats = ctx.GetStats(player)
		local dmg = scaled(def, stats)
		ctx.FireAll({
			Type = "OmniImpact", AlienId = alien.Id, SkillKey = def.Key, Position = center,
			Radius = F.Radius, Exploded = true, Color = alien.Color, Kind = "Blast",
		})
		for _, t in modelsAt(character, center, F.Radius) do
			local tr = getRoot(t)
			if tr then
				hitTarget(player, character, alien, P, t, dmg, radialDir(center, tr.Position, aim), {
					Knock = F.Knock, KnockUp = F.KnockUp, Stun = F.Stun, Heavy = true, HitType = "Slam",
				})
			end
		end
	end)
end

Kinds.Buff = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + 0.6)
	task.delay(0.3, function()
		if not alive(character) then
			return
		end
		applyBuff(player, character, alien, def, P)
		if P.Nova then
			local r = getRoot(character)
			local center = r.Position
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats)
			ctx.FireAll({
				Type = "OmniImpact", AlienId = alien.Id, SkillKey = def.Key, Position = center,
				Radius = P.Nova.Radius, Exploded = true, Color = alien.Color, Kind = "Blast",
			})
			for _, t in modelsAt(character, center, P.Nova.Radius) do
				local tr = getRoot(t)
				if tr then
					hitTarget(player, character, alien, nil, t, dmg, radialDir(center, tr.Position, aim), {
						Knock = P.Nova.Knock, KnockUp = P.Nova.KnockUp, Stun = P.Nova.Stun, Heavy = true, HitType = "Slam",
					})
				end
			end
		end
	end)
end

Kinds.Chain = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + 0.45)
	local origin = root.Position + Vector3.new(0, 0.5, 0)
	local chosen, points, used = {}, { origin }, {}

	local best, bestScore = nil, nil
	for _, t in modelsAt(character, root.Position, P.Range) do
		local tr = getRoot(t)
		if tr then
			local d = tr.Position - root.Position
			local f = Vector3.new(d.X, 0, d.Z)
			local cos = if f.Magnitude > 0.1 then f.Unit:Dot(aim) else 1
			if cos > 0.35 then
				local score = f.Magnitude - cos * 6
				if not bestScore or score < bestScore then
					best, bestScore = t, score
				end
			end
		end
	end

	local current = best
	for _ = 1, P.Jumps or 4 do
		if not current then
			break
		end
		used[current] = true
		table.insert(chosen, current)
		local tr = getRoot(current)
		table.insert(points, tr.Position + Vector3.new(0, 0.5, 0))
		local nextT, nd = nil, nil
		for _, t in modelsAt(character, tr.Position, P.JumpRange) do
			if not used[t] then
				local dd = (getRoot(t).Position - tr.Position).Magnitude
				if not nd or dd < nd then
					nextT, nd = t, dd
				end
			end
		end
		current = nextT
	end

	if #chosen == 0 then
		table.insert(points, origin + aim * math.min(P.Range, 18))
	end
	ctx.FireAll({ Type = "OmniChain", AlienId = alien.Id, SkillKey = def.Key, Points = points, Color = alien.Color })

	local falloff = P.Falloff or 0.9
	for j, t in chosen do
		task.delay(0.06 + (j - 1) * 0.07, function()
			if not alive(character) then
				return
			end
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats) * (falloff ^ (j - 1))
			hitTarget(player, character, alien, nil, t, dmg, aim, {
				Knock = P.Knock or 6, KnockUp = 0, Stun = P.Stun, Heavy = j == #chosen, NoGold = j > 1,
			})
		end)
	end
end

Kinds.Zone = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + 0.6)
	local center = if P.CenterSelf then root.Position else root.Position + aim * (P.Distance or 12)
	task.delay(P.Windup or 0.25, function()
		if not alive(character) then
			return
		end
		local B = P.Blast
		if B then
			local stats = ctx.GetStats(player)
			local dmg = scaled(def, stats)
			ctx.FireAll({
				Type = "OmniImpact", AlienId = alien.Id, SkillKey = def.Key, Position = center,
				Radius = B.Radius, Exploded = true, Color = alien.Color, Kind = "Blast",
			})
			for _, t in modelsAt(character, center, B.Radius) do
				local tr = getRoot(t)
				if tr then
					hitTarget(player, character, alien, nil, t, dmg, radialDir(center, tr.Position, aim), {
						Knock = B.Knock, KnockUp = B.KnockUp, Stun = B.Stun, Heavy = true, HitType = "Slam",
					})
				end
			end
		end
		spawnZone(player, character, alien, def, center, P.Zone)
	end)
end

Kinds.Blink = function(player, character, alien, def, aim, root)
	local P = def.P
	character:SetAttribute("ActionLockUntil", os.clock() + 0.5)
	local from = root.Position
	local travel = P.Distance
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { character }
	local res = Workspace:Raycast(from, aim * P.Distance, rp)
	if res and res.Instance.CanCollide then
		local m = res.Instance:FindFirstAncestorOfClass("Model")
		if not (m and m:FindFirstChildOfClass("Humanoid")) then
			travel = math.max(2, res.Distance - 2.5)
		end
	end
	local to = from + aim * travel
	character:SetAttribute("IsInvulnerable", true)
	ctx.FireAll({ Type = "OmniBlink", Character = character, AlienId = alien.Id, From = from, To = to, Color = alien.Color, SkillKey = def.Key })
	task.delay(0.1, function()
		if not alive(character) then
			return
		end
		character:PivotTo(CFrame.lookAt(to, to + aim))
		local r = getRoot(character)
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
		end
		local stats = ctx.GetStats(player)
		local dmg = scaled(def, stats)
		ctx.FireAll({
			Type = "OmniImpact", AlienId = alien.Id, SkillKey = def.Key, Position = to,
			Radius = P.Radius, Exploded = true, Color = alien.Color, Kind = "Blast",
		})
		for _, t in modelsAt(character, to, P.Radius) do
			local tr = getRoot(t)
			if tr then
				hitTarget(player, character, alien, nil, t, dmg, radialDir(to, tr.Position, aim), {
					Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true, HitType = "Slam",
				})
			end
		end
		task.delay(0.2, function()
			if character.Parent then
				character:SetAttribute("IsInvulnerable", false)
			end
		end)
	end)
end

Kinds.Rush = function(player, character, alien, def, aim, root)
	local P = def.P
	local hits = P.Hits or 3
	local interval = P.Interval or 0.18
	character:SetAttribute("ActionLockUntil", os.clock() + hits * interval + 0.3)
	character:SetAttribute("IsInvulnerable", true)
	local used = {}
	for i = 1, hits do
		task.delay(0.05 + (i - 1) * interval, function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			local from = r.Position
			local target, td = nil, nil
			for _, t in modelsAt(character, from, P.Range) do
				local tr = getRoot(t)
				if tr then
					local d = (tr.Position - from).Magnitude + (if used[t] then 6 else 0)
					if not td or d < td then
						target, td = t, d
					end
				end
			end
			local stats = ctx.GetStats(player)
			if target then
				used[target] = true
				local tr = getRoot(target)
				local dirT = radialDir(from, tr.Position, aim)
				local side = if i % 2 == 0 then 1 else -1
				local to = tr.Position - dirT * 2.4 + Vector3.new(-dirT.Z, 0, dirT.X) * side * 1.2
				to = Vector3.new(to.X, from.Y, to.Z)
				character:PivotTo(CFrame.lookAt(to, Vector3.new(tr.Position.X, to.Y, tr.Position.Z)))
				ctx.FireAll({ Type = "OmniBlink", Character = character, AlienId = alien.Id, From = from, To = to, Color = alien.Color, SkillKey = def.Key, Rush = true, Hit = i })
				hitTarget(player, character, alien, nil, target, scaled(def, stats), dirT, {
					Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = i == hits,
					HitType = if i == hits then "Launch" else "Heavy", NoGold = i > 1,
				})
			else
				local to = from + aim * 12
				character:PivotTo(CFrame.lookAt(to, to + aim))
				ctx.FireAll({ Type = "OmniBlink", Character = character, AlienId = alien.Id, From = from, To = to, Color = alien.Color, SkillKey = def.Key, Rush = true, Hit = i })
			end
		end)
	end
	task.delay(hits * interval + 0.15, function()
		if character.Parent then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)
end

Kinds.Storm = function(player, character, alien, def, aim, root)
	local P = def.P
	local center = if P.CenterSelf then root.Position else root.Position + aim * (P.Distance or 16)
	character:SetAttribute("ActionLockUntil", os.clock() + 0.6)
	local count, dur, windup = P.Count, P.Duration, P.Windup or 0.2
	local sdelay = P.StrikeDelay or 0.35
	for i = 1, count do
		task.delay(windup + (i - 1) * dur / count, function()
			if not alive(character) then
				return
			end
			local pos
			local cands = modelsAt(character, center, P.Radius)
			if #cands > 0 and math.random() < 0.65 then
				local tr = getRoot(cands[math.random(1, #cands)])
				pos = tr.Position + Vector3.new(math.random(-20, 20) / 10, 0, math.random(-20, 20) / 10)
			else
				local ang = math.random() * math.pi * 2
				local rad = math.sqrt(math.random()) * P.Radius
				pos = center + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
			end
			ctx.FireAll({
				Type = "OmniStrike", AlienId = alien.Id, SkillKey = def.Key, Position = pos,
				Radius = P.StrikeRadius, Delay = sdelay, Color = alien.Color,
			})
			task.delay(sdelay, function()
				if not character.Parent then
					return
				end
				local stats = ctx.GetStats(player)
				local dmg = scaled(def, stats)
				for _, t in modelsAt(character, pos, P.StrikeRadius) do
					local tr = getRoot(t)
					if tr then
						hitTarget(player, character, alien, nil, t, dmg, radialDir(pos, tr.Position, aim), {
							Knock = P.Knock, KnockUp = P.KnockUp, Stun = P.Stun, Heavy = true, NoGold = i > 1,
						})
					end
				end
			end)
		end)
	end
	if P.Buff then
		task.delay(0.3, function()
			if alive(character) then
				applyBuff(player, character, alien, def, P.Buff)
			end
		end)
	end
end

----------------------------------------------------------------
-- Cooldown riêng theo từng alien
----------------------------------------------------------------
local function cdKey(alien, key)
	return alien.Id .. "_" .. key
end

local function startSkillCd(player, alien, key, base)
	local st = getState(player)
	local stats = ctx.GetStats(player)
	local dur = base * (100 / (100 + math.max(0, stats.AbilityHaste)))
	st.Cds[cdKey(alien, key)] = os.clock() + dur
	ctx.FireClient(player, { Type = "Cooldown", Key = key, Duration = dur })
end

local function handleSkill(player, character, key, aimDir)
	local alien = getAlienDef(character)
	if not alien then
		toast(player, "Hãy biến hình trước! Nhấn phím 1-0 hoặc T để chọn alien.", true)
		return
	end
	local def = alien.Skills[key]
	if not def or not ctx.CanAct(character) then
		return
	end
	local st = getState(player)
	if os.clock() < (st.Cds[cdKey(alien, key)] or 0) then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	if not ctx.SpendMana(player, ctx.GetManaCost(character, key)) then
		toast(player, "Không đủ năng lượng!", true)
		return
	end
	local aim = getAim(root, aimDir)
	startSkillCd(player, alien, key, def.Cooldown)
	ctx.TriggerSpellblade(character, ctx.GetStats(player))
	character:SetAttribute("ActionLockUntil", os.clock() + (def.Lock or 0.5))

	ctx.FireAll({
		Type = "OmniSkill", Character = character, AlienId = alien.Id, SkillKey = key, Kind = def.Kind,
		Origin = root.CFrame, Aim = aim, P = def.P, Color = alien.Color,
	})

	local fn = Kinds[def.Kind]
	if fn then
		fn(player, character, alien, def, aim, root)
	end
end

----------------------------------------------------------------
-- Đòn đánh thường (M1)
----------------------------------------------------------------
local function handleM1(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "M1") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local alien = getAlienDef(character)
	local form = alien or OmniConfig.BaseForm
	local combo = form.Combo

	local t = os.clock()
	local lastAttack = character:GetAttribute("LastAttackTime") or 0
	local step = character:GetAttribute("ComboStep") or 0
	if t - lastAttack > OmniConfig.ComboResetTime then
		step = 0
	end
	step = (step % #combo) + 1
	local hit = combo[step]
	character:SetAttribute("ComboStep", step)
	character:SetAttribute("LastAttackTime", t)

	local m1s = 1
	if t < (character:GetAttribute("OmniBuffUntil") or 0) then
		m1s = character:GetAttribute("OmniM1Speed") or 1
	end
	local cd = hit.Cooldown * m1s
	character:SetAttribute("ActionLockUntil", t + cd * 0.72)
	ctx.SetCooldown(player, "M1", cd)

	local forward = getAim(root, aimDir)
	local boxCF = CFrame.lookAt(
		root.Position + forward * hit.ForwardOffset,
		root.Position + forward * (hit.ForwardOffset + 1)
	)
	local color = form.Color
	ctx.FireAll({
		Type = "OmniAttack", Character = character, AlienId = alien and alien.Id or nil,
		ComboStep = step, ComboCount = #combo, AnimSet = form.AnimSet or "Fist",
		Origin = root.CFrame, Color = color, Finisher = hit.IsFinisher,
	})

	task.delay(0.08, function()
		if not alive(character) then
			return
		end
		local stats = ctx.GetStats(player)
		local dmg = hit.Damage + stats.AD * hit.AdRatio
		for _, target in ctx.FindBox(character, boxCF, hit.HitboxSize) do
			local tr = getRoot(target)
			local knockDir = forward
			if tr then
				knockDir = radialDir(root.Position, tr.Position, forward)
			end
			ctx.Deal(
				player, character, target, dmg, knockDir,
				hit.KnockbackForce, hit.KnockUpForce, hit.Hitstun, hit.IsFinisher, nil, true,
				{ Color = color }
			)
		end
	end)
end

----------------------------------------------------------------
-- Biến hình
----------------------------------------------------------------
-- Lưu/khôi phục avatar gốc quanh biến hình (Apply ghi đè màu/đầu/mặt)
local avatarSnap = setmetatable({}, { __mode = "k" })
local SNAP_PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local function snapAvatar(char)
	if avatarSnap[char] then
		return
	end
	local s = { Parts = {} }
	for _, n in ipairs(SNAP_PARTS) do
		local p = char:FindFirstChild(n)
		if p then
			s.Parts[n] = { Color = p.Color, Material = p.Material, Size = p.Size, Shape = p:IsA("Part") and p.Shape or nil }
		end
	end
	local head, torso = char:FindFirstChild("Head"), char:FindFirstChild("Torso")
	if head then
		local m = head:FindFirstChildOfClass("SpecialMesh")
		s.Mesh = m and m:Clone()
		local f = head:FindFirstChild("face")
		s.Face = f and f:Clone()
	end
	local neck = torso and torso:FindFirstChild("Neck")
	s.NeckC1 = neck and neck.C1
	avatarSnap[char] = s
end
local function restoreAvatar(char)
	local s = avatarSnap[char]
	if not s then
		return
	end
	for n, d in pairs(s.Parts) do
		local p = char:FindFirstChild(n)
		if p then
			p.Color, p.Material, p.Size = d.Color, d.Material, d.Size
			if d.Shape and p:IsA("Part") then
				p.Shape = d.Shape
			end
		end
	end
	local head, torso = char:FindFirstChild("Head"), char:FindFirstChild("Torso")
	if head then
		local m = head:FindFirstChildOfClass("SpecialMesh")
		if m then m:Destroy() end
		local f = head:FindFirstChild("face")
		if f then f:Destroy() end
		if s.Mesh then s.Mesh:Clone().Parent = head end
		if s.Face then s.Face:Clone().Parent = head end
	end
	local neck = torso and torso:FindFirstChild("Neck")
	if neck and s.NeckC1 then
		neck.C1 = s.NeckC1
	end
end

-- Ẩn tóc/phụ kiện đầu khi đang là alien (đầu alien khác hình dạng), hiện lại khi về người
local function setAccessoriesHidden(char, hidden)
	for _, a in ipairs(char:GetChildren()) do
		if a:IsA("Accessory") then
			for _, d in ipairs(a:GetDescendants()) do
				if d:IsA("BasePart") then
					if hidden then
						if d:GetAttribute("OmniOrigT") == nil then
							d:SetAttribute("OmniOrigT", d.Transparency)
						end
						d.Transparency = 1
					else
						local o = d:GetAttribute("OmniOrigT")
						if o ~= nil then
							d.Transparency = o
							d:SetAttribute("OmniOrigT", nil)
						end
					end
				end
			end
		end
	end
end

local function applyForm(player, character, alien)
	clearBuff(character)
	local st = getState(player)
	st.BuffToken += 1
	character:SetAttribute("AlienId", if alien then alien.Id else nil)
	character:SetAttribute("AlienStyle", if alien then alien.Style else nil)
	character:SetAttribute("BaseKnockResist", if alien then alien.KnockResist else 0)
	character:SetAttribute("KnockbackResistance", if alien then alien.KnockResist else 0)
	character:SetAttribute("ComboStep", 0)
	if alien then
		snapAvatar(character)
	end
	AlienMorph.Apply(character, alien or OmniConfig.Human, false)
	if not alien then
		restoreAvatar(character)
	end
	setAccessoriesHidden(character, alien ~= nil)
	local hum = CombatUtils.GetHumanoid(character)
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = (alien or OmniConfig.BaseForm).JumpPower or 50
	end
	ShopService.ApplyStatsToCharacter(player, character)
	ShopService.SyncPlayer(player)
end

local function revert(player, character, manual)
	local st = getState(player)
	st.AlienId = nil
	st.Token += 1
	st.RechargeUntil = os.clock() + OmniConfig.RechargeTime
	local root = getRoot(character)
	if alive(character) then
		applyForm(player, character, nil)
	end
	ctx.FireAll({
		Type = "OmniTransform", Character = character, AlienId = nil, Revert = true,
		Position = if root then root.Position else nil, Color = OmniConfig.BaseForm.Color,
	})
	ctx.FireClient(player, { Type = "OmniState", Active = false, RechargeTime = OmniConfig.RechargeTime })
	for _, k in { "Q", "E", "R", "F" } do
		ctx.FireClient(player, { Type = "Cooldown", Key = k, Duration = 0 })
	end
	if not manual then
		toast(player, "Hết năng lượng! Đồng hồ Prism đang nạp lại...", false)
	end
end

function OmniService.Transform(player, character, index)
	local st = getState(player)
	local t = os.clock()
	if index == 0 then
		if st.AlienId then
			revert(player, character, true)
		end
		return
	end
	local alien = OmniConfig.Aliens[index]
	if not alien then
		return
	end
	if t < st.RechargeUntil then
		toast(player, string.format("Đồng hồ Prism đang nạp năng lượng (%.0fs)", st.RechargeUntil - t), true)
		return
	end
	if t < st.SwitchReadyAt or st.AlienId == alien.Id then
		return
	end
	if not alive(character) then
		return
	end

	local fromHuman = st.AlienId == nil
	st.AlienId = alien.Id
	st.SwitchReadyAt = t + OmniConfig.SwitchCooldown
	if fromHuman or st.FormEndsAt <= t then
		st.FormEndsAt = t + OmniConfig.FormDuration
	end
	st.Token += 1
	local tok = st.Token
	task.delay(st.FormEndsAt - t, function()
		if states[player] == st and st.Token == tok and st.AlienId and character.Parent then
			revert(player, character, false)
		end
	end)

	character:SetAttribute("ActionLockUntil", t + 0.5)
	character:SetAttribute("IsInvulnerable", true)
	task.delay(0.6, function()
		if character.Parent then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)

	applyForm(player, character, alien)

	local root = getRoot(character)
	ctx.FireAll({
		Type = "OmniTransform", Character = character, AlienId = alien.Id, Index = alien.Index,
		Position = if root then root.Position else nil, Color = alien.Color,
	})
	ctx.FireClient(player, {
		Type = "OmniState", Active = true, AlienId = alien.Id, Index = alien.Index,
		FormEndsIn = st.FormEndsAt - t, FormDuration = OmniConfig.FormDuration,
	})
	for _, key in { "Q", "E", "R", "F" } do
		local readyAt = st.Cds[cdKey(alien, key)] or 0
		ctx.FireClient(player, { Type = "Cooldown", Key = key, Duration = math.max(0, readyAt - t) })
	end
end

function OmniService.HandleAction(player, character, payload)
	local action = payload.Action
	if action == "Transform" then
		local idx = tonumber(payload.AlienIndex)
		if idx then
			OmniService.Transform(player, character, math.floor(idx))
		end
	elseif action == "M1" then
		handleM1(player, character, payload.AimDir)
	elseif action == "Skill" then
		if type(payload.SkillKey) == "string" then
			handleSkill(player, character, payload.SkillKey, payload.AimDir)
		end
	end
end

function OmniService.Init(context)
	ctx = context
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

return OmniService
