-- The server owns train movement so every client sees the same lap and resource hits.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TrackRoute = require(ReplicatedStorage:WaitForChild("TrainMiner"):WaitForChild("Shared"):WaitForChild("TrackRoute"))
local prototype = workspace:WaitForChild("TrainMinerPrototype")
local train = prototype:WaitForChild("Train")
-- Older scene snapshots can run without the separately imported saw mount.
local sawModule = train:FindFirstChild("SawModule")
local blade = sawModule and sawModule:FindFirstChild("SawBlade")
local hub = sawModule and sawModule:FindFirstChild("SawHub")
local animateSaw = blade and blade:IsA("BasePart") and hub and hub:IsA("BasePart")
local teeth = {}
if animateSaw then
	for _, item in ipairs(sawModule:GetChildren()) do
		if item:IsA("BasePart") and item.Name:match("^SawTooth_") then
			table.insert(teeth, item)
		end
	end
end

local sawColors = {
	[1] = Color3.fromRGB(205, 228, 235), [2] = Color3.fromRGB(64, 204, 235),
	[3] = Color3.fromRGB(255, 189, 67), [4] = Color3.fromRGB(255, 110, 83),
	[5] = Color3.fromRGB(189, 112, 255),
}

local points = {
	Vector3.new(-18, 1.05, -11), Vector3.new(0, 1.05, -16), Vector3.new(18, 1.05, -11),
	Vector3.new(22, 1.05, 0), Vector3.new(18, 1.05, 11), Vector3.new(0, 1.05, 16),
	Vector3.new(-18, 1.05, 11), Vector3.new(-22, 1.05, 0),
}

local route = assert(TrackRoute.fromPoints(points))
local wagons = {}
local modules = prototype:FindFirstChild("TrackModules")
if modules then
	local modularRoute, reason = TrackRoute.fromModules(modules)
	if modularRoute then
		route = modularRoute
		local trainPivot = train:GetPivot()
		for _, child in ipairs(train:GetChildren()) do
			if child:IsA("Model") and child.Name:match("^WoodWagon_%d+$") then
				local offset = trainPivot:PointToObjectSpace(child:GetPivot().Position).Z
				table.insert(wagons, { Model = child, Offset = offset })
			end
		end
	else
		warn("Train Miner track modules: " .. reason .. ". Using the starter route.")
	end
end

local distance = 0
local sawSpin = 0
RunService.Heartbeat:Connect(function(deltaTime)
	local speed = prototype:GetAttribute("TrainSpeed") or 8
	distance += speed * deltaTime
	local position, direction = TrackRoute.sample(route, distance)
	prototype:SetAttribute("TrainLap", math.floor(distance / route.Length))
	train:PivotTo(CFrame.lookAt(position, position + direction))
	for _, wagon in ipairs(wagons) do
		local wagonPosition, wagonDirection = TrackRoute.sample(route, distance - wagon.Offset)
		wagon.Model:PivotTo(CFrame.lookAt(wagonPosition, wagonPosition + wagonDirection))
	end
	if not animateSaw then return end
	sawSpin = (sawSpin + deltaTime * (16 + speed * 0.4)) % (2 * math.pi)
	local level = prototype:GetAttribute("SawLevel") or 1
	local radius = 1.8 + math.clamp(level - 1, 0, 6) * 0.13
	local color = sawColors[level] or sawColors[5]
	blade.Size = Vector3.new(0.34, radius * 2, radius * 2)
	blade.Color = color
	local pivot = train:GetPivot()
	local center = pivot * CFrame.new(0, 3.05, -7.25)
	local spin = CFrame.Angles(0, 0, sawSpin)
	blade.CFrame = center * spin * CFrame.Angles(math.pi / 2, 0, 0)
	hub.CFrame = center * spin * CFrame.new(0, 0, -0.24) * CFrame.Angles(math.pi / 2, 0, 0)
	for index, tooth in ipairs(teeth) do
		local angle = (index - 1) / #teeth * math.pi * 2
		tooth.CFrame = center * spin * CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius, -0.12) * CFrame.Angles(0, 0, angle)
	end
end)
