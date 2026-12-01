--!strict

export type GameConfigType = {
	GameName: string,
	Version: string,
	DebugMode: boolean,
}

local GameConfig: GameConfigType = {
	GameName = "Anime Action RPG",
	Version = "0.2.0",
	DebugMode = true,
}

-- Khóa table ở chế độ chỉ đọc để ngăn chặn việc vô tình sửa đổi cấu hình khi game đang chạy
table.freeze(GameConfig)

return GameConfig	