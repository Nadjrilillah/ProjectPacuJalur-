

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Networker = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("networker"))

local DEFAULT_CONNECT_TIMEOUT = 10 -- detik



local Channel = {}
Channel.__index = Channel

local channels: { [string]: any } = {}

local function resolveAccess(service: any, access: { any }?): { any }
	local funcs = {}
	local seen = {}

	local function add(fn: any, label: any)
		if type(fn) ~= "function" then
			warn(("[Net] clientAccess '%s' bukan fungsi; dilewati."):format(tostring(label)))
			return
		end
		if seen[fn] then
			return
		end
		seen[fn] = true
		table.insert(funcs, fn)
	end

	for _, entry in ipairs(access or {}) do
		if type(entry) == "string" then
			add(service[entry], entry)
		elseif type(entry) == "function" then
			add(entry, "<function>")
		else
			warn(("[Net] entri clientAccess tidak didukung (%s); dilewati."):format(typeof(entry)))
		end
	end

	return funcs
end

local function mergeHandlers(target: any, source: any, channelName: string)
	if type(source) ~= "table" then
		return
	end

	for key, value in pairs(source) do
		if type(value) == "function" then
			if target[key] ~= nil and target[key] ~= value then
				warn(
					("[Net] Channel '%s': handler '%s' didaftarkan lebih dari sekali; yang lama ditimpa. "
						.. "Satu nama event hanya boleh punya satu handler."):format(channelName, tostring(key))
				)
			end
			target[key] = value
		end
	end
end

function Channel.new(name: string)
	return setmetatable({
		Name = name,
		ConnectTimeout = DEFAULT_CONNECT_TIMEOUT,

		_server = nil,
		_client = nil,
		_clientObject = {},
		_clientProxy = nil,
		_connecting = false,
		_warned = false,
	}, Channel)
end


function Channel:GetServer(service: any, access: { any }?)
	assert(RunService:IsServer(), ("[Net] GetServer hanya boleh di server (channel '%s')."):format(self.Name))

	if self._server then
		return self._server
	end

	self._server = Networker.server.new(self.Name, service, resolveAccess(service, access))
	return self._server
end


function Channel:_connect()
	if self._client or self._connecting then
		return
	end
	self._connecting = true

	local name = self.Name

	task.spawn(function()
		self._client = Networker.client.new(name, self._clientObject)
		self._connecting = false
	end)

	task.delay(self.ConnectTimeout, function()
		if not self._client and not self._warned then
			self._warned = true
			warn(
				("[Net] Channel '%s' belum tersambung ke server setelah %ds. "
					.. "Pastikan server memanggil Net.channel('%s'):GetServer(...)."):format(
					name,
					self.ConnectTimeout,
					name
				)
			)
		end
	end)
end


function Channel:_awaitClient()
	if self._client then
		return self._client
	end

	self:_connect()

	local deadline = os.clock() + self.ConnectTimeout
	while not self._client and os.clock() < deadline do
		RunService.Heartbeat:Wait()
	end

	return self._client
end

function Channel:GetClient(handlers: any?)
	assert(RunService:IsClient(), ("[Net] GetClient hanya boleh di client (channel '%s')."):format(self.Name))


	mergeHandlers(self._clientObject, handlers, self.Name)

	self:_connect()

	if not self._clientProxy then
		local channel = self
		self._clientProxy = setmetatable({}, {
			__index = function(_, key)
				return function(_, ...)
					local client = channel:_awaitClient()
					if not client then
						warn(
							("[Net] Channel '%s': '%s' diabaikan karena belum tersambung."):format(
								channel.Name,
								tostring(key)
							)
						)
						return nil
					end

					local fn = client[key]
					if type(fn) ~= "function" then
						error(
							("[Net] Channel '%s': method '%s' tidak ada pada NetworkerClient."):format(
								channel.Name,
								tostring(key)
							),
							2
						)
					end

					return fn(client, ...)
				end
			end,
		})
	end

	return self._clientProxy
end


local Net = {}


function Net.channel(name: string)
	assert(type(name) == "string" and name ~= "", "[Net] nama channel harus string non-kosong")

	if not channels[name] then
		channels[name] = Channel.new(name)
	end

	return channels[name]
end

return Net
