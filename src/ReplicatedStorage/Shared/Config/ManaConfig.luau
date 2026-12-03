--!nonstrict
-- ManaConfig: năng lượng (mana) dùng chung cho mọi nhân vật

local ManaConfig = {
	MaxMana = 100,
	RegenPerSecond = 6, -- hồi cơ bản mỗi giây
	RegenPerHaste = 0.05, -- cộng thêm theo Hồi Chiêu
	RegenDelay = 0.8, -- sau khi tiêu mana, chờ bao lâu mới hồi

	-- Chi phí mặc định
	Brawler = { Q = 25, E = 30, R = 40, F = 60 },
	Omni = { Q = 20, E = 30, R = 40, F = 65 },
	Gunslinger = { Q = 25, E = 25, R = 35, F = 80 },
	Phantom = { Q = 20, E = 25, R = 30, F = 75 },
	Chrono = { Q = 25, E = 25, R = 35, F = 90 },
}

function ManaConfig.GetCost(classId, key, skillDef)
	if skillDef and skillDef.Mana then
		return skillDef.Mana
	end
	local tbl = if classId == "Omni" then ManaConfig.Omni elseif classId == "Gunslinger" then ManaConfig.Gunslinger elseif classId == "Phantom" then ManaConfig.Phantom elseif classId == "Chrono" then ManaConfig.Chrono else ManaConfig.Brawler
	return tbl[key] or 0
end

return ManaConfig
