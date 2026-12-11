local Boosters = {}

Boosters.kinds = { Damage = 120, Money = 120, Capacity = 120, ExtraWagons = 120, TNT = 180 }
Boosters.building = { x = 29.5, y = 23.5, radius = 3.5 }

function Boosters.advance(timer, now, eligible, offerLength)
	local state, untilTime = timer.state, timer.untilTime
	if state == "LOCKED" and eligible then
		timer.state, timer.untilTime = "OFFER", now + offerLength
	elseif state == "OFFER" and not eligible then
		timer.state, timer.untilTime = "LOCKED", 0
	elseif now >= untilTime then
		if state == "ACTIVE" or state == "OFFER" then
			timer.state, timer.untilTime = "COOLDOWN", untilTime + 120
		elseif state == "COOLDOWN" then
			timer.state = if eligible then "OFFER" else "LOCKED"
			timer.untilTime = if eligible then now + offerLength else 0
		end
	end
	return state ~= timer.state
end

local directions = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

function Boosters.blast(resources, size, x, y)
	local function id(column, row)
		return row * size.x + column
	end
	local result = {}
	local target, nearest = nil, math.huge
	for key, cell in pairs(resources) do
		local distance = (x - cell.x)^2 + (y - cell.y)^2
		if distance < nearest or (distance == nearest and key < target) then
			target, nearest = key, distance
		end
	end
	if not target then
		return result
	end
	local center = resources[target]
	for row = math.max(0, center.y - 1), math.min(size.y - 1, center.y + 1) do
		for column = math.max(0, center.x - 1), math.min(size.x - 1, center.x + 1) do
			local key = id(column, row)
			if resources[key] then
				result[key] = true
			end
		end
	end

	local function flood(seed, seen, excluded)
		local queue = { seed }
		seen[seed] = true
		local cursor = 1
		while cursor <= #queue do
			local cell = resources[queue[cursor]]
			cursor += 1
			for _, direction in ipairs(directions) do
				local column, row = cell.x + direction[1], cell.y + direction[2]
				if column >= 0 and column < size.x and row >= 0 and row < size.y then
					local key = id(column, row)
					if resources[key] and not seen[key] and not excluded[key] then
						seen[key] = true
						table.insert(queue, key)
					end
				end
			end
		end
		return queue
	end

	local originalSeen, survivingSeen = {}, {}
	local impact = table.clone(result)
	for seed in pairs(impact) do
		if originalSeen[seed] then
			continue
		end
		local original = flood(seed, originalSeen, {})
		local largest
		local fragments = {}
		for _, key in ipairs(original) do
			if not impact[key] and not survivingSeen[key] then
				local fragment = flood(key, survivingSeen, impact)
				table.insert(fragments, fragment)
				if not largest or #fragment > #largest or (#fragment == #largest and fragment[1] < largest[1]) then
					largest = fragment
				end
			end
		end
		for _, fragment in ipairs(fragments) do
			if fragment ~= largest then
				for _, key in ipairs(fragment) do
					result[key] = true
				end
			end
		end
	end
	return result
end

return Boosters
