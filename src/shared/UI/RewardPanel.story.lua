local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))
local RewardPanel = require(script.Parent:WaitForChild("RewardPanel"))

local e = React.createElement

local nyiRoroKidul = SkinConfig.BoatSkins.NyiRoroKidul

local CYCLE = {
	{ Day = 1, Coins = 50, XP = 10, Icon = "🪙" },
	{ Day = 2, Coins = 70, XP = 15, Icon = "🪙" },
	{ Day = 3, Coins = 90, XP = 20, Icon = "🪙" },
	{ Day = 4, Coins = 120, XP = 25, Icon = "🪙" },
	{ Day = 5, Coins = 150, XP = 30, Icon = "🪙" },
	{ Day = 6, Coins = 180, XP = 40, Icon = "🪙" },
	{
		Day = 7,
		Coins = 0,
		XP = 80,
		Icon = "🚤",
		BoatSkinId = nyiRoroKidul and nyiRoroKidul.Id,
		BoatSkinName = nyiRoroKidul and nyiRoroKidul.DisplayName,
		BoatSkinIcon = nyiRoroKidul and nyiRoroKidul.Icon,
	},
}

local function RewardPanelStory()
	local message, setMessage = React.useState("")
	local streak, setStreak = React.useState(2)
	local claimedToday, setClaimedToday = React.useState(false)

	local nextStreakDay = claimedToday and streak or (streak + 1)

	local rewardState = {
		Streak = streak,
		ClaimedToday = claimedToday,
		NextStreakDay = nextStreakDay,
		Cycle = CYCLE,
	}

	return e(RewardPanel, {
		Visible = true,
		RewardState = rewardState,
		Message = message,

		OnClose = function()
			setMessage("(story preview) Back ditekan - panel tidak benar-benar ditutup di sini.")
		end,

		OnClaimDailyReward = function()
			if claimedToday then
				setMessage("Reward harian sudah diklaim hari ini.")
				return
			end

			local index = ((nextStreakDay - 1) % #CYCLE) + 1
			local reward = CYCLE[index]

			setStreak(nextStreakDay)
			setClaimedToday(true)

			if reward.BoatSkinName then
				setMessage(("Reward hari ke-%d diklaim! Kamu mendapatkan kapal %s!"):format(reward.Day, reward.BoatSkinName))
			else
				setMessage(("Reward hari ke-%d diklaim!"):format(reward.Day))
			end
		end,
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(RewardPanelStory))

	return function()
		root:unmount()
	end
end
