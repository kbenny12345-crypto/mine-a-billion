-- Loads and saves each player's progress.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local PlayerData = {}
local profiles = {} -- [player] = data
local canSave = {} -- [player] = true once their data loaded properly

local store
local okStore, storeErr = pcall(function()
	store = DataStoreService:GetDataStore("MineABillion_v1")
end)
if not okStore then
	warn("[PlayerData] Saving is off until the game is published: " .. tostring(storeErr))
end

local function template()
	return {
		Cash = 0,
		Earned = 0, -- with the current company
		AllTime = 0,
		IPOs = 0,
		Tool = 1,
		Bag = 1,
		Vault = 1,
		InBag = {}, -- [ore] = how many
		InVault = {},
		Mines = {}, -- [mine] = crew level
		Staff = {}, -- [role] = level, kept forever
		Design = { First = 0, Last = 0, Paint = 0, Mascot = 1 }, -- 0 = not picked yet
		Bears = 0, -- bear markets beaten
		Caves = 0,
		Moon = false, -- been there?
		Books = false, -- checked your own books for this bell?
		LastNet = 0, -- net cash of the last full day
		Rides = 0,
		Crafts = 0, -- batches made at the workbench
		Gadgets = {}, -- finished batches: { Id, Q = quality, N = how many }
		Drills = 0, -- times you borrowed the big drill
		Checked = {}, -- [mine] = true once you found the mistake in its books
		Jobs = { Day = 0, List = {} }, -- today's three jobs
		GiftDay = 0, -- the last day a gift was opened
		Streak = 0, -- gifts in a row
		Found = {}, -- [ore] = true once dug up
		Deepest = 0,
		Dug = 0,
		Sold = 0, -- how many times
		Day = 1,
		LastSeen = 0,
		Settings = { Click = "Poppy", Music = true, Vibe = "Regular", SongRegular = 1, SongDusk = 1 },
	}
end

local function fill(data, default)
	for k, v in default do
		if data[k] == nil then
			data[k] = v
		elseif type(v) == "table" and type(data[k]) == "table" then
			fill(data[k], v)
		end
	end
	return data
end

local function key(player)
	return "User_" .. player.UserId
end

function PlayerData.Load(player)
	local saved, loaded = nil, false
	if store then
		for attempt = 1, 4 do
			local ok, result = pcall(store.GetAsync, store, key(player))
			if ok then
				saved, loaded = result, true
				break
			end
			if RunService:IsStudio() then
				warn("[PlayerData] Not saving in Studio: " .. tostring(result))
				break
			end
			task.wait(attempt)
		end
	end
	if not player.Parent then
		return nil
	end
	if not loaded and not RunService:IsStudio() then
		player:Kick("We couldn't load your mining company. Please rejoin so you don't lose progress!")
		return nil
	end
	local data = fill(type(saved) == "table" and saved or {}, template())
	-- Studio only: set a TestStart attribute on ServerStorage, like {"Cash":5000}, to test later parts of the game
	local test = RunService:IsStudio() and game:GetService("ServerStorage"):GetAttribute("TestStart")
	if test and test ~= "" then
		for k, v in game:GetService("HttpService"):JSONDecode(test) do
			data[k] = v
		end
		loaded = false -- never save test progress
	end
	-- Studio only: the TestCash attribute on ServerStorage gives you play money for trying upgrades.
	-- Real players never get this, because a published game is never "in Studio".
	local testCash = RunService:IsStudio() and game:GetService("ServerStorage"):GetAttribute("TestCash")
	if type(testCash) == "number" and testCash > 0 then
		data.Cash = math.max(data.Cash, testCash)
		loaded = false -- never save test progress
	end
	profiles[player] = data
	canSave[player] = loaded
	return data
end

function PlayerData.Get(player)
	return profiles[player]
end

-- test money and test items must never reach a real save
function PlayerData.StopSaving(player)
	canSave[player] = false
end

function PlayerData.Save(player)
	local data = profiles[player]
	if not data or not canSave[player] or not store then
		return
	end
	data.LastSeen = os.time()
	for attempt = 1, 3 do
		local ok, err = pcall(store.UpdateAsync, store, key(player), function()
			return data, { player.UserId }
		end)
		if ok then
			return
		end
		warn("[PlayerData] Save failed: " .. tostring(err))
		task.wait(attempt)
	end
end

function PlayerData.Release(player)
	PlayerData.Save(player)
	profiles[player] = nil
	canSave[player] = nil
end

task.spawn(function()
	while true do
		task.wait(90)
		for player in table.clone(profiles) do
			task.spawn(PlayerData.Save, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for player in table.clone(profiles) do
		pending += 1
		task.spawn(function()
			PlayerData.Save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

return PlayerData
