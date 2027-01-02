--!strict
-- "똥 싸기" 처리: 내 집이면 충전과 숨은 스킬, 남의 집이면 설사 공격. 위치와 배 속은 서버 값만 믿는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local PlayerState = require(script.Parent.PlayerState)
local PoopLogic = require(script.Parent.PoopLogic)
local TeamAmmo = require(script.Parent.TeamAmmo)
local Balance = Config.Balance

local PoopService = {}

local noticeRemote: RemoteEvent

local skills: { [string]: (player: Player, home: HomeService.Home) -> string } = {
	normal = function(_, home)
		HomeService.addGauge(home, Balance.NormalCharge)
		return string.format("💩 뿌직! 게이지 +%d", Balance.NormalCharge)
	end,
	gold = function(_, home)
		HomeService.addGauge(home, Balance.GoldCharge)
		HomeService.addShield(home, Balance.GoldShieldSeconds)
		return string.format("🌟 숨은 스킬! 게이지 +%d, 황금 보호막 %d초", Balance.GoldCharge, Balance.GoldShieldSeconds)
	end,
	rainbow = function(player, home)
		HomeService.addGauge(home, Balance.RainbowCharge)
		HomeService.cleanPuddles(home)
		HomeService.waveFrom(home, Balance.RainbowWaveDamage)
		PlayerState.boostSpeed(player, Balance.RainbowSpeedSeconds)
		noticeRemote:FireAllClients(string.format("🌈 %s님의 레인보우 물결! 상대 팀 집 게이지 -%d", player.DisplayName, Balance.RainbowWaveDamage), "info")
		return string.format("🌈 숨은 스킬! 게이지 +%d, 슈퍼 스피드 %d초", Balance.RainbowCharge, Balance.RainbowSpeedSeconds)
	end,
}

local function poop(player: Player)
	local state = PlayerState.get(player)
	local home = HomeService.findByMember(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local time = Workspace:GetServerTimeNow()
	if not state or not root or not root:IsA("BasePart") or time < state.nextPoopAt then
		return
	end
	if not Workspace:GetAttribute("RoundActive") then
		noticeRemote:FireClient(player, "다음 판이 시작되면 쌀 수 있어요.", "info")
		return
	end
	if not home or not home.alive then
		noticeRemote:FireClient(player, "지금은 구경 중이에요.", "info")
		return
	end
	local target = HomeService.findAt(root.Position)
	if not target then
		noticeRemote:FireClient(player, "길에서는 안 돼요! 집 마당으로 가세요.", "info")
		return
	end

	local isMine = target == home
	if not isMine and not target.alive then
		noticeRemote:FireClient(player, "이 집에는 녹일 똥이 없어요.", "info")
		return
	end
	local kind = PoopLogic.takeFromBelly(state.belly, not isMine)
	if not kind and isMine then
		kind = PoopLogic.takeFromBelly(state.belly, true) -- 다른 똥이 없으면 설사똥을 집에서 탄약으로 바꾼다
	end
	if not kind then
		noticeRemote:FireClient(player, if isMine then "쌀 똥이 없어요. 음식을 찾아 먹으세요!" else "설사똥이 있어야 공격할 수 있어요. 쓰레기통을 뒤져 보세요!", "info")
		return
	end
	state.nextPoopAt = time + Balance.PoopCooldown
	PlayerState.sync(player)

	if isMine then
		local message = "💦 설사똥을 팀 탄약으로 바꿨어요!"
		if kind ~= "diarrhea" then
			HomeService.paintPile(home, kind)
			message = skills[kind](player, home)
		end
		TeamAmmo.add(home.team, Balance.AmmoPerPoop)
		message ..= string.format(" · 팀 탄약 +%d", Balance.AmmoPerPoop)
		noticeRemote:FireClient(player, message, "good")
		return
	end
	local targetName = HomeService.getName(target)
	local result = HomeService.splash(target, player.DisplayName)
	if result == "hit" then
		noticeRemote:FireClient(player, string.format("💦 %s네 똥이 녹아내려요!", targetName), "good")
	else
		noticeRemote:FireClient(player, string.format("🛡️ %s네 보호막에 막혔어요!", targetName), "bad")
	end
end

function PoopService.start(poopRemote: RemoteEvent, notice: RemoteEvent)
	noticeRemote = notice
	poopRemote.OnServerEvent:Connect(poop)
end

return PoopService
