local MenuUIBridge = {}

MenuUIBridge.OpenShop = Instance.new("BindableEvent")
MenuUIBridge.OpenCustomize = Instance.new("BindableEvent")
MenuUIBridge.Closed = Instance.new("BindableEvent")

MenuUIBridge._pendingOpenShop = false
MenuUIBridge._pendingOpenCustomize = false

function MenuUIBridge.RequestOpenShop()
	MenuUIBridge._pendingOpenShop = true
	MenuUIBridge.OpenShop:Fire()
end

function MenuUIBridge.RequestOpenCustomize()
	MenuUIBridge._pendingOpenCustomize = true
	MenuUIBridge.OpenCustomize:Fire()
end

function MenuUIBridge.ConsumePendingOpenShop()
	local pending = MenuUIBridge._pendingOpenShop
	MenuUIBridge._pendingOpenShop = false
	return pending
end

function MenuUIBridge.ConsumePendingOpenCustomize()
	local pending = MenuUIBridge._pendingOpenCustomize
	MenuUIBridge._pendingOpenCustomize = false
	return pending
end

function MenuUIBridge.NotifyClosed()
	MenuUIBridge.Closed:Fire()
end

return MenuUIBridge
