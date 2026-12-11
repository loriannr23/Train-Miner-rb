local Boosters = require(script.Parent.Boosters)
local Rules = require(script.Parent.Rules)

return function()
	local timer = { state = "LOCKED", untilTime = 0 }
	assert(not Boosters.advance(timer, 0, false, 120))
	assert(Boosters.advance(timer, 10, true, 120) and timer.state == "COOLDOWN" and timer.untilTime == 130)
	assert(Boosters.advance(timer, 130, true, 120) and timer.state == "OFFER")
	assert(timer.untilTime == 250)
	assert(Boosters.advance(timer, 250, true, 120) and timer.state == "COOLDOWN")
	assert(Rules.canAddWagon(14, 28, 4))
	assert(not Rules.canAddWagon(15, 28, 4))
	assert(not Rules.canAddWagon(14, 17, 10))

	local size = { x = 12, y = 5 }
	local resources = {}
	for x = 1, 10 do
		resources[2 * size.x + x] = { x = x, y = 2 }
	end
	resources[0] = { x = 0, y = 0 }

	local destroyed = Boosters.blast(resources, size, 4, 3)
	-- Retargets to (4,2), destroys x=3..5, and removes the smaller x=1..2 island.
	for x = 1, 10 do
		assert((destroyed[2 * size.x + x] == true) == (x <= 5))
	end
	assert(not destroyed[0])
end
