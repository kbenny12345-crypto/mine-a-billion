-- Tracks where new players stop, and where money comes from and goes.
-- See Creator Hub > Analytics > Funnels / Economy once the game is published.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

Analytics.Steps = {
	"Joined",
	"First hit",
	"First ore",
	"Bag full",
	"Back on the surface",
	"First sale",
	"Bought first gear",
	"Held ore in the vault",
	"Bought a mine",
	"Went public",
	"Went public twice",
}
local index = {}
for i, name in Analytics.Steps do
	index[name] = i
end

function Analytics.Step(player, data, name)
	local i = index[name]
	-- steps are logged once each, in any order they happen
	data.FunnelSeen = data.FunnelSeen or {}
	if data.FunnelSeen[name] then
		return
	end
	data.FunnelSeen[name] = true
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, i, name)
	end)
end

function Analytics.Money(player, amount, balance, kind, sku)
	if amount == 0 then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			amount > 0 and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink,
			"Cash",
			math.abs(amount),
			balance,
			kind.Name,
			sku and sku:gsub("[^%w ]", "") or nil
		)
	end)
end

function Analytics.Custom(player, name, value)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

return Analytics
