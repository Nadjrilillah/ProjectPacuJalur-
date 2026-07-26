local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MusicPlayer = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MusicPlayer"))

MusicPlayer.Start()
