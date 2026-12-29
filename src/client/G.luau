-- Shared info every client module can see.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local G = {
	Mode = "Play", -- Play, or Show while the bell is ringing
	State = nil, -- saved progress sent by the server
	Market = nil, -- live prices
	MenuOpen = false,
}

local listeners = {}
function G.On(name, fn)
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end
function G.Fire(name, ...)
	for _, fn in listeners[name] or {} do
		task.spawn(fn, ...)
	end
end
function G.SetMode(mode)
	G.Mode = mode
	G.Fire("Mode", mode)
end

function G.Call(name, ...)
	local ok, result = pcall(function(...)
		return ReplicatedStorage.Remotes.Action:InvokeServer(name, ...)
	end, ...)
	if not ok then
		warn(result)
		return false
	end
	return result
end
function G.Signal(...)
	ReplicatedStorage.Remotes.Signal:FireServer(...)
end

return G
