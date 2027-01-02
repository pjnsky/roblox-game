--!strict
-- 집 꾸미기: 벽·지붕·울타리 색과 마당 장식을 바꾼다. 모습만 바뀌고 승부에는 영향이 없다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)

local DecorService = {}

local REQUEST_GAP = 0.2 -- 버튼을 마구 눌러도 서버가 바빠지지 않게 하는 최소 간격(초)
local PART_NAMES: { [string]: { string } } = {
	wall = { "House" },
	roof = { "Roof", "RoofTop" },
	fence = { "SideFence", "FrontFence" },
}
local BALLOON_COLORS = { Color3.fromRGB(255, 96, 110), Color3.fromRGB(255, 208, 80), Color3.fromRGB(96, 170, 250) }
local RAINBOW_COLORS = { Color3.fromRGB(255, 96, 96), Color3.fromRGB(255, 200, 70), Color3.fromRGB(110, 210, 120), Color3.fromRGB(96, 160, 250) }
local WHITE = Color3.fromRGB(255, 252, 244)
local BLACK = Color3.fromRGB(40, 40, 46)
local GOLD = Color3.fromRGB(255, 200, 40)
local GREEN = Color3.fromRGB(84, 170, 84)

local houses: { Model } = {} -- HomeService의 집 순서와 같다
local originalColors: { [BasePart]: Color3 } = {}
local nextRequestAt: { [Player]: number } = {}

-- 장식은 길을 막지 않도록 모두 통과할 수 있다.
local function addPart(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = "Decor"
	part.Anchored = true
	part.CanCollide = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Shape = shape or Enum.PartType.Block
	part.Parent = parent
	return part
end

local function addBall(parent: Instance, width: number, cframe: CFrame, color: Color3)
	addPart(parent, Vector3.one * width, cframe, color, Enum.PartType.Ball)
end

-- base의 앞쪽(-Z)이 마당 입구다. 똥 더미와 웅덩이 자리를 피해 양옆 울타리 쪽에 놓는다.
local yardBuilders: { [string]: (parent: Instance, base: CFrame) -> () } = {
	none = function() end,
	flowers = function(parent, base)
		for _, side in { -1, 1 } do
			for index = 0, 5 do
				local spot = base * CFrame.new(side * 17.5, 0.4, -14 + index * 3.6)
				addPart(parent, Vector3.new(0.25, 1.6, 0.25), spot * CFrame.new(0, 0.8, 0), GREEN)
				addBall(parent, 1.3, spot * CFrame.new(0, 1.9, 0), BALLOON_COLORS[index % #BALLOON_COLORS + 1])
				addBall(parent, 0.6, spot * CFrame.new(0, 2.4, 0), WHITE)
			end
		end
	end,
	balloons = function(parent, base)
		for _, side in { -1, 1 } do
			for index, color in BALLOON_COLORS do
				local spot = base * CFrame.new(side * 17.5 + (index - 2) * 1.6, 0, -17)
				local height = if index == 2 then 9 else 7.5
				addPart(parent, Vector3.new(0.1, height, 0.1), spot * CFrame.new(0, height / 2, 0), WHITE)
				addBall(parent, 2.2, spot * CFrame.new(0, height + 1, 0), color)
			end
		end
	end,
	snowman = function(parent, base)
		for _, side in { -1, 1 } do
			local spot = base * CFrame.new(side * 16.8, 0.4, -10)
			addBall(parent, 3.4, spot * CFrame.new(0, 1.5, 0), WHITE)
			addBall(parent, 2.4, spot * CFrame.new(0, 3.9, 0), WHITE)
			for _, eye in { -0.45, 0.45 } do
				addBall(parent, 0.35, spot * CFrame.new(eye, 4.2, -1.1), BLACK)
			end
			addPart(parent, Vector3.new(0.3, 0.3, 1), spot * CFrame.new(0, 3.8, -1.5), Color3.fromRGB(255, 140, 50))
			addPart(parent, Vector3.new(2.4, 0.25, 2.4), spot * CFrame.new(0, 5, 0), BLACK)
			addPart(parent, Vector3.new(1.5, 1.3, 1.5), spot * CFrame.new(0, 5.7, 0), BLACK)
		end
	end,
	toilet = function(parent, base)
		for _, side in { -1, 1 } do
			local spot = base * CFrame.new(side * 16.5, 0.4, -10)
			addPart(parent, Vector3.new(4, 0.8, 4.6), spot * CFrame.new(0, 0.4, 0), WHITE)
			addPart(parent, Vector3.new(1.4, 1.4, 1.8), spot * CFrame.new(0, 1.5, 0), GOLD)
			addPart(parent, Vector3.new(2.4, 1, 2.8), spot * CFrame.new(0, 2.6, -0.3), GOLD)
			addPart(parent, Vector3.new(1.5, 0.1, 1.7), spot * CFrame.new(0, 3.12, -0.4), Color3.fromRGB(150, 214, 250))
			addPart(parent, Vector3.new(2.8, 2.6, 1), spot * CFrame.new(0, 3.9, 1.6), GOLD)
			addPart(parent, Vector3.new(3, 0.3, 1.2), spot * CFrame.new(0, 5.3, 1.6), GOLD)
		end
	end,
	rainbow = function(parent, base)
		local segments = 12
		for band, color in RAINBOW_COLORS do
			local radius = 12 - band
			local length = math.pi * radius / segments + 0.35
			for index = 1, segments do
				local angle = (index - 0.5) / segments * math.pi
				local arc = CFrame.new(0, 0.4, -19.6) * CFrame.Angles(0, 0, angle) * CFrame.new(radius, 0, 0)
				addPart(parent, Vector3.new(1, length, 1), base * arc, color)
			end
		end
	end,
}

local function houseOf(home: HomeService.Home): Model?
	local index = table.find(HomeService.getAll(), home)
	return if index then houses[index] else nil
end

local function clearYard(house: Model)
	local old = house:FindFirstChild("YardDecor")
	if old then
		old:Destroy()
	end
end

-- 팀 집이 지금 어떻게 꾸며져 있는지 팀원 화면에 알려 준다.
function DecorService.join(player: Player)
	local home = HomeService.findByMember(player)
	local house = if home then houseOf(home) else nil
	if house then
		for _, group in Config.Decor do
			local name = "Decor_" .. group.key
			player:SetAttribute(name, house:GetAttribute(name))
		end
	end
end

local function decorate(player: Player, category: unknown, index: unknown)
	local time = Workspace:GetServerTimeNow()
	if time < (nextRequestAt[player] or 0) then
		return
	end
	nextRequestAt[player] = time + REQUEST_GAP

	-- 클라이언트가 보낸 값은 목록에 있는 것만 받는다.
	if type(category) ~= "string" or type(index) ~= "number" then
		return
	end
	local home = HomeService.findByMember(player)
	local house = if home then houseOf(home) else nil
	if not home or not house then
		return
	end
	for _, group in Config.Decor do
		local option = if group.key == category then group.options[index] else nil
		if option then
			if category == "yard" then
				clearYard(house)
				local yard = Instance.new("Model")
				yard.Name = "YardDecor"
				yard.WorldPivot = home.base
				yardBuilders[option.key](yard, home.base)
				if #yard:GetChildren() > 0 then
					yard:ScaleTo(Config.HomeScale)
				end
				yard.Parent = house
			else
				for _, part in house:GetChildren() do
					if part:IsA("BasePart") and table.find(PART_NAMES[category], part.Name) then
						part.Color = option.color
					end
				end
			end
			house:SetAttribute("Decor_" .. category, index)
			for _, member in home.members do
				DecorService.join(member)
			end
			return
		end
	end
end

-- 마지막 팀원이 나가면 처음 모습으로 되돌린다. HomeService.release보다 먼저 불러야 한다.
function DecorService.release(player: Player)
	nextRequestAt[player] = nil
	local home = HomeService.findByMember(player)
	local house = if home then houseOf(home) else nil
	for _, group in Config.Decor do
		player:SetAttribute("Decor_" .. group.key, nil)
	end
	if home and house and #home.members <= 1 then
		clearYard(house)
		for _, group in Config.Decor do
			house:SetAttribute("Decor_" .. group.key, nil)
		end
		for _, part in house:GetChildren() do
			if part:IsA("BasePart") then
				part.Color = originalColors[part] or part.Color
			end
		end
	end
end

function DecorService.start(homeModels: { Model }, remote: RemoteEvent)
	houses = homeModels
	for _, house in houses do
		for _, part in house:GetChildren() do
			if part:IsA("BasePart") then
				originalColors[part] = part.Color
			end
		end
	end
	remote.OnServerEvent:Connect(decorate)
end

return DecorService
