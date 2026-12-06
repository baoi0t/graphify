--!nonstrict
-- GunslingerService: Tay Súng Cao Bồi – súng lục hitscan, Dấu Tử Thần và đại chiêu Phán Quyết Giờ Ngọ
-- F: bấm F vào chế độ NGẮM -> người chơi tự đưa tâm ngắm lên từng mục tiêu để KHÓA -> bấm F / chuột trái để XẢ ĐẠN

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local CombatUtils = require(ReplicatedStorage.Shared.Modules.CombatUtils)
local ShopService = require(ServerScriptService.Server.Services.ShopService)
local ManaService = require(ServerScriptService.Server.Services.ManaService)

local GunslingerService = {}

local ctx = nil
local dynamiteCounter = 0
local COLOR = GunslingerConfig.Color

-- Trạng thái chế độ ngắm F theo từng nhân vật: [character] = state
local judgeStates = {}
local fireJudge
local cancelJudge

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

local function shotOrigin(root, hand)
	local base = root.Position + Vector3.new(0, 0.7, 0)
	if hand == "R" then
		return base + root.CFrame.RightVector * 1.0
	elseif hand == "L" then
		return base - root.CFrame.RightVector * 1.0
	end
	return base
end

-- Bắn một tia: trả về (mục tiêu trúng nếu có, điểm chạm)
local function castShot(character, origin, dir, range, radius)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { character }
	local vfx = Workspace:FindFirstChild("CombatVFX")
	if vfx then
		table.insert(exclude, vfx)
	end
	params.FilterDescendantsInstances = exclude
	local res = Workspace:Spherecast(origin, radius, dir * range, params)
	if res then
		local model = res.Instance:FindFirstAncestorOfClass("Model")
		if model and model ~= character and alive(model) then
			return model, res.Position
		end
		return nil, res.Position
	end
	return nil, origin + dir * range
end

----------------------------------------------------------------
-- Dấu Tử Thần
----------------------------------------------------------------
local function getMarks(target)
	if os.clock() < (target:GetAttribute("GsMarkUntil") or 0) then
		return target:GetAttribute("GsMarks") or 0
	end
	return 0
end

local function addMark(target)
	local M = GunslingerConfig.Marks
	local n = math.min(M.Max, getMarks(target) + 1)
	target:SetAttribute("GsMarks", n)
	target:SetAttribute("GsMarkUntil", os.clock() + M.Duration)
	ctx.FireAll({ Type = "GsMark", Target = target, Stacks = n, Duration = M.Duration })
	return n
end

local function clearMarks(target)
	target:SetAttribute("GsMarks", 0)
	target:SetAttribute("GsMarkUntil", 0)
	ctx.FireAll({ Type = "GsMark", Target = target, Stacks = 0 })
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
-- Đòn đánh thường: súng lục 6 viên
----------------------------------------------------------------
local function handleM1(player, character, aimDir, payload)
	-- Đang ở chế độ ngắm F: chuột trái = xả đạn vào các mục tiêu đã khóa
	local jst = judgeStates[character]
	if jst then
		if #jst.Locked > 0 then
			fireJudge(jst)
		end
		return
	end

	if not ctx.CanAct(character) or ctx.IsOnCooldown(player, "M1") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end

	local now = os.clock()
	-- Đạn: server là nguồn sự thật (attr GsAmmoR / GsAmmoL), client chỉ hiển thị
	local A = GunslingerConfig.Ammo
	if character:GetAttribute("GsAmmoR") == nil then
		character:SetAttribute("GsAmmoR", A.PerGun)
		character:SetAttribute("GsAmmoL", A.PerGun)
		character:SetAttribute("GsNextHand", "R")
	end
	if now < (character:GetAttribute("GsReloadUntil") or 0) then
		return
	end
	local hand = character:GetAttribute("GsNextHand") or "R"
	if (character:GetAttribute("GsAmmo" .. hand) or 0) <= 0 then
		hand = if hand == "R" then "L" else "R"
	end
	local ammoBefore = character:GetAttribute("GsAmmo" .. hand) or 0
	if ammoBefore <= 0 then
		return
	end
	local step = A.PerGun - ammoBefore + 1
	local sixth = ammoBefore == 1 -- viên cuối của khẩu súng đó = phát mạnh
	local cfg = GunslingerConfig.Shot
	local six = GunslingerConfig.SixthShot
	local cd = if sixth then six.Cooldown else cfg.Cooldown

	character:SetAttribute("ComboStep", step)
	character:SetAttribute("LastAttackTime", now)
	character:SetAttribute("ActionLockUntil", now + cd * 0.55)
	ctx.SetCooldown(player, "M1", cd)

	-- Trừ đạn, đổi tay; hết cả hai khẩu thì tự nạp
	character:SetAttribute("GsAmmo" .. hand, ammoBefore - 1)
	character:SetAttribute("GsNextHand", if hand == "R" then "L" else "R")
	if ammoBefore - 1 <= 0 and (character:GetAttribute("GsAmmo" .. (if hand == "R" then "L" else "R")) or 0) <= 0 then
		local reloadAt = now + cd + A.ReloadTime
		character:SetAttribute("GsReloadUntil", reloadAt)
		character:SetAttribute("ActionLockUntil", reloadAt)
		ctx.FireAll({ Type = "GsReload", Character = character, Delay = cd, Duration = A.ReloadTime })
		task.delay(cd + A.ReloadTime, function()
			if character.Parent then
				character:SetAttribute("GsAmmoR", A.PerGun)
				character:SetAttribute("GsAmmoL", A.PerGun)
				character:SetAttribute("GsNextHand", "R")
			end
		end)
	end

	local flatAim = getAim(root, aimDir)
	local aim = flatAim -- hướng bắn thật = hướng KHẨU SÚNG (3D) do client gửi; mặc định = hướng ngang
	local side = if hand == "R" then 1 else -1
	local origin = shotOrigin(root) + root.CFrame.RightVector * side * 1.0
	local fromMuzzle = false
	local gunDir = if payload then payload.GunDir else nil
	local muzzle = if payload then payload.Muzzle else nil
	-- Client hiện chỉ gửi nòng tay PHẢI: với tay trái chỉ nhận khi payload.Hand == "L"
	if hand == "L" and (not payload or payload.Hand ~= "L") then
		gunDir = nil
	end
	if typeof(gunDir) == "Vector3" and typeof(muzzle) == "Vector3" and gunDir.Magnitude > 0.5 and gunDir.Magnitude < 1.5 then
		local d = gunDir.Unit
		-- Chống gian lận: nòng phải gần thân, hướng súng không được quay ngược khỏi hướng nhìn
		if (muzzle - root.Position).Magnitude <= 8 and d:Dot(flatAim) > -0.1 then
			aim, origin, fromMuzzle = d, muzzle, true
		end
	end
	local target, hitPos = castShot(character, if fromMuzzle then origin else origin + aim * 1.5, aim, cfg.Range, cfg.Radius)
	local knockDir = flatAim
	local flatShot = Vector3.new(aim.X, 0, aim.Z)
	if flatShot.Magnitude > 0.05 then
		knockDir = flatShot.Unit
	end
	-- Cho client khác biết hướng cánh tay súng
	character:SetAttribute("GsAimDir", aim)

	ctx.FireAll({
		Type = "GsShot", Character = character, Origin = origin, Dir = aim, HitPos = hitPos, FromMuzzle = fromMuzzle,
		Hit = target ~= nil, Step = step, Sixth = sixth, Color = COLOR, Hand = hand,
	})

	if target then
		local stats = ctx.GetStats(player)
		local dmg = (cfg.Damage + stats.AD * cfg.AdRatio) * (if sixth then six.DamageMult else 1)
		ctx.Deal(
			player, character, target, dmg, knockDir, if sixth then six.Knock else cfg.KnockbackForce, if sixth then six.KnockUp else 0,
			if sixth then six.Hitstun else cfg.Hitstun, sixth, nil, true, { Color = COLOR }
		)
		addMark(target)
	end
end

----------------------------------------------------------------
-- Q: Bắn Nhanh Liên Hoàn (6 phát quét hình quạt)
----------------------------------------------------------------
local function handleQ(player, character, aimDir)
	if not gate(player, character, "Q") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = GunslingerConfig.Skills.Q
	local aim = getAim(root, aimDir)
	local total = cfg.Shots * cfg.Interval
	ctx.SetCooldown(player, "Q", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", os.clock() + total + 0.1)
	ctx.FireAll({ Type = "GsSkill", Kind = "Fan", Character = character, Duration = total, Color = cfg.Color })

	for i = 1, cfg.Shots do
		task.delay((i - 1) * cfg.Interval, function()
			if not alive(character) then
				return
			end
			local r = getRoot(character)
			if not r then
				return
			end
			local frac = if cfg.Shots > 1 then (i - 1) / (cfg.Shots - 1) else 0.5
			local dir = rotateY(aim, math.rad(-cfg.Spread + frac * 2 * cfg.Spread))
			local hand = if i % 2 == 1 then "R" else "L" -- Q: luân phiên 2 súng
			local origin = shotOrigin(r, hand)
			local target, hitPos = castShot(character, origin + dir * 1.5, dir, cfg.Range, cfg.Radius)
			local isLast = i == cfg.Shots
			ctx.FireAll({
				Type = "GsShot", Character = character, Origin = origin, Dir = dir, HitPos = hitPos,
				Hit = target ~= nil, Step = i, NoAnim = true, Heavy = isLast, Color = cfg.Color, Hand = hand,
			})
			if target then
				local stats = ctx.GetStats(player)
				ctx.Deal(
					player, character, target, cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * (cfg.ApRatio or 0), dir,
					if isLast then cfg.KnockLast else 4, if isLast then 10 else 0, if isLast then 0.25 else 0.12,
					isLast, nil, false, { Color = cfg.Color }
				)
				addMark(target)
			end
		end)
	end
end

----------------------------------------------------------------
-- E: Lộn Ngược Bắn Trả (lùi lại + bất tử ngắn + bắn trả)
----------------------------------------------------------------
local function handleE(player, character, aimDir)
	if not gate(player, character, "E") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = GunslingerConfig.Skills.E
	local aim = getAim(root, aimDir)
	ctx.SetCooldown(player, "E", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", os.clock() + 0.5)

	ctx.ApplyImpulse(root, -aim * cfg.BackSpeed + Vector3.new(0, 10, 0), cfg.Duration)
	character:SetAttribute("IsInvulnerable", true)
	task.delay(cfg.IFrame, function()
		if character.Parent then
			character:SetAttribute("IsInvulnerable", false)
		end
	end)
	ctx.FireAll({ Type = "GsSkill", Kind = "Roll", Character = character, Direction = -aim, Origin = root.Position, Color = cfg.Color })

	task.delay(cfg.ShotDelay, function()
		if not alive(character) then
			return
		end
		local r = getRoot(character)
		if not r then
			return
		end
		-- E: bắn CẢ 2 súng cùng lúc (2 viên, mỗi viên 0.6 sát thương)
		local stats = ctx.GetStats(player)
		for _, hand in { "R", "L" } do
			local origin = shotOrigin(r, hand)
			local target, hitPos = castShot(character, origin + aim * 1.5, aim, cfg.Range, cfg.Radius)
			ctx.FireAll({
				Type = "GsShot", Character = character, Origin = origin, Dir = aim, HitPos = hitPos,
				Hit = target ~= nil, Step = 0, NoAnim = true, Heavy = true, Color = cfg.Color, Hand = hand,
			})
			if target then
				ctx.Deal(
					player, character, target, (cfg.Damage + stats.AD * cfg.AdRatio) * 0.6, aim,
					cfg.Knock, cfg.KnockUp, cfg.Stun, true, nil, false, { Color = cfg.Color }
				)
				addMark(target)
			end
		end
	end)
end

----------------------------------------------------------------
-- R: Thuốc Nổ Dynamite
----------------------------------------------------------------
local function handleR(player, character, aimDir)
	if not gate(player, character, "R") then
		return
	end
	local root = getRoot(character)
	if not root then
		return
	end
	local cfg = GunslingerConfig.Skills.R
	local aim = getAim(root, aimDir)
	ctx.SetCooldown(player, "R", cfg.Cooldown)
	character:SetAttribute("ActionLockUntil", os.clock() + 0.45)

	local flatTarget = root.Position + aim * cfg.Distance
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local down = Workspace:Raycast(flatTarget + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	local landing = if down then down.Position else Vector3.new(flatTarget.X, root.Position.Y - 3, flatTarget.Z)

	dynamiteCounter += 1
	ctx.FireAll({ Type = "GsSkill", Kind = "Throw", Character = character, Color = cfg.Color })
	ctx.FireAll({
		Type = "GsDynamite", Id = dynamiteCounter, From = root.Position + Vector3.new(0, 1, 0) + aim * 1.5,
		To = landing + Vector3.new(0, 0.6, 0), Fuse = cfg.Fuse, Radius = cfg.Radius, Color = cfg.Color,
	})

	task.delay(cfg.Fuse, function()
		ctx.FireAll({ Type = "GsExplosion", Position = landing + Vector3.new(0, 1, 0), Radius = cfg.Radius, Color = cfg.Color })
		local stats = ctx.GetStats(player)
		local dmg = cfg.Damage + stats.AD * cfg.AdRatio + stats.AP * (cfg.ApRatio or 0)
		for _, t in ctx.FindRadius(character, landing, cfg.Radius) do
			local tr = getRoot(t)
			local dir = aim
			if tr then
				local d = tr.Position - landing
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude > 0.1 then
					dir = f.Unit
				end
			end
			ctx.Deal(player, character, t, dmg, dir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, nil, false, { Color = cfg.Color })
			addMark(t)
		end
	end)
end

----------------------------------------------------------------
-- F: PHÁN QUYẾT GIỜ NGỌO (đại chiêu signature) – ngắm khóa thủ công
----------------------------------------------------------------

-- Kết thúc chế độ F (xong xả đạn hoặc bị hủy): khôi phục tốc độ, gỡ giảm sát thương
local function judgeCleanup(st)
	if st.Ended then
		return
	end
	st.Ended = true
	local character, player = st.Character, st.Player
	if judgeStates[character] == st then
		judgeStates[character] = nil
	end
	if character.Parent then
		character:SetAttribute("GsJudgeMode", false)
		character:SetAttribute("DamageReductionUntil", 0)
		character:SetAttribute("ActionLockUntil", os.clock() + 0.15)
		if player.Parent then
			ShopService.ApplyStatsToCharacter(player, character)
		end
	end
	ctx.FireAll({ Type = "GsJudgement", Phase = "End", Character = character })
end

function cancelJudge(st, text)
	if st.Ended or st.Fired then
		return
	end
	local cfg = GunslingerConfig.Skills.F
	ManaService.Add(st.Player, math.floor(ctx.GetManaCost(st.Character, "F") * cfg.MissRefund))
	ctx.SetCooldown(st.Player, "F", cfg.MissCooldown)
	toast(st.Player, text, true)
	judgeCleanup(st)
end

-- Quét xem mục tiêu nào đang nằm dưới tâm ngắm; đủ LockTime giây thì KHÓA
local function updateLocks(st, dt)
	local cfg = GunslingerConfig.Skills.F
	local character = st.Character
	local r = getRoot(character)
	if not r then
		return
	end
	for _, t in ctx.FindRadius(character, r.Position, cfg.Range) do
		local tr = getRoot(t)
		if tr and not st.LockedSet[t] then
			local d = tr.Position - r.Position
			local flat = Vector3.new(d.X, 0, d.Z)
			local dist = flat.Magnitude
			local onTarget = false
			if dist > 2 then
				local ang = math.acos(math.clamp(flat.Unit:Dot(st.Aim), -1, 1))
				local tol = math.max(math.rad(cfg.LockAngle), math.atan(cfg.LockRadius / dist))
				onTarget = ang <= tol
			end
			local prog = st.Progress[t] or 0
			if onTarget then
				prog += dt
			else
				prog = math.max(0, prog - dt * 2)
			end
			st.Progress[t] = prog
			if prog >= cfg.LockTime and #st.Locked < cfg.MaxTargets then
				table.insert(st.Locked, t)
				st.LockedSet[t] = true
				ctx.FireAll({ Type = "GsJudgement", Phase = "Locked", Character = character, Target = t, Count = #st.Locked, Max = cfg.MaxTargets })
			end
		end
	end
end

-- Xả đạn: 6 phát liên thanh rồi Viên Đạn Định Mệnh vào từng mục tiêu đã khóa
function fireJudge(st)
	if st.Fired or st.Ended then
		return
	end
	local player, character = st.Player, st.Character
	local cfg = GunslingerConfig.Skills.F

	local targets = {}
	for _, t in st.Locked do
		if alive(t) then
			table.insert(targets, t)
		end
	end
	if #targets == 0 then
		cancelJudge(st, "Mục tiêu đã biến mất!")
		return
	end

	st.Fired = true
	local rapidTime = cfg.Rapid.Shots * cfg.Rapid.Interval
	local total = cfg.FireDelay + #targets * cfg.TargetStagger + rapidTime + 0.9
	local now = os.clock()
	character:SetAttribute("GsJudgeMode", false)
	character:SetAttribute("ActionLockUntil", now + total)
	character:SetAttribute("DamageReductionUntil", now + total)
	ctx.SetCooldown(player, "F", cfg.Cooldown)
	ctx.FireAll({ Type = "GsJudgement", Phase = "Fire", Character = character, Targets = targets, Duration = total })

	local stats = ctx.GetStats(player)
	local remaining = #targets
	local function done()
		remaining -= 1
		if remaining <= 0 then
			judgeCleanup(st)
		end
	end

	for idx, t in targets do
		task.spawn(function()
			task.wait(cfg.FireDelay + (idx - 1) * cfg.TargetStagger)

			-- 6 phát đạn liên thanh
			for k = 1, cfg.Rapid.Shots do
				if not alive(character) or not alive(t) then
					break
				end
				local sr, tr = getRoot(character), getRoot(t)
				local hand = if (k + idx) % 2 == 1 then "R" else "L" -- F: luân phiên 2 súng
				local from = shotOrigin(sr, hand)
				local dir = (tr.Position - from).Unit
				ctx.FireAll({
					Type = "GsShot", Character = character, Origin = from, Dir = dir, HitPos = tr.Position + Vector3.new(0, 0.5, 0),
					Hit = true, Step = k, NoAnim = true, Color = cfg.Color, Hand = hand,
				})
				ctx.Deal(
					player, character, t, cfg.Rapid.Damage + stats.AD * cfg.Rapid.AdRatio, dir, 3, 0, 0.3, false, nil, false,
					{ Color = cfg.Color }
				)
				task.wait(cfg.Rapid.Interval)
			end

			-- VIÊN ĐẠN ĐỊNH MỆNH
			if alive(character) and alive(t) then
				local sr, tr = getRoot(character), getRoot(t)
				local tHum = CombatUtils.GetHumanoid(t)
				local marks = getMarks(t)
				local execute = tHum ~= nil and tHum.Health <= tHum.MaxHealth * cfg.ExecuteBelow
				local dmg = (cfg.Damage + stats.AD * cfg.AdRatio) * (1 + marks * cfg.MarkBonus + (if execute then cfg.ExecuteBonus else 0))
				local from = shotOrigin(sr)
				ctx.FireAll({
					Type = "GsJudgement", Phase = "Final", Character = character, Target = t, From = from, To = tr.Position,
					Marks = marks, Execute = execute, Damage = math.round(dmg), Color = cfg.Color,
				})
				task.wait(0.18)
				if alive(t) then
					local tr2 = getRoot(t) or tr
					local d = tr2.Position - sr.Position
					local flat = Vector3.new(d.X, 0, d.Z)
					local kdir = if flat.Magnitude > 0.1 then flat.Unit else st.Aim
					ctx.Deal(player, character, t, dmg, kdir, cfg.Knock, cfg.KnockUp, cfg.Stun, true, "Launch", false, { Color = cfg.Color })
					for _, other in ctx.FindRadius(character, tr2.Position, cfg.Splash.Radius) do
						if other ~= t then
							ctx.Deal(player, character, other, dmg * cfg.Splash.Ratio, kdir, 30, 24, 0.5, true, nil, false, { Color = cfg.Color })
						end
					end
					clearMarks(t)
				end
			end
			done()
		end)
	end
end

local function startJudge(player, character, aimDir)
	local root = getRoot(character)
	local hum = CombatUtils.GetHumanoid(character)
	if not root or not hum then
		return
	end
	local cfg = GunslingerConfig.Skills.F
	local now = os.clock()
	local st = {
		Player = player, Character = character, Aim = getAim(root, aimDir),
		Locked = {}, LockedSet = {}, Progress = {}, StartedAt = now, Fired = false, Ended = false,
	}
	judgeStates[character] = st

	-- Cooldown hiển thị ngay (sẽ đặt lại đầy đủ khi xả đạn hoặc rút ngắn nếu hủy)
	ctx.SetCooldown(player, "F", cfg.Cooldown)
	character:SetAttribute("GsJudgeMode", true)
	character:SetAttribute("ActionLockUntil", now + cfg.AimWindow + 0.5)
	character:SetAttribute("DamageReductionUntil", now + cfg.AimWindow + 0.5)
	character:SetAttribute("DamageReduction", cfg.WindupReduction)
	hum.WalkSpeed = cfg.AimWalkSpeed

	ctx.FireAll({
		Type = "GsJudgement", Phase = "Aim", Character = character, Duration = cfg.AimWindow,
		Range = cfg.Range, Aim = st.Aim, Max = cfg.MaxTargets, Color = cfg.Color,
	})

	task.spawn(function()
		local last = os.clock()
		while not st.Ended and not st.Fired do
			task.wait(0.1)
			local t = os.clock()
			local dt = t - last
			last = t
			if st.Ended or st.Fired then
				return
			end
			if not character.Parent or not alive(character) then
				judgeCleanup(st)
				return
			end
			if t - st.StartedAt >= cfg.AimWindow then
				if #st.Locked > 0 then
					fireJudge(st)
				else
					cancelJudge(st, "Hết giờ ngắm mà chưa khóa được mục tiêu nào! Đã hoàn lại năng lượng.")
				end
				return
			end
			updateLocks(st, dt)
		end
	end)
end

local function handleF(player, character, aimDir)
	-- Bấm F lần hai: xả đạn (hoặc hủy nếu chưa khóa ai)
	local st = judgeStates[character]
	if st then
		if #st.Locked > 0 then
			fireJudge(st)
		else
			cancelJudge(st, "Đã hủy chế độ ngắm. Đã hoàn lại năng lượng.")
		end
		return
	end
	if not gate(player, character, "F") then
		return
	end
	startJudge(player, character, aimDir)
end

----------------------------------------------------------------
-- Điều phối hành động từ client
----------------------------------------------------------------
function GunslingerService.HandleAction(player, character, payload)
	local action = payload.Action
	if action == "M1" then
		handleM1(player, character, payload.AimDir, payload)
	elseif action == "JudgeAim" then
		-- Client gửi hướng tâm ngắm liên tục khi đang ở chế độ ngắm F
		local st = judgeStates[character]
		if st and typeof(payload.AimDir) == "Vector3" then
			local f = Vector3.new(payload.AimDir.X, 0, payload.AimDir.Z)
			if f.Magnitude > 0.05 then
				st.Aim = f.Unit
			end
		end
	elseif action == "Skill" then
		local key = payload.SkillKey
		if key == "Q" then
			handleQ(player, character, payload.AimDir)
		elseif key == "E" then
			handleE(player, character, payload.AimDir)
		elseif key == "R" then
			handleR(player, character, payload.AimDir)
		elseif key == "F" then
			handleF(player, character, payload.AimDir)
		end
	end
end

function GunslingerService.ResetPlayer(_player)
end

function GunslingerService.Init(context)
	ctx = context
end

return GunslingerService
