local LevelProgression = {}

function LevelProgression.nextId(order, index)
	return order[index + 1] or order[1]
end

function LevelProgression.advance(order, index)
	local nextOrder = table.clone(order)
	if index == #order then
		table.insert(nextOrder, table.remove(nextOrder, 1))
		return nextOrder, #nextOrder
	end
	return nextOrder, index + 1
end

function LevelProgression.states(order, index, complete)
	local states = {}
	local unlocked = if complete then LevelProgression.nextId(order, index) else order[index]
	for position, id in ipairs(order) do
		if id == unlocked then
			states[id] = "unlocked"
		elseif position < index or (position == index and complete) then
			states[id] = "completed"
		else
			states[id] = "locked"
		end
	end
	return states
end

return LevelProgression
