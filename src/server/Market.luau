-- Ore prices for the whole server. Prices drift around 1x, and the news pushes them up or down.
-- Nobody bets anything here: a price only matters for ore you dug up yourself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)

local Market = { OnNews = nil, Mood = 1 } -- Mood: a bear market or a bull run moves every price at once
local rng = Random.new()
Market.Bubble = nil -- { Ore, Start, From } while one price is blowing up
local state = {} -- [ore] = { M = price multiplier, Goal = where the news is pushing it, Until = when that ends, Past = { ... } }
for _, o in Config.Ores do
	state[o.Id] = { M = 1, Goal = 1, Until = 0, Past = {} }
	for i = 1, Config.Market.History do
		state[o.Id].Past[i] = 1
	end
end
local lastNews

local function now(ore) -- the price right now, compared to normal
	local b = Market.Bubble
	if b and b.Ore == ore then
		local u = math.clamp((os.clock() - b.Start) / Config.Bubble.Time, 0, 1)
		return b.From + (Config.Bubble.Top - b.From) * Config.BubbleSize(u)
	end
	return state[ore].M
end
function Market.Blow(ore)
	Market.Bubble = { Ore = ore, Start = os.clock(), From = math.min(state[ore].M, 1.4) }
end
function Market.Pop()
	local s = state[Market.Bubble.Ore]
	Market.Bubble = nil
	s.M, s.Goal, s.Until = Config.Bubble.After, Config.Bubble.After, os.clock() + Config.Bubble.AfterTime
end
function Market.Price(ore) -- before the company's own price boost
	return Config.Ore[ore].Price * now(ore) * Market.Mood
end

function Market.View()
	local v = {}
	for id, s in state do
		v[id] = { M = now(id) * Market.Mood, Past = s.Past }
	end
	return v
end

function Market.Step()
	local clock = os.clock()
	for id, s in state do
		if Config.Ore[id].Rock then
			continue -- rock always costs the same
		end
		if clock > s.Until then
			s.Goal = 1
		end
		s.M += (s.Goal - s.M) * 0.16 + rng:NextNumber(-0.035, 0.035)
		s.M = math.clamp(s.M, Config.Market.Low, 3.2)
		table.remove(s.Past, 1)
		table.insert(s.Past, now(id) * Market.Mood)
	end
end

-- found = { [ore] = true }: the news is only about ores somebody here has dug up
function Market.Headline(found, ore, up)
	if not ore then
		local options = {}
		for _, o in Config.Ores do
			if found[o.Id] and o.Id ~= lastNews then
				table.insert(options, o.Id)
			end
		end
		if #options == 0 then
			options = { "Copper" }
		end
		ore = options[rng:NextInteger(1, #options)]
	end
	if up == nil then
		up = rng:NextNumber() < 0.72
	end
	lastNews = ore
	local s = state[ore]
	local viral = up and rng:NextNumber() < 0.2
	s.Goal = viral and 3 or up and rng:NextNumber(1.7, 2.3) or Config.Market.Low
	s.Until = os.clock() + (up and 45 or 30)
	local lines = Config.News[ore][up and "Up" or "Down"]
	local news = { Ore = ore, Up = up, Viral = viral, Text = lines[rng:NextInteger(1, #lines)] }
	if Market.OnNews then
		Market.OnNews(news)
	end
	return news
end

return Market
