--!nonstrict
-- PhantomService: Bóng Ma Ám Sát – tàng hình (Stealth), đòn Phục Kích, Xuất Hiện Sau Lưng, Ảo Ảnh, Màn Đêm Tuyệt Đối

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local ManaService = require(ServerScriptService.Server.Services.ManaService)

local PhantomService = {}

local ctx = nil
local COLOR = PhantomConfig.Color
local decoyCounter = 0
local idleTimers = setmetatable({}, { __mode = "k" })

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

----------------------------------------------------------------
-- Tàng hình (Stealth)
----------------------------------------------------------------
local function setStealth(character, on, duration)
	local was = character:GetAttribute("Stealth") == true
	character:SetAttribute("Stealth", on)
	character:SetAttribute("StealthUntil", if on and duration then os.clock() + duration else 0)
	if was ~= on then
		ctx.FireAll({ Type = "PhStealth", Character = character, On = on })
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

local function breakStealth(player, character)
	character:SetAttribute("PhLastCombat", os.clock())
	if character:GetAttribute("Stealth") == true then
		setStealth(character, false)
	end
	endBoost(player, character)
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
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last - 0.01 and character:GetAttribute("PhBusy") ~= true then
			breakStealth(player, character)
		end
		last = h
	end)
end

----------------------------------------------------------------
-- Đòn đánh thường: dao găm 3 nhát (nhát đầu từ lúc ẩn = PHỤC KÍCH)
----------------------------------------------------------------
local function handleM1(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "M1") then
		return
	end
	local root = getRoot(character)
	if not root then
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
		Finisher = hit.IsFinisher == true, Ambush = ambush, Color = COLOR,
	})

	task.delay(0.08, function()
		if not alive(character) then
			return
		end
		local stats = ctx.GetStats(player)
		local dmg = (hit.Damage + stats.AD * hit.AdRatio) * (if ambush then PhantomConfig.AmbushMult else 1)
		for _, target in ctx.FindBox(character, boxCF, hit.Box) do
			local tr = getRoot(target)
			local dir = forward
			if tr then
				local d = tr.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude > 0.1 then
					dir = f.Unit
				end
			end
			ctx.Deal(
				player, character, target, dmg, dir, hit.Knock * (if ambush then 1.6 else 1), hit.KnockUp or 0, hit.Hitstun,
				hit.IsFinisher == true or ambush, nil, true, { Color = COLOR }
			)
		end
	end)
end

----------------------------------------------------------------
-- Q: Ẩn Thân
----------------------------------------------------------------
local function handleQ(player, character)
	if not gate(player, character, "Q") then
		return
	end
	local root = getRoot(character)
	local hum = CombatUtils.GetHumanoid(character)
	if not root or not hum then
		return
	end
	local cfg = PhantomConfig.Skills.Q
	ctx.SetCooldown(player, "Q", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", os.clock() + 0.3)
	ctx.FireAll({ Type = "PhSkill", Kind = "Vanish", Character = character, Position = root.Position, Color = cfg.Color })
	if character:GetAttribute("PhBoosted") ~= true then
		hum.WalkSpeed = hum.WalkSpeed * (1 + cfg.SpeedBonus)
		character:SetAttribute("PhBoosted", true)
	end
	setStealth(character, true, cfg.Duration)
end

----------------------------------------------------------------
-- E: Xuất Hiện Sau Lưng
----------------------------------------------------------------
local function pickTarget(character, root, aim, range)
	local best, bestScore
	for _, t in ctx.FindRadius(character, root.Position, range) do
		local tr = getRoot(t)
		if tr then
			local d = tr.Position - root.Position
			local flat = Vector3.new(d.X, 0, d.Z)
			local dist = flat.Magnitude
			local dot = if dist > 0.1 then flat.Unit:Dot(aim) else 1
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
	local look = tr.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	local dir = rotateY(-flat.Unit, math.rad(angleDeg))
	local p = tr.Position + dir * behind
	return Vector3.new(p.X, tr.Position.Y, p.Z)
end

local function blinkTo(character, pos, lookAt)
	local root = getRoot(character)
	if not root then
		return
	end
	root.CFrame = CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z))
	root.AssemblyLinearVelocity = Vector3.zero
end

local function handleE(player, character, aimDir)
	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "E") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.E
	local aim = getAim(root, aimDir)
	local target = pickTarget(character, root, aim, cfg.Range)
	if not target then
		toast(player, "Không có mục tiêu trong tầm xuất hiện!", true)
		return
	end
	if not ctx.SpendMana(player, ctx.GetManaCost(character, "E")) then
		toast(player, "Không đủ năng lượng!", true)
		return
	end

	ctx.SetCooldown(player, "E", cfg.Cooldown)
	local now = os.clock()
	character:SetAttribute("ActionLockUntil", now + 0.5)

	local ambush = character:GetAttribute("Stealth") == true
	if ambush then
		breakStealth(player, character)
	end
	character:SetAttribute("PhLastCombat", now)

	local from = root.Position
	local tr = getRoot(target)
	local dest = aroundPosition(target, cfg.Behind, 0)
	ctx.FireAll({ Type = "PhSkill", Kind = "Disappear", Character = character, Position = from, Color = cfg.Color })
	blinkTo(character, dest, tr.Position)
	ctx.FireAll({ Type = "PhSkill", Kind = "Appear", Character = character, Position = dest, Color = cfg.Color })
	ctx.FireAll({ Type = "PhStrike", Character = character, Target = target, Position = dest, TargetPos = tr.Position, Heavy = ambush, Ambush = ambush, Color = cfg.Color })

	task.delay(0.12, function()
		if not alive(character) or not alive(target) then
			return
		end
		local stats = ctx.GetStats(player)
		local dmg = (cfg.Damage + stats.AD * cfg.AdRatio) * (if ambush then cfg.AmbushMult else 1)
		local r2 = getRoot(target) or tr
		local d = r2.Position - dest
		local flat = Vector3.new(d.X, 0, d.Z)
		local dir = if flat.Magnitude > 0.1 then flat.Unit else aim
		ctx.Deal(player, character, target, dmg, dir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, nil, false, { Color = cfg.Color })
	end)
end

----------------------------------------------------------------
-- R: Ảo Ảnh Mồi Nhử
----------------------------------------------------------------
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
	ctx.SetCooldown(player, "R", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", os.clock() + 0.4)

	local from = root.Position
	local to = from + aim * cfg.RunDistance
	decoyCounter += 1
	ctx.FireAll({
		Type = "PhDecoy", Id = decoyCounter, Character = character, From = from, To = to, Fuse = cfg.Fuse,
		Radius = cfg.Radius, Color = cfg.Color,
	})
	ctx.FireAll({ Type = "PhSkill", Kind = "Vanish", Character = character, Position = from, Color = cfg.Color })
	setStealth(character, true, cfg.StealthTime)

	task.delay(cfg.Fuse, function()
		ctx.FireAll({ Type = "PhExplosion", Position = to + Vector3.new(0, 1, 0), Radius = cfg.Radius, Color = cfg.Color })
		local stats = ctx.GetStats(player)
		local dmg = cfg.Damage + stats.AD * cfg.AdRatio
		for _, t in ctx.FindRadius(character, to, cfg.Radius) do
			local tr = getRoot(t)
			local dir = aim
			if tr then
				local d = tr.Position - to
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude > 0.1 then
					dir = f.Unit
				end
			end
			ctx.Deal(player, character, t, dmg, dir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, nil, false, { Color = cfg.Color })
		end
	end)
end

----------------------------------------------------------------
-- F: MÀN ĐÊM TUYỆT ĐỐI (đại chiêu signature)
----------------------------------------------------------------
local function handleF(player, character)
	if not gate(player, character, "F") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = PhantomConfig.Skills.F
	local startCF = root.CFrame
	local origin = startCF.Position

	local pool = ctx.FindRadius(character, origin, cfg.Radius)
	if #pool == 0 then
		ManaService.Add(player, math.floor(ctx.GetManaCost(character, "F") * cfg.MissRefund))
		ctx.SetCooldown(player, "F", cfg.MissCooldown)
		toast(player, "Không có kẻ địch trong màn đêm! Đã hoàn lại năng lượng.", true)
		return
	end

	local total = cfg.FirstDelay + cfg.Strikes * cfg.Interval + 0.7
	local now = os.clock()
	ctx.SetCooldown(player, "F", cfg.Cooldown)
	character:SetAttribute("PhBusy", true)
	character:SetAttribute("IsInvulnerable", true)
	character:SetAttribute("ActionLockUntil", now + total)
	character:SetAttribute("PhLastCombat", now)
	setStealth(character, true, total + cfg.StealthAfter)
	ctx.FireAll({ Type = "PhEclipse", Phase = "Start", Character = character, Radius = cfg.Radius, Duration = total, Position = origin, Color = cfg.Color })

	local stats = ctx.GetStats(player)
	local hits = {}

	task.spawn(function()
		task.wait(cfg.FirstDelay)
		for i = 1, cfg.Strikes do
			if not alive(character) then
				break
			end
			local r = getRoot(character)
			if not r then
				break
			end

			-- Chọn kẻ địch ít bị chém nhất trong màn đêm, ưu tiên gần hơn
			local best, bestKey
			for _, t in ctx.FindRadius(character, origin, cfg.Radius) do
				local tr = getRoot(t)
				if tr then
					local key = (hits[t] or 0) * 1000 + (tr.Position - r.Position).Magnitude
					if not bestKey or key < bestKey then
						best, bestKey = t, key
					end
				end
			end
			if not best then
				break
			end
			hits[best] = (hits[best] or 0) + 1

			local tr = getRoot(best)
			local isFinal = i == cfg.Strikes
			local angle = if isFinal or i % 3 == 1 then 0 elseif i % 3 == 2 then 80 else -80
			local pos = aroundPosition(best, cfg.Behind, angle)
			ctx.FireAll({ Type = "PhSkill", Kind = "Disappear", Character = character, Position = r.Position, Color = cfg.Color })
			blinkTo(character, pos, tr.Position)
			ctx.FireAll({ Type = "PhSkill", Kind = "Appear", Character = character, Position = pos, Color = cfg.Color })
			ctx.FireAll({ Type = "PhStrike", Character = character, Target = best, Position = pos, TargetPos = tr.Position, Heavy = isFinal, Index = i, Color = cfg.Color })

			local d = tr.Position - pos
			local flat = Vector3.new(d.X, 0, d.Z)
			local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
			if isFinal then
				ctx.Deal(player, character, best, cfg.FinalDamage + stats.AD * cfg.FinalAdRatio, dir, cfg.FinalKnock, cfg.FinalKnockUp, cfg.FinalStun, true, "Launch", false, { Color = cfg.Color })
			else
				ctx.Deal(player, character, best, cfg.Damage + stats.AD * cfg.AdRatio, dir, 8, 4, 0.25, false, nil, false, { Color = cfg.Color })
			end
			task.wait(cfg.Interval)
		end

		-- Quay về chỗ cũ trong bóng tối
		task.wait(0.3)
		local r = getRoot(character)
		if r and alive(character) then
			ctx.FireAll({ Type = "PhSkill", Kind = "Disappear", Character = character, Position = r.Position, Color = cfg.Color })
			r.CFrame = startCF
			r.AssemblyLinearVelocity = Vector3.zero
			ctx.FireAll({ Type = "PhSkill", Kind = "Appear", Character = character, Position = origin, Color = cfg.Color })
		end

		if character.Parent then
			character:SetAttribute("PhBusy", false)
			character:SetAttribute("IsInvulnerable", false)
			character:SetAttribute("ActionLockUntil", os.clock() + 0.15)
			setStealth(character, true, cfg.StealthAfter)
		end
		ctx.FireAll({ Type = "PhEclipse", Phase = "End", Character = character })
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
			handleQ(player, character)
		elseif key == "E" then
			handleE(player, character, payload.AimDir)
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

	-- Nội tại + hết hạn ẩn thân: quét mỗi 0.2s
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		local step = acc
		acc = 0
		local cfg = PhantomConfig.Stealth
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if char and char:GetAttribute("ClassId") == PhantomConfig.ClassId and alive(char) then
				watchDamage(player, char)
				local now = os.clock()
				if char:GetAttribute("Stealth") == true then
					local untilT = char:GetAttribute("StealthUntil") or 0
					if untilT > 0 and now >= untilT then
						breakStealth(player, char)
					end
				else
					local root = getRoot(char)
					local still = false
					if root then
						local v = root.AssemblyLinearVelocity
						still = Vector3.new(v.X, 0, v.Z).Magnitude < cfg.IdleSpeed
					end
					if still and char:GetAttribute("PhBusy") ~= true and now - (char:GetAttribute("PhLastCombat") or 0) > cfg.PassiveCombatDelay then
						idleTimers[char] = (idleTimers[char] or 0) + step
						if idleTimers[char] >= cfg.IdleTime then
							idleTimers[char] = nil
							setStealth(char, true, nil)
						end
					else
						idleTimers[char] = nil
					end
				end
			end
		end
	end)
end

return PhantomService
