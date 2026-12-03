--!nonstrict
-- ManaService: quản lý năng lượng (tiêu khi dùng chiêu, tự hồi dần). Mana được replicate qua attribute "Mana"/"MaxMana" của nhân vật.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ManaConfig = require(ReplicatedStorage.Shared.Config.ManaConfig)
local OmniConfig = require(ReplicatedStorage.Shared.Config.OmniConfig)
local GunslingerConfig = require(ReplicatedStorage.Shared.Config.GunslingerConfig)
local PhantomConfig = require(ReplicatedStorage.Shared.Config.PhantomConfig)
local ChronoConfig = require(ReplicatedStorage.Shared.Config.ChronoConfig)

local ManaService = {}

local states = {} -- [Player] = { Cur, LastSpend }
local acc = 0

local function getState(player)
	local st = states[player]
	if not st then
		st = { Cur = ManaConfig.MaxMana, LastSpend = 0 }
		states[player] = st
	end
	return st
end

local function publish(player, st)
	local char = player.Character
	if char then
		char:SetAttribute("MaxMana", ManaConfig.MaxMana)
		char:SetAttribute("Mana", math.floor(st.Cur * 10) / 10)
	end
end

function ManaService.Reset(player)
	local st = getState(player)
	st.Cur = ManaConfig.MaxMana
	st.LastSpend = 0
	publish(player, st)
end

function ManaService.Get(player)
	return getState(player).Cur
end

function ManaService.GetCost(character, key)
	local classId = character:GetAttribute("ClassId")
	if classId == "Omni" then
		local alienId = character:GetAttribute("AlienId")
		local alien = if alienId then OmniConfig.ById[alienId] else nil
		return ManaConfig.GetCost("Omni", key, if alien then alien.Skills[key] else nil)
	end
	if classId == "Gunslinger" then
		return ManaConfig.GetCost("Gunslinger", key, GunslingerConfig.Skills[key])
	end
	if classId == "Phantom" then
		return ManaConfig.GetCost("Phantom", key, PhantomConfig.Skills[key])
	end
	if classId == "Chrono" then
		return ManaConfig.GetCost("Chrono", key, ChronoConfig.Skills[key])
	end
	return ManaConfig.GetCost("Brawler", key, nil)
end

-- Tiêu mana; trả về false nếu không đủ
function ManaService.Spend(player, cost)
	if cost <= 0 then
		return true
	end
	local st = getState(player)
	if st.Cur + 0.001 < cost then
		return false
	end
	st.Cur = math.max(0, st.Cur - cost)
	st.LastSpend = os.clock()
	publish(player, st)
	return true
end

function ManaService.Add(player, amount)
	local st = getState(player)
	st.Cur = math.clamp(st.Cur + amount, 0, ManaConfig.MaxMana)
	publish(player, st)
end

function ManaService.Init(getStats)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if char and char.Parent then
				local st = getState(player)
				if st.Cur < ManaConfig.MaxMana and now - st.LastSpend >= ManaConfig.RegenDelay then
					local haste = 0
					if getStats then
						local ok, stats = pcall(getStats, player)
						if ok and stats then
							haste = stats.AbilityHaste or 0
						end
					end
					st.Cur = math.min(ManaConfig.MaxMana, st.Cur + (ManaConfig.RegenPerSecond + haste * ManaConfig.RegenPerHaste) * step)
					publish(player, st)
				elseif char:GetAttribute("MaxMana") == nil then
					publish(player, st)
				end
			end
		end
	end)
end

return ManaService
