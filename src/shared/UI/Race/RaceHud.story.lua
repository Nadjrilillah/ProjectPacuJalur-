local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local RaceProgress = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UI"):WaitForChild("RaceProgress"))
local QTEResultPopup =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UI"):WaitForChild("QTEResultPopup"))

local e = React.createElement

local THUMB_TYPE = Enum.ThumbnailType.HeadShot
local THUMB_SIZE = Enum.ThumbnailSize.Size48x48

local LOCAL_USER_ID = (Players.LocalPlayer and Players.LocalPlayer.UserId) or 1
local LOCAL_NAME = (Players.LocalPlayer and Players.LocalPlayer.DisplayName) or "Kamu"


local RACERS = {
	{
		RacerId = "Bot_1",
		DisplayName = "Bot Kuantan",
		UserId = 156, -- builderman
		BoatSkinId = "DefaultBoat",
		CharacterSkinId = "DefaultCharacter",
		Rank = 1,
		Lead = 0.08,
	},
	{
		RacerId = "Player",
		DisplayName = LOCAL_NAME,
		UserId = LOCAL_USER_ID,
		IsPlayer = true,
		BoatSkinId = "BlueBoat",
		CharacterSkinId = "DefaultCharacter",
		Rank = 2,
		Lead = 0,
	},
	{
		RacerId = "Bot_2",
		DisplayName = "Bot Naga",
		UserId = 261, -- Shedletsky
		BoatSkinId = "DragonBoat",
		CharacterSkinId = "Captain",
		Rank = 3,
		Lead = -0.12,
	},
}

local function thumbContent(userId)
	return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=48&h=48"
end

local function initialThumbnails()
	local map = {}
	for _, racer in ipairs(RACERS) do
		map[racer.RacerId] = thumbContent(racer.UserId)
	end
	return map
end

local function buildPayload(timeElapsed, thumbnails)
	local cycle = (math.sin(timeElapsed * 0.45) + 1) * 0.5
	local playerProgress = math.clamp(0.08 + cycle * 0.82, 0, 1)

	local boats = {}
	for index, racer in ipairs(RACERS) do
		boats[index] = {
			RacerId = racer.RacerId,
			DisplayName = racer.DisplayName,
			IsPlayer = racer.IsPlayer == true,
			Progress = math.clamp(playerProgress + racer.Lead, 0, 1),
			Rank = racer.Rank,
			BoatSkinId = racer.BoatSkinId,
			CharacterSkinId = racer.CharacterSkinId,
			-- Foto profil hasil GetUserThumbnailAsync masuk lewat CharacterIcon.
			CharacterIcon = thumbnails[racer.RacerId],
		}
	end

	return {
		Visible = true,
		TimeElapsed = timeElapsed,
		PlayerRank = 2,
		Boats = boats,
	}
end

local function RaceHudStory()
	local elapsed, setElapsed = React.useState(0)
	local popup, setPopup = React.useState("Perfect")
	local token, setToken = React.useState(0)
	local thumbnails, setThumbnails = React.useState(initialThumbnails)

	-- Ambil foto profil asli dari Roblox sekali saat mount.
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
						next[racer.RacerId] = content
						return next
					end)
				end
			end
		end)

		return function()
			alive = false
		end
	end, {})

	React.useEffect(function()
		local alive = true
		local popupIndex = 0
		local popups = { "Perfect", "Great", "Miss" }

		local connection = RunService.Heartbeat:Connect(function(dt)
			if not alive then
				return
			end

			setElapsed(function(value)
				return value + dt
			end)
		end)

		local popupThread = task.spawn(function()
			while alive do
				popupIndex += 1
				setPopup(popups[((popupIndex - 1) % #popups) + 1])
				setToken(popupIndex)
				task.wait(1.25)
			end
		end)

		return function()
			alive = false
			connection:Disconnect()
			task.cancel(popupThread)
		end
	end, {})

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(17, 82, 112),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, {
		RaceProgress = e(RaceProgress, {
			Payload = buildPayload(elapsed, thumbnails),
		}),

		QTEResultPopup = e(QTEResultPopup, {
			Result = popup,
			Token = token,
		}),
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(RaceHudStory))

	return function()
		root:unmount()
	end
end
