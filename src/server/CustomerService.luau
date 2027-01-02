--!strict
-- 고객 NPC 생성과 5단계 상담 진행. 판정·힌트 공개·보상은 모두 서버에서 한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Insurance = require(ReplicatedStorage:WaitForChild("Insurance") :: ModuleScript) :: any
local ConsultLogic = require(script.Parent.ConsultLogic)
local PlayerData = require(script.Parent.PlayerData)

type Customer = {
	name: string,
	product: { name: string, commission: number },
	spotIndex: number,
	model: Model,
	root: Part,
	prompt: ProximityPrompt,
	bubble: TextLabel,
}
type Consult = { customer: Customer, state: ConsultLogic.State, stageEndsAt: number }

local CustomerService = {}

local SURNAMES = { "김", "이", "박", "최", "정", "강", "조", "윤", "장", "임" }
local GIVEN_NAMES = { "민준", "서연", "도윤", "지우", "하준", "수아", "영희", "철수", "은지", "현우" }
local SHIRT_COLORS = {
	Color3.fromRGB(206, 74, 70),
	Color3.fromRGB(62, 120, 196),
	Color3.fromRGB(76, 152, 98),
	Color3.fromRGB(232, 184, 70),
	Color3.fromRGB(128, 92, 168),
}

local itemIds: { string } = {}
local itemsById: { [string]: { id: string, name: string, hint: string } } = {}
for _, item in Config.Items do
	table.insert(itemIds, item.id)
	itemsById[item.id] = item
end

local rng = Random.new()
local function nextInteger(min: number, max: number): number
	return rng:NextInteger(min, max)
end

local spots: { CFrame } = {}
local usedSpots: { [number]: boolean } = {}
local consults: { [Player]: Consult } = {}
local folder = Instance.new("Folder")
folder.Name = "Customers"

local consultRemote: RemoteEvent
local resultRemote: RemoteEvent
local noticeRemote: RemoteEvent

local spawnCustomer: () -> ()

local function addBodyPart(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

local function buildModel(name: string, base: CFrame): (Model, Part, ProximityPrompt, TextLabel)
	local model = Instance.new("Model")
	model.Name = name
	local shirt = SHIRT_COLORS[rng:NextInteger(1, #SHIRT_COLORS)]
	local skin = Color3.fromRGB(240, 204, 172)
	local pants = Color3.fromRGB(52, 58, 72)
	local hair = Color3.fromRGB(40, 32, 30)

	local torso = addBodyPart(model, "Torso", Vector3.new(2, 2, 1), base * CFrame.new(0, 3, 0), shirt)
	addBodyPart(model, "LeftLeg", Vector3.new(0.95, 2, 1), base * CFrame.new(-0.5, 1, 0), pants)
	addBodyPart(model, "RightLeg", Vector3.new(0.95, 2, 1), base * CFrame.new(0.5, 1, 0), pants)
	addBodyPart(model, "LeftArm", Vector3.new(0.9, 2, 1), base * CFrame.new(-1.5, 3, 0), skin)
	addBodyPart(model, "RightArm", Vector3.new(0.9, 2, 1), base * CFrame.new(1.5, 3, 0), skin)
	addBodyPart(model, "Head", Vector3.new(1.3, 1.3, 1.3), base * CFrame.new(0, 4.65, 0), skin)
	addBodyPart(model, "Hair", Vector3.new(1.45, 0.5, 1.45), base * CFrame.new(0, 5.25, 0.05), hair)
	for _, x in { -0.3, 0.3 } do
		addBodyPart(model, "Eye", Vector3.new(0.18, 0.25, 0.1), base * CFrame.new(x, 4.7, -0.65), hair)
	end
	model.PrimaryPart = torso

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(170, 44)
	billboard.StudsOffset = Vector3.new(0, 4.4, 0)
	billboard.MaxDistance = 140
	billboard.AlwaysOnTop = true
	billboard.Parent = torso
	local bubble = Instance.new("TextLabel")
	bubble.Size = UDim2.fromScale(1, 1)
	bubble.BackgroundColor3 = Color3.new(1, 1, 1)
	bubble.TextColor3 = Color3.fromRGB(30, 36, 48)
	bubble.Font = Enum.Font.GothamBold
	bubble.TextSize = 16
	bubble.Text = "💬 " .. name
	bubble.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bubble

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name .. " 고객님"
	prompt.ActionText = "보험 상담"
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso

	model.Parent = folder
	return model, torso, prompt, bubble
end

-- 상담을 끝내고 고객을 보낸 뒤 새 고객을 부른다.
local function retireCustomer(customer: Customer, farewell: string)
	customer.prompt.Enabled = false
	customer.bubble.Text = farewell
	task.delay(1.5, function()
		customer.model:Destroy()
		usedSpots[customer.spotIndex] = nil
		task.wait(Config.CustomerRespawnSeconds)
		spawnCustomer()
	end)
end

local function releaseCustomer(customer: Customer)
	customer.prompt.Enabled = true
	customer.bubble.Text = "💬 " .. customer.name
end

local function getDistance(player: Player, customer: Customer): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return (root.Position - customer.root.Position).Magnitude
	end
	return math.huge
end

local function breakStreak(player: Player)
	local session = PlayerData.get(player)
	if session then
		session.streak = 0
		PlayerData.sync(player)
	end
end

-- 현재 단계의 힌트와 보기만 보낸다. 다음 단계 내용은 맞히기 전까지 클라이언트에 보내지 않는다.
local function sendStage(player: Player, consult: Consult, message: string?, success: boolean)
	local state = consult.state
	local cleared: { string } = {}
	for stage = 1, state.stage - 1 do
		table.insert(cleared, state.needs[stage])
	end
	consult.customer.bubble.Text = string.format("📝 %s 상담 중 %d/%d", player.DisplayName, state.stage, #state.needs)
	consultRemote:FireClient(player, {
		name = consult.customer.name,
		productName = consult.customer.product.name,
		stage = state.stage,
		stageCount = #state.needs,
		hearts = state.hearts,
		hint = itemsById[state.needs[state.stage]].hint,
		options = state.options,
		cleared = cleared,
		endsAt = consult.stageEndsAt,
		message = message,
		success = success,
	})
end

local function failConsult(player: Player, consult: Consult, farewell: string, message: string)
	consults[player] = nil
	breakStreak(player)
	retireCustomer(consult.customer, farewell)
	resultRemote:FireClient(player, false, message)
end

-- 단계마다 제한 시간을 새로 준다. 틀려도 그 단계의 시간은 계속 흐른다.
local function startStageTimer(player: Player, consult: Consult)
	local stage = consult.state.stage
	consult.stageEndsAt = Workspace:GetServerTimeNow() + Config.StageSeconds
	task.delay(Config.StageSeconds, function()
		if consults[player] == consult and consult.state.stage == stage then
			failConsult(player, consult, "⌛ 바빠서 이만…", "시간 초과! 고객이 떠났어요.")
		end
	end)
end

local function startConsult(player: Player, customer: Customer)
	if consults[player] or not customer.prompt.Enabled then
		return
	end
	if not PlayerData.get(player) then
		noticeRemote:FireClient(player, "기록을 불러오는 중이에요. 잠시만 기다려 주세요.")
		return
	end

	-- 니즈는 상담마다 새로 뽑아, 취소한 상담의 답을 외워 다시 쓰지 못하게 한다.
	local consult: Consult = {
		customer = customer,
		state = ConsultLogic.create(itemIds, Config.StageCount, Config.Hearts, Config.OptionCount, nextInteger),
		stageEndsAt = 0,
	}
	consults[player] = consult
	customer.prompt.Enabled = false
	startStageTimer(player, consult)
	sendStage(player, consult, nil, true)
end

local function approveConsult(player: Player, consult: Consult, session: PlayerData.Session)
	consults[player] = nil
	local product = consult.customer.product
	local streakBonus = math.min(session.streak, Config.MaxStreakBonusCount) * Config.StreakBonus
	local commission = Insurance.getCommission(product.commission, session.training * Config.BonusPerTrainingLevel, streakBonus)
	local oldTitle = Insurance.getTitle(session.contracts)
	session.money += commission
	session.contracts += 1
	session.streak += 1
	if Workspace:GetAttribute("RoundActive") then
		session.roundContracts += 1
	end
	PlayerData.sync(player)
	retireCustomer(consult.customer, "🤝 계약할게요!")
	resultRemote:FireClient(player, true, string.format("✅ %s 승인 완료! 수당 +%d원", product.name, commission))

	local newTitle = Insurance.getTitle(session.contracts)
	if newTitle ~= oldTitle then
		noticeRemote:FireAllClients(string.format("🎉 %s님이 [%s](으)로 승진했어요!", player.DisplayName, newTitle))
	end
end

-- stage는 늦게 도착한 이전 단계의 답을 걸러내는 데 쓴다.
local function answerConsult(player: Player, stage: unknown, itemId: unknown)
	local consult = consults[player]
	local session = PlayerData.get(player)
	if not consult or not session or type(itemId) ~= "string" or stage ~= consult.state.stage then
		return
	end
	if getDistance(player, consult.customer) > Config.AnswerDistance then
		consults[player] = nil
		releaseCustomer(consult.customer)
		resultRemote:FireClient(player, false, "고객과 너무 멀어져 상담이 취소됐어요.")
		return
	end

	local outcome = ConsultLogic.answer(consult.state, itemId, itemIds, Config.OptionCount, nextInteger)
	if outcome == "approved" then
		approveConsult(player, consult, session)
	elseif outcome == "next" then
		startStageTimer(player, consult)
		sendStage(player, consult, string.format("✅ 정답! %d번 힌트가 열렸어요.", consult.state.stage), true)
	elseif outcome == "wrong" then
		sendStage(player, consult, string.format("땡! 남은 기회 %d번", consult.state.hearts), false)
	elseif outcome == "failed" then
		failConsult(player, consult, "🙅 다음에 할게요", "기회를 다 썼어요. 상담 실패!")
	end
end

function spawnCustomer()
	local free: { number } = {}
	for index in spots do
		if not usedSpots[index] then
			table.insert(free, index)
		end
	end
	if #free == 0 then
		return
	end
	local spotIndex = free[rng:NextInteger(1, #free)]
	usedSpots[spotIndex] = true

	local name = SURNAMES[rng:NextInteger(1, #SURNAMES)] .. GIVEN_NAMES[rng:NextInteger(1, #GIVEN_NAMES)]
	local model, root, prompt, bubble = buildModel(name, spots[spotIndex])
	local customer: Customer = {
		name = name,
		product = Insurance.products[rng:NextInteger(1, #Insurance.products)],
		spotIndex = spotIndex,
		model = model,
		root = root,
		prompt = prompt,
		bubble = bubble,
	}
	prompt.Triggered:Connect(function(player)
		startConsult(player, customer)
	end)
end

function CustomerService.start(customerSpots: { CFrame }, remotes: { [string]: RemoteEvent })
	spots = customerSpots
	consultRemote = remotes.Consult
	resultRemote = remotes.Result
	noticeRemote = remotes.Notice
	folder.Parent = Workspace

	remotes.Answer.OnServerEvent:Connect(answerConsult)
	Players.PlayerRemoving:Connect(function(player)
		local consult = consults[player]
		if consult then
			consults[player] = nil
			releaseCustomer(consult.customer)
		end
	end)

	for _ = 1, math.min(Config.MaxCustomers, #spots) do
		spawnCustomer()
	end
end

return CustomerService
