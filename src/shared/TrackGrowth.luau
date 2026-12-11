local TrackGrowth = {}
local maxTraceSteps = 20000

local up = { x = 0, y = -1 }
local left = { x = -1, y = 0 }
local down = { x = 0, y = 1 }
local right = { x = 1, y = 0 }

local function key(x, y, width)
	return y * width + x
end

local function lookup(cells, x, y, size)
	if x >= 0 and x < size.x and y >= 0 and y < size.y then
		return cells[key(x, y, size.x)]
	end
	return nil
end

local function directionOrder(cell, size)
	local angle = math.deg(math.atan2(size.y / 2 - cell.y, size.x / 2 - cell.x))
	if angle >= -45 and angle < 45 then
		return { right, up, left, down }
	elseif angle >= 45 and angle < 135 then
		return { down, right, up, left }
	elseif angle >= 135 or angle < -135 then
		return { left, down, right, up }
	end
	return { up, left, down, right }
end

local function hasObstacle(cell, obstacles, size)
	for dy = -1, 1 do
		for dx = -1, 1 do
			if (dx ~= 0 or dy ~= 0) and lookup(obstacles, cell.x + dx, cell.y + dy, size) then
				return true
			end
		end
	end
	return false
end

local function isStraight(cell, candidates, size)
	local x, y = cell.x, cell.y
	for _, dx in ipairs({ -1, 1 }) do
		for _, dy in ipairs({ -1, 1 }) do
			if lookup(candidates, x + dx, y + dy, size) then
				return false
			end
		end
	end
	return (lookup(candidates, x - 1, y, size) and lookup(candidates, x + 1, y, size))
		or (lookup(candidates, x, y - 1, size) and lookup(candidates, x, y + 1, size))
end

function TrackGrowth.findPath(openCells, obstacles, size)
	local candidates = {}
	local count = 0
	for id, cell in pairs(openCells) do
		if hasObstacle(cell, obstacles, size) then
			candidates[id] = cell
			count += 1
		end
	end

	local startId, farthest
	for id, cell in pairs(candidates) do
		if isStraight(cell, candidates, size) then
			local distance = (cell.x - size.x / 2)^2 + (cell.y - size.y / 2)^2
			if not farthest or distance > farthest or (distance == farthest and id < startId) then
				startId, farthest = id, distance
			end
		end
	end
	if not startId then
		return nil
	end

	local function frame(id)
		local cell = candidates[id]
		return { id = id, cell = cell, directions = directionOrder(cell, size), nextDirection = 1 }
	end

	local stack = { frame(startId) }
	local visited = { [startId] = true }
	for _ = 1, maxTraceSteps do
		if #stack == 0 then
			return nil
		end
		local current = stack[#stack]
		local direction = current.directions[current.nextDirection]
		if not direction then
			visited[current.id] = nil
			table.remove(stack)
			continue
		end

		current.nextDirection += 1
		local neighbor = lookup(candidates, current.cell.x + direction.x, current.cell.y + direction.y, size)
		if neighbor then
			local id = key(neighbor.x, neighbor.y, size.x)
			if id == startId and #stack >= 4 and #stack > count / 2 then
				local path = {}
				for index, entry in ipairs(stack) do
					path[index] = entry.cell
				end
				return path
			elseif not visited[id] then
				visited[id] = true
				table.insert(stack, frame(id))
			end
		end
	end
	return nil
end

function TrackGrowth.contains(path, x, y)
	local inside = false
	local previous = path[#path]
	for _, cell in ipairs(path) do
		if (cell.y > y) ~= (previous.y > y) then
			local crossX = cell.x + (previous.x - cell.x) * (y - cell.y) / (previous.y - cell.y)
			if x < crossX then
				inside = not inside
			end
		end
		previous = cell
	end
	return inside
end

function TrackGrowth.remapDistance(oldPath, newPath, distance)
	local oldIndex = math.floor(distance)
	local oldCell = oldPath[oldIndex % #oldPath + 1]
	local oldNext = oldPath[(oldIndex + 1) % #oldPath + 1]
	local bestIndex, bestDistance = 1, math.huge
	for index, cell in ipairs(newPath) do
		local difference = math.abs(cell.x - oldCell.x) + math.abs(cell.y - oldCell.y)
		if difference == 0 then
			local nextCell = newPath[index % #newPath + 1]
			local fraction = if nextCell.x == oldNext.x and nextCell.y == oldNext.y then distance % 1 else 0
			return index - 1 + fraction
		end
		if difference < bestDistance then
			bestIndex, bestDistance = index, difference
		end
	end
	return bestIndex - 1
end

function TrackGrowth.closest(path, x, y)
	local best, bestDistance = nil, math.huge
	for _, cell in ipairs(path) do
		local distance = (cell.x - x) ^ 2 + (cell.y - y) ^ 2
		if distance < bestDistance then
			best, bestDistance = cell, distance
		end
	end
	return best
end

return TrackGrowth
