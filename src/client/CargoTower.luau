local TweenService = game:GetService("TweenService")

local ResourcePalette = require(script.Parent:WaitForChild("ResourcePalette"))

local CargoTower = {}
CargoTower.__index = CargoTower

local CUBE = 8 * 0.12
local LAYER = 25
local MAX_VISIBLE = 1250
local DECK_HEIGHT = 1.15
local NEUTRAL = Color3.fromHex("D4BA85")

function CargoTower.new(wagon)
	local stack = Instance.new("Model")
	stack.Name = "CargoTower"
	stack.WorldPivot = wagon:GetPivot()
	stack.Parent = wagon

	local highlight = Instance.new("Highlight")
	highlight.Name = "FullCargoWarning"
	highlight.Adornee = stack
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromHex("F8B74F")
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = stack
	return setmetatable({wagon = wagon, stack = stack, cubes = {}, highlight = highlight, random = Random.new()}, CargoTower)
end

function CargoTower:_sell(station)
	local payload = self.stack:Clone()
	local pulse = payload:FindFirstChild("FullCargoWarning")
	if pulse then pulse:Destroy() end
	payload.Parent = workspace
	local start = payload:GetPivot()
	local target = station:GetPivot().Position + Vector3.new(0, 7, 0)
	local position = Instance.new("CFrameValue")
	position.Value = start
	position:GetPropertyChangedSignal("Value"):Connect(function()
		payload:PivotTo(position.Value)
	end)
	local tween = TweenService:Create(position, TweenInfo.new(0.27, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Value = start.Rotation + target,
	})
	tween.Completed:Once(function()
		payload:Destroy()
		position:Destroy()
	end)
	tween:Play()
end

local function slotTiles(types, count)
	local tiles = {}
	for _, entry in ipairs(types or {}) do
		for _ = 1, entry.count do
			if #tiles >= count then
				return tiles
			end
			table.insert(tiles, entry.tile or false)
		end
	end
	return tiles
end

function CargoTower:update(count, capacity, unlimited, station, types, level)
	local visibleCount = math.clamp(count, 0, MAX_VISIBLE)
	local tiles = slotTiles(types, visibleCount)
	if visibleCount == 0 and #self.cubes >= 5 and station then
		self:_sell(station)
	end
	for index = #self.cubes, visibleCount + 1, -1 do
		self.cubes[index]:Destroy()
		self.cubes[index] = nil
	end
	for index = #self.cubes + 1, visibleCount do
		local slot = index - 1
		local cube = Instance.new("Part")
		cube.Name = "ResourceCube"
		cube.Size = Vector3.one * CUBE * 0.95
		cube.Material = Enum.Material.SmoothPlastic
		cube.Anchored = true
		cube.CanCollide = false
		cube.CanQuery = false
		cube.CanTouch = false
		cube.CFrame = self.wagon:GetPivot() * CFrame.new(
			(slot % 5 - 2) * CUBE,
			DECK_HEIGHT + (math.floor(slot / LAYER) + 0.5) * CUBE,
			(math.floor(slot / 5) % 5 - 2) * CUBE
		)
		cube.Parent = self.stack
		self.cubes[index] = cube
	end
	for index, cube in ipairs(self.cubes) do
		local tile = tiles[index] or false
		if cube:GetAttribute("Tile") ~= tile or not cube:GetAttribute("Colored") then
			cube.Color = if tile then ResourcePalette(level, tile, self.random) else NEUTRAL
			cube:SetAttribute("Tile", tile)
			cube:SetAttribute("Colored", true)
		end
	end
	self.highlight.Enabled = not unlimited and capacity > 0 and count >= capacity
end

function CargoTower:pulse(now)
	if self.highlight.Enabled then
		self.highlight.OutlineTransparency = 0.25 + 0.25 * math.sin(now * 7)
	end
end

return CargoTower
