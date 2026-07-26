local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local QuestPanel = require(script.Parent:WaitForChild("QuestPanel"))

local e = React.createElement

local TODAY_KEY = "2026-07-18"

local STARTING_QUESTS = {
	{
		Id = "PlayRace1",
		Type = "PlayRace",
		Target = 1,
		Icon = "🚤",
		Title = "Ikut 1x Balapan",
		Description = "Selesaikan 1 kali balapan hari ini.",
		RewardCoins = 50,
		RewardXP = 20,
		Progress = 1,
		Claimed = false,
	},
	{
		Id = "EquipSkin1",
		Type = "EquipSkin",
		Target = 1,
		Icon = "🔄",
		Title = "Ganti Tampilan",
		Description = "Pakai skin kapal atau karakter lain.",
		RewardCoins = 40,
		RewardXP = 15,
		Progress = 0,
		Claimed = false,
	},
	{
		Id = "WinRace1",
		Type = "WinRace",
		Target = 1,
		Icon = "🏆",
		Title = "Jadi Juara 1",
		Description = "Menangkan 1 kali balapan (rank #1).",
		RewardCoins = 150,
		RewardXP = 60,
		Progress = 0,
		Claimed = false,
	},
}

local function cloneQuests(source)
	local copy = {}

	for index, quest in ipairs(source) do
		copy[index] = table.clone(quest)
	end

	return copy
end

local function QuestPanelStory()
	local message, setMessage = React.useState("")
	local quests, setQuests = React.useState(function()
		return cloneQuests(STARTING_QUESTS)
	end)

	local questState = {
		Date = TODAY_KEY,
		Quests = quests,
	}

	return e(QuestPanel, {
		Visible = true,
		QuestState = questState,
		Message = message,

		OnClose = function()
			setMessage("(story preview) Back ditekan - panel tidak benar-benar ditutup di sini.")
		end,

		OnClaimQuest = function(questId)
			local claimedQuest = nil

			setQuests(function(previous)
				local next = cloneQuests(previous)

				for _, quest in ipairs(next) do
					if quest.Id == questId then
						if quest.Claimed then
							return previous
						end

						if (quest.Progress or 0) < (quest.Target or 1) then
							return previous
						end

						quest.Claimed = true
						claimedQuest = quest
					end
				end

				return next
			end)

			if claimedQuest then
				setMessage(("Reward %s berhasil diklaim!"):format(claimedQuest.Title))
			else
				setMessage("Quest ini belum selesai atau sudah diklaim.")
			end
		end,
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(QuestPanelStory))

	return function()
		root:unmount()
	end
end
