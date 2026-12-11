local function decode(grid, empty, field)
	local cells = {}
	local y = 0
	for row in string.gmatch(grid, "[^\n]+") do
		for index = 1, #row do
			local symbol = string.sub(row, index, index)
			if symbol ~= empty then
				table.insert(cells, { x = index - 1, y = y, [field] = tonumber(symbol, 36) })
			end
		end
		y += 1
	end
	return cells
end

return function(size, tiles, resources, blueprints, options, rotation)
	return {
		gridSize = size,
		levelLayout = decode(tiles, "-", "id"),
		resourcesLayout = decode(resources, ".", "level"),
		tiles = blueprints,
		levelOptions = options,
		rotationLayout = rotation,
	}
end
