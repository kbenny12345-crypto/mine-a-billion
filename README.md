# Mine a Billion

A small working economy, played as a Roblox mining game.

Players run a mining company. They choose when to sell, when to reinvest in better tools, when to buy another mine, when to borrow, and when to take the company public. The design problem behind all of it: **no single strategy should always win.**

![The company value and the checklist for going public](images/going-public.jpg)

## The economy

| Decision in the game | Business idea | The rule in the code |
| --- | --- | --- |
| Sell now or wait | Market prices | Prices drift around a normal level and news pushes them for 30 or 45 seconds |
| Sell safely or ride the price chart | Risk and reward | A ride pays between 50% and 140% of the normal price, based only on timing. The first ride is practice and never pays less than normal |
| Buy another mine | Acquisition | Five mines, $1,500 to $1,000,000. Each extra crew level costs 1.6 times the last one |
| Check a seller's books first | Due diligence | Find the number that doesn't match its receipt and the price drops 20% |
| Sell a mine | Divestiture | The buyer's offer moves between 35% and 75% of the mine's list price |
| Borrow the Big Drill | Leverage | Put down 25%, repay the loan from what you dig, and lose at most the deposit |
| Craft a gadget | Value added and gross margin | Quality 50 sells for what the parts cost, and quality 100 sells for double |
| Ring the bell | Going public | Needs the target value, checked books, a team, and a day with positive cash flow |

## How a company is valued

```
company value = all the money the company has brought in + the list price of every mine it owns
```

This is a scoreboard, not a realistic valuation. It leaves out costs, debt, risk and future cash flow.

It also has a known flaw. The money used to buy a mine is counted when it is earned and again when it becomes a mine. A company that earns $60,000 and spends $40,000 of it on a mine shows a value of $100,000.

That makes slow acquisitions look good on paper. At normal prices, with one crew level, this is how long each mine takes to earn back its price:

| Mine | Price | Income per minute | Payback |
| --- | ---: | ---: | ---: |
| Rusty Pete's Pit | $1,500 | $72 | 21 minutes |
| Chip Canyon | $9,000 | $198 | 45 minutes |
| Battery Hills | $40,000 | $495 | 81 minutes |
| Golden Gulch | $200,000 | $1,260 | 2.6 hours |
| Squish Springs | $1,000,000 | $3,150 | 5.3 hours |

A better version would value each mine on the cash it brings in.

## What broke, and what changed

- **The ride that couldn't lose.** The first version of the price chart ride paid 100% to 140% of the normal price, so it always beat selling the normal way. Now a badly timed ride pays as little as 50%, and it only beats the normal price near the top.
- **Mines that paid back too fast.** In the first version the cheapest mine earned back its price in about 8 minutes. It now takes about 21.
- **The loan that was free money.** In early tests the Big Drill earned far more than its loan. The loan went up, and the bank now buys what you dig at 20% of the normal price.

![The choice before a ride: lose half, normal price, or 40% more](images/risk-and-reward.jpg)

## Open it

1. Download `MiningGame.rbxl`.
2. Open it in [Roblox Studio](https://create.roblox.com/) and press Play.

The scripts are also in `src` so they can be read here. Start with:

- `src/shared/Config.luau`: every price and the valuation formula
- `src/server/Market.luau`: how prices move
- `src/shared/Ride.luau`: the risk and reward curve

## Status

This is a working prototype. It has been tested in Roblox Studio with one player and with simple bots, and it has not been released to players. The code was written with AI (Claude), working from my direction and playtest feedback.
