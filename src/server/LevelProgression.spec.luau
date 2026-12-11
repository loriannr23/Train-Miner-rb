local Progression = require(script.Parent.LevelProgression)

return function()
	local order = { "Meadow", "Desert", "Volcanic_Plateau" }
	assert(Progression.nextId(order, 1) == "Desert")
	assert(Progression.nextId(order, 3) == "Meadow")
	local states = Progression.states(order, 3, true)
	assert(states.Meadow == "unlocked" and states.Volcanic_Plateau == "completed")
	local rotated, index = Progression.advance(order, 3)
	assert(index == 3 and rotated[index] == "Meadow")
	assert(rotated[1] == "Desert" and order[1] == "Meadow")
	states = Progression.states(rotated, index, false)
	assert(states.Meadow == "unlocked" and states.Desert == "completed")
	local following, nextIndex = Progression.advance(rotated, index)
	assert(nextIndex == 3 and following[nextIndex] == "Desert")
end
