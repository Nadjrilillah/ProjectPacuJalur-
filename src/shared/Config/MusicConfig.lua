local PlaceConfig = require(script.Parent:WaitForChild("PlaceConfig"))

local MusicConfig = {}

MusicConfig.MainMenuMusicId = "rbxassetid://128436187528253"

MusicConfig.RaceMusicByPlaceId = {
	[137545562811668] = "rbxassetid://97978677274445",
	[78643994023252] = "rbxassetid://99008250956914",
}

MusicConfig.DefaultRaceMusicId = "rbxassetid://0"

MusicConfig.Volume = 0.5

function MusicConfig.GetMusicIdForCurrentPlace()
	if game.PlaceId == PlaceConfig.MainMenuPlaceId then
		return MusicConfig.MainMenuMusicId
	end

	return MusicConfig.RaceMusicByPlaceId[game.PlaceId] or MusicConfig.DefaultRaceMusicId
end

return MusicConfig
