--!strict
-- 사람이 모자랄 때 상대가 되어 주는 봇 집. 몸은 없고 집 게이지만 움직인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local HomeService = require(script.Parent.HomeService)
local Balance = Config.Balance

local BotService = {}

local rng = Random.new()

local function act(home: HomeService.Home)
	if rng:NextInteger(1, 100) > Balance.BotAttackChance then
		HomeService.addGauge(home, Balance.BotCharge)
		return
	end
	local targets = HomeService.getAlive()
	local own = table.find(targets, home)
	if own then
		table.remove(targets, own)
	end
	if #targets > 0 then
		HomeService.splash(targets[rng:NextInteger(1, #targets)], HomeService.getName(home))
	end
end

function BotService.start()
	task.spawn(function()
		while true do
			task.wait(Balance.BotActionSeconds)
			if Workspace:GetAttribute("RoundActive") then
				for _, home in HomeService.getAlive() do
					if home.botName and home.alive then
						act(home)
					end
				end
			end
		end
	end)
end

return BotService
