--!strict
-- 빈자리를 채우는 봇. 집 게이지를 움직이고, 몸은 큰길로 나가 상대 팀에게 똥을 던진다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local TeamAmmo = require(script.Parent.TeamAmmo)
local ThrowService = require(script.Parent.ThrowService)
local Balance = Config.Balance

type Bot = {
	model: Model,
	root: Part,
	humanoid: Humanoid,
	route: { Vector3 }, -- 남은 길. 비면 큰길에서 다음 목적지를 고른다
	waypointSince: number,
	nextThrowAt: number,
}

local BotService = {}

local THINK_SECONDS = 0.25
local STUCK_SECONDS = 20 -- 한 지점까지 이보다 오래 걸리면 막힌 것으로 보고 그 지점으로 옮긴다
local STREET_HALF_X = 105
local STREET_HALF_Z = 6

local rng = Random.new()

local function botName(home: HomeService.Home, slot: number): string
	return string.format("%s 봇 %d", Config.Teams[home.team].name, slot)
end

local bots: { [HomeService.Home]: { [number]: Bot } } = {}

-- 집 게이지: 팀 집에 쌓으면서 팀 탄약을 채우거나, 가끔 상대 팀 집에 설사 공격을 한다.
local function actHome(home: HomeService.Home, slot: number)
	if rng:NextInteger(1, 100) > Balance.BotAttackChance then
		HomeService.addGauge(home, Balance.BotCharge)
		TeamAmmo.add(home.team, 1)
		return
	end
	local targets: { HomeService.Home } = {}
	for _, other in HomeService.getAlive() do
		if other.team ~= home.team then
			table.insert(targets, other)
		end
	end
	if #targets > 0 then
		HomeService.splash(targets[rng:NextInteger(1, #targets)], botName(home, slot))
	end
end

-- 블록으로 만든 꼬마. 옷과 모자가 팀 색이다.
local function buildBody(home: HomeService.Home, slot: number, cframe: CFrame): Bot
	local color = Config.Teams[home.team].color
	local skin = Color3.fromRGB(255, 214, 170)
	local model = Instance.new("Model")
	model.Name = botName(home, slot)

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root

	local function addLimb(name: string, size: Vector3, offset: Vector3, limbColor: Color3, shape: Enum.PartType?)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = cframe * CFrame.new(offset)
		part.Color = limbColor
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.Massless = true
		part.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	addLimb("Body", Vector3.new(2, 2, 1.2), Vector3.zero, color)
	addLimb("Head", Vector3.one * 1.9, Vector3.new(0, 1.85, 0), skin, Enum.PartType.Ball)
	addLimb("Hat", Vector3.new(1.8, 0.5, 1.8), Vector3.new(0, 2.75, 0), color)
	addLimb("HatTip", Vector3.one * 0.7, Vector3.new(0, 3.2, 0), Color3.new(1, 1, 1), Enum.PartType.Ball)
	for _, side in { -1, 1 } do
		addLimb("Eye", Vector3.one * 0.3, Vector3.new(side * 0.35, 1.95, -0.88), Color3.fromRGB(40, 40, 46), Enum.PartType.Ball)
		addLimb("Arm", Vector3.new(0.7, 1.9, 0.8), Vector3.new(side * 1.4, 0, 0), skin)
		addLimb("Leg", Vector3.new(0.85, 2, 1), Vector3.new(side * 0.5, -2, 0), Color3.fromRGB(70, 70, 90))
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.AutomaticScalingEnabled = false
	humanoid.RequiresNeck = false
	humanoid.HipHeight = 2
	humanoid.WalkSpeed = Balance.BotWalkSpeed
	humanoid.DisplayName = model.Name
	humanoid.Parent = model
	model.Parent = Workspace
	root:SetNetworkOwner(nil)

	-- 집 앞길 → 가운데 길 → 큰길. 팀마다 다른 쪽으로 걸어 길 가운데 쓰레기통을 피한다.
	local x = cframe.X
	local side = math.sign(home.base.Position.Z)
	local lane = side * 5.5
	local now = Workspace:GetServerTimeNow()
	return {
		model = model,
		root = root,
		humanoid = humanoid,
		route = { Vector3.new(x, 0, side * 84), Vector3.new(lane, 0, side * 84), Vector3.new(lane, 0, side * 4) },
		waypointSince = now,
		nextThrowAt = now + rng:NextNumber(1, Balance.BotThrowSeconds),
	}
end

local function removeBody(home: HomeService.Home, slot: number)
	local slots = bots[home]
	local bot = if slots then slots[slot] else nil
	if bot then
		bot.model:Destroy()
		slots[slot] = nil
		home.botCharacters[slot] = nil
	end
end

local function walk(bot: Bot)
	local time = Workspace:GetServerTimeNow()
	local target = bot.route[1]
	if not target then
		target = Vector3.new(rng:NextNumber(-STREET_HALF_X, STREET_HALF_X), 0, rng:NextNumber(-STREET_HALF_Z, STREET_HALF_Z))
		table.insert(bot.route, target)
		bot.waypointSince = time
	end
	local goal = Vector3.new(target.X, bot.root.Position.Y, target.Z)
	if (goal - bot.root.Position).Magnitude < 3 then
		table.remove(bot.route, 1)
		bot.waypointSince = time
		return
	end
	if time - bot.waypointSince > STUCK_SECONDS then
		bot.model:PivotTo(CFrame.new(target.X, 4, target.Z))
		bot.waypointSince = time
		return
	end
	bot.humanoid:MoveTo(goal)
end

local function tryThrow(home: HomeService.Home, bot: Bot)
	local time = Workspace:GetServerTimeNow()
	if time < bot.nextThrowAt then
		return
	end
	local origin = bot.root.Position + Vector3.yAxis * 1.5
	local target = ThrowService.findVisibleEnemy(home.team, origin, Balance.BotThrowRange)
	if not target then
		return
	end
	bot.nextThrowAt = time + Balance.BotThrowSeconds * rng:NextNumber(0.8, 1.4)
	local offset = target.Position - origin
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 1 then
		return
	end
	-- 일부러 거리를 조금 틀리게 던진다.
	local mistake = Balance.BotAimError / 100
	local range = math.max(flat.Magnitude * (1 + rng:NextNumber(-mistake, mistake)), 4)
	bot.root.CFrame = CFrame.lookAt(bot.root.Position, bot.root.Position + flat)
	ThrowService.launch({ team = home.team, name = bot.model.Name, character = bot.model, root = bot.root }, origin, flat.Unit, range, "normal")
end

local function think(home: HomeService.Home, slot: number)
	local wanted = home.alive and slot <= HomeService.getBotCount(home)
	local slots = bots[home] or {}
	bots[home] = slots
	local old = slots[slot]
	if old and (not wanted or not old.root:IsDescendantOf(Workspace)) then
		removeBody(home, slot)
	end
	if not wanted then
		return
	end
	local bot = slots[slot]
	if not bot then
		bot = buildBody(home, slot, HomeService.getEntrance(home))
		slots[slot] = bot
		home.botCharacters[slot] = bot.model
	end
	if bot.model:GetAttribute("Frozen") then
		bot.waypointSince = Workspace:GetServerTimeNow()
		return
	end
	if Workspace:GetAttribute("RoundActive") then
		walk(bot)
		tryThrow(home, bot)
	else
		bot.humanoid:MoveTo(bot.root.Position)
		bot.waypointSince = Workspace:GetServerTimeNow()
	end
end

function BotService.start()
	-- 새 판이 시작되면 몸을 지워 집 앞에서 다시 나오게 한다.
	Workspace:GetAttributeChangedSignal("RoundActive"):Connect(function()
		if Workspace:GetAttribute("RoundActive") then
			for _, home in HomeService.getAll() do
				for slot = 1, Balance.TeamSize do
					removeBody(home, slot)
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(THINK_SECONDS)
			for _, home in HomeService.getAll() do
				for slot = 1, Balance.TeamSize do
					think(home, slot)
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Balance.BotActionSeconds)
			if Workspace:GetAttribute("RoundActive") then
				for _, home in HomeService.getAlive() do
					for slot = 1, HomeService.getBotCount(home) do
						if home.alive then
							actHome(home, slot)
						end
					end
				end
			end
		end
	end)
end

return BotService
