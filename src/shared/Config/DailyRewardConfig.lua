
local DailyRewardConfig = {}

DailyRewardConfig.Cycle = {
	{ Day = 1, Coins = 50, XP = 10, Icon = "🪙" },
	{ Day = 2, Coins = 70, XP = 15, Icon = "🪙" },
	{ Day = 3, Coins = 90, XP = 20, Icon = "🪙" },
	{ Day = 4, Coins = 120, XP = 25, Icon = "🪙" },
	{ Day = 5, Coins = 150, XP = 30, Icon = "🪙" },
	{ Day = 6, Coins = 180, XP = 40, Icon = "🪙" },
	{ Day = 7, Coins = 0, XP = 80, Icon = "🚤", BoatSkinId = "NyiRoroKidul" },
}

function DailyRewardConfig.GetTodayKey()
	return os.date("!%Y-%m-%d")
end

local function dateKeyToTimestamp(dateKey)
	local y, m, d = dateKey:match("(%d+)-(%d+)-(%d+)")

	if not y then
		return nil
	end

	return os.time({
		year = tonumber(y),
		month = tonumber(m),
		day = tonumber(d),
		hour = 12,
	})
end

function DailyRewardConfig.DaysBetween(dateKeyA, dateKeyB)
	local a = dateKeyToTimestamp(dateKeyA)
	local b = dateKeyToTimestamp(dateKeyB)

	if not a or not b then
		return 0
	end

	return math.floor((b - a) / 86400 + 0.5)
end

function DailyRewardConfig.GetRewardForStreak(streakDay)
	local index = ((math.max(streakDay, 1) - 1) % #DailyRewardConfig.Cycle) + 1
	return DailyRewardConfig.Cycle[index]
end

return DailyRewardConfig
