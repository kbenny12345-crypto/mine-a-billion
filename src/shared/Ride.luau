-- RIDE THE MARKET: a price chart you can ride. The server and every client build the same track from one number.
-- You see the whole track before you ride, so it is all timing, never luck. Jump high and you beat the normal price. Jump low and you lose money.
-- (your first ride is practice: it never pays less than normal)
local Ride = {
	Bonus = 0.4, -- jump at the very top = 40% more
	Good = 0.25, -- just missed the top
	Even = 0.8, -- this high up you get the normal price
	Crash = 0.5, -- at the bottom, or if you never jump, you only get half
	Perfect = 0.97, -- this close to the top counts as perfect
	Low = 28, Tall = 44, -- how high the chart hangs over the pit
	RX = 64, RZ = 56,
	N = 330, -- pieces
	Turns = 11,
	Every = 75, -- a new chart this often
}
local cache = {}

function Ride.Mult(h)
	h = math.clamp(h, 0, 1)
	if h >= Ride.Perfect then
		return 1 + Ride.Bonus
	elseif h >= Ride.Even then
		return 1 + Ride.Good * (h - Ride.Even) / (Ride.Perfect - Ride.Even)
	end
	return Ride.Crash + (1 - Ride.Crash) * h / Ride.Even
end
function Ride.Percent(mult)
	local n = math.floor((mult - 1) * 100 + 0.5)
	return (n >= 0 and "+" or "") .. n .. "%"
end

function Ride.Build(seed)
	if cache[seed] then
		return cache[seed]
	end
	local rng = Random.new(seed)
	local n = Ride.Turns
	local top = ({ 3, 5, 7, 9 })[rng:NextInteger(1, 4)]
	local turn = { [0] = 0.12 }
	for k = 1, n do
		turn[k] = k == top and 1 or k == n and 0 or k % 2 == 1 and rng:NextNumber(0.42, 0.82) or rng:NextNumber(0.04, 0.3)
	end
	local track = { P = {}, H = {}, T = {}, Turn = turn, Top = top }
	local t = 0
	for i = 0, Ride.N do
		local u = i / Ride.N
		local k = math.min(n - 1, math.floor(u * n))
		local h = turn[k] + (turn[k + 1] - turn[k]) * (0.5 - 0.5 * math.cos((u * n - k) * math.pi))
		local a = math.pi / 2 + u * math.pi * 2 * 0.97
		track.P[i] = Vector3.new(math.cos(a) * Ride.RX, Ride.Low + h * Ride.Tall, math.sin(a) * Ride.RZ)
		track.H[i] = h
		if i > 0 then -- slow over the top, fast at the bottom
			t += (track.P[i] - track.P[i - 1]).Magnitude / (64 - 30 * h)
		end
		track.T[i] = t
	end
	track.Total = t
	-- only the newest few are kept
	local count = 0
	for _ in cache do
		count += 1
	end
	if count > 6 then
		table.clear(cache)
	end
	cache[seed] = track
	return track
end

-- where is the cart after t seconds? Gives the place, the direction and how high the price is (0 to 1)
function Ride.At(track, t)
	t = math.clamp(t, 0, track.Total)
	local a, b = 0, Ride.N
	while b - a > 1 do
		local m = (a + b) // 2
		if track.T[m] <= t then
			a = m
		else
			b = m
		end
	end
	local k = (t - track.T[a]) / (track.T[b] - track.T[a])
	local dir = track.P[b] - track.P[a]
	return track.P[a] + dir * k, dir.Unit, track.H[a] + (track.H[b] - track.H[a]) * k
end

return Ride
