local PlaceConfig = {}

PlaceConfig.MainMenuPlaceId = game.PlaceId

PlaceConfig.RacePlaces = {
	{
		Name = "Map Kuantan",
		PlaceId = 116992774505167,
	},
	{
		Name = "Map Semarang",
		PlaceId = nil,
	},
	{
		Name = "Map Palembang",
		PlaceId = nil,
	},
	{
		Name = "Map ",
		PlaceId = nil,
	},
}

local random = Random.new()

function PlaceConfig:GetRandomRacePlace()
	local validPlaces = {}

	for _, placeData in ipairs(self.RacePlaces) do
		if typeof(placeData.PlaceId) == "number" and placeData.PlaceId > 0 then
			table.insert(validPlaces, placeData)
		end
	end

	if #validPlaces <= 0 then
		return nil
	end

	local index = random:NextInteger(1, #validPlaces)
	return validPlaces[index]
end

return PlaceConfig
