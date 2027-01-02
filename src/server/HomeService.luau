--!strict
-- 집 8채의 주인, 똥 게이지, 설사 웅덩이, 보호막을 관리한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Balance = Config.Balance

type Puddle = { part: Part, endsAt: number }
export type Home = {
	base: CFrame,
	owner: Player?,
	botName: string?,
	alive: boolean,
	gauge: number,
	shieldUntil: number,
	puddles: { Puddle },
	folder: Folder,
	pile: { Part },
	bubble: Part,
	nameLabel: TextLabel,
	bar: Frame,
}
export type HitResult = "hit" | "blocked" | "ignored"

local HomeService = {}

local YARD_HALF = 20
local PILE_LAYERS = { { 9, 3.4, 1.5 }, { 7, 3, 3.6 }, { 4.8, 2.6, 5.5 }, { 2.4, 2.4, 7.2 } } -- 너비, 높이, 중심 높이

local homes: { Home } = {}
local noticeRemote: RemoteEvent
local rng = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function addPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- 납작한 타원 모양을 만들려고 구 메시를 씌운다.
local function makeRound(part: Part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

function HomeService.getName(home: Home): string
	local owner = home.owner
	return if owner then owner.DisplayName else home.botName or "빈집"
end

local function isOccupied(home: Home): boolean
	return home.owner ~= nil or home.botName ~= nil
end

function HomeService.isShielded(home: Home): boolean
	return home.shieldUntil > now()
end

-- 게이지에 맞춰 똥 더미 크기와 머리 위 표시를 바꾼다.
local function refresh(home: Home)
	local visible = isOccupied(home) and home.gauge > 0
	local scale = 0.45 + home.gauge / Balance.MaxGauge * 1.3
	for index, part in home.pile do
		local transparency = if visible then 0 else 1
		part.Transparency = transparency
		local layer = PILE_LAYERS[index]
		if layer then
			part.Size = Vector3.new(layer[1], layer[2], layer[1]) * scale
			part.CFrame = home.base * CFrame.new(0, 0.4 + layer[3] * scale, -4)
		else
			-- 마지막 네 파트는 눈(흰자 둘, 눈동자 둘)
			local eye = index - #PILE_LAYERS
			local side = if eye % 2 == 1 then -1 else 1
			local pupil = eye > 2
			part.Size = Vector3.one * (if pupil then 0.7 else 1.4) * scale
			part.CFrame = home.base * CFrame.new(side * 1.3 * scale, 0.4 + 4 * scale, -4 - (if pupil then 4 else 3.4) * scale)
		end
	end

	home.bubble.Transparency = if HomeService.isShielded(home) then 0.75 else 1
	home.bar.Size = UDim2.fromScale(math.clamp(home.gauge / Balance.MaxGauge, 0, 1), 1)
	home.nameLabel.Text = if not isOccupied(home)
		then "🏠 빈집"
		elseif not home.alive then string.format("😵 %s 탈락", HomeService.getName(home))
		else string.format("💩 %s · %d", HomeService.getName(home), math.ceil(home.gauge))

	local owner = home.owner
	if owner then
		owner:SetAttribute("Gauge", math.ceil(home.gauge))
		owner:SetAttribute("Alive", home.alive)
		owner:SetAttribute("Puddles", #home.puddles)
		owner:SetAttribute("ShieldUntil", home.shieldUntil)
	end
end

local function removePuddle(home: Home, puddle: Puddle)
	local index = table.find(home.puddles, puddle)
	if index then
		table.remove(home.puddles, index)
		puddle.part:Destroy()
	end
end

-- 웅덩이를 모두 치우고 치운 개수를 돌려준다.
function HomeService.cleanPuddles(home: Home): number
	local count = #home.puddles
	for _, puddle in table.clone(home.puddles) do
		removePuddle(home, puddle)
	end
	refresh(home)
	return count
end

function HomeService.addGauge(home: Home, amount: number)
	if home.alive then
		home.gauge = math.min(home.gauge + amount, Balance.MaxGauge)
		refresh(home)
	end
end

-- 마지막에 싼 똥 색으로 더미를 칠한다.
function HomeService.paintPile(home: Home, color: Color3)
	for index = 1, #PILE_LAYERS do
		home.pile[index].Color = color
	end
end

function HomeService.addShield(home: Home, seconds: number)
	home.shieldUntil = math.max(home.shieldUntil, now() + seconds)
	refresh(home)
end

local function eliminate(home: Home)
	home.alive = false
	home.gauge = 0
	HomeService.cleanPuddles(home)
	noticeRemote:FireAllClients(string.format("😵 %s네 똥이 다 녹아 탈락!", HomeService.getName(home)), "bad")
end

local function damage(home: Home, amount: number)
	home.gauge = math.max(home.gauge - amount, 0)
	if home.gauge <= 0 then
		eliminate(home)
	else
		refresh(home)
	end
end

local function addPuddle(home: Home)
	local offset = CFrame.new(rng:NextNumber(-13, 13), 0.5, rng:NextNumber(-15, 5))
	local part = addPart(home.folder, "Puddle", Vector3.new(7, 0.5, 7), home.base * offset, Config.Poops.diarrhea.color)
	makeRound(part)
	local puddle: Puddle = { part = part, endsAt = now() + Balance.DiarrheaPuddleSeconds }
	table.insert(home.puddles, puddle)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "설사 웅덩이"
	prompt.ActionText = "닦기"
	prompt.HoldDuration = Balance.WipeHoldSeconds
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		if player == home.owner then
			removePuddle(home, puddle)
			refresh(home)
		else
			noticeRemote:FireClient(player, "이 웅덩이는 집주인만 닦을 수 있어요.", "info")
		end
	end)
end

-- 설사 공격. 바로 게이지를 깎고 웅덩이를 남긴다.
function HomeService.splash(home: Home, attackerName: string): HitResult
	if not isOccupied(home) or not home.alive then
		return "ignored"
	end
	if HomeService.isShielded(home) then
		return "blocked"
	end
	addPuddle(home)
	local owner = home.owner
	if owner then
		noticeRemote:FireClient(owner, string.format("🚨 %s님이 우리 집에 설사 테러! 웅덩이를 닦으세요!", attackerName), "bad")
	end
	damage(home, Balance.DiarrheaHitDamage)
	return "hit"
end

-- 레인보우 물결. 보호막이 있는 집은 안전하고, 이 피해만으로는 탈락하지 않는다.
function HomeService.waveFrom(source: Home, amount: number)
	for _, home in homes do
		if home ~= source and isOccupied(home) and home.alive and not HomeService.isShielded(home) then
			home.gauge = math.max(home.gauge - amount, math.min(home.gauge, 1))
			refresh(home)
		end
	end
end

function HomeService.revive(home: Home)
	home.alive = true
	home.gauge = Balance.ReviveGauge
	home.shieldUntil = now() + Balance.ReviveShieldSeconds
	refresh(home)
end

local function reset(home: Home)
	home.alive = isOccupied(home)
	home.gauge = if home.alive then Balance.StartGauge else 0
	home.shieldUntil = if home.alive then now() + Balance.StartShieldSeconds else 0
	HomeService.paintPile(home, Config.Poops.normal.color)
	HomeService.cleanPuddles(home)
end

function HomeService.resetAll()
	for _, home in homes do
		reset(home)
	end
end

function HomeService.getAll(): { Home }
	return homes
end

function HomeService.getAlive(): { Home }
	local alive: { Home } = {}
	for _, home in homes do
		if isOccupied(home) and home.alive then
			table.insert(alive, home)
		end
	end
	return alive
end

function HomeService.findByOwner(player: Player): Home?
	for _, home in homes do
		if home.owner == player then
			return home
		end
	end
	return nil
end

function HomeService.findAt(position: Vector3): Home?
	for _, home in homes do
		local offset = home.base:PointToObjectSpace(position)
		if math.abs(offset.X) <= YARD_HALF and math.abs(offset.Z) <= YARD_HALF then
			return home
		end
	end
	return nil
end

function HomeService.getEntrance(home: Home): CFrame
	return home.base * CFrame.new(0, 4, -15)
end

-- 사람 집이 MinHomes보다 적으면 봇으로 채우고, 넘치면 봇을 뺀다.
local function balanceBots()
	local humans, bots = 0, 0
	for _, home in homes do
		if home.owner then
			humans += 1
		elseif home.botName then
			bots += 1
		end
	end
	local wanted = math.clamp(Balance.MinHomes - humans, 0, #homes - humans)
	for index, home in homes do
		if bots > wanted and home.botName then
			home.botName = nil
			bots -= 1
			reset(home)
		elseif bots < wanted and not isOccupied(home) then
			home.botName = "봇 이웃 " .. index
			bots += 1
			reset(home)
		end
	end
end

-- 빈집을 먼저 주고, 없으면 봇 집을 비워 준다.
function HomeService.claim(player: Player): Home?
	local target: Home? = nil
	for _, home in homes do
		if not isOccupied(home) then
			target = home
			break
		elseif not home.owner and not target then
			target = home
		end
	end
	if not target then
		return nil
	end
	target.botName = nil
	target.owner = player
	reset(target)
	balanceBots()
	return target
end

function HomeService.release(player: Player)
	local home = HomeService.findByOwner(player)
	if home then
		home.owner = nil
		reset(home)
		balanceBots()
	end
end

-- 1초에 여러 번 불려 웅덩이 피해와 보호막 표시를 처리한다.
function HomeService.tick(deltaTime: number, active: boolean)
	local time = now()
	for _, home in homes do
		for _, puddle in table.clone(home.puddles) do
			if time >= puddle.endsAt then
				removePuddle(home, puddle)
			end
		end
		if active and home.alive and #home.puddles > 0 then
			damage(home, Balance.DiarrheaMeltPerSecond * #home.puddles * deltaTime)
		else
			refresh(home)
		end
	end
end

function HomeService.start(parent: Instance, bases: { CFrame }, notice: RemoteEvent)
	noticeRemote = notice
	for _, base in bases do
		local folder = Instance.new("Folder")
		folder.Name = "HomeState"
		folder.Parent = parent

		local pile: { Part } = {}
		for index = 1, #PILE_LAYERS + 4 do
			local eye = index - #PILE_LAYERS
			local color = if eye <= 0 then Config.Poops.normal.color elseif eye <= 2 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
			local part = addPart(folder, if eye <= 0 then "Pile" else "Eye", Vector3.one, base, color)
			makeRound(part)
			table.insert(pile, part)
		end

		local bubble = addPart(folder, "Shield", Vector3.new(52, 40, 52), base * CFrame.new(0, 4, 0), Color3.fromRGB(255, 220, 90))
		makeRound(bubble)
		bubble.CastShadow = false

		local board = addPart(folder, "GaugeBoard", Vector3.one, base * CFrame.new(0, 20, 8), Color3.new(1, 1, 1))
		board.Transparency = 1
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(190, 46)
		billboard.MaxDistance = 260
		billboard.AlwaysOnTop = true
		billboard.Parent = board
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0, 26)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.TextSize = 20
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.2
		nameLabel.Parent = billboard
		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(0, 29)
		track.Size = UDim2.new(1, 0, 0, 12)
		track.BackgroundColor3 = Color3.fromRGB(70, 60, 60)
		track.BorderSizePixel = 0
		track.Parent = billboard
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.fromRGB(255, 190, 60)
		bar.BorderSizePixel = 0
		bar.Parent = track

		table.insert(homes, {
			base = base,
			owner = nil,
			botName = nil,
			alive = false,
			gauge = 0,
			shieldUntil = 0,
			puddles = {},
			folder = folder,
			pile = pile,
			bubble = bubble,
			nameLabel = nameLabel,
			bar = bar,
		} :: Home)
	end
	balanceBots()
	HomeService.resetAll()
end

return HomeService
