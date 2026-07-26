local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ResponsiveScale = {}

ResponsiveScale.DEFAULT_REFERENCE_WIDTH = 1920
ResponsiveScale.DEFAULT_REFERENCE_HEIGHT = 1080
ResponsiveScale.DEFAULT_MIN_SCALE = 0.55
ResponsiveScale.DEFAULT_MAX_SCALE = 1.25
ResponsiveScale.DEFAULT_TOUCH_EXTRA_SHRINK = 0.9

function ResponsiveScale.IsTouchDevice()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function ResponsiveScale.Compute(options)
	options = options or {}

	local camera = Workspace.CurrentCamera

	if not camera then
		return 1
	end

	local viewport = camera.ViewportSize

	if viewport.X <= 0 or viewport.Y <= 0 then
		return 1
	end

	local referenceWidth = options.ReferenceWidth or ResponsiveScale.DEFAULT_REFERENCE_WIDTH
	local referenceHeight = options.ReferenceHeight or ResponsiveScale.DEFAULT_REFERENCE_HEIGHT
	local minScale = options.MinScale or ResponsiveScale.DEFAULT_MIN_SCALE
	local maxScale = options.MaxScale or ResponsiveScale.DEFAULT_MAX_SCALE
	local touchExtraShrink = options.TouchExtraShrink or ResponsiveScale.DEFAULT_TOUCH_EXTRA_SHRINK

	local widthScale = viewport.X / referenceWidth
	local heightScale = viewport.Y / referenceHeight
	local scale = math.min(widthScale, heightScale)

	local isTouchDevice = options.IsTouchDevice

	if isTouchDevice == nil then
		isTouchDevice = ResponsiveScale.IsTouchDevice()
	end

	if isTouchDevice then
		scale *= touchExtraShrink
	end

	return math.clamp(scale, minScale, maxScale)
end

function ResponsiveScale.Subscribe(callback, options)
	local connections = {}

	local function disconnectAll()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end

		connections = {}
	end

	local function emit()
		callback(ResponsiveScale.Compute(options))
	end

	local function bindCamera(camera)
		if not camera then
			return
		end

		table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(emit))
	end

	bindCamera(Workspace.CurrentCamera)

	table.insert(
		connections,
		Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			disconnectAll()
			bindCamera(Workspace.CurrentCamera)
			emit()
		end)
	)

	emit()

	return disconnectAll
end

function ResponsiveScale.UseScale(React, options)
	local scale, setScale = React.useState(function()
		return ResponsiveScale.Compute(options)
	end)

	React.useEffect(function()
		return ResponsiveScale.Subscribe(setScale, options)
	end, {})

	return scale
end

return ResponsiveScale
