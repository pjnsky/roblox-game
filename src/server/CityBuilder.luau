--!strict
-- 서울 도심 맵을 코드로 만든다. 3×3 블록이고 가운데 블록이 보험 지점이다.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

export type City = {
	customerSpots: { CFrame }, -- 발이 닿는 위치, 도로를 바라봄
	shoesKiosk: Part,
	trainingKiosk: Part,
}

local CityBuilder = {}

local BLOCK_SIZE = 120
local BLOCK_PITCH = 160 -- 블록 + 도로 40
local CITY_SIZE = 520
local SIDEWALK_TOP = 1

local SHOP_NAMES = {
	"24시 편의점", "한강치킨", "엄마손 분식", "서울약국", "별빛 노래방", "골목 커피",
	"종로 국밥", "행복부동산", "튼튼치과", "코인세탁소", "북촌 떡집", "을지로 인쇄",
	"PC방", "남산 돈가스", "햇살 미용실", "동네서점",
}

local WALL_COLORS = {
	Color3.fromRGB(196, 190, 180),
	Color3.fromRGB(160, 82, 62),
	Color3.fromRGB(122, 134, 148),
	Color3.fromRGB(222, 218, 208),
	Color3.fromRGB(92, 104, 120),
}

local SIGN_COLORS = {
	Color3.fromRGB(200, 48, 48),
	Color3.fromRGB(28, 110, 190),
	Color3.fromRGB(24, 130, 84),
	Color3.fromRGB(216, 120, 20),
}

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

local function makeSign(parent: Instance, text: string, size: Vector3, position: Vector3, color: Color3, face: Enum.NormalId)
	local sign = makePart(parent, "Sign", size, position, color, Enum.Material.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
end

local function buildRoads(parent: Instance)
	makePart(parent, "Road", Vector3.new(CITY_SIZE, 2, CITY_SIZE), Vector3.new(0, -1, 0), Color3.fromRGB(62, 64, 68), Enum.Material.Asphalt)

	local yellow = Color3.fromRGB(240, 190, 40)
	for _, offset in { -240, -80, 80, 240 } do
		makePart(parent, "Line", Vector3.new(0.6, 0.1, CITY_SIZE), Vector3.new(offset, 0.05, 0), yellow, Enum.Material.SmoothPlastic)
		makePart(parent, "Line", Vector3.new(CITY_SIZE, 0.1, 0.6), Vector3.new(0, 0.05, offset), yellow, Enum.Material.SmoothPlastic)
	end

	-- 안쪽 교차로 네 곳의 횡단보도
	for _, x in { -80, 80 } do
		for _, z in { -80, 80 } do
			for _, side in { -25, 25 } do
				for stripe = -15, 15, 6 do
					makePart(parent, "Crosswalk", Vector3.new(3, 0.1, 8), Vector3.new(x + stripe, 0.1, z + side), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
					makePart(parent, "Crosswalk", Vector3.new(8, 0.1, 3), Vector3.new(x + side, 0.1, z + stripe), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
				end
			end
		end
	end
end

local function buildSidewalk(parent: Instance, centerX: number, centerZ: number)
	makePart(parent, "Sidewalk", Vector3.new(BLOCK_SIZE, 1, BLOCK_SIZE), Vector3.new(centerX, 0.5, centerZ), Color3.fromRGB(176, 172, 164), Enum.Material.Pavement)

	-- 모서리마다 은행나무와 가로등
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = centerX + sx * 54, centerZ + sz * 54
			makePart(parent, "Trunk", Vector3.new(1.4, 9, 1.4), Vector3.new(x, SIDEWALK_TOP + 4.5, z), Color3.fromRGB(104, 78, 54), Enum.Material.Wood)
			local leaves = makePart(parent, "Leaves", Vector3.new(9, 9, 9), Vector3.new(x, SIDEWALK_TOP + 12, z), Color3.fromRGB(236, 190, 52), Enum.Material.Grass)
			leaves.Shape = Enum.PartType.Ball
			leaves.CanCollide = false

			local lampX = centerX + sx * 36
			local lampZ = centerZ + sz * 58
			makePart(parent, "LampPost", Vector3.new(0.6, 14, 0.6), Vector3.new(lampX, SIDEWALK_TOP + 7, lampZ), Color3.fromRGB(60, 64, 70), Enum.Material.Metal)
			makePart(parent, "Lamp", Vector3.new(1.6, 0.8, 1.6), Vector3.new(lampX, SIDEWALK_TOP + 14.4, lampZ), Color3.fromRGB(255, 240, 205), Enum.Material.Neon)
		end
	end
end

local function buildBuildings(parent: Instance, centerX: number, centerZ: number, rng: Random)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = centerX + sx * 27, centerZ + sz * 27
			local floors = rng:NextInteger(2, 8)
			local height = 18 + floors * 10
			makePart(parent, "Building", Vector3.new(40, height, 40), Vector3.new(x, SIDEWALK_TOP + height / 2, z), WALL_COLORS[rng:NextInteger(1, #WALL_COLORS)], Enum.Material.Concrete)
			makePart(parent, "ShopWindow", Vector3.new(34, 8, 40.4), Vector3.new(x, SIDEWALK_TOP + 4.5, z), Color3.fromRGB(150, 196, 214), Enum.Material.Glass)
			for floor = 1, floors do
				makePart(parent, "Windows", Vector3.new(40.4, 5, 40.4), Vector3.new(x, SIDEWALK_TOP + 11 + floor * 10, z), Color3.fromRGB(74, 108, 138), Enum.Material.Glass)
			end
			makeSign(
				parent,
				SHOP_NAMES[rng:NextInteger(1, #SHOP_NAMES)],
				Vector3.new(26, 5, 1),
				Vector3.new(x, SIDEWALK_TOP + 12, z + sz * 20.6),
				SIGN_COLORS[rng:NextInteger(1, #SIGN_COLORS)],
				if sz > 0 then Enum.NormalId.Back else Enum.NormalId.Front
			)
		end
	end
end

local function buildBranch(parent: Instance): (Part, Part)
	makePart(parent, "Branch", Vector3.new(80, 50, 30), Vector3.new(0, SIDEWALK_TOP + 25, -35), Color3.fromRGB(232, 236, 242), Enum.Material.Concrete)
	makePart(parent, "BranchGlass", Vector3.new(70, 34, 30.4), Vector3.new(0, SIDEWALK_TOP + 17, -35), Color3.fromRGB(96, 150, 196), Enum.Material.Glass)
	makeSign(parent, "서울 보험왕 · 본점", Vector3.new(56, 8, 1), Vector3.new(0, SIDEWALK_TOP + 41, -19.4), Color3.fromRGB(24, 62, 128), Enum.NormalId.Back)

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "BranchSpawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(16, 0.4, 16)
	spawnPad.CFrame = CFrame.new(0, SIDEWALK_TOP + 0.2, 25) * CFrame.Angles(0, math.pi, 0)
	spawnPad.Color = Color3.fromRGB(24, 62, 128)
	spawnPad.Material = Enum.Material.SmoothPlastic
	spawnPad.Parent = parent

	local shoes = makePart(parent, "ShoesKiosk", Vector3.new(10, 4, 3), Vector3.new(-22, SIDEWALK_TOP + 2, -8), Color3.fromRGB(216, 120, 20), Enum.Material.SmoothPlastic)
	makeSign(parent, "👟 운동화 강화", Vector3.new(10, 3, 0.5), Vector3.new(-22, SIDEWALK_TOP + 7, -8), Color3.fromRGB(150, 80, 10), Enum.NormalId.Back)
	local training = makePart(parent, "TrainingKiosk", Vector3.new(10, 4, 3), Vector3.new(22, SIDEWALK_TOP + 2, -8), Color3.fromRGB(24, 130, 84), Enum.Material.SmoothPlastic)
	makeSign(parent, "📘 상담 교육", Vector3.new(10, 3, 0.5), Vector3.new(22, SIDEWALK_TOP + 7, -8), Color3.fromRGB(14, 90, 56), Enum.NormalId.Back)
	return shoes, training
end

-- 플레이 구역 밖 배경: 한강, 다리, 남산과 타워
local function buildBackdrop(parent: Instance)
	local river = makePart(parent, "HanRiver", Vector3.new(1200, 2, 140), Vector3.new(0, -3, -330), Color3.fromRGB(58, 112, 150), Enum.Material.Glass)
	river.Reflectance = 0.15
	makePart(parent, "Bridge", Vector3.new(30, 2, 150), Vector3.new(80, 3, -335), Color3.fromRGB(150, 156, 164), Enum.Material.Concrete)
	makePart(parent, "FarBank", Vector3.new(1200, 4, 300), Vector3.new(0, -2, -550), Color3.fromRGB(96, 130, 84), Enum.Material.Grass)
	local hill = makePart(parent, "Namsan", Vector3.new(260, 260, 260), Vector3.new(-60, -50, -560), Color3.fromRGB(70, 112, 66), Enum.Material.Grass)
	hill.Shape = Enum.PartType.Ball
	makePart(parent, "TowerShaft", Vector3.new(10, 90, 10), Vector3.new(-60, 122, -560), Color3.fromRGB(226, 228, 232), Enum.Material.Concrete)
	makePart(parent, "TowerDeck", Vector3.new(26, 14, 26), Vector3.new(-60, 172, -560), Color3.fromRGB(120, 150, 176), Enum.Material.Glass)
	makePart(parent, "TowerAntenna", Vector3.new(3, 60, 3), Vector3.new(-60, 209, -560), Color3.fromRGB(206, 62, 52), Enum.Material.Metal)
end

local function buildBoundary(parent: Instance)
	local edge = CITY_SIZE / 2
	local walls = {
		{ Vector3.new(CITY_SIZE, 200, 2), Vector3.new(0, 100, edge) },
		{ Vector3.new(CITY_SIZE, 200, 2), Vector3.new(0, 100, -edge) },
		{ Vector3.new(2, 200, CITY_SIZE), Vector3.new(edge, 100, 0) },
		{ Vector3.new(2, 200, CITY_SIZE), Vector3.new(-edge, 100, 0) },
	}
	for _, wall in walls do
		local part = makePart(parent, "Boundary", wall[1], wall[2], Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		part.Transparency = 1
		part.CastShadow = false
	end
end

function CityBuilder.build(): City
	-- Studio 기본 Baseplate 템플릿의 바닥과 스폰은 도시와 겹치므로 실행 중에만 치운다.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local default = Workspace:FindFirstChild(name)
		if default then
			default:Destroy()
		end
	end

	Lighting.ClockTime = 15
	Lighting.Brightness = 2.5

	local map = Instance.new("Folder")
	map.Name = "SeoulCity"

	local rng = Random.new(1394) -- 항상 같은 도시가 나오도록 고정
	local customerSpots: { CFrame } = {}

	buildRoads(map)
	buildBackdrop(map)
	buildBoundary(map)
	local shoesKiosk, trainingKiosk = buildBranch(map)

	for gridX = -1, 1 do
		for gridZ = -1, 1 do
			local centerX, centerZ = gridX * BLOCK_PITCH, gridZ * BLOCK_PITCH
			buildSidewalk(map, centerX, centerZ)
			if gridX ~= 0 or gridZ ~= 0 then
				buildBuildings(map, centerX, centerZ, rng)
				for _, direction in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
					local spot = Vector3.new(centerX, SIDEWALK_TOP, centerZ) + direction * 53
					table.insert(customerSpots, CFrame.lookAt(spot, spot + direction))
				end
			end
		end
	end

	map.Parent = Workspace
	return { customerSpots = customerSpots, shoesKiosk = shoesKiosk, trainingKiosk = trainingKiosk }
end

return CityBuilder
