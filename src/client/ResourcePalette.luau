-- Cube colours per resource, from the original ResourceItem palette.
local byKey = {
	bamboo_v1 = { "66820D", "9EB01C", "B4AD05" },
	bamboo_v2 = { "66820D", "9EB01C", "55A142" },
	bamboo_v3 = { "55A142", "53B03B", "00A12D", "7DC500" },
	cactus_v1 = { "9EB01C", "66820D" },
	cactus_v2 = { "938D03", "B4AD05" },
	crystal = { "AC3EB0", "E76ADA" },
	diamond = { "6BB9E5", "66D6F3" },
	emerald = { "00A12D", "3BA459" },
	gold = { "BF7C00" },
	gold_hamster = { "BF7C00" },
	green_tree = { "3BA459", "55A142", "68C551", "53B03B" },
	mushroom_v1 = { "AD97D1", "8874E9", "846529" },
	mushroom_v2 = { "4C9EB4", "66D6F3", "846529" },
	red_tree = { "AE2A4C" },
	ruby = { "BE1501", "C83B2A" },
	sand_stone = { "FFAA4A", "D08634" },
	sand_stone_v2 = { "FF8837", "F1AA6E" },
	sand_stone_v3 = { "EC6927", "E57144" },
	sand_stone_v4 = { "FFAA4A", "FACD78" },
	sand_stone_v5 = { "DA8A37", "FFA034" },
	stone_asian_v1 = { "898989", "909090", "A8A8A8" },
	stone_asian_v2 = { "B29762", "AB8C4B", "BEA87D" },
	stone_grey = { "898989", "909090", "A8A8A8" },
	stone_ice = { "71BFD4", "66D6F3" },
	stone_ice_v2 = { "0E83FF", "40A0FF" },
	stone_magicforest_v1 = { "E78375", "C37E86" },
	stone_magicforest_v2 = { "8874E9", "624C9F" },
	stone_magma_v1 = { "333333", "FF522F", "C83B2A" },
	stone_magma_v2 = { "333333", "FF522F", "C83B2A", "CF0001" },
	stone_magma_v3 = { "EC6927", "4F2110", "60201A" },
	stone_round_v1 = { "907A5B", "898989" },
	stone_sharp_v1 = { "C05856", "532423", "8D3431" },
	stone_sharp_v2 = { "532423", "AC645F", "7E4341" },
	stone_snow = { "E3E4E5", "BAD1E9" },
	tree_asian_v1 = { "55A142", "A1743F", "66820D" },
	tree_asian_v2 = { "F3BB52", "FFC41C", "846529" },
	tree_asian_v3 = { "E54452", "FF7566", "846529" },
	tree_dead_v1 = { "895328", "623919" },
	tree_palm_v1 = { "7DC500", "53B03B", "846529" },
	tree_palm_v2 = { "B4AD05", "9EB01C", "846529" },
	tree_palm_v3 = { "00A12D", "53B03B", "846529" },
	tree_spruce_skinny_v1 = { "895328", "5C63C0", "4D4CB9" },
	tree_spruce_skinny_v2 = { "895328", "624C9F", "5C63C0" },
	tree_spruce_skinny_v3 = { "895328", "AC3EB0", "AD5799" },
	tree_spruce_wide_v1 = { "895328", "328472", "FFFFFF" },
	tree_spruce_wide_v2 = { "FFFFFF", "3498E0", "895328" },
	tree_spruce_wide_v3 = { "895328", "4D4CB9", "FFFFFF" },
	tree_volcanic_v1 = { "E57144", "EC6927", "895328" },
	tree_volcanic_v2 = { "C0462D", "FF522F", "D6A37B" },
	yellow_tree = { "D4A518" },
}

local byName = {
	["Bamboo V2"] = "bamboo_v2",
	["Bamboo V3"] = "bamboo_v3",
	["Bamboo_V1"] = "bamboo_v1",
	["Cactus_V1"] = "cactus_v1",
	["Cactus_V2"] = "cactus_v2",
	["Crystal"] = "crystal",
	["Diamond"] = "diamond",
	["Emerald"] = "emerald",
	["Gold"] = "gold",
	["Gold With Hamster"] = "gold",
	["Green Tree"] = "green_tree",
	["Mushroom V1"] = "mushroom_v1",
	["Mushroom V2"] = "mushroom_v2",
	["Palm"] = "tree_palm_v1",
	["Palm V2"] = "tree_palm_v2",
	["Palm V3"] = "tree_palm_v3",
	["Red Tree"] = "red_tree",
	["Ruby"] = "ruby",
	["Spurce Skinny"] = "tree_spruce_skinny_v1",
	["Spurce Skinny V2"] = "tree_spruce_skinny_v2",
	["Spurce Skinny V3"] = "tree_spruce_skinny_v3",
	["Spurce Winter"] = "tree_spruce_wide_v1",
	["Spurce Winter V2"] = "tree_spruce_wide_v2",
	["Spurce Winter V3"] = "tree_spruce_wide_v3",
	["Stone Asian V1"] = "stone_asian_v1",
	["Stone Asian V2"] = "stone_asian_v2",
	["Stone Black"] = "stone_black",
	["Stone Grey"] = "stone_grey",
	["Stone Ice"] = "stone_ice",
	["Stone Ice V2"] = "stone_ice_v2",
	["Stone MagicForest V1"] = "stone_magicforest_v1",
	["Stone MagicForest V2"] = "stone_magicforest_v2",
	["Stone Sand"] = "sand_stone",
	["Stone Sand V3"] = "sand_stone_v3",
	["Stone Sand V4"] = "sand_stone_v4",
	["Stone Sand V5"] = "sand_stone_v5",
	["Stone Sand_V2"] = "sand_stone_v2",
	["Stone Sharp V2"] = "stone_sharp_v2",
	["Stone Snow"] = "stone_snow",
	["Stone_Magma V1"] = "stone_magma_v1",
	["Stone_Magma V2"] = "stone_magma_v2",
	["Stone_Magma V3"] = "stone_magma_v3",
	["Stone_Round_V1"] = "stone_round_v1",
	["Stone_Sharp_V1"] = "stone_sharp_v1",
	["Tree Dead V1"] = "tree_dead_v1",
	["Tree_Asian V1"] = "tree_asian_v1",
	["Tree_Asian V2"] = "tree_asian_v2",
	["Tree_Asian V3"] = "tree_asian_v3",
	["Tree_Volcanic V1"] = "tree_volcanic_v1",
	["Tree_Volcanic V2"] = "tree_volcanic_v2",
	["Yellow Tree"] = "yellow_tree",
}

local cache = {}
local fallback = { Color3.fromHex("00F0FF") }

local function palette(blueprint)
	local first = if type(blueprint) == "table" then blueprint[1] else blueprint
	if type(first) ~= "string" then
		return fallback
	end
	if cache[first] then
		return cache[first]
	end
	local name = string.gsub(string.match(first, "[^/]*$"), " Tile Blueprint$", "")
	local hexes = byKey[byName[name] or ""]
	local colors = fallback
	if hexes then
		colors = {}
		for _, hex in ipairs(hexes) do
			table.insert(colors, Color3.fromHex(hex))
		end
	end
	cache[first] = colors
	return colors
end

return function(level, tile, random)
	local colors = palette(level and level.tiles[tile])
	return colors[(random or Random.new()):NextInteger(1, #colors)]
end
