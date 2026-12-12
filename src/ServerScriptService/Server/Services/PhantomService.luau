--!nonstrict
-- PhantomService: Sát Thủ Cổ Đại 10.000 Năm (phong cách Assassin's Creed)
-- Nội tại Bước Chân Vô Thanh • M1 Hidden Blade 4 đòn • Q Lướt Bóng • E Bom Khói • R Phi Đao Độc • F Lưỡi Hái Ngàn Năm

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local ShopService = require(ServerScriptService.Server.Services.ShopService)

local PhantomService = {}

local ctx = nil
local COLOR = PhantomConfig.Color
local STEALTH = PhantomConfig.Stealth
local knifeCounter = 0
local smokeCounter = 0

local function alive(character)
	return CombatUtils.IsAlive(character)
end

local function getRoot(character)
	return CombatUtils.GetRoot(character)
end

local function toast(player, text, isError)
	ctx.FireClient(player, { Type = "OmniToast", Text = text, IsError = isError == true })
end

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.05 then
		return nil
	end
	return f.Unit
end

local function getAim(root, aimDir)
	if typeof(aimDir) == "Vector3" then
		local f = flat(aimDir)
		if f then
			return f
		end
	end
	return CombatUtils.GetFlatLookVector(root)
end

local function rotateY(v, angle)
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end

local function gate(player, character, key)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, key) then
		return false
	end
	if not ctx.SpendMana(player, ctx.GetManaCost(character, key)) then
		toast(player, "Không đủ năng lượng!", true)
		return false
	end
	return true
end

local function hunterActive(character)
	return os.clock() < (character:GetAttribute("PhHunterUntil") or 0)
end

-- Đứng phía sau mục tiêu? (attackerPos nằm ngược hướng mặt mục tiêu)
local function isBehind(attackerPos, target)
	local tr = getRoot(target)
	if not tr then
		return false
	end
	local look = flat(tr.CFrame.LookVector)
	local to = flat(attackerPos - tr.Position)
	if not look or not to then
		return false
	end
	return look:Dot(to) < -0.2
end

----------------------------------------------------------------
-- Tàng hình: Level = "Passive" (Transparency 0.85) | "Absolute" (Transparency 1, ẩn tên + thanh máu)
----------------------------------------------------------------
local function setStealth(character, on, level, duration)
	level = level or "Passive"
	local now = os.clock()
	local was = character:GetAttribute("Stealth") == true
	local prev = character:GetAttribute("StealthLevel")
	local oldUntil = character:GetAttribute("StealthUntil") or 0
	local newUntil = 0
	if on and duration then
		newUntil = now + duration
		if was and oldUntil > newUntil then
			newUntil = oldUntil
		end
	end
	character:SetAttribute("Stealth", on)
	character:SetAttribute("StealthLevel", if on then level else "")
	character:SetAttribute("StealthUntil", newUntil)
	if was ~= on or (on and prev ~= level) then
		ctx.FireAll({
			Type = "PhStealth", Character = character, On = on, Level = level,
			Alpha = if level == "Absolute" then STEALTH.AbsoluteAlpha else STEALTH.PassiveAlpha,
		})
	end
end

local function beginBoost(character, bonus)
	local hum = CombatUtils.GetHumanoid(character)
	if hum and character:GetAttribute("PhBoosted") ~= true then
		hum.WalkSpeed = hum.WalkSpeed * (1 + bonus)
		character:SetAttribute("PhBoosted", true)
	end
end

local function endBoost(player, character)
	if character:GetAttribute("PhBoosted") then
		character:SetAttribute("PhBoosted", false)
		if player.Parent and character.Parent then
			ShopService.ApplyStatsToCharacter(player, character)
		end
	end
end

-- Vỡ ẩn (tấn công / bị đánh). Trong trạng thái Thợ Săn Bóng Đêm thì KHÔNG vỡ.
local function breakStealth(player, character)
	character:SetAttribute("PhLastCombat", os.clock())
	if hunterActive(character) then
		return
	end
	if character:GetAttribute("Stealth") == true then
		setStealth(character, false)
	end
	endBoost(player, character)
end

-- Hết hạn tàng hình tuyệt đối: hạ xuống ẩn mờ (nếu đã rời giao tranh) hoặc lộ diện
local function expireStealth(player, character)
	local now = os.clock()
	if now - (character:GetAttribute("PhLastCombat") or 0) > STEALTH.PassiveDelay then
		setStealth(character, true, "Passive", nil)
	else
		setStealth(character, false)
		endBoost(player, character)
	end
end

local function markKill(character)
	character:SetAttribute("PhLastCombat", os.clock() - STEALTH.PassiveDelay + STEALTH.AfterKillDelay)
end

-- Bị đánh trúng (máu tụt) thì lộ diện
local function watchDamage(player, character)
	if character:GetAttribute("PhWatched") then
		return
	end
	local hum = CombatUtils.GetHumanoid(character)
	if not hum then
		return
	end
	character:SetAttribute("PhWatched", true)
	if character:GetAttribute("PhLastCombat") == nil then
		character:SetAttribute("PhLastCombat", os.clock())
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last - 0.01 and character:GetAttribute("PhBusy") ~= true then
			breakStealth(player, character)
		end
		last = h
	end)
end

----------------------------------------------------------------
-- Hiệu ứng trạng thái lên mục tiêu: Làm chậm / Chảy máu / Độc
----------------------------------------------------------------
local function applySlow(target, amount, duration)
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

-- DOT làm mới (không cộng dồn): token mới sẽ hủy vòng cũ
local function applyDot(player, target, def, kind)
	local hum = CombatUtils.GetHumanoid(target)
	if not hum or hum.Health <= 0 then
		return
	end
	local stats = ctx.GetStats(player)
	local dmg = math.max(1, math.round(def.Dmg + stats.AD * (def.AdRatio or 0)))
	local ticks = math.max(1, math.floor(def.Time / def.Tick))
	local attr = "Ph" .. kind .. "Token"
	local token = os.clock()
	target:SetAttribute(attr, token)
	ctx.FireAll({ Type = "PhStatus", Kind = kind, Target = target, Duration = def.Time })
	task.spawn(function()
		for _ = 1, ticks do
			task.wait(def.Tick)
			if not target.Parent or target:GetAttribute(attr) ~= token then
				return
			end
			local h = CombatUtils.GetHumanoid(target)
			if not h or h.Health <= 0 then
				return
			end
			if target:GetAttribute("IsInvulnerable") ~= true then
				h:TakeDamage(dmg)
				target:SetAttribute("LastHitTime", os.clock())
			end
			ctx.FireAll({ Type = "PhTick", Kind = kind, Target = target })
		end
		if target.Parent then
			target:SetAttribute(attr, 0)
		end
	end)
end

----------------------------------------------------------------
-- Tiện ích dịch chuyển
----------------------------------------------------------------
local function pickTarget(character, root, aim, range)
	local best, bestScore
	for _, t in ctx.FindRadius(character, root.Position, range) do
		local tr = getRoot(t)
		if tr then
			local d = tr.Position - root.Position
			local dist = Vector3.new(d.X, 0, d.Z).Magnitude
			local f = flat(d)
			local dot = if f then f:Dot(aim) else 1
			local score = dist - 14 * math.max(0, dot)
			if not bestScore or score < bestScore then
				best, bestScore = t, score
			end
		end
	end
	return best
end

-- Vị trí quanh mục tiêu: angleDeg = 0 là ngay sau lưng, lệch sang hai bên nếu khác 0
local function aroundPosition(target, behind, angleDeg)
	local tr = getRoot(target)
	local look = flat(tr.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local dir = rotateY(-look, math.rad(angleDeg))
	local p = tr.Position + dir * behind
	return Vector3.new(p.X, tr.Position.Y, p.Z)
end

local function blinkTo(character, pos, lookAt)
	local root = getRoot(character)
	if not root then
		return
	end
	-- Tránh lookAt suy biến (điểm nhìn trùng vị trí) làm CFrame thành NaN
	local look = Vector3.new(lookAt.X, pos.Y, lookAt.Z)
	if (look - pos).Magnitude < 0.1 then
		look = pos + root.CFrame.LookVector
	end
	root.CFrame = CFrame.lookAt(pos, look)
	root.AssemblyLinearVelocity = Vector3.zero
end

local function knockDir(from, target, fallback)
	local tr = getRoot(target)
	if tr then
		local f = flat(tr.Position - from)
		if f then
			return f
		end
	end
	return fallback
end

----------------------------------------------------------------
-- M1: Hidden Blade Arts (4 đòn). Đòn đầu khi thoát tàng hình = PHỤC KÍCH (chí mạng, x2.5 nếu từ phía sau)
----------------------------------------------------------------
local handleHunterStrike -- khai báo trước (định nghĩa phía dưới)

local function handleM1(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "M1") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end

	-- Thợ Săn Bóng Đêm: M1 tự lướt xuyên mục tiêu (không có mục tiêu thì đánh như thường)
	if hunterActive(character) and handleHunterStrike(player, character, root, aimDir) then
		return
	end

	local combo = PhantomConfig.Combo
	local now = os.clock()
	local step = character:GetAttribute("ComboStep") or 0
	if now - (character:GetAttribute("LastAttackTime") or 0) > PhantomConfig.ComboResetTime then
		step = 0
	end
	step = step % #combo + 1
	local hit = combo[step]
	character:SetAttribute("ComboStep", step)
	character:SetAttribute("LastAttackTime", now)
	character:SetAttribute("ActionLockUntil", now + hit.Cooldown * 0.72)
	ctx.SetCooldown(player, "M1", hit.Cooldown)

	local ambush = character:GetAttribute("Stealth") == true
	if ambush then
		breakStealth(player, character)
	end
	character:SetAttribute("PhLastCombat", now)

	local forward = getAim(root, aimDir)
	local boxCF = CFrame.lookAt(root.Position + forward * hit.Forward, root.Position + forward * (hit.Forward + 1))
	ctx.FireAll({
		Type = "PhSlash", Character = character, Step = step, Count = #combo, Origin = root.CFrame,
		Finisher = hit.IsFinisher == true, Ambush = ambush, Dur = hit.Anim, Color = COLOR,
	})

	task.delay(hit.HitDelay or 0.08, function()
		if not alive(character) then
			return
		end
		local stats = ctx.GetStats(player)
		local baseDmg = hit.Damage + stats.AD * hit.AdRatio
		local rootNow = getRoot(character) or root
		for _, target in ctx.FindBox(character, boxCF, hit.Box) do
			local behind = isBehind(rootNow.Position, target)
			local mult = 1
			local label = nil
			if ambush then
				mult = if behind then PhantomConfig.BackstabMult else PhantomConfig.StealthCritMult
				label = if behind then "ÁM SÁT x" .. tostring(PhantomConfig.BackstabMult) else "CHÍ MẠNG!"
			end
			local dir = knockDir(rootNow.Position, target, forward)
			ctx.Deal(
				player, character, target, baseDmg * mult, dir, hit.Knock * (if ambush then 1.6 else 1), hit.KnockUp or 0,
				hit.Hitstun, hit.IsFinisher == true or ambush, nil, true, { Color = COLOR }
			)
			local tr = getRoot(target)
			if label and tr then
				ctx.FireAll({ Type = "PhCrit", Position = tr.Position + Vector3.new(0, 3, 0), Text = label, Backstab = behind })
			end
			if hit.Slow then
				applySlow(target, hit.Slow, hit.SlowTime)
				ctx.FireAll({ Type = "PhStatus", Kind = "Slow", Target = target, Duration = hit.SlowTime })
			end
			if hit.Bleed then
				applyDot(player, target, hit.Bleed, "Bleed")
			end
			local h = CombatUtils.GetHumanoid(target)
			if h and h.Health <= 0 then
				markKill(character)
			end
		end
	end)
end

----------------------------------------------------------------
-- Q: Lướt Bóng (Shadow Blink)
----------------------------------------------------------------
local function handleQ(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "Q") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.Q
	local aim = getAim(root, aimDir)
	local target = pickTarget(character, root, aim, cfg.Range)
	if not target then
		toast(player, "Không có mục tiêu trong tầm lướt bóng!", true)
		return
	end
	if not ctx.SpendMana(player, ctx.GetManaCost(character, "Q")) then
		toast(player, "Không đủ năng lượng!", true)
		return
	end

	local tr = getRoot(target)
	-- Mục tiêu đang quay lưng với bạn → hồi ngay 50% thời gian hồi chiêu
	local toCaster = flat(root.Position - tr.Position)
	local tLook = flat(tr.CFrame.LookVector)
	local backTurned = toCaster ~= nil and tLook ~= nil and tLook:Dot(toCaster) < -0.1
	ctx.SetCooldown(player, "Q", if backTurned then cfg.Cooldown * (1 - cfg.BackRefund) else cfg.Cooldown)

	local now = os.clock()
	character:SetAttribute("ActionLockUntil", now + 0.45)
	local ambush = character:GetAttribute("Stealth") == true
	if ambush then
		breakStealth(player, character)
	end
	character:SetAttribute("PhLastCombat", now)

	local from = root.Position
	local dest = aroundPosition(target, cfg.Behind, 0)
	ctx.FireAll({ Type = "PhSkill", Kind = "Disappear", Character = character, Position = from, Color = cfg.Color })
	blinkTo(character, dest, tr.Position)
	ctx.FireAll({ Type = "PhSkill", Kind = "Appear", Character = character, Position = dest, Color = cfg.Color, Refund = backTurned })
	ctx.FireAll({ Type = "PhStrike", Character = character, Target = target, Position = dest, TargetPos = tr.Position, Heavy = true, Ambush = ambush, Color = cfg.Color })

	task.delay(0.12, function()
		if not alive(character) or not alive(target) then
			return
		end
		local stats = ctx.GetStats(player)
		local mult = if ambush then PhantomConfig.BackstabMult else cfg.CritMult
		local dmg = (cfg.Damage + stats.AD * cfg.AdRatio) * mult
		local r2 = getRoot(target) or tr
		local dir = knockDir(dest, target, aim)
		ctx.Deal(player, character, target, dmg, dir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, nil, false, { Color = cfg.Color })
		ctx.FireAll({ Type = "PhCrit", Position = r2.Position + Vector3.new(0, 3, 0), Text = if ambush then "ÁM SÁT x" .. tostring(PhantomConfig.BackstabMult) else "ĐÂM ĐIỂM MÙ", Backstab = true })
		local h = CombatUtils.GetHumanoid(target)
		if h and h.Health <= 0 then
			markKill(character)
		end
	end)
end

----------------------------------------------------------------
-- E: Bom Khói & Màn Sương Tử Thần (Smoke Bomb)
----------------------------------------------------------------
local function handleE(player, character)
	if not gate(player, character, "E") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.E
	ctx.SetCooldown(player, "E", cfg.Cooldown)
	local now = os.clock()
	character:SetAttribute("ActionLockUntil", now + 0.3)

	local pos = root.Position
	smokeCounter += 1
	local id = smokeCounter
	ctx.FireAll({ Type = "PhSmoke", Id = id, Character = character, Position = pos, Radius = cfg.Radius, Duration = cfg.Duration, Color = cfg.Color })

	-- Bản thân: tàng hình tuyệt đối, được dùng kỹ năng ám sát ngay (đòn đầu = Phục Kích)
	beginBoost(character, cfg.SpeedBonus)
	setStealth(character, true, "Absolute", cfg.Duration + 0.4)

	-- Vùng mù: kẻ địch trong khói bị làm chậm (mất tầm nhìn xử lý phía client)
	task.spawn(function()
		local untilT = now + cfg.Duration
		while os.clock() < untilT and alive(character) do
			for _, t in ctx.FindRadius(character, pos, cfg.Radius) do
				applySlow(t, cfg.Slow, 0.7)
			end
			task.wait(0.25)
		end
	end)
end

----------------------------------------------------------------
-- R: Phi Đao Độc Dược (3 con hình quạt)
----------------------------------------------------------------
local function knifeParams(character)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { character }
	return p
end

local function flyKnife(player, character, cfg, id, index, origin, dir)
	local step = 0.03
	local params = knifeParams(character)
	local pos = origin
	local travelled = 0
	while travelled < cfg.Range and alive(character) do
		task.wait(step)
		local dist = cfg.Speed * step
		local mid = pos + dir * (dist * 0.5)
		local victim = nil
		for _, t in ctx.FindRadius(character, mid, cfg.HitRadius) do
			victim = t
			break
		end
		if victim then
			local tr = getRoot(victim)
			local stats = ctx.GetStats(player)
			ctx.Deal(player, character, victim, cfg.Damage + stats.AD * cfg.AdRatio, dir, 3, 0, 0.12, false, nil, false, { Color = cfg.Color })
			applyDot(player, victim, cfg.Poison, "Poison")
			ctx.FireAll({ Type = "PhKnifeHit", Id = id, Index = index, Position = if tr then tr.Position else mid, Target = victim, MarkTime = cfg.MarkTime })
			return
		end
		-- Gặp tường: dừng và ghim
		local ray = Workspace:Raycast(pos, dir * dist, params)
		if ray and ray.Instance.CanCollide then
			ctx.FireAll({ Type = "PhKnifeHit", Id = id, Index = index, Position = ray.Position, Wall = true })
			return
		end
		pos += dir * dist
		travelled += dist
	end
end

local function handleR(player, character, aimDir)
	if not gate(player, character, "R") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.R
	local aim = getAim(root, aimDir)
	local now = os.clock()
	ctx.SetCooldown(player, "R", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", now + 0.3)
	if character:GetAttribute("Stealth") == true then
		breakStealth(player, character)
	end
	character:SetAttribute("PhLastCombat", now)

	knifeCounter += 1
	local id = knifeCounter
	local origin = root.Position + Vector3.new(0, 0.7, 0) + aim * 1.6
	local dirs = {}
	for i = 1, cfg.Count do
		local angle = (i - (cfg.Count + 1) / 2) * cfg.FanDeg
		dirs[i] = rotateY(aim, math.rad(angle))
	end
	ctx.FireAll({ Type = "PhKnives", Id = id, Character = character, Origin = origin, Dirs = dirs, Speed = cfg.Speed, Range = cfg.Range, Color = cfg.Color })
	for i, dir in dirs do
		task.spawn(flyKnife, player, character, cfg, id, i, origin, dir)
	end
end

----------------------------------------------------------------
-- F: Lưỡi Hái Ngàn Năm – Thợ Săn Bóng Đêm (8s)
----------------------------------------------------------------
local ANGLES = { 90, -90, 150, -150, 40, -40, 180 }

-- Trả về true nếu đã xử lý (có mục tiêu trong tầm)
handleHunterStrike = function(player, character, root, aimDir)
	local cfg = PhantomConfig.Skills.F
	local aim = getAim(root, aimDir)
	local target = pickTarget(character, root, aim, cfg.Range)
	if not target then
		return false
	end
	local tr = getRoot(target)
	local now = os.clock()
	local n = (character:GetAttribute("PhHunterN") or 0) + 1
	character:SetAttribute("PhHunterN", n)
	local final = n % cfg.FinalEvery == 0
	ctx.SetCooldown(player, "M1", if final then 0.7 else cfg.HitInterval)
	character:SetAttribute("ActionLockUntil", now + (if final then 0.55 else cfg.HitInterval * 0.8))
	character:SetAttribute("PhLastCombat", now)

	local from = root.Position
	local stats = ctx.GetStats(player)

	if not final then
		local angle = ANGLES[(n - 1) % #ANGLES + 1]
		local dest = aroundPosition(target, cfg.Behind, angle)
		ctx.FireAll({ Type = "PhDash", Character = character, From = from, To = dest, Color = cfg.Color })
		blinkTo(character, dest, tr.Position)
		ctx.FireAll({ Type = "PhReveal", Character = character, Time = cfg.RevealTime })
		ctx.FireAll({ Type = "PhStrike", Character = character, Target = target, Position = dest, TargetPos = tr.Position, Heavy = false, Color = cfg.Color })
		ctx.FireAll({ Type = "PhSkill", Kind = "HunterCut", Character = character, Position = dest, Color = cfg.Color, Index = n })
		task.delay(0.06, function()
			if not alive(character) or not alive(target) then
				return
			end
			local dmg = cfg.Damage + stats.AD * cfg.AdRatio
			ctx.Deal(player, character, target, dmg, knockDir(dest, target, aim), 4, 0, 0.2, false, nil, true, { Color = cfg.Color })
			local h = CombatUtils.GetHumanoid(target)
			if h and h.Health <= 0 then
				markKill(character)
			end
		end)
	else
		-- Kết liễu: nhảy vọt lên trên đầu rồi cắm đoản đao từ trên không xuống gáy
		local landing = aroundPosition(target, 1.5, 0)
		local above = landing + Vector3.new(0, 11, 0)
		ctx.FireAll({ Type = "PhDash", Character = character, From = from, To = above, Color = cfg.Color })
		blinkTo(character, above, tr.Position)
		root.AssemblyLinearVelocity = Vector3.new(0, -70, 0)
		ctx.FireAll({ Type = "PhReveal", Character = character, Time = 0.45 })
		ctx.FireAll({ Type = "PhRequiem", Phase = "Plunge", Character = character, From = above, To = landing, Target = target, Color = cfg.Color })
		task.delay(0.2, function()
			if not alive(character) then
				return
			end
			if alive(target) then
				local tr2 = getRoot(target) or tr
				local land2 = aroundPosition(target, 1.5, 0)
				blinkTo(character, land2, tr2.Position)
				ctx.FireAll({ Type = "PhStrike", Character = character, Target = target, Position = land2, TargetPos = tr2.Position, Heavy = true, Color = cfg.Color })
				local dmg = cfg.FinalDamage + stats.AD * cfg.FinalAdRatio
				ctx.Deal(player, character, target, dmg, knockDir(land2, target, aim), cfg.FinalKnock, cfg.FinalKnockUp, cfg.FinalStun, true, "Launch", false, { Color = cfg.Color })
				ctx.FireAll({ Type = "PhCrit", Position = tr2.Position + Vector3.new(0, 3, 0), Text = "KẾT LIỄU!", Backstab = true })
				local h = CombatUtils.GetHumanoid(target)
				if h and h.Health <= 0 then
					markKill(character)
				end
			else
				local r = getRoot(character)
				if r then
					r.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end)
	end
	return true
end

local function handleF(player, character)
	if not gate(player, character, "F") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.F
	local now = os.clock()
	ctx.SetCooldown(player, "F", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", now + 0.5)
	character:SetAttribute("PhLastCombat", now)
	character:SetAttribute("PhHunterUntil", now + cfg.Duration)
	character:SetAttribute("PhHunterN", 0)
	beginBoost(character, 0.2)
	setStealth(character, true, "Absolute", cfg.Duration)
	ctx.FireAll({ Type = "PhRequiem", Phase = "Start", Character = character, Duration = cfg.Duration, Position = root.Position, Color = cfg.Color })

	task.delay(cfg.Duration, function()
		if character.Parent and os.clock() >= (character:GetAttribute("PhHunterUntil") or 0) - 0.05 then
			character:SetAttribute("PhHunterUntil", 0)
			ctx.FireAll({ Type = "PhRequiem", Phase = "End", Character = character })
		end
	end)
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
function PhantomService.HandleAction(player, character, payload)
	watchDamage(player, character)
	if character:GetAttribute("PhBusy") == true then
		return
	end
	local action = payload.Action
	if action == "M1" then
		handleM1(player, character, payload.AimDir)
	elseif action == "Skill" then
		local key = payload.SkillKey
		if key == "Q" then
			handleQ(player, character, payload.AimDir)
		elseif key == "E" then
			handleE(player, character)
		elseif key == "R" then
			handleR(player, character, payload.AimDir)
		elseif key == "F" then
			handleF(player, character)
		end
	end
end

function PhantomService.ResetPlayer(_player)
end

function PhantomService.Init(context)
	ctx = context

	-- Nội tại Bước Chân Vô Thanh + hết hạn tàng hình: quét mỗi 0.2s
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if char and char:GetAttribute("ClassId") == PhantomConfig.ClassId and alive(char) then
				watchDamage(player, char)
				local now = os.clock()
				if char:GetAttribute("Stealth") == true then
					local untilT = char:GetAttribute("StealthUntil") or 0
					if untilT > 0 and now >= untilT then
						expireStealth(player, char)
					end
				elseif char:GetAttribute("PhBusy") ~= true and now - (char:GetAttribute("PhLastCombat") or now) > STEALTH.PassiveDelay then
					beginBoost(char, STEALTH.SpeedBonus)
					setStealth(char, true, "Passive", nil)
				end
			end
		end
	end)
end

return PhantomService
