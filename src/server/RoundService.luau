--!strict
-- 5:5 팀전의 시작과 끝. 상대 팀 집이 탈락하거나, 시간이 끝났을 때 집 게이지가 높은 팀이 이긴다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local PlayerState = require(script.Parent.PlayerState)
local TeamAmmo = require(script.Parent.TeamAmmo)
local Balance = Config.Balance

local RoundService = {}

local TICK_SECONDS = 0.25

local function setPhase(active: boolean, seconds: number)
	Workspace:SetAttribute("RoundActive", active)
	Workspace:SetAttribute("RoundEndsAt", Workspace:GetServerTimeNow() + seconds)
end

function RoundService.sendHome(player: Player)
	local home = HomeService.findByMember(player)
	local character = player.Character
	if home and character then
		character:PivotTo(HomeService.getEntrance(home))
	end
end

-- 승부가 난 상태인지: 한 팀 집이 탈락했거나 대결장에 사람이 없다.
local function isDecided(): boolean
	return #HomeService.getAlive() < #HomeService.getAll() or not HomeService.hasHumans()
end

local function announceWinner(notice: RemoteEvent)
	local totals = HomeService.getTeamTotals()
	local score = string.format("🔴 %d : %d 🔵", totals[1], totals[2])
	if totals[1] == totals[2] then
		notice:FireAllClients("🤝 비겼어요! " .. score, "info")
		return
	end
	local winner = if totals[1] > totals[2] then 1 else 2
	for _, member in HomeService.getAll()[winner].members do
		local state = PlayerState.get(member)
		if state then
			state.wins += 1
			PlayerState.sync(member)
		end
	end
	notice:FireAllClients(string.format("👑 %s 승리! %s", Config.Teams[winner].name, score), "good")
end

local function playRound(notice: RemoteEvent)
	HomeService.resetAll()
	TeamAmmo.reset()
	Workspace:SetAttribute("RoundId", ((Workspace:GetAttribute("RoundId") :: number?) or 0) + 1)
	for _, player in Players:GetPlayers() do
		if HomeService.findByMember(player) then
			PlayerState.resetRound(player)
			RoundService.sendHome(player)
		end
	end
	setPhase(true, Balance.RoundSeconds)
	notice:FireAllClients("📢 5:5 팀전 시작! 집에 똥을 쌓고 상대 팀에게 똥을 던지세요!", "good")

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
			if not HomeService.hasHumans() then -- 모두 로비에 있으면 기다린다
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
