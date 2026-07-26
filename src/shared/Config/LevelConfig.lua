local LevelConfig = {}

LevelConfig.Levels = {
	{ Level = 1, MinXP = 0, Name = "Pendayung Pemula" },
	{ Level = 2, MinXP = 150, Name = "Pendayung Terampil" },
	{ Level = 3, MinXP = 400, Name = "Juru Mudi Tangguh" },
	{ Level = 4, MinXP = 800, Name = "Juara Kampung" },
	{ Level = 5, MinXP = 1500, Name = "Legenda Pacu Jalur" },
}

LevelConfig.MaxLevel = #LevelConfig.Levels
LevelConfig.MinLevel = 1

function LevelConfig.GetLevelData(level)
	level = math.clamp(tonumber(level) or LevelConfig.MinLevel, LevelConfig.MinLevel, LevelConfig.MaxLevel)
	return LevelConfig.Levels[level]
end

function LevelConfig.GetLevelName(level)
	local data = LevelConfig.GetLevelData(level)
	return data and data.Name or LevelConfig.Levels[1].Name
end

function LevelConfig.GetLevelForXP(xp)
	xp = tonumber(xp) or 0

	local resolvedLevel = LevelConfig.Levels[1]

	for _, levelData in ipairs(LevelConfig.Levels) do
		if xp >= levelData.MinXP then
			resolvedLevel = levelData
		else
			break
		end
	end

	local nextLevelData = LevelConfig.Levels[resolvedLevel.Level + 1]

	return {
		Level = resolvedLevel.Level,
		LevelName = resolvedLevel.Name,
		CurrentMinXP = resolvedLevel.MinXP,
		NextLevelMinXP = nextLevelData and nextLevelData.MinXP or nil,
		XPIntoLevel = xp - resolvedLevel.MinXP,
		XPForNextLevel = nextLevelData and (nextLevelData.MinXP - resolvedLevel.MinXP) or nil,
		IsMaxLevel = nextLevelData == nil,
	}
end

return LevelConfig
