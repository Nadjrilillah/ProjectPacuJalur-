local RaceRewardConfig = {}

RaceRewardConfig.QTEPoints = {
	Perfect = 25,
	Great = 10,
	Miss = 0,
}

RaceRewardConfig.RankRewards = {
	[1] = { EXP = 150, Coins = 150 },
	[2] = { EXP = 100, Coins = 100 },
	[3] = { EXP = 70, Coins = 70 },
	[4] = { EXP = 40, Coins = 40 },
	[5] = { EXP = 20, Coins = 20 },
}

RaceRewardConfig.DefaultReward = { EXP = 10, Coins = 5 }

RaceRewardConfig.GradeThresholds = {
	{ Grade = "S", MinAccuracy = 0.9 },
	{ Grade = "A", MinAccuracy = 0.75 },
	{ Grade = "B", MinAccuracy = 0.5 },
	{ Grade = "C", MinAccuracy = 0.25 },
}

RaceRewardConfig.DefaultGrade = "D"

function RaceRewardConfig.GetRankReward(rank)
	return RaceRewardConfig.RankRewards[rank] or RaceRewardConfig.DefaultReward
end

function RaceRewardConfig.GetGrade(accuracy)
	accuracy = accuracy or 0

	for _, tier in ipairs(RaceRewardConfig.GradeThresholds) do
		if accuracy >= tier.MinAccuracy then
			return tier.Grade
		end
	end

	return RaceRewardConfig.DefaultGrade
end

return RaceRewardConfig
