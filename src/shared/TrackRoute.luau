-- Routes use train-pivot height. Module attachments point forward along local -Z.
local TrackRoute = {}
local POSITION_TOLERANCE = 0.05
local DIRECTION_TOLERANCE = 0.999
local MIN_SEGMENT_LENGTH = 0.001

local function attachment(model, name)
	local item = model:FindFirstChild(name, true)
	return item and item:IsA("Attachment") and item or nil
end

local function orderedChildren(parent, className, attribute, excluded)
	local ordered = {}
	local count = 0
	for _, child in ipairs(parent:GetChildren()) do
		if not child:IsA(className) or (excluded and excluded[child]) then continue end
		local order = child:GetAttribute(attribute)
		if type(order) ~= "number" or order % 1 ~= 0 or order < 1 or ordered[order] then
			return nil, ("%s needs a unique positive integer %s"):format(child.Name, attribute)
		end
		ordered[order] = child
		count += 1
	end
	for index = 1, count do
		if not ordered[index] then return nil, ("%s must start at 1 without gaps"):format(attribute) end
	end
	return ordered
end

function TrackRoute.fromPoints(points, forwards)
	local segments = {}
	local total = 0
	for index, start in ipairs(points) do
		local nextIndex = index % #points + 1
		local delta = points[nextIndex] - start
		local length = delta.Magnitude
		if length > MIN_SEGMENT_LENGTH then
			total += length
			table.insert(segments, {
				Start = start, Delta = delta, Length = length, Finish = total,
				Forward = forwards and forwards[index],
				NextForward = forwards and forwards[nextIndex],
			})
		end
	end
	if #segments < 3 then return nil, "A closed route needs at least three non-zero segments" end
	return { Segments = segments, Length = total }
end

function TrackRoute.sample(route, distance)
	local remaining = distance % route.Length
	for _, segment in ipairs(route.Segments) do
		if remaining < segment.Finish then
			local alpha = (remaining - (segment.Finish - segment.Length)) / segment.Length
			local forward = segment.Delta.Unit
			if segment.Forward and segment.NextForward then
				local tangent = segment.Forward:Lerp(segment.NextForward, alpha)
				if tangent.Magnitude > MIN_SEGMENT_LENGTH then forward = tangent.Unit end
			end
			return segment.Start + segment.Delta * alpha, forward
		end
	end
	local first = route.Segments[1]
	return first.Start, first.Forward or first.Delta.Unit
end

function TrackRoute.fromModules(folder)
	local modules, errorMessage = orderedChildren(folder, "Model", "RouteOrder")
	if not modules then return nil, errorMessage end
	if #modules < 2 then return nil, "At least two track modules are needed" end

	local points, forwards, placements = {}, {}, {}
	local firstConnector, nextConnector
	local function addPoint(frame)
		table.insert(points, frame.Position)
		table.insert(forwards, frame.LookVector)
	end

	for _, model in ipairs(modules) do
		local entry = attachment(model, "TrackIn")
		local exit = attachment(model, "TrackOut")
		if not entry or not exit then return nil, model.Name .. " needs TrackIn and TrackOut attachments" end

		local originalPivot = model:GetPivot()
		local incoming = nextConnector or entry.WorldCFrame
		firstConnector = firstConnector or incoming
		local snappedPivot = incoming * originalPivot:ToObjectSpace(entry.WorldCFrame):Inverse()
		table.insert(placements, { Model = model, Pivot = snappedPivot })
		addPoint(incoming)

		local centerline = model:FindFirstChild("Centerline", true)
		if centerline then
			-- Older Studio previews put the two end connectors under Centerline as well.
			local samples, sampleError = orderedChildren(centerline, "Attachment", "PointOrder", {
				[entry] = true,
				[exit] = true,
			})
			if not samples then return nil, model.Name .. ": " .. sampleError end
			for _, sample in ipairs(samples) do
				addPoint(snappedPivot * originalPivot:ToObjectSpace(sample.WorldCFrame))
			end
		end
		nextConnector = snappedPivot * originalPivot:ToObjectSpace(exit.WorldCFrame)
	end

	if (nextConnector.Position - firstConnector.Position).Magnitude > POSITION_TOLERANCE
		or nextConnector.LookVector:Dot(firstConnector.LookVector) < DIRECTION_TOLERANCE
		or nextConnector.UpVector:Dot(firstConnector.UpVector) < DIRECTION_TOLERANCE then
		return nil, "The last TrackOut must close at the first TrackIn with matching orientation"
	end

	local route, routeError = TrackRoute.fromPoints(points, forwards)
	if not route then return nil, routeError end
	for _, placement in ipairs(placements) do placement.Model:PivotTo(placement.Pivot) end
	return route
end

return TrackRoute
