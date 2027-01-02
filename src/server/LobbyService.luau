--!strict
-- 로비와 대결장을 오간다. 대결장에 들어갈 때 팀에 들어가고, 로비로 나오면 그 자리를 봇이 채운다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local DecorService = require(script.Parent.DecorService)
local HomeService = require(script.Parent.HomeService)
local LobbyBuilder = require(script.Parent.LobbyBuilder)
local PlayerState = require(script.Parent.PlayerState)

local LobbyService = {}

local PORTAL_GAP = 2 -- 포털을 연달아 밟는 것을 막는 시간(초)

local lobby: LobbyBuilder.Lobby
local teams: { Team }
local noticeRemote: RemoteEvent
local nextPortalAt: { [Player]: number } = {}
local leftRound: { [Player]: number } = {} -- 판 도중에 나온 사람과 그 판 번호

local function currentRound(): number
	return (Workspace:GetAttribute("RoundId") :: number?) or 0
end

-- 집이 있으면 집 앞으로, 없으면 로비로 보낸다.
function LobbyService.place(player: Player)
	local character = player.Character
	local home = HomeService.findByMember(player)
	if character then
		character:PivotTo(if home then HomeService.getEntrance(home) else lobby.spawn)
	end
end

local function enterArena(player: Player)
	local time = Workspace:GetServerTimeNow()
	if time < (nextPortalAt[player] or 0) or not PlayerState.get(player) or HomeService.findByMember(player) then
		return
	end
	nextPortalAt[player] = time + PORTAL_GAP
	-- 탈락한 뒤 나갔다 들어와 공짜로 되살아나는 것을 막는다.
	if Workspace:GetAttribute("RoundActive") and leftRound[player] == currentRound() then
		noticeRemote:FireClient(player, "이번 판에서 나왔어요. 다음 판부터 다시 들어갈 수 있어요!", "info")
		return
	end
	local home = HomeService.claim(player)
	if not home then
		noticeRemote:FireClient(player, "대결장이 꽉 찼어요. 잠시만 기다려 주세요!", "info")
		return
	end
	PlayerState.resetRound(player)
	player.Team = teams[home.team]
	player:SetAttribute("InArena", true)
	DecorService.join(player)
	LobbyService.place(player)
	local info = Config.Teams[home.team]
	noticeRemote:FireClient(player, string.format("%s %s이에요! 같은 팀과 힘을 합치세요!", info.icon, info.name), "good")
end

local function leaveArena(player: Player)
	if not HomeService.findByMember(player) then
		return
	end
	if Workspace:GetAttribute("RoundActive") then
		leftRound[player] = currentRound()
	end
	DecorService.release(player)
	HomeService.release(player)
	PlayerState.resetRound(player)
	player.Team = nil
	player.Neutral = true
	player:SetAttribute("InArena", false)
	nextPortalAt[player] = Workspace:GetServerTimeNow() + PORTAL_GAP
	LobbyService.place(player)
end

function LobbyService.forget(player: Player)
	nextPortalAt[player] = nil
	leftRound[player] = nil
end

function LobbyService.start(arenaTeams: { Team }, leaveRemote: RemoteEvent, notice: RemoteEvent)
	teams = arenaTeams
	noticeRemote = notice
	lobby = LobbyBuilder.build()
	lobby.portal.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = if character then Players:GetPlayerFromCharacter(character) else nil
		if player then
			enterArena(player)
		end
	end)
	leaveRemote.OnServerEvent:Connect(leaveArena)
end

return LobbyService
