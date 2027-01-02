--!strict
-- 판 시작과 끝. 마지막까지 남거나, 시간이 끝났을 때 게이지가 가장 높은 집이 이긴다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local PlayerState = require(script.Parent.PlayerState)
local Balance = Config.Balance

local RoundService = {}

local TICK_SECONDS = 0.25

local function setPhase(active: boolean, seconds: number)
	Workspace:SetAttribute("RoundActive", active)
	Workspace:SetAttribute("RoundEndsAt", Workspace:GetServerTimeNow() + seconds)
end

function RoundService.sendHome(player: Player)
	local home = HomeService.findByOwner(player)
	local character = player.Character
	if home and character then
		character:PivotTo(HomeService.getEntrance(home))
	end
end

-- 승부가 난 상태인지: 한 집만 남았거나 살아 있는 사람이 없다.
local function isDecided(): boolean
	local alive = HomeService.getAlive()
	if #alive <= 1 then
		return true
	end
	for _, home in alive do
		if home.owner then
			return false
		end
	end
	return true
end

local function announceWinner(notice: RemoteEvent)
	local best = 0
	local winners: { HomeService.Home } = {}
	for _, home in HomeService.getAlive() do
		local gauge = math.ceil(home.gauge)
		if gauge > best then
			best = gauge
			winners = { home }
		elseif gauge == best then
			table.insert(winners, home)
		end
	end
	if #winners == 0 then
		notice:FireAllClients("판이 끝났어요. 이번에는 이긴 집이 없어요!", "info")
		return
	end
	local names: { string } = {}
	for _, home in winners do
		table.insert(names, HomeService.getName(home))
		local owner = home.owner
		local state = if owner then PlayerState.get(owner) else nil
		if owner and state then
			state.wins += 1
			PlayerState.sync(owner)
		end
	end
	notice:FireAllClients(string.format("👑 똥 대장: %s (게이지 %d)", table.concat(names, ", "), best), "good")
end

local function playRound(notice: RemoteEvent)
	HomeService.resetAll()
	for _, player in Players:GetPlayers() do
		PlayerState.resetRound(player)
		RoundService.sendHome(player)
	end
	setPhase(true, Balance.RoundSeconds)
	notice:FireAllClients("📢 시작! 음식을 먹고 우리 집에 똥을 쌓으세요!", "good")

	local endsAt = Workspace:GetServerTimeNow() + Balance.RoundSeconds
	local decidedFor = 0
	while Workspace:GetServerTimeNow() < endsAt and decidedFor < Balance.EndGraceSeconds do
		local deltaTime = task.wait(TICK_SECONDS)
		HomeService.tick(deltaTime, true)
		decidedFor = if isDecided() then decidedFor + deltaTime else 0
	end
end

function RoundService.start(notice: RemoteEvent)
	task.spawn(function()
		while true do
			if #Players:GetPlayers() == 0 then
				setPhase(false, 0)
				task.wait(1)
				continue
			end
			playRound(notice)
			setPhase(false, Balance.IntermissionSeconds)
			announceWinner(notice)
			task.wait(Balance.IntermissionSeconds)
		end
	end)
end

return RoundService
