--!strict
-- 팀 집의 단계별 모습: 나무집 → 벽돌집 → 돌집 → 황금성. 벽과 지붕 색은 꾸미기에서 고른 색을 그대로 둔다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any

local HouseUpgrader = {}

local BRICK = Color3.fromRGB(176, 92, 74)
local STONE = Color3.fromRGB(150, 152, 158)
local GOLD = Color3.fromRGB(255, 200, 40)
local WALL_MATERIALS = { Enum.Material.WoodPlanks, Enum.Material.Brick, Enum.Material.Cobblestone, Enum.Material.Marble }

-- base의 앞쪽(-Z)이 마당 입구고, 집 몸통은 z = 14에 있다. 크기 1을 기준으로 만든 뒤 한꺼번에 키운다.
function HouseUpgrader.apply(house: Model, base: CFrame, team: number, level: number)
	local old = house:FindFirstChild("Upgrade")
	if old then
		old:Destroy()
	end
	for _, part in house:GetChildren() do
		if part:IsA("BasePart") and part.Name == "House" then
			part.Material = WALL_MATERIALS[level]
		end
	end
	if level <= 1 then
		return
	end

	local upgrade = Instance.new("Model")
	upgrade.Name = "Upgrade"
	upgrade.WorldPivot = base
	local function addPart(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
		local part = Instance.new("Part")
		part.Name = "UpgradePart"
		part.Anchored = true
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = base * offset
		part.Color = color
		part.Material = material
		part.Parent = upgrade
		return part
	end
	local function addCylinder(height: number, width: number, position: Vector3, color: Color3, material: Enum.Material)
		addPart(Vector3.new(height, width, width), CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
	end

	local trim = if level >= 4 then GOLD elseif level == 3 then STONE else BRICK
	local trimMaterial = if level >= 4 then Enum.Material.Metal elseif level == 3 then Enum.Material.Cobblestone else Enum.Material.Brick

	-- 2단계부터: 튼튼한 받침, 모서리 기둥, 굴뚝
	for _, side in { -1, 1 } do
		addPart(Vector3.new(8.4, 1.8, 0.8), CFrame.new(side * 6.9, 1.3, 8.7), trim, trimMaterial)
		addPart(Vector3.new(1.4, 12, 1.4), CFrame.new(side * 10.9, 6.4, 9.1), trim, trimMaterial)
	end
	addPart(Vector3.new(2.4, 7, 2.4), CFrame.new(6, 17.5, 16), BRICK, Enum.Material.Brick)
	addPart(Vector3.new(3, 0.8, 3), CFrame.new(6, 21, 16), trim, trimMaterial)

	-- 3단계부터: 양옆 탑과 성벽 이빨
	if level >= 3 then
		for _, side in { -1, 1 } do
			addCylinder(19, 6, Vector3.new(side * 14, 9.5, 12), STONE, Enum.Material.Cobblestone)
			addCylinder(1.2, 7.2, Vector3.new(side * 14, 19.4, 12), trim, trimMaterial)
			-- 뾰족 지붕은 점점 좁아지는 원기둥으로 쌓는다.
			for index = 0, 3 do
				addCylinder(1.5, 6.4 - index * 1.6, Vector3.new(side * 14, 20.7 + index * 1.5, 12), Config.Teams[team].color, Enum.Material.SmoothPlastic)
			end
		end
		for index = -2, 2 do
			addPart(Vector3.new(2, 1.8, 1), CFrame.new(index * 4.2, 15.2, 8), trim, trimMaterial)
		end
	end

	-- 4단계: 지붕 위 황금똥과 깃발
	if level >= 4 then
		for _, layer in { { 7, 17.6 }, { 5, 20 }, { 3, 22 } } do -- 너비, 중심 높이
			addPart(Vector3.one * layer[1], CFrame.new(0, layer[2], 14), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
		end
		for _, side in { -1, 1 } do
			addPart(Vector3.new(0.3, 5, 0.3), CFrame.new(side * 14, 28.5, 12), GOLD, Enum.Material.Metal)
			addPart(Vector3.new(3, 1.8, 0.2), CFrame.new(side * 14 + 1.6, 30, 12), Config.Teams[team].color, Enum.Material.Fabric)
		end
	end

	upgrade:ScaleTo(Config.HomeScale)
	upgrade.Parent = house
end

return HouseUpgrader
