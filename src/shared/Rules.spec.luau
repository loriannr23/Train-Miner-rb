local Config = require(script.Parent.Config)
local Rules = require(script.Parent.Rules)

return function()
	assert(Config.addWagonPrices[0] == 40 and Config.addWagonPrices[511] == 46592308)
	assert(Config.mergePrices[0] == 350 and Config.mergePrices[56] == 31360)
	assert(Config.mergePrices[57] == 31904 and Config.mergePrices[61] == 34144)
	assert(Config.mergePrices[62] == 34720 and Config.mergePrices[511] == 286160)
	assert(Config.speedValues[0] == 5.25 and Config.speedValues[39] == 26.85)
	assert(Config.capacityValues[0] == 300 and Config.capacityValues[39] == 1040)
	assert(Config.sawDamageByLevel[1] == 1 and Config.sawDamageByLevel[19] == 387099000)

	assert(math.abs(Rules.maxSpeed(0, 1) * 1.035 - 5.25) < 1e-9)
	assert(Rules.nextSpeed(0, 5, true, 0.1) == 2)
	assert(Rules.nextSpeed(2, 5, false, 0.1) == 0)
	local hp, drops, coins = Rules.hit(12, 12, 1, 0, 10, 0)
	assert(hp == 11 and drops == 3 and coins == 0)
	hp, drops = Rules.hit(11, 12, 1, 0, 10, 3)
	assert(hp == 10 and drops == 0)
	hp, drops = Rules.hit(10, 12, 20, 0, 10, 3)
	assert(hp == 0 and drops == 9)
	hp, drops, coins = Rules.hit(1, 1, 1, 1, 5000, 0)
	assert(hp == 0 and drops == 0 and coins == 60000)
	hp, drops, coins = Rules.hit(1, 1, 1, 2, 0, 0)
	assert(hp == 0 and drops == 0 and coins == 0)

	local station, tnt = Rules.trackDocks({
		{ x = 30, y = 27 },
		{ x = 27, y = 29 },
		{ x = 26, y = 30 },
		{ x = 32, y = 29 },
	}, { x = 30, y = 30 })
	assert(station.x == 30 and station.y == 28.5)
	assert(tnt.x == 28.5 and tnt.y == 30)
	local nextStation, nextTnt = Rules.trackDocks({ { x = 29, y = 24 }, { x = 25, y = 30 } }, { x = 30, y = 30 })
	assert(nextStation.y == 25.5 and nextTnt.x == 26.5)
	assert(Rules.canSell(5, { x = 33.5, y = 32 }, station))
	assert(not Rules.canSell(4, { x = 33.5, y = 32 }, station))
	assert(not Rules.canSell(5, { x = 33.51, y = 32 }, station))
	assert(Rules.canAddWagon(10, 28) and not Rules.canAddWagon(11, 28))
	assert(not Rules.canAddWagon(8, 10))
	assert(Rules.addWagonStep(5) == 32 and Rules.addWagonStep(6) == 33)
	assert(Rules.firstMergePair({ 19, 19, 2, 2, 1, 1 }) == 3)
	assert(Rules.firstMergePair({ 1, 2, 1 }) == nil)
end
