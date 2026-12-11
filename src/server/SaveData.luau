local SaveData = {}

local function integer(value, minimum, maximum)
	return type(value) == "number" and value % 1 == 0 and value >= minimum and value <= maximum
end

local function count(value)
	assert(integer(value, 0, 2^53 - 1), "Invalid saved count")
	return value
end

local function isCell(cell, size)
	return type(cell) == "table" and integer(cell.x, 0, size.x - 1) and integer(cell.y, 0, size.y - 1)
end

local function key(cell, size)
	return cell.y * size.x + cell.x
end

function SaveData.capture(state)
	local damaged, cleared, field = {}, {}, {}
	for id, resource in pairs(state.resources) do
		if resource.hp ~= resource.option.resourceDurability then
			table.insert(damaged, { id = id, hp = resource.hp, dropped = resource.dropped })
		end
	end
	for _, cell in pairs(state.cleared) do
		table.insert(cleared, cell)
	end
	for id, batches in pairs(state.piles) do
		local copied = {}
		for _, batch in ipairs(batches) do
			table.insert(copied, table.clone(batch))
		end
		table.insert(field, { id = id, batches = copied })
	end
	return {
		balance = state.coins,
		level_index = state.levelIndex,
		level_order = table.clone(state.levelOrder),
		tnt_enabled = state.tntEnabled,
		weapon_wagons_data = { levels = table.clone(state.levels), rewarded = table.clone(state.rewarded) },
		purchases = table.clone(state.purchases),
		addWagonProgress = state.addProgress,
		addWagonLevel = state.addLevel,
		highestWagonLevel = state.highestWagonLevel,
		train_move_progress = state.distance,
		tiles_data = damaged,
		destroyed_tiles_data = cleared,
		resources_on_field_data = field,
		resources_tower_data = { count = state.cargo, value = state.cargoValue, types = table.clone(state.cargoTypes) },
		tnt_count = state.tntCount,
		track = table.clone(state.track),
	}
end

function SaveData.restore(state, data, size)
	state.coins = count(data.balance)
	state.addProgress = count(data.addWagonProgress)
	state.addLevel = count(data.addWagonLevel)
	state.highestWagonLevel = count(data.highestWagonLevel)
	assert(state.addLevel >= 1 and state.addProgress < (if state.addLevel == 6 then 33 else 32))
	assert(integer(state.highestWagonLevel, 1, 19))
	for kind in pairs(state.purchases) do
		state.purchases[kind] = count(data.purchases[kind])
	end
	assert(state.purchases.Speed <= 39 and state.purchases.Capacity <= 39)

	local track = data.track
	assert(#track >= 4 and #track <= size.x * size.y)
	local occupied = {}
	for index, cell in ipairs(track) do
		assert(isCell(cell, size) and not occupied[key(cell, size)])
		occupied[key(cell, size)] = true
		local nextCell = track[index % #track + 1]
		assert(isCell(nextCell, size) and math.abs(cell.x - nextCell.x) + math.abs(cell.y - nextCell.y) == 1)
	end
	state.track = track
	assert(type(data.train_move_progress) == "number" and data.train_move_progress >= 0
		and data.train_move_progress < #track)
	state.distance = data.train_move_progress

	local wagons = data.weapon_wagons_data
	assert(#wagons.levels >= 1 and #wagons.levels == #wagons.rewarded and #wagons.levels <= math.floor(0.8 * #track))
	state.levels, state.rewarded, state.inRange = {}, {}, {}
	state.rewardedCount, state.wagonSerial = 0, 0
	local rewardIds = {}
	for index, level in ipairs(wagons.levels) do
		assert(integer(level, 1, state.highestWagonLevel))
		local rewarded = wagons.rewarded[index]
		if rewarded ~= false then
			assert(count(rewarded) > 0 and not rewardIds[rewarded])
			rewardIds[rewarded] = true
			state.wagonSerial = math.max(state.wagonSerial, rewarded)
			state.rewardedCount += 1
		end
		state.levels[index], state.rewarded[index], state.inRange[index] = level, rewarded, {}
	end
	assert(state.rewardedCount <= 15 and #state.levels - state.rewardedCount <= 11)

	local function markCleared(cell)
		local id = key(cell, size)
		if state.resources[id] then
			state.resources[id] = nil
			state.remaining -= 1
		end
	end
	for _, cell in ipairs(data.destroyed_tiles_data) do
		assert(isCell(cell, size))
		markCleared(cell)
		state.cleared[key(cell, size)] = cell
	end
	for _, cell in ipairs(track) do
		markCleared(cell)
	end
	for _, damaged in ipairs(data.tiles_data) do
		local resource = assert(state.resources[damaged.id], "Unknown damaged resource")
		assert(integer(damaged.hp, 1, resource.option.resourceDurability) and integer(damaged.dropped, 0, 12))
		resource.hp, resource.dropped = damaged.hp, damaged.dropped
	end
	for _, pile in ipairs(data.resources_on_field_data) do
		assert(integer(pile.id, 0, size.x * size.y - 1) and not state.piles[pile.id])
		for _, batch in ipairs(pile.batches) do
			assert(count(batch.count) > 0)
			count(batch.price)
			assert(batch.tile == nil or integer(batch.tile, 2, 255))
		end
		state.piles[pile.id] = pile.batches
	end

	state.cargo = count(data.resources_tower_data.count)
	state.cargoValue = count(data.resources_tower_data.value)
	local types, total = {}, 0
	for _, entry in ipairs(data.resources_tower_data.types or {}) do
		assert(count(entry.count) > 0 and (entry.tile == nil or integer(entry.tile, 2, 255)))
		total += entry.count
		table.insert(types, { tile = entry.tile, count = entry.count })
	end
	if total ~= state.cargo then
		types = if state.cargo > 0 then { { count = state.cargo } } else {}
	end
	state.cargoTypes = types
	state.tntCount = count(data.tnt_count)
end

return SaveData
