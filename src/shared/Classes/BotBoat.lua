local Boat = require(script.Parent.Boat)

local BotBoat = {}
BotBoat.__index = BotBoat

setmetatable(BotBoat, {
	__index = Boat,
})

function BotBoat.new(name, config)
	config = config or {}

	local self = Boat.new(name, config)

	setmetatable(self, BotBoat)

	self.strokeTimer = 0

	self.minStrokeInterval = config.MinStrokeInterval or 0.4
	self.maxStrokeInterval = config.MaxStrokeInterval or 0.8

	self.minBoost = config.MinBoost or 2
	self.maxBoost = config.MaxBoost or 6

	self.nextStroke = math.random(self.minStrokeInterval * 100, self.maxStrokeInterval * 100) / 100

	return self
end

function BotBoat:Think(dt)
	self.strokeTimer += dt

	if self.strokeTimer >= self.nextStroke then
		self.strokeTimer = 0
		self.nextStroke = math.random(self.minStrokeInterval * 100, self.maxStrokeInterval * 100) / 100

		local boost = math.random(self.minBoost * 10, self.maxBoost * 10) / 10
		self:AddSpeed(boost)
	end
end

function BotBoat:Update(dt)
	if not self.isFinishing then
		self:Think(dt)
	end

	Boat.Update(self, dt)
end

return BotBoat
