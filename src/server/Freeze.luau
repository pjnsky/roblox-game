--!strict
-- 똥에 맞은 캐릭터(사람과 봇 공용)를 그 자리에 굳히고 표시를 붙인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config") :: ModuleScript) :: any

local Freeze = {}

-- 굳힌 뒤, 바로 풀 수 있는 함수를 돌려준다. 시간이 지나면 저절로 풀리고 onEnd는 한 번만 불린다.
function Freeze.start(character: Model, root: BasePart, seconds: number, onEnd: () -> ()): () -> ()
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Config.Poops.normal.color
	highlight.FillTransparency = 0.35
	highlight.Parent = character
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(90, 50)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = root
	billboard.Parent = character
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextSize = 36
	label.Text = "💩😵"
	label.Parent = billboard

	local ended = false
	local function stop()
		if ended then
			return
		end
		ended = true
		root.Anchored = false
		highlight:Destroy()
		billboard:Destroy()
		onEnd()
	end
	task.delay(seconds, stop)
	return stop
end

return Freeze
