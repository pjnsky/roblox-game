--!strict
-- 카툰풍 동네 맵을 코드로 만든다: 팀 집 2채, 음식점, 건물, 가지 계단으로 오르는 나무, 쓰레기통
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any

export type FoodSpot = { source: string, part: Part }
export type Town = { map: Folder, homeBases: { CFrame }, homeModels: { Model }, foodSpots: { FoodSpot } }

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

-- 집 벽 색: 1번은 빨강팀, 2번은 파랑팀
local TEAM_WALLS = { Color3.fromRGB(255, 150, 150), Color3.fromRGB(140, 196, 250) }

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

-- 세워진 원기둥. Roblox 원기둥은 X축으로 누워 있어서 90도 돌려 세운다.
local function addCylinder(parent: Instance, name: string, height: number, width: number, cframe: CFrame, color: Color3): Part
	local part = addPart(parent, name, Vector3.new(height, width, width), cframe * CFrame.Angles(0, 0, math.pi / 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- 안으로 걸어 들어갈 수 있는 빈 상자. 앞쪽(-Z) 가운데에 문이 뚫려 있고 양옆은 유리창이다. 지붕은 따로 얹는다.
local function buildRoom(parent: Instance, name: string, size: Vector3, base: CFrame, color: Color3)
	local width, height, depth = size.X, size.Y, size.Z
	local doorWidth, doorHeight = 8, 8
	local sideWidth = (width - doorWidth) / 2
	local front = -depth / 2 + 0.5

	addPart(parent, name, Vector3.new(width, height, 1), base * CFrame.new(0, height / 2, depth / 2 - 0.5), color)
	addPart(parent, name, Vector3.new(width, height - doorHeight, 1), base * CFrame.new(0, (height + doorHeight) / 2, front), color)
	for _, side in { -1, 1 } do
		local x = side * (doorWidth + sideWidth) / 2
		addPart(parent, name, Vector3.new(1, height, depth - 2), base * CFrame.new(side * (width / 2 - 0.5), height / 2, 0), color)
		addPart(parent, name, Vector3.new(sideWidth, 3, 1), base * CFrame.new(x, 1.5, front), color)
		local glass = addPart(parent, "ShopWindow", Vector3.new(sideWidth, doorHeight - 3, 0.4), base * CFrame.new(x, (doorHeight + 3) / 2, front), Color3.fromRGB(190, 236, 255))
		glass.Transparency = 0.6
		addPart(parent, "DoorFrame", Vector3.new(0.6, doorHeight, 1.3), base * CFrame.new(side * (doorWidth / 2 + 0.3), doorHeight / 2, front), WOOD)
	end
	addPart(parent, "RoomFloor", Vector3.new(width - 1, 0.3, depth - 1), base * CFrame.new(0, 0.15, 0), Color3.fromRGB(240, 214, 170)).Material = Enum.Material.WoodPlanks

	local lamp = addPart(parent, "Lamp", Vector3.new(4, 0.4, 4), base * CFrame.new(0, height - 0.3, 0), WHITE)
	lamp.Material = Enum.Material.Neon
	local light = Instance.new("PointLight")
	light.Range = 24
	light.Brightness = 1.2
	light.Parent = lamp
end

local function buildRestaurant(parent: Instance, spots: { FoodSpot }, name: string, base: CFrame, color: Color3)
	buildRoom(parent, "Restaurant", Vector3.new(24, 14, 14), base * CFrame.new(0, 0, 3), color)
	addPart(parent, "RestaurantRoof", Vector3.new(26, 1.6, 16), base * CFrame.new(0, 14.8, 3), WHITE)
	addSign(parent, name, Vector3.new(20, 4, 0.6), base * CFrame.new(0, 11, -4.3), Color3.fromRGB(232, 92, 84))
	for stripe = -4, 4 do
		addPart(parent, "Awning", Vector3.new(2.2, 0.4, 5), base * CFrame.new(stripe * 2.2, 8.4, -6.5), if stripe % 2 == 0 then WHITE else color)
	end

	-- 가게 안: 음식이 놓인 계산대와 손님 식탁
	addPart(parent, "FoodCounter", Vector3.new(12, 3, 2.5), base * CFrame.new(0, 1.8, 5), WOOD)
	addPart(parent, "CounterTop", Vector3.new(12.6, 0.3, 3), base * CFrame.new(0, 3.45, 5), WHITE)
	for _, side in { -1, 1 } do
		local setting = base * CFrame.new(side * 7.6, 0.3, 0.2)
		addCylinder(parent, "TableLeg", 2.2, 0.8, setting * CFrame.new(0, 1.1, 0), WOOD)
		addCylinder(parent, "TableTop", 0.3, 3.6, setting * CFrame.new(0, 2.35, 0), WHITE)
		for _, seat in { -1, 1 } do
			addCylinder(parent, "Stool", 1.4, 1.4, setting * CFrame.new(seat * 2.5, 0.7, 0), Color3.fromRGB(232, 92, 84))
		end
	end
	addFoodSpot(spots, parent, "restaurant", base * CFrame.new(0, 4.8, 5))
end

local function buildTallBuilding(parent: Instance, spots: { FoodSpot }, name: string, base: CFrame, color: Color3)
	-- 1층만 비어 있고 위층은 막힌 블록이다.
	buildRoom(parent, "TallBuilding", Vector3.new(24, 12, 20), base * CFrame.new(0, 0, 4), color)
	addPart(parent, "TallBuilding", Vector3.new(24, 22, 20), base * CFrame.new(0, 23, 4), color)
	for floor = 0, 2 do
		for _, x in { -8, 0, 8 } do
			addPart(parent, "BuildingWindow", Vector3.new(4, 4, 0.4), base * CFrame.new(x, 15 + floor * 7, -6.1), Color3.fromRGB(190, 236, 255))
		end
	end
	addSign(parent, name, Vector3.new(16, 3.6, 0.6), base * CFrame.new(0, 10.1, -6.3), Color3.fromRGB(80, 120, 200))

	-- 1층 로비: 깔개, 간식 탁자, 양옆 소파
	addPart(parent, "Rug", Vector3.new(8, 0.1, 13), base * CFrame.new(0, 0.35, 2), Color3.fromRGB(232, 92, 84))
	addPart(parent, "SnackTable", Vector3.new(7, 2.4, 3), base * CFrame.new(0, 1.5, 7), WHITE)
	for _, side in { -1, 1 } do
		addPart(parent, "Sofa", Vector3.new(3, 1.5, 8), base * CFrame.new(side * 9, 1.05, 4), Color3.fromRGB(80, 120, 200))
		addPart(parent, "SofaBack", Vector3.new(1, 2.4, 8), base * CFrame.new(side * 10.4, 2.4, 4), Color3.fromRGB(64, 98, 170))
	end
	addFoodSpot(spots, parent, "building", base * CFrame.new(0, 3.9, 7))
end

-- 기둥을 빙 둘러 난 가지 계단으로 올라가는 큰 사과나무.
local function buildTree(parent: Instance, spots: { FoodSpot }, x: number, z: number)
	local base = CFrame.new(x, 0, z)
	local bark = Color3.fromRGB(122, 82, 50)
	local darkBark = Color3.fromRGB(92, 60, 38)
	local greens = { Color3.fromRGB(86, 168, 78), Color3.fromRGB(108, 190, 92), Color3.fromRGB(70, 146, 70) }

	local function addWood(name: string, size: Vector3, offset: CFrame, color: Color3): Part
		local part = addPart(parent, name, size, base * offset, color)
		part.Material = Enum.Material.Wood
		part.CanCollide = false
		return part
	end
	local function addLeaves(width: number, offset: Vector3, color: Color3)
		local leaves = addPart(parent, "Leaves", Vector3.one * width, base * CFrame.new(offset), color)
		leaves.Shape = Enum.PartType.Ball
		leaves.Material = Enum.Material.Grass
		leaves.CanCollide = false
	end

	-- 기둥: 아래는 굵고 위로 갈수록 가늘다 (높이, 굵기, 중심 높이)
	for _, piece in { { 5, 4.6, 2.5 }, { 7, 3.8, 8.5 }, { 8, 3.2, 16 }, { 14, 2, 26 } } do
		addCylinder(parent, "Trunk", piece[1], piece[2], base * CFrame.new(0, piece[3], 0), bark).Material = Enum.Material.Wood
	end
	for index = 1, 8 do
		local turn = CFrame.Angles(0, index * math.pi / 4, 0)
		addWood("Bark", Vector3.new(0.35, 5 + index % 3, 0.3), turn * CFrame.new(0, 8.5 + index % 2 * 0.4, -1.9), darkBark)
	end
	-- 땅으로 퍼지는 뿌리
	for _, degrees in { 40, 100, 150, 210, 260, 320 } do
		local root = CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(0, 0.7, -2.7) * CFrame.Angles(math.rad(-28), 0, 0)
		addWood("Root", Vector3.new(1.1, 1.1, 3.4), root, bark)
	end

	-- 둥근 발판과 발판을 받치는 가지
	addCylinder(parent, "TreeDeck", 0.8, 11, base * CFrame.new(0, 19.6, 0), WOOD).Material = Enum.Material.WoodPlanks
	for _, degrees in { 90, 180, 270 } do
		local branch = CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(0, 17, -2.9) * CFrame.Angles(math.rad(45), 0, 0)
		addWood("Branch", Vector3.new(0.8, 0.8, 5.5), branch, bark)
	end
	-- 가지 계단: 한 바퀴를 넘지 않게 돌아 올라가 머리가 위 계단에 걸리지 않는다. 발판보다 바깥쪽에 있다.
	for index = 1, 14 do
		local top = index * 1.4
		local turn = CFrame.Angles(0, math.rad((index - 1) * 24), 0)
		local step = addPart(parent, "BranchStep", Vector3.new(3.8, 0.6, 4), base * turn * CFrame.new(0, top - 0.3, -7.5), WOOD)
		step.Material = Enum.Material.Wood
		addWood("Branch", Vector3.new(0.7, 0.7, 7.5), turn * CFrame.new(0, top - 0.9, -4.8), bark)
		addLeaves(1.5, (turn * CFrame.new(0, top - 0.8, -9.6)).Position, greens[index % #greens + 1])
	end

	-- 겹겹이 쌓은 잎과 사과. 발판 위에 선 사람의 시야를 가리지 않는 높이다.
	addLeaves(13, Vector3.new(0, 34, 0), greens[3])
	for index = 1, 7 do
		local angle = index / 7 * math.pi * 2
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		addLeaves(8 + index % 3, outward * 6 + Vector3.new(0, 31.5 + index % 2, 0), greens[index % #greens + 1])
		local apple = addPart(parent, "Apple", Vector3.one * 1.2, base * CFrame.new(outward * 8.5 + Vector3.new(0, 27.8 + index % 2, 0)), Color3.fromRGB(226, 60, 56))
		apple.Shape = Enum.PartType.Ball
		apple.CanCollide = false
	end
	for index = 1, 4 do
		local angle = index / 4 * math.pi * 2 + 0.4
		addLeaves(8, Vector3.new(math.cos(angle) * 3.5, 38, math.sin(angle) * 3.5), greens[index % #greens + 1])
	end
	addFoodSpot(spots, parent, "tree", base * CFrame.new(3, 21.6, 2))
end

-- 뚜껑이 열려 쓰레기가 넘치는 둥근 철제 쓰레기통. 통마다 angle만큼 돌려 조금씩 다르게 보인다.
local function buildTrashCan(parent: Instance, spots: { FoodSpot }, x: number, z: number, angle: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, angle, 0)
	local metal = Color3.fromRGB(138, 148, 152)
	local darkMetal = Color3.fromRGB(98, 108, 114)

	local function addDetail(name: string, size: Vector3, offset: CFrame, color: Color3): Part
		local part = addPart(parent, name, size, base * offset, color)
		part.CanCollide = false
		return part
	end

	-- 통: 몸통, 위아래 테두리, 세로 주름, 손잡이, 어두운 속
	addCylinder(parent, "TrashCan", 4, 3.2, base * CFrame.new(0, 2, 0), metal).Material = Enum.Material.Metal
	addCylinder(parent, "TrashRim", 0.35, 3.7, base * CFrame.new(0, 4, 0), darkMetal).Material = Enum.Material.Metal
	addCylinder(parent, "TrashRim", 0.35, 3.6, base * CFrame.new(0, 0.2, 0), darkMetal).Material = Enum.Material.Metal
	addCylinder(parent, "TrashInside", 0.1, 3.1, base * CFrame.new(0, 4.16, 0), Color3.fromRGB(44, 40, 38))
	for index = 1, 12 do
		local rib = CFrame.Angles(0, index * math.pi / 6, 0) * CFrame.new(0, 2.1, -1.62)
		addDetail("TrashRib", Vector3.new(0.28, 3.3, 0.16), rib, darkMetal)
	end
	for _, side in { -1, 1 } do
		addDetail("TrashHandle", Vector3.new(1.2, 0.25, 0.25), CFrame.new(0, 3.1, side * 2.05), darkMetal)
		for _, offset in { -0.5, 0.5 } do
			addDetail("TrashHandle", Vector3.new(0.2, 0.25, 0.5), CFrame.new(offset, 3.1, side * 1.8), darkMetal)
		end
	end

	-- 옆에 기대어 놓은 뚜껑
	local lid = CFrame.new(2.55, 1.85, 0) * CFrame.Angles(0, 0, math.rad(15))
	local lidPart = addDetail("TrashLid", Vector3.new(0.25, 3.6, 3.6), lid, metal)
	lidPart.Shape = Enum.PartType.Cylinder
	lidPart.Material = Enum.Material.Metal
	addDetail("TrashLidHandle", Vector3.new(0.35, 0.3, 1.2), lid * CFrame.new(0.28, 0, 0), darkMetal)

	-- 통 위로 넘친 쓰레기: 구겨진 종이, 깡통, 생선 뼈, 바나나 껍질
	addDetail("TrashPaper", Vector3.new(1.1, 1.1, 1.1), CFrame.new(-0.7, 4.5, 0.5), WHITE).Shape = Enum.PartType.Ball
	local tin = addDetail("TrashTin", Vector3.new(1.2, 0.7, 0.7), CFrame.new(0.8, 4.5, 0.6) * CFrame.Angles(0, 0.5, math.rad(60)), Color3.fromRGB(226, 78, 70))
	tin.Shape = Enum.PartType.Cylinder
	local fish = CFrame.new(0.3, 4.7, -0.8) * CFrame.Angles(0, 0.3, math.rad(55))
	addDetail("TrashFishBone", Vector3.new(1.8, 0.14, 0.14), fish, WHITE)
	addDetail("TrashFishBone", Vector3.new(0.5, 0.6, 0.25), fish * CFrame.new(0.9, 0, 0), WHITE)
	for index = -1, 1 do
		addDetail("TrashFishBone", Vector3.new(0.12, 0.8, 0.12), fish * CFrame.new(index * 0.4, 0, 0), WHITE)
	end
	for index = -1, 1 do
		local peel = CFrame.new(-1.3, 4.25, -0.7) * CFrame.Angles(0, index * 0.8, 0) * CFrame.new(-0.5, -0.1, 0) * CFrame.Angles(0, 0, math.rad(35))
		addDetail("TrashBanana", Vector3.new(1.1, 0.14, 0.35), peel, Color3.fromRGB(250, 214, 70))
	end

	-- 바닥의 검은 쓰레기봉투
	local bagColor = Color3.fromRGB(52, 52, 60)
	addDetail("TrashBag", Vector3.new(2.4, 2.4, 2.4), CFrame.new(-2.8, 1, 0.5), bagColor).Shape = Enum.PartType.Ball
	addDetail("TrashBagKnot", Vector3.new(0.5, 0.7, 0.5), CFrame.new(-2.8, 2.35, 0.5) * CFrame.Angles(0.3, 0.6, 0), bagColor)

	-- 모락모락 올라오는 초록 냄새
	local smellSource = addDetail("TrashSmell", Vector3.new(2, 0.2, 2), CFrame.new(0, 4.4, 0), WHITE)
	smellSource.Transparency = 1
	local smell = Instance.new("ParticleEmitter")
	smell.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smell.Color = ColorSequence.new(Color3.fromRGB(164, 206, 84))
	smell.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	smell.Size = NumberSequence.new(0.8, 2)
	smell.Lifetime = NumberRange.new(2, 3)
	smell.Speed = NumberRange.new(1, 1.6)
	smell.SpreadAngle = Vector2.new(15, 15)
	smell.Rate = 2
	smell.Parent = smellSource

	addFoodSpot(spots, parent, "trash", base * CFrame.new(0, 5.6, 0))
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
	local homeModels: { Model } = {}

	addPart(map, "Ground", Vector3.new(TOWN_SIZE, 4, TOWN_SIZE), CFrame.new(0, -2, 0), Color3.fromRGB(142, 212, 112))
	addPart(map, "MainStreet", Vector3.new(TOWN_SIZE, 0.1, 18), CFrame.new(0, 0.05, 0), Color3.fromRGB(236, 214, 170))
	addPart(map, "CrossStreet", Vector3.new(14, 0.12, 190), CFrame.new(0, 0.06, 0), Color3.fromRGB(236, 214, 170))
	for _, z in { -84, 84 } do
		addPart(map, "HomeStreet", Vector3.new(TOWN_SIZE, 0.1, 14), CFrame.new(0, 0.05, z), Color3.fromRGB(236, 214, 170))
	end
	buildBoundary(map)

	for team, z in { -126, 126 } do
		-- 마당 입구가 동네 가운데를 보게 한다.
		local base = CFrame.new(0, 0, z) * CFrame.Angles(0, if z < 0 then math.pi else 0, 0)
		local house = Instance.new("Model")
		house.Name = "Home"
		house.WorldPivot = base
		buildHome(house, base, TEAM_WALLS[team])
		house:ScaleTo(Config.HomeScale)
		house.Parent = map
		table.insert(homeBases, base)
		table.insert(homeModels, house)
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
	for index, spot in TRASH_CANS do
		buildTrashCan(map, foodSpots, spot[1], spot[2], index * 1.3)
	end

	map.Parent = Workspace
	return { map = map, homeBases = homeBases, homeModels = homeModels, foodSpots = foodSpots }
end

return TownBuilder
