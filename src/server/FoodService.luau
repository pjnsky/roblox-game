--!strict
-- 동네 곳곳의 음식을 내놓고, 먹으면 배 속 똥으로 바꾼다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local PlayerState = require(script.Parent.PlayerState)
local PoopLogic = require(script.Parent.PoopLogic)
local TownBuilder = require(script.Parent.TownBuilder)
local Balance = Config.Balance

local FoodService = {}

local rng = Random.new()
local function nextInteger(min: number, max: number): number
	return rng:NextInteger(min, max)
end

local function addSpot(spot: TownBuilder.FoodSpot, notice: RemoteEvent)
	local source = spot.source
	local kind, foodName = "normal", ""

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(150, 34)
	billboard.StudsOffset = Vector3.new(0, 1.6, 0)
	billboard.MaxDistance = if source == "tree" then 130 else 70
	billboard.Parent = spot.part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 20
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Config.SourceNames[source]
	prompt.ActionText = if source == "trash" then "뒤져 먹기" else "먹기"
	-- 실내 음식은 벽 밖에서 먹을 수 없도록 거리를 줄인다.
	prompt.MaxActivationDistance = if source == "restaurant" or source == "building" then 6 else 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot.part

	local function serve()
		kind = PoopLogic.pickKind(Balance.FoodChance[source], nextInteger)
		local names = Config.Foods[source][kind] or { "🍽️ 음식" }
		foodName = names[nextInteger(1, #names)]
		-- 쓰레기통은 먹어 보기 전까지 무엇인지 알 수 없다.
		label.Text = if source == "trash" then "❓ 수상한 음식" else foodName
		billboard.Enabled = true
		prompt.Enabled = true
	end

	prompt.Triggered:Connect(function(player)
		local state = PlayerState.get(player)
		local home = HomeService.findByMember(player)
		if not prompt.Enabled or not state then
			return
		end
		if not Workspace:GetAttribute("RoundActive") then
			notice:FireClient(player, "다음 판이 시작되면 먹을 수 있어요.", "info")
			return
		end
		if not home or not home.alive then
			notice:FireClient(player, "지금은 구경 중이라 먹을 수 없어요.", "info")
			return
		end
		if #state.belly >= Balance.BellySize then
			notice:FireClient(player, "배가 빵빵해요! 집에 가서 똥을 싸세요.", "info")
			return
		end
		prompt.Enabled = false
		billboard.Enabled = false
		table.insert(state.belly, kind)
		PlayerState.sync(player)
		if kind == "diarrhea" then
			notice:FireClient(player, string.format("%s 냠… 꾸르륵! 💦 설사똥이다! 남의 집으로!", foodName), "bad")
		else
			local poop = Config.Poops[kind]
			notice:FireClient(player, string.format("%s 냠냠! %s %s 생겼어요.", foodName, poop.icon, poop.name), "good")
		end
		task.delay(Balance.FoodRespawnSeconds[source], serve)
	end)
	serve()
end

function FoodService.start(spots: { TownBuilder.FoodSpot }, notice: RemoteEvent)
	for _, spot in spots do
		addSpot(spot, notice)
	end
end

return FoodService
