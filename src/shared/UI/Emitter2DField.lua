local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local Emitter2DField = React.Component:extend("Emitter2DField")

function Emitter2DField:init()
	self.frameRef = React.createRef()
end

function Emitter2DField:startStepping()
	if self.connection then
		return
	end

	local acc = 0

	self.connection = RunService.Heartbeat:Connect(function(dt)
		if self.timeStepEvent then
			self.timeStepEvent:Fire(dt)
		end

		local rate = self.props.Continuous and (self.props.Rate or 20) or 0

		if rate <= 0 then
			acc = 0
			return
		end

		acc += dt * rate

		while acc >= 1 do
			acc -= 1

			if self.emitEvent then
				self.emitEvent:Fire(1)
			end
		end
	end)
end

function Emitter2DField:stopStepping()
	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end

function Emitter2DField:destroyEmitter()
	self:stopStepping()

	if self.emitter then
		self.emitter:Destroy()
	end

	self.emitter = nil
	self.emitEvent = nil
	self.timeStepEvent = nil
	self.clearEvent = nil
end

function Emitter2DField:mountEmitter()
	self:destroyEmitter()

	local frame = self.frameRef:getValue()
	local template = self.props.Template

	if not frame or not template then
		return
	end

	local emitter = template:Clone()
	emitter.Name = "Emitter"
	emitter.Parent = frame

	self.emitter = emitter
	self.emitEvent = emitter:FindFirstChild("Emit")
	self.timeStepEvent = emitter:FindFirstChild("TimeStep")
	self.clearEvent = emitter:FindFirstChild("Clear")

	self:startStepping()
end

function Emitter2DField:didMount()
	self:mountEmitter()
end

function Emitter2DField:didUpdate(prevProps)
	if self.props.Template ~= prevProps.Template then
		self:mountEmitter()
		return
	end

	if self.props.BurstToken ~= nil and self.props.BurstToken ~= prevProps.BurstToken and self.emitEvent then
		self.emitEvent:Fire(self.props.BurstCount or 30)
	end
end

function Emitter2DField:willUnmount()
	self:destroyEmitter()
end

function Emitter2DField:render()
	return React.createElement("Frame", {
		ref = self.frameRef,
		Size = self.props.Size or UDim2.fromScale(1, 1),
		Position = self.props.Position,
		AnchorPoint = self.props.AnchorPoint,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = self.props.ZIndex or 1,
	})
end

return Emitter2DField
