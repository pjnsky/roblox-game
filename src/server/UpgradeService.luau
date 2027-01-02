--!strict
-- 본점 키오스크에서 수수료로 강화를 산다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Insurance = require(ReplicatedStorage:WaitForChild("Insurance") :: ModuleScript) :: any
local PlayerData = require(script.Parent.PlayerData)

type Kind = "shoes" | "training"

local UpgradeService = {}

local function buy(player: Player, kind: Kind, label: string, notice: RemoteEvent)
	local session = PlayerData.get(player)
	if not session then
		return
	end
	local level = if kind == "shoes" then session.shoes else session.training
	if level >= Config.MaxUpgradeLevel then
		notice:FireClient(player, label .. "은(는) 이미 최고 레벨이에요.")
		return
	end
	local cost = Insurance.getUpgradeCost(Config.UpgradeBaseCost, Config.UpgradeCostGrowth, level)
	if session.money < cost then
		notice:FireClient(player, string.format("수수료가 부족해요. 필요 %d원 / 보유 %d원", cost, session.money))
		return
	end
	session.money -= cost
	if kind == "shoes" then
		session.shoes += 1
	else
		session.training += 1
	end
	PlayerData.sync(player)
	notice:FireClient(player, string.format("%s Lv.%d 달성! (-%d원)", label, level + 1, cost))
end

local function addPrompt(kiosk: Part, kind: Kind, label: string, effect: string, notice: RemoteEvent)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = label
	prompt.ActionText = effect
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = kiosk
	prompt.Triggered:Connect(function(player)
		buy(player, kind, label, notice)
	end)
end

function UpgradeService.start(shoesKiosk: Part, trainingKiosk: Part, notice: RemoteEvent)
	addPrompt(shoesKiosk, "shoes", "운동화", "이동 속도 강화", notice)
	addPrompt(trainingKiosk, "training", "상담 교육", "수수료 강화", notice)
end

return UpgradeService
