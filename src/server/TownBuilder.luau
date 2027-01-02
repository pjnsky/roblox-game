--!strict
-- 카툰풍 동네 맵을 코드로 만든다: 집 8채, 음식점, 건물, 오를 수 있는 나무, 쓰레기통
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

export type FoodSpot = { source: string, part: Part }
export type Town = { map: Folder, homeBases: { CFrame }, foodSpots: { FoodSpot } }

local TownBuilder = {}

local TOWN_SIZE = 320
local PLASTIC = Enum.Material.SmoothPlastic
local WHITE = Color3.fromRGB(255, 252, 244)
local WOOD = Color3.fromRGB(156, 104, 62)

local PASTELS = {
	Color3.fromRGB(255, 158, 158),
	Color3.fromRGB(255, 208, 120),
	Color3.fromRGB(150, 214, 160),
	Color3.fromRGB(140, 196, 250),
	Color3.fromRGB(198, 168, 248),
	Color3.fromRGB(255, 176, 216),
	Color3.fromRGB(130, 220, 214),
	Color3.fromRGB(250, 226, 130),
}

local RESTAURANTS = { { "🍜 호로록 라면", -45, -30 }, { "🍗 바삭 치킨", 45, -30 }, { "🍙 돌돌 김밥", -45, 30 }, { "🍣 반짝 초밥", 45, 30 } }
local BUILDINGS = { { "🏫 학교", -95, -32 }, { "🏥 병원", 95, -32 }, { "📚 도서관", -95, 32 }, { "🏢 회사", 95, 32 } }
local TREES = { { -20, -64 }, { 20, -64 }, { -20, 64 }, { 20, 64 }, { -70, -62 }, { 70, 62 }, { -134, 0 }, { 134, 0 } }
local TRASH_CANS = { { -24, -14 }, { 24, 14 }, { -70, -14 }, { 70, 14 }, { -118, 14 }, { 118, -14 }, { 0, -50 }, { 0, 50 }, { -70, 62 }, { 70, -62 } }

local function addPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = PLASTIC
	part.Parent = parent
	return part
end

local function addSign(parent: Instance, text: string, size: Vector3, cframe: CFrame, color: Color3)
	local sign = addPart(parent, "Sign", size, cframe, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = WHITE
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
end

-- base의 앞쪽(-Z)이 마당 입구다.
local function buildHome(parent: Instance, base: CFrame, color: Color3)
	addPart(parent, "Yard", Vector3.new(40, 0.4, 40), base * CFrame.new(0, 0.2, 0), Color3.fromRGB(190, 236, 150))
	addPart(parent, "House", Vector3.new(22, 12, 10), base * CFrame.new(0, 6.4, 14), color)
	addPart(parent, "Roof", Vector3.new(25, 2, 13), base * CFrame.new(0, 13.4, 14), Color3.fromRGB(232, 92, 84))
	addPart(parent, "RoofTop", Vector3.new(17, 2, 9), base * CFrame.new(0, 15.4, 14), Color3.fromRGB(232, 92, 84))
	addPart(parent, "Door", Vector3.new(4, 7, 0.4), base * CFrame.new(0, 3.9, 8.9), WOOD)
	for _, side in { -1, 1 } do
		addPart(parent, "HouseWindow", Vector3.new(4, 4, 0.4), base * CFrame.new(side * 7, 7, 8.9), Color3.fromRGB(190, 236, 255))
		addPart(parent, "SideFence", Vector3.new(0.8, 3, 39), base * CFrame.new(side * 19.6, 1.9, 0), WHITE)
		addPart(parent, "FrontFence", Vector3.new(11, 3, 0.8), base * CFrame.new(side * 14, 1.9, -19.6), WHITE)
	end
end

-- 음식 자리는 투명한 파트다. 여기에 안내와 음식 그림을 붙인다.
local function addFoodSpot(spots: { FoodSpot }, parent: Instance, source: string, cframe: CFrame)
	local part = addPart(parent, "FoodSpot", Vector3.new(2, 2, 2), cframe, WHITE)
	part.Transparency = 1
	part.CanCollide = false
	table.insert(spots, { source = source, part = part })
end

-- 가게와 건물의 입구가 가운데 큰길(z = 0)을 보게 한다.
local function faceStreet(x: number, z: number): CFrame
	return CFrame.new(x, 0, z) * CFrame.Angles(0, if z < 0 then math.pi else 0, 0)
end

local function buildRestaurant(parent: Instance, spots: { FoodSpot }, name: string, base: CFrame, color: Color3)
	addPart(parent, "Restaurant", Vector3.new(24, 14, 14), base * CFrame.new(0, 7, 3), color)
	addPart(parent, "RestaurantRoof", Vector3.new(26, 1.6, 16), base * CFrame.new(0, 14.8, 3), WHITE)
	addSign(parent, name, Vector3.new(20, 4, 0.6), base * CFrame.new(0, 11, -4.3), Color3.fromRGB(232, 92, 84))
	addPart(parent, "FoodCounter", Vector3.new(16, 3, 2.5), base * CFrame.new(0, 1.5, -6.5), WOOD)
	for stripe = -4, 4 do
		addPart(parent, "Awning", Vector3.new(2.2, 0.4, 5), base * CFrame.new(stripe * 2.2, 8.4, -6.4), if stripe % 2 == 0 then WHITE else color)
	end
	addFoodSpot(spots, parent, "restaurant", base * CFrame.new(0, 4.5, -6.5))
end

local function buildTallBuilding(parent: Instance, spots: { FoodSpot }, name: string, base: CFrame, color: Color3)
	addPart(parent, "TallBuilding", Vector3.new(24, 34, 20), base * CFrame.new(0, 17, 4), color)
	for floor = 0, 2 do
		for _, x in { -8, 0, 8 } do
			addPart(parent, "BuildingWindow", Vector3.new(4, 4, 0.4), base * CFrame.new(x, 15 + floor * 7, -6.1), Color3.fromRGB(190, 236, 255))
		end
	end
	addSign(parent, name, Vector3.new(16, 4, 0.6), base * CFrame.new(0, 10, -6.3), Color3.fromRGB(80, 120, 200))
	addPart(parent, "BuildingDoor", Vector3.new(6, 7, 0.4), base * CFrame.new(0, 3.5, -6.1), WOOD)
	addPart(parent, "SnackTable", Vector3.new(4, 2.4, 2), base * CFrame.new(7, 1.2, -8), WHITE)
	addFoodSpot(spots, parent, "building", base * CFrame.new(7, 3.8, -8))
end

local function buildTree(parent: Instance, spots: { FoodSpot }, x: number, z: number)
	local base = CFrame.new(x, 0, z)
	addPart(parent, "Trunk", Vector3.new(3, 20, 3), base * CFrame.new(0, 10, 0), WOOD)
	addPart(parent, "TreeDeck", Vector3.new(11, 0.8, 11), base * CFrame.new(0, 19.6, 0), WOOD)
	-- TrussPart는 Roblox 캐릭터가 바로 타고 오를 수 있는 사다리다. 발판 바깥쪽에 붙여 머리가 걸리지 않게 한다.
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, 22, 2)
	ladder.CFrame = base * CFrame.new(0, 11, -6.6)
	ladder.Color = Color3.fromRGB(255, 208, 120)
	ladder.Parent = parent
	for _, offset in { Vector3.new(0, 31, 0), Vector3.new(-5, 28, 4), Vector3.new(5, 28, 4) } do
		local leaves = addPart(parent, "Leaves", Vector3.new(11, 11, 11), base * CFrame.new(offset), Color3.fromRGB(112, 200, 104))
		leaves.Shape = Enum.PartType.Ball
		leaves.CanCollide = false
	end
	addFoodSpot(spots, parent, "tree", base * CFrame.new(3, 21.6, 2))
end

local function buildTrashCan(parent: Instance, spots: { FoodSpot }, x: number, z: number)
	local base = CFrame.new(x, 0, z)
	addPart(parent, "TrashCan", Vector3.new(3, 4, 3), base * CFrame.new(0, 2, 0), Color3.fromRGB(104, 150, 120))
	addPart(parent, "TrashLid", Vector3.new(3.5, 0.5, 3.5), base * CFrame.new(0, 4.25, 0), Color3.fromRGB(72, 112, 88))
	addFoodSpot(spots, parent, "trash", base * CFrame.new(0, 5.2, 0))
end

local function buildBoundary(parent: Instance)
	local edge = TOWN_SIZE / 2
	for _, side in { -edge, edge } do
		for _, wall in {
			addPart(parent, "Boundary", Vector3.new(TOWN_SIZE, 120, 2), CFrame.new(0, 60, side), WHITE),
			addPart(parent, "Boundary", Vector3.new(2, 120, TOWN_SIZE), CFrame.new(side, 60, 0), WHITE),
		} do
			wall.Transparency = 1
			wall.CastShadow = false
		end
	end
end

function TownBuilder.build(): Town
	-- Studio 기본 Baseplate의 바닥과 스폰은 동네와 겹치므로 실행 중에만 치운다.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local default = Workspace:FindFirstChild(name)
		if default then
			default:Destroy()
		end
	end
	Lighting.ClockTime = 13
	Lighting.Brightness = 2.5

	local map = Instance.new("Folder")
	map.Name = "PoopTown"
	local foodSpots: { FoodSpot } = {}
	local homeBases: { CFrame } = {}

	addPart(map, "Ground", Vector3.new(TOWN_SIZE, 4, TOWN_SIZE), CFrame.new(0, -2, 0), Color3.fromRGB(142, 212, 112))
	addPart(map, "MainStreet", Vector3.new(TOWN_SIZE, 0.1, 18), CFrame.new(0, 0.05, 0), Color3.fromRGB(236, 214, 170))
	addPart(map, "CrossStreet", Vector3.new(14, 0.12, 190), CFrame.new(0, 0.06, 0), Color3.fromRGB(236, 214, 170))
	for _, z in { -84, 84 } do
		addPart(map, "HomeStreet", Vector3.new(TOWN_SIZE, 0.1, 14), CFrame.new(0, 0.05, z), Color3.fromRGB(236, 214, 170))
	end
	buildBoundary(map)

	for index, x in { -108, -36, 36, 108 } do
		for row, z in { -118, 118 } do
			-- 마당 입구가 동네 가운데를 보게 한다.
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, if z < 0 then math.pi else 0, 0)
			buildHome(map, base, PASTELS[(index - 1) * 2 + row])
			table.insert(homeBases, base)
		end
	end
	for index, item in RESTAURANTS do
		buildRestaurant(map, foodSpots, item[1] :: string, faceStreet(item[2] :: number, item[3] :: number), PASTELS[index])
	end
	for index, item in BUILDINGS do
		buildTallBuilding(map, foodSpots, item[1] :: string, faceStreet(item[2] :: number, item[3] :: number), PASTELS[index + 4])
	end
	for _, spot in TREES do
		buildTree(map, foodSpots, spot[1], spot[2])
	end
	for _, spot in TRASH_CANS do
		buildTrashCan(map, foodSpots, spot[1], spot[2])
	end

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "TownSpawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(12, 0.4, 12)
	spawnPad.CFrame = CFrame.new(0, 0.2, 0)
	spawnPad.Color = Color3.fromRGB(255, 208, 120)
	spawnPad.Material = PLASTIC
	spawnPad.Parent = map

	map.Parent = Workspace
	return { map = map, homeBases = homeBases, foodSpots = foodSpots }
end

return TownBuilder
