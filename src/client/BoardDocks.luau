local BoardDocks = {}
local TILE_SIZE = 8

local function position(model, board, x, y)
	if type(x) == "number" and type(y) == "number" then
		model:PivotTo(board:GetPivot() * CFrame.new(x * TILE_SIZE, 0, y * TILE_SIZE))
	end
end

function BoardDocks.update(board, player, templates)
	local station = board:FindFirstChild("SellingStation")
	if station then
		position(station, board, player:GetAttribute("StationX"), player:GetAttribute("StationY"))
	end

	local building = board:FindFirstChild("TNTBuilding")
	if player:GetAttribute("TNTState") == "OFFER" then
		local template = templates:FindFirstChild("TNTBuilding")
		if not building and template then
			building = template:Clone()
			building.Parent = board
		end
		if building then
			position(building, board, player:GetAttribute("TNTBuildingX"), player:GetAttribute("TNTBuildingY"))
		end
	elseif building then
		building:Destroy()
	end
end

return BoardDocks
