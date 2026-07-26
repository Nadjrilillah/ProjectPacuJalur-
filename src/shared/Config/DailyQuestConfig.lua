
local DailyQuestConfig = {}

DailyQuestConfig.QuestsPerDay = 3

DailyQuestConfig.Pool = {
	{
		Id = "PlayRace1",
		Type = "PlayRace",
		Target = 1,
		Icon = "🚤",
		Title = "Ikut 1x Balapan",
		Description = "Selesaikan 1 kali balapan hari ini.",
		RewardCoins = 50,
		RewardXP = 20,
	},
	{
		Id = "PlayRace3",
		Type = "PlayRace",
		Target = 3,
		Icon = "🚤",
		Title = "Ikut 3x Balapan",
		Description = "Selesaikan 3 kali balapan hari ini.",
		RewardCoins = 120,
		RewardXP = 50,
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
	},
	{
		Id = "EarnCoins200",
		Type = "EarnCoins",
		Target = 200,
		Icon = "🪙",
		Title = "Kumpulkan 200 Coin",
		Description = "Dapatkan total 200 coin hari ini.",
		RewardCoins = 80,
		RewardXP = 30,
	},
	{
		Id = "EarnCoins500",
		Type = "EarnCoins",
		Target = 500,
		Icon = "🪙",
		Title = "Kumpulkan 500 Coin",
		Description = "Dapatkan total 500 coin hari ini.",
		RewardCoins = 150,
		RewardXP = 55,
	},
	{
		Id = "BuySkin1",
		Type = "BuySkin",
		Target = 1,
		Icon = "🎨",
		Title = "Beli 1 Skin",
		Description = "Beli 1 skin kapal atau karakter di Store.",
		RewardCoins = 60,
		RewardXP = 25,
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
	},
}

function DailyQuestConfig.GetTodayKey()
	return os.date("!%Y-%m-%d")
end

function DailyQuestConfig.GetQuestById(questId)
	for _, quest in ipairs(DailyQuestConfig.Pool) do
		if quest.Id == questId then
			return quest
		end
	end

	return nil
end

function DailyQuestConfig.PickQuestsForPlayer(dateKey, userId)
	local poolSize = #DailyQuestConfig.Pool
	local count = math.min(DailyQuestConfig.QuestsPerDay, poolSize)

	local seed = 0
	for index = 1, #dateKey do
		seed = (seed * 31 + string.byte(dateKey, index)) % 1000000007
	end
	seed = (seed * 31 + (tonumber(userId) or 0)) % 1000000007

	local rng = Random.new(seed)
	local indices = {}

	for i = 1, poolSize do
		indices[i] = i
	end

	for i = 1, count do
		local j = rng:NextInteger(i, poolSize)
		indices[i], indices[j] = indices[j], indices[i]
	end

	local selected = {}
	for i = 1, count do
		table.insert(selected, DailyQuestConfig.Pool[indices[i]].Id)
	end

	return selected
end

return DailyQuestConfig
