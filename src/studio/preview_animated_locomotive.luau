-- Run in edit mode in a separate Studio copy after importing the four FBX files from PR #6.
-- Import as separate MeshParts without merging meshes. Set the import scale so the
-- centre spacing of wheels 1 and 3 is 4.95 studs. Preserve the body origin and -Z forward.
local workspace = game:GetService("Workspace")
local prototype = assert(workspace:FindFirstChild("TrainMinerPrototype"), "Open the Train Miner place first")
local train = assert(prototype:FindFirstChild("Train"), "Train is missing")
assert(train:IsA("Model") and not train:FindFirstChild("AnimatedLocomotive"), "Use a fresh copy with the original train")
local pivot = train:GetPivot()

local function imported(name)
	local object = workspace:FindFirstChild(name)
	assert(object and (object:IsA("Model") or object:IsA("MeshPart")), "Missing import: " .. name)
	return object
end

local function normalized(name)
	return string.lower(name):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
end

local function namedPart(root, name)
	local key = normalized(name)
	for _, part in ipairs(root:GetDescendants()) do
		if part:IsA("MeshPart") and normalized(part.Name) == key then return part end
	end
	error(("Missing separate mesh %q in %s"):format(name, root.Name))
end

local function anchor(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

local bodySource = imported("LocomotiveBody")
local sawSource = imported("SawBlade")
local rig = Instance.new("Model")
rig.Name = "AnimatedLocomotive"

local axleZ = { -3.60, -1.35, 1.35 }
for _, side in ipairs({ { "WheelAxleLeft", "-1", -2.05 }, { "WheelAxleRight", "+1", 2.05 } }) do
	local sideSource = imported(side[1])
	local first = namedPart(sideSource, "Wheel " .. side[2] .. " 1")
	local last = namedPart(sideSource, "Wheel " .. side[2] .. " 3")
	local displacement = last.Position - first.Position
	assert((displacement - Vector3.new(0, 0, 4.95)).Magnitude < 0.15,
		"Wheel import must preserve the 4.95-stud spacing and Roblox local -Z forward. Check scale and axes.")
	for index, z in ipairs(axleZ) do
		local wheel = namedPart(sideSource, "Wheel " .. side[2] .. " " .. index)
		local hub = namedPart(sideSource, "Brass wheel hub " .. side[2] .. " " .. index)
		local axle = Instance.new("Model")
		axle.Name = side[1] .. "_" .. index
		local axleWorld = pivot * CFrame.new(side[3], 0.92, z)
		local sourceFrame = CFrame.new(wheel.Position)
		for _, part in ipairs({ wheel, hub }) do
			local copy = part:Clone()
			copy.CFrame = axleWorld * sourceFrame:ToObjectSpace(part.CFrame)
			anchor(copy)
			copy.Parent = axle
		end
		axle.WorldPivot = axleWorld
		axle:SetAttribute("WheelRadius", 1.02)
		axle.Parent = rig
	end
end

local body = bodySource:Clone()
body.Name = "Body"
body:PivotTo(pivot)
body.Parent = rig

local disc = namedPart(sawSource, "Saw steel disc")
local cutter = Instance.new("Model")
cutter.Name = "Cutter"
local cutterWorld = pivot * CFrame.new(0, 2.82, -6.23)
local sourceFrame = CFrame.new(disc.Position)
for _, part in ipairs(sawSource:GetDescendants()) do
	if part:IsA("MeshPart") then
		local copy = part:Clone()
		copy.CFrame = cutterWorld * sourceFrame:ToObjectSpace(part.CFrame)
		if part == disc then copy.Name = "CutterDisc" end
		anchor(copy)
		copy.Parent = cutter
	end
end
cutter.WorldPivot = cutterWorld
cutter.Parent = rig
for _, part in ipairs(rig:GetDescendants()) do
	if part:IsA("BasePart") then anchor(part) end
end
rig.WorldPivot = pivot
rig.Parent = train

-- Preserve the old parts in this copy; the runtime uses the new rig when available.
for _, name in ipairs({ "Locomotive", "SawModule" }) do
	local old = train:FindFirstChild(name)
	if old then
		for _, part in ipairs(old:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Transparency = 1
				anchor(part)
			end
		end
	end
end
for _, name in ipairs({ "LocomotiveBody", "WheelAxleLeft", "WheelAxleRight", "SawBlade" }) do
	imported(name).Parent = game:GetService("ServerStorage")
end
print("Train Miner: mounted six independent axles and the front cutter.")
