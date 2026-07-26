local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local RaceResult = require(script.Parent:WaitForChild("RaceResult"))

local e = React.createElement

local THUMB_TYPE = Enum.ThumbnailType.HeadShot
local THUMB_SIZE = Enum.ThumbnailSize.Size420x420

local LOCAL_USER_ID = (Players.LocalPlayer and Players.LocalPlayer.UserId) or 1
local LOCAL_NAME = (Players.LocalPlayer and Players.LocalPlayer.DisplayName) or "Kamu"

local RACERS = {
	{
		Id = "Bot_1",
		DisplayName = "Bot Kuantan",
		UserId = 156,
		Rank = 1,
		Time = 88,
		DidFinish = true,
	},
	{
		Id = "Player",
		DisplayName = LOCAL_NAME,
		UserId = LOCAL_USER_ID,
		IsPlayer = true,
		Rank = 2,
		Time = 95,
		DidFinish = true,
	},
	{
		Id = "Bot_2",
		DisplayName = "Bot Naga",
		UserId = 261,
		Rank = 3,
		Time = 110,
		DidFinish = true,
	},
}

local function initialThumbnails()
	local map = {}

	for _, racer in ipairs(RACERS) do
		map[racer.Id] = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(racer.UserId) .. "&w=420&h=420"
	end

	return map
end

local function buildPayload(thumbnails)
	local results = {}

	for index, racer in ipairs(RACERS) do
		results[index] = {
			Id = racer.Id,
			Rank = racer.Rank,
			Time = racer.Time,
			Progress = 1,
			DidFinish = racer.DidFinish,
			IsPlayer = racer.IsPlayer == true,
			DisplayName = racer.DisplayName,
			UserId = racer.UserId,
			CharacterIcon = thumbnails[racer.Id],
		}
	end

	return {
		reason = "AllFinished",
		results = results,

		performance = {
			Perfect = 6,
			Great = 3,
			Miss = 1,
			PerfectScore = 300,
			GreatScore = 90,
			MissScore = -10,
			TotalScore = 380,
			Grade = "A",
		},

		rewards = {
			EXP = 120,
			Coins = 80,
			Rank = 2,
		},
	}
end

local function RaceResultStory()
	local thumbnails, setThumbnails = React.useState(initialThumbnails)
	local showRecap, setShowRecap = React.useState(false)
	local message, setMessage = React.useState("")

	React.useEffect(function()
		local alive = true

		task.spawn(function()
			for _, racer in ipairs(RACERS) do
				if not alive then
					return
				end

				local ok, content = pcall(function()
					return Players:GetUserThumbnailAsync(racer.UserId, THUMB_TYPE, THUMB_SIZE)
				end)

				if alive and ok and content then
					setThumbnails(function(previous)
						local next = table.clone(previous)
						next[racer.Id] = content
						return next
					end)
				end
			end
		end)

		local recapThread = task.delay(1, function()
			if alive then
				setShowRecap(true)
			end
		end)

		return function()
			alive = false
			task.cancel(recapThread)
		end
	end, {})

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(17, 82, 112),
		BackgroundTransparency = 1, 
		BorderSizePixel = 0,
	}, {
		ResultRace = e(RaceResult, {
			Visible = true,
			Payload = buildPayload(thumbnails),
			ShowRecap = showRecap,

			OnMenu = function()
				setMessage("(story preview) Menu ditekan.")
			end,

			OnFindMatch = function()
				setMessage("(story preview) Cari match lagi ditekan.")
			end,
		}),

		Message = message ~= "" and e("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.98),
			Size = UDim2.fromScale(0.6, 0.05),
			BackgroundTransparency = 1,
			Text = message,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
		}) or nil,
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(RaceResultStory))

	return function()
		root:unmount()
	end
end
