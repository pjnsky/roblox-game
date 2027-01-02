--!strict
-- 팀이 함께 쓰는 똥 탄약. 집에 똥을 싸면 늘고 던지면 준다. 화면에 보이도록 Workspace Attribute에 둔다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any
local Balance = Config.Balance

local TeamAmmo = {}

local ATTRIBUTES = { "RedAmmo", "BlueAmmo" }

function TeamAmmo.get(team: number): number
	return (Workspace:GetAttribute(ATTRIBUTES[team]) :: number?) or 0
end

function TeamAmmo.add(team: number, amount: number)
	Workspace:SetAttribute(ATTRIBUTES[team], math.min(TeamAmmo.get(team) + amount, Balance.TeamAmmoMax))
end

-- 하나 꺼낸다. 없으면 false
function TeamAmmo.take(team: number): boolean
	local amount = TeamAmmo.get(team)
	if amount <= 0 then
		return false
	end
	Workspace:SetAttribute(ATTRIBUTES[team], amount - 1)
	return true
end

function TeamAmmo.reset()
	for _, attribute in ATTRIBUTES do
		Workspace:SetAttribute(attribute, Balance.TeamAmmoStart)
	end
end

return TeamAmmo
