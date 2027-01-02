--!strict
-- 접속자끼리 계약 수를 겨루는 "오늘의 보험왕" 라운드
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local PlayerData = require(script.Parent.PlayerData)

local RoundService = {}

local function setPhase(active: boolean, seconds: number)
	Workspace:SetAttribute("RoundActive", active)
	Workspace:SetAttribute("RoundEndsAt", Workspace:GetServerTimeNow() + seconds)
end

-- 동점이면 모두 우승한다.
local function finishRound(notice: RemoteEvent)
	local best = 0
	local winners: { Player } = {}
	for _, player in Players:GetPlayers() do
		local session = PlayerData.get(player)
		if session and session.roundContracts > 0 then
			if session.roundContracts > best then
				best = session.roundContracts
				winners = { player }
			elseif session.roundContracts == best then
				table.insert(winners, player)
			end
		end
	end

	if #winners == 0 then
		notice:FireAllClients("라운드 종료! 이번에는 계약이 없었어요.")
		return
	end
	local names: { string } = {}
	for _, winner in winners do
		local session = PlayerData.get(winner)
		if session then
			session.money += Config.RoundWinnerBonus
			PlayerData.sync(winner)
			table.insert(names, winner.DisplayName)
		end
	end
	notice:FireAllClients(string.format("👑 오늘의 보험왕: %s (%d건) · 보너스 +%d원", table.concat(names, ", "), best, Config.RoundWinnerBonus))
end

function RoundService.start(notice: RemoteEvent)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local session = PlayerData.get(player)
				if session then
					session.roundContracts = 0
					PlayerData.sync(player)
				end
			end
			setPhase(true, Config.RoundSeconds)
			notice:FireAllClients("📢 새 라운드 시작! 계약을 가장 많이 따내세요.")
			task.wait(Config.RoundSeconds)

			setPhase(false, Config.IntermissionSeconds)
			finishRound(notice)
			task.wait(Config.IntermissionSeconds)
		end
	end)
end

return RoundService
