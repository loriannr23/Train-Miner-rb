local Growth = require(script.Parent.TrackGrowth)

return function()
	local size = { x = 9, y = 9 }
	local cells, obstacles = {}, {}
	for y = 0, 8 do
		for x = 0, 8 do
			local key = y * size.x + x
			if x >= 2 and x <= 6 and y >= 2 and y <= 6 then
				cells[key] = { x = x, y = y }
			else
				obstacles[key] = true
			end
		end
	end

	local loop = assert(Growth.findPath(cells, obstacles, size))
	assert(#loop == 16)
	local seen = {}
	for index, cell in ipairs(loop) do
		local key = cell.y * size.x + cell.x
		assert(not seen[key])
		seen[key] = true
		local nextCell = loop[index % #loop + 1]
		assert(math.abs(cell.x - nextCell.x) + math.abs(cell.y - nextCell.y) == 1)
	end
	assert(Growth.contains(loop, 4, 4))
	assert(not Growth.contains(loop, 1, 4))

	local rotated = {}
	for index = 1, #loop do
		rotated[index] = loop[index % #loop + 1]
	end
	assert(Growth.remapDistance(loop, rotated, 0.25) == #loop - 1 + 0.25)
	assert(Growth.remapDistance({ { x = 1, y = 2 } }, loop, 0) >= 0)

	-- Removing an entire side leaves an open path that must be rejected.
	for x = 2, 6 do
		cells[2 * size.x + x] = nil
	end
	assert(not Growth.findPath(cells, obstacles, size))

	local ring = { { x = 2, y = 2 }, { x = 3, y = 2 }, { x = 3, y = 3 }, { x = 2, y = 3 } }
	local near = Growth.closest(ring, 5, 3)
	assert(near.x == 3 and near.y == 3)
	near = Growth.closest(ring, 0, 0)
	assert(near.x == 2 and near.y == 2)
end
