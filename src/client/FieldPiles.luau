local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ResourcePalette = require(script.Parent:WaitForChild("ResourcePalette"))

local FieldPiles = {}
FieldPiles.__index = FieldPiles

local TILE_SIZE = 8
local CUBE = 0.15 * TILE_SIZE
local PER_ITEM = 2
local FLIGHT = 0.2
local STAGGER = 0.15

function FieldPiles.new()
	local folder = Instance.new("Folder")
	folder.Name = "FieldPiles"
	return setmetatable({ folder = folder, cells = {}, random = Random.new() }, FieldPiles)
end

local function items(batches)
	local list = {}
	for _, batch in ipairs(batches) do
		local left = batch.count
		while left > 0 do
			local count = math.min(PER_ITEM, left)
			table.insert(list, { tile = batch.tile, count = count })
			left -= count
		end
	end
	return list
end

function FieldPiles:_centre(board, x, y, height)
	return board:GetPivot() * CFrame.new(x * TILE_SIZE, height, y * TILE_SIZE)
end

function FieldPiles:_spawn(board, level, x, y, height, item)
	local scale = if item.count >= PER_ITEM then 1 + 0.2 * (0.9 + 0.2 * self.random:NextNumber()) else 1
	local cube = Instance.new("Part")
	cube.Name = "PileCube"
	cube.Size = Vector3.one * CUBE * scale
	cube.Material = Enum.Material.SmoothPlastic
	cube.Color = ResourcePalette(level, item.tile, self.random)
	cube.Anchored = true
	cube.CanCollide = false
	cube.CanQuery = false
	cube.CanTouch = false
	local centre = self:_centre(board, x, y, height + cube.Size.Y / 2)
	local offset = Vector3.new(self.random:NextNumber() - 0.5, 0, self.random:NextNumber() - 0.5) * 0.9 * TILE_SIZE
	cube.CFrame = centre
	cube.Parent = self.folder
	local tween = TweenService:Create(cube, TweenInfo.new(0.3 * (self.random:NextNumber() + 0.5),
		Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.05 * self.random:NextNumber()), {
		CFrame = centre + centre:VectorToWorldSpace(offset),
	})
	tween:Play()
	return { part = cube, tile = item.tile, count = item.count }
end

local function fly(part, target, delay)
	task.delay(delay, function()
		if not part.Parent then
			return
		end
		local start = part.Position
		local arc = 0.5 * TILE_SIZE
		local elapsed = 0
		local connection
		connection = RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			local t = math.min(elapsed / FLIGHT, 1)
			local eased = 1 - (1 - t) ^ 2
			local goal = target()
			part.Position = start:Lerp(goal, eased) + Vector3.new(0, arc * math.sin(t * math.pi), 0)
			if t >= 1 then
				connection:Disconnect()
				part:Destroy()
			end
		end)
	end)
end

function FieldPiles:set(board, level, x, y, batches, height, pickupTarget)
	self.folder.Parent = board
	local key = x .. "_" .. y
	local current = self.cells[key] or {}
	local wanted = items(batches)

	local removed = #current - #wanted
	if removed > 0 then
		local leaving = table.move(current, 1, removed, 1, {})
		current = table.move(current, removed + 1, #current, 1, {})
		if pickupTarget then
			local origin = pickupTarget().Position
			table.sort(leaving, function(a, b)
				return (a.part.Position - origin).Magnitude < (b.part.Position - origin).Magnitude
			end)
			for index, item in ipairs(leaving) do
				fly(item.part, function()
					return pickupTarget().Position
				end, STAGGER * (index - 1) / math.max(#leaving, 1))
			end
		else
			for _, item in ipairs(leaving) do
				item.part:Destroy()
			end
		end
	end

	for index = 1, #wanted do
		local have = current[index]
		if have and (have.tile ~= wanted[index].tile or have.count ~= wanted[index].count) then
			have.part:Destroy()
			have = nil
		end
		if not have then
			current[index] = self:_spawn(board, level, x, y, height, wanted[index])
		end
	end
	self.cells[key] = if #current > 0 then current else nil
end

function FieldPiles:clear()
	for _, cell in pairs(self.cells) do
		for _, item in ipairs(cell) do
			item.part:Destroy()
		end
	end
	self.cells = {}
end

return FieldPiles
