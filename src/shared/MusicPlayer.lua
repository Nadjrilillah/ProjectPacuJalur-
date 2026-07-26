local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MusicConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("MusicConfig"))

local MusicPlayer = {}

local sound = nil
local enabled = true

local function applyVolume()
	if sound then
		sound.Volume = enabled and MusicConfig.Volume or 0
	end
end

function MusicPlayer.Start()
	local musicId = MusicConfig.GetMusicIdForCurrentPlace()

	if not musicId or musicId == "" or musicId == "rbxassetid://0" then
		return
	end

	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "BackgroundMusic"
		sound.Looped = true
		sound.Parent = SoundService
	end

	sound.SoundId = musicId
	applyVolume()
	sound:Play()
end

function MusicPlayer.SetEnabled(isEnabled)
	enabled = isEnabled ~= false
	applyVolume()
end

return MusicPlayer
