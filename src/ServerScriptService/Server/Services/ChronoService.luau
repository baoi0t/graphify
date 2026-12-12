--!nonstrict
-- ChronoService: Hộ Vệ Thời Gian – đấm liên hoàn, bước nhảy thời gian, cú đấm xuyên thấu và THỜI GIAN NGƯNG ĐỌNG (đóng băng thực thể trong vùng)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local ManaService = require(ServerScriptService.Server.Services.ManaService)

local ChronoService = {}

local ctx = nil
local COLOR = ChronoConfig.Color

-- [Instance nhân vật mục tiêu] = { Owner = Player, Stored = number, Orig = {...} }
local frozen = setmetatable({}, { __mode = "k" })

local function alive(character)
	return CombatUtils.IsAlive(character)
end

local function getRoot(character)
	return CombatUtils.GetRoot(character)
end

local function toast(player, text, isError)
	ctx.FireClient(player, { Type = "OmniToast", Text = text, IsError = isError == true })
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

local function inDomain(character)
	return character:GetAttribute("ChDomain") == true
end

-- Trong lãnh địa thời gian: hồi chiêu nhanh hơn
local function setCd(player, character, key, cd)
	local cfgF = ChronoConfig.Skills.F
	if inDomain(character) then
		cd *= cfgF.DomainCooldownMult
	end
	ctx.SetCooldown(player,key,cd)
end

local function gate(player, character, key)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, key) then
		return false
	end
	-- Trong lãnh địa: không tốn mana
	if inDomain(character) and ChronoConfig.Skills.F.DomainFreeMana then
		return true
	end
	if not ctx.SpendMana(player, ctx.GetManaCost(character, key)) then
		toast(player, "Không đủ năng lượng!", true)
		return false
	end
	return true
end

-- Gây sát thương: mục tiêu đang bị đóng băng thì TÍCH TRỮ thay vì nhận ngay
local function deal(player, character, target, dmg, dir, knock, knockUp, hitstun, heavy, special, flag, opts)
	local fz = frozen[target]
	if fz then
		fz.Stored += dmg
		ctx.FireAll({ Type = "ChFreeze", Phase = "Hit", Target = target, Stored = fz.Stored, Damage = dmg, Color = COLOR })
		return
	end
	ctx.Deal(player, character, target, dmg, dir, knock, knockUp, hitstun, heavy, special, flag, opts)
end

local function flatDir(from, to, fallback)
	local d = to - from
	local f = Vector3.new(d.X, 0, d.Z)
	if f.Magnitude > 0.1 then
		return f.Unit
	end
	return fallback
end

----------------------------------------------------------------
-- M1: 4 đòn đấm của Hộ Thể
----------------------------------------------------------------
local function handleM1(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "M1") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local combo = ChronoConfig.Combo
	local now = os.clock()
	local step = character:GetAttribute("ComboStep") or 0
	if now - (character:GetAttribute("LastAttackTime") or 0) > ChronoConfig.ComboResetTime then
		step = 0
	end
	step = step % #combo + 1
	local hit = combo[step]
	character:SetAttribute("ComboStep", step)
	character:SetAttribute("LastAttackTime", now)
	character:SetAttribute("ChLastCombat", now)
	character:SetAttribute("ActionLockUntil", now + hit.Cooldown * 0.72)
	ctx.SetCooldown(player, "M1", hit.Cooldown)

	local forward = getAim(root, aimDir)
	local boxCF = CFrame.lookAt(root.Position + forward * hit.Forward, root.Position + forward * (hit.Forward + 1))
	ctx.FireAll({ Type = "ChPunch", Character = character, Step = step, Count = #combo, Origin = root.CFrame, Heavy = hit.IsFinisher == true, Color = COLOR })

	task.delay(hit.HitDelay or 0.07, function()
		if not alive(character) then
			return
		end
		local stats = ctx.GetStats(player)
		local dmg = hit.Damage + stats.AD * hit.AdRatio
		for _, target in ctx.FindBox(character, boxCF, hit.Box) do
			local tr = getRoot(target)
			local dir = if tr then flatDir(root.Position, tr.Position, forward) else forward
			deal(player, character, target, dmg, dir, hit.Knock, hit.KnockUp or 0, hit.Hitstun, hit.IsFinisher == true, nil, true, { Color = COLOR })
		end
	end)
end

----------------------------------------------------------------
-- Q: Loạt Đấm Liên Hoàn
----------------------------------------------------------------
local function handleQ(player, character, aimDir)
	if not gate(player, character, "Q") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = ChronoConfig.Skills.Q
	local aim = getAim(root, aimDir)
	local now = os.clock()
	ctx.SetCooldown(player, "Q", cfg.Cooldown)
	character:SetAttribute("ChBusy", true)
	character:SetAttribute("ChLastCombat", now)
	character:SetAttribute("ActionLockUntil", now + cfg.Duration + 0.1)
	ctx.FireAll({ Type = "ChBarrage", Character = character, Duration = cfg.Duration, Hits = cfg.Hits, Origin = root.CFrame, Color = cfg.Color })

	task.spawn(function()
		local stats = ctx.GetStats(player)
		local dmg = cfg.Damage + stats.AD * cfg.AdRatio
		local interval = cfg.Duration / cfg.Hits
		for i = 1, cfg.Hits do
			if not alive(character) then
				break
			end
			local r = getRoot(character)
			if not r then
				break
			end
			local boxCF = CFrame.lookAt(r.Position + aim * cfg.Forward, r.Position + aim * (cfg.Forward + 1))
			local last = i == cfg.Hits
			for _, t in ctx.FindBox(character, boxCF, cfg.Box) do
				local tr = getRoot(t)
				local dir = if tr then flatDir(r.Position, tr.Position, aim) else aim
				if last then
					deal(player, character, t, dmg * 2, dir, cfg.FinalKnock, cfg.FinalKnockUp, 0.5, true, "Launch", false, { Color = cfg.Color })
				else
					deal(player, character, t, dmg, dir, cfg.Knock, 0, 0.18, false, nil, false, { Color = cfg.Color })
				end
			end
			task.wait(interval)
		end
		if character.Parent then
			character:SetAttribute("ChBusy", false)
		end
	end)
end

----------------------------------------------------------------
-- E: Bước Nhảy Thời Gian
----------------------------------------------------------------
local function slow(target, mult, time)
	local hum = CombatUtils.GetHumanoid(target)
	if not hum or frozen[target] or target:GetAttribute("ChSlowed") then
		return
	end
	local ws = hum.WalkSpeed
	target:SetAttribute("ChSlowed", true)
	hum.WalkSpeed = ws * mult
	task.delay(time, function()
		target:SetAttribute("ChSlowed", false)
		if hum.Parent and not frozen[target] and math.abs(hum.WalkSpeed - ws * mult) < 0.01 then
					hum.WalkSpeed = ws
		end
	end)
end

local function handleE(player, character, aimDir)
	if not gate(player, character, "E") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = ChronoConfig.Skills.E
	local aim = getAim(root, aimDir)
	local now = os.clock()
	ctx.SetCooldown(player, "E", cfg.Cooldown)
	character:SetAttribute("ChLastCombat", now)
	character:SetAttribute("ActionLockUntil", now + 0.3)

	local from = root.Position
	local dist = cfg.Distance
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local res = Workspace:Raycast(from, aim * (dist + 2), params)
	if res and res.Instance and res.Instance.CanCollide then
		dist = math.max(2, (res.Position - from).Magnitude - 2)
	end
	local dest = from + aim * dist

	character:SetAttribute("IsInvulnerable", true)
	task.delay(cfg.IFrame, function()
		if character.Parent and character:GetAttribute("ChBusy") ~= true then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)

	ctx.FireAll({ Type = "ChStep", Character = character, From = from, To = dest, Color = cfg.Color })
	root.CFrame = CFrame.lookAt(dest, dest + aim)
	root.AssemblyLinearVelocity = Vector3.zero

	local mid = (from + dest) / 2
	local boxCF = CFrame.lookAt(mid, mid + aim)
	local stats = ctx.GetStats(player)
	local dmg = cfg.Damage + stats.AD * cfg.AdRatio
	for _, t in ctx.FindBox(character, boxCF, Vector3.new(cfg.Width, 6, dist + 4)) do
		local tr = getRoot(t)
		local dir = if tr then flatDir(from, tr.Position, aim) else aim
		deal(player, character, t, dmg, dir, cfg.Knock, cfg.KnockUp, 0.2, false, nil, false, { Color = cfg.Color })
		slow(t, cfg.SlowMult, cfg.SlowTime)
	end
end

----------------------------------------------------------------
-- R: Cú Đấm Xuyên Thấu
----------------------------------------------------------------
local function handleR(player, character, aimDir)
	if not gate(player, character, "R") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = ChronoConfig.Skills.R
	local aim = getAim(root, aimDir)
	local now = os.clock()
	ctx.SetCooldown(player, "R", cfg.Cooldown)
	character:SetAttribute("ChBusy", true)
	character:SetAttribute("ChLastCombat", now)
	character:SetAttribute("ActionLockUntil", now + cfg.Windup + 0.35)
	ctx.FireAll({ Type = "ChPierce", Phase = "Windup", Character = character, Origin = root.CFrame, Windup = cfg.Windup, Range = cfg.Range, Color = cfg.Color })

	task.delay(cfg.Windup, function()
		if character.Parent then
			character:SetAttribute("ChBusy", false)
		end
		if not alive(character) then
			return
		end
		local r = getRoot(character)
		if not r then
			return
		end
		local from = r.Position
		local to = from + aim * cfg.Range
		ctx.FireAll({ Type = "ChPierce", Phase = "Fire", Character = character, From = from, To = to, Range = cfg.Range, Color = cfg.Color })
		local mid = (from + to) / 2
		local boxCF = CFrame.lookAt(mid, mid + aim)
		local stats = ctx.GetStats(player)
		local dmg = cfg.Damage + stats.AD * cfg.AdRatio
		for _, t in ctx.FindBox(character, boxCF, Vector3.new(cfg.Width, 7, cfg.Range)) do
			local tr = getRoot(t)
			local dir = if tr then flatDir(from, tr.Position, aim) else aim
			deal(player, character, t, dmg, dir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, "Launch", false, { Color = cfg.Color })
		end
	end)
end

----------------------------------------------------------------
-- F: THỜI GIAN NGƯNG ĐỌNG (đại chiêu signature)
----------------------------------------------------------------
local function pauseTracks(target, speed)
	local hum = CombatUtils.GetHumanoid(target)
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:AdjustSpeed(speed)
		end
	end
end

local function freezeTarget(owner, target)
	if frozen[target] then
		return
	end
	local root = getRoot(target)
	local hum = CombatUtils.GetHumanoid(target)
	if not root or not hum then
		return
	end
	local fz = {
		Owner = owner,
		Stored = 0,
		Orig = {
			Anchored = root.Anchored,
			WalkSpeed = hum.WalkSpeed,
			JumpPower = hum.JumpPower,
			JumpHeight = hum.JumpHeight,
			AutoRotate = hum.AutoRotate,
			Invuln = target:GetAttribute("IsInvulnerable"),
		},
	}
	frozen[target] = fz
	target:SetAttribute("ChFrozen", true)
	target:SetAttribute("ActionLockUntil", os.clock() + 60)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = true
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	pauseTracks(target, 0)
	ctx.FireAll({ Type = "ChFreeze", Phase = "Target", Target = target, Color = COLOR })
end

local function releaseTarget(owner, target, cfg)
	local fz = frozen[target]
	if not fz then
		return
	end
	frozen[target] = nil
	if not target.Parent then
		return
	end
	local root = getRoot(target)
	local hum = CombatUtils.GetHumanoid(target)
	if root then
		root.Anchored = fz.Orig.Anchored
	end
	if hum then
			hum.WalkSpeed = fz.Orig.WalkSpeed
		hum.JumpPower = fz.Orig.JumpPower
		hum.JumpHeight = fz.Orig.JumpHeight
		hum.AutoRotate = fz.Orig.AutoRotate
	end
	pauseTracks(target, 1)
	target:SetAttribute("ChFrozen", false)
	target:SetAttribute("ActionLockUntil", os.clock())
	target:SetAttribute("IsInvulnerable", fz.Orig.Invuln)

	-- Thời gian chuyển động lại: bùng nổ toàn bộ sát thương đã tích trữ
	local total = fz.Stored * cfg.StoreMult
	if total > 0 and alive(target) and alive(owner.Character) then
		local ownerRoot = getRoot(owner.Character)
		local tr = getRoot(target)
		local dir = if ownerRoot and tr then flatDir(ownerRoot.Position, tr.Position, Vector3.new(0, 0, -1)) else Vector3.new(0, 0, -1)
		ctx.FireAll({ Type = "ChBurst", Target = target, Damage = total, Color = COLOR })
		ctx.Deal(owner, owner.Character, target, total, dir, 36, 18, 0.6, true, "Launch", false, { Color = COLOR })
	else
		ctx.FireAll({ Type = "ChBurst", Target = target, Damage = 0, Color = COLOR })
	end
end

local function handleF(player, character)
	if not gate(player, character, "F") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = ChronoConfig.Skills.F
	local origin = root.Position

	if #ctx.FindRadius(character, origin, cfg.Radius) == 0 then
		ManaService.Add(player, math.floor(ctx.GetManaCost(character, "F") * cfg.MissRefund))
		ctx.SetCooldown(player, "F", cfg.MissCooldown)
		toast(player, "Không có thực thể nào trong vùng để ngưng đọng!", true)
		return
	end

	local now = os.clock()
	ctx.SetCooldown(player, "F", cfg.Cooldown)
	character:SetAttribute("ChBusy", true)
	character:SetAttribute("ChLastCombat", now)
	character:SetAttribute("ActionLockUntil", now + cfg.Windup)
	ctx.FireAll({ Type = "ChFreeze", Phase = "Start", Character = character, Radius = cfg.Radius, Duration = cfg.Duration, Windup = cfg.Windup, Position = origin, Color = cfg.Color })

	task.spawn(function()
		task.wait(cfg.Windup)
		if character.Parent then
			character:SetAttribute("ChBusy", false)
			character:SetAttribute("ActionLockUntil", os.clock())
		end
		if not alive(character) then
			ctx.FireAll({ Type = "ChFreeze", Phase = "End", Character = character })
			return
		end

		-- Bản thân nhanh hơn một chút trong thời gian ngưng đọng
		local hum = CombatUtils.GetHumanoid(character)
		local boosted = false
		if hum and cfg.SelfSpeedBonus > 0 then
					hum.WalkSpeed = hum.WalkSpeed * (1 + cfg.SelfSpeedBonus)
			boosted = true
		end

		character:SetAttribute("ChDomain", true)
		local list = {}
		local startT = os.clock()
		local center = (getRoot(character) and getRoot(character).Position) or origin
		while os.clock() - startT < cfg.Duration and alive(character) do
			center = (getRoot(character) and getRoot(character).Position) or center
			for _, t in ctx.FindRadius(character, center, cfg.Radius) do
				if not frozen[t] and #list < cfg.MaxTargets then
					freezeTarget(player, t)
					if frozen[t] then
						table.insert(list, t)
					end
				else
					pauseTracks(t, 0)
				end
			end
			ctx.FireAll({ Type = "ChFreeze", Phase = "Tick", Character = character, Remaining = cfg.Duration - (os.clock() - startT), Position = center, Radius = cfg.Radius })
			task.wait(cfg.TickRate)
		end

		-- Hết giờ (hoặc người dùng chết): thời gian chuyển động trở lại
		if character.Parent then
			character:SetAttribute("ChDomain", false)
		end
		ctx.FireAll({ Type = "ChFreeze", Phase = "Release", Character = character, Position = center, Radius = cfg.Radius, Count = #list })
		for _, t in list do
			releaseTarget(player, t, cfg)
		end
		if boosted and player.Parent and character.Parent then
			ShopService.ApplyStatsToCharacter(player, character)
		end
		ctx.FireAll({ Type = "ChFreeze", Phase = "End", Character = character })
	end)
end

----------------------------------------------------------------
-- Điều phối
----------------------------------------------------------------
function ChronoService.HandleAction(player, character, payload)
	if character:GetAttribute("ChBusy") == true then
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
			handleE(player, character, payload.AimDir)
		elseif key == "R" then
			handleR(player, character, payload.AimDir)
		elseif key == "F" and not inDomain(character) then
			handleF(player, character)
		end
	end
end

function ChronoService.ResetPlayer(_player)
end

function ChronoService.Init(context)
	ctx = context
end

return ChronoService
