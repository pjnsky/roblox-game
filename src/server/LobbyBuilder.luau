--!strict
-- 대왕 똥 아래의 로비를 코드로 만든다. 동네와 멀리 떨어져 있고, 똥 입속으로 대결장에 들어간다.
local Workspace = game:GetService("Workspace")

export type Lobby = { spawn: CFrame, portal: Part }

local LobbyBuilder = {}

local CENTER = CFrame.new(0, 0, 600)
local RADIUS = 55
local BROWN = Color3.fromRGB(139, 90, 50)
local WHITE = Color3.fromRGB(255, 252, 244)
local GOLD = Color3.fromRGB(255, 200, 40)
local BLACK = Color3.fromRGB(40, 40, 46)

function LobbyBuilder.build(): Lobby
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"

	local function addPart(name: string, size: Vector3, offset: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = CENTER * offset
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = folder
		return part
	end
	-- 세워진 원기둥
	local function addCylinder(name: string, height: number, width: number, offset: Vector3, color: Color3): Part
		local part = addPart(name, Vector3.new(height, width, width), CFrame.new(offset) * CFrame.Angles(0, 0, math.pi / 2), color)
		part.Shape = Enum.PartType.Cylinder
		return part
	end
	-- 납작한 공
	local function addRound(name: string, size: Vector3, offset: Vector3, color: Color3): Part
		local part = addPart(name, size, CFrame.new(offset), color)
		part.CanCollide = false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	-- 플레이어가 나타나는 쪽(+Z)을 보는 간판
	local function addSign(text: string, size: Vector3, offset: CFrame, color: Color3): Part
		local sign = addPart("Sign", size, offset * CFrame.Angles(0, math.pi, 0), color)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0.04, 0.06)
		label.Size = UDim2.fromScale(0.92, 0.88)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = WHITE
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
		return sign
	end

	addCylinder("LobbyFloor", 4, RADIUS * 2, Vector3.new(0, -2, 0), Color3.fromRGB(190, 236, 150))
	addCylinder("LobbyRug", 0.2, 50, Vector3.new(0, 0.1, 0), Color3.fromRGB(255, 226, 170))

	-- 두루마리 휴지 기둥이 대왕 똥을 받친다.
	for _, x in { -24, 24 } do
		for _, z in { -24, 24 } do
			addCylinder("PaperPillar", 22, 8, Vector3.new(x, 11, z), WHITE)
			addCylinder("PaperCore", 0.4, 9, Vector3.new(x, 0.4, z), Color3.fromRGB(206, 170, 120))
		end
	end
	for _, layer in { { 66, 20, 30 }, { 50, 18, 44 }, { 34, 16, 56 }, { 16, 16, 67 } } do -- 너비, 높이, 중심 높이
		addRound("GiantPoop", Vector3.new(layer[1], layer[2], layer[1]), Vector3.new(0, layer[3], 0), BROWN)
	end
	for _, side in { -1, 1 } do
		addRound("GiantEye", Vector3.new(10, 12, 6), Vector3.new(side * 8, 46, 24), WHITE)
		addRound("GiantPupil", Vector3.new(5, 6, 3), Vector3.new(side * 8, 45.5, 26.5), BLACK)
	end
	addRound("GiantMouth", Vector3.new(16, 5, 4), Vector3.new(0, 33, 32), BLACK)

	local lamp = addPart("LobbyLamp", Vector3.new(1, 1, 1), CFrame.new(0, 15, 0), WHITE)
	lamp.Transparency = 1
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Range = 50
	light.Brightness = 1.5
	light.Parent = lamp

	-- 대결장 입구: 똥 얼굴의 커다란 입속으로 걸어 들어간다. 똥은 모두 통과할 수 있다.
	for _, layer in { { 24, 12, 5 }, { 18, 9, 11.5 }, { 10, 7, 16 } } do -- 너비, 높이, 중심 높이
		addRound("GatePoop", Vector3.new(layer[1], layer[2], layer[1]), Vector3.new(0, layer[3], -26), Color3.fromRGB(166, 110, 62))
	end
	for _, side in { -1, 1 } do
		addRound("GateEye", Vector3.new(3.6, 4.2, 2.4), Vector3.new(side * 3.4, 12.4, -17.8), WHITE)
		addRound("GatePupil", Vector3.new(1.8, 2.2, 1.2), Vector3.new(side * 3.4, 12.2, -16.8), BLACK)
	end
	addRound("GateLips", Vector3.new(11.5, 10.5, 4), Vector3.new(0, 4.6, -15), BROWN)
	addRound("GateMouth", Vector3.new(9.5, 9, 4), Vector3.new(0, 4.5, -14.4), Color3.fromRGB(120, 70, 220)).Material = Enum.Material.Neon
	local portal = addPart("Portal", Vector3.new(8, 8, 2), CFrame.new(0, 4.2, -15), BLACK)
	portal.Transparency = 1
	portal.CanCollide = false
	addSign("⚔️ 똥 속으로 들어가면 대결장!", Vector3.new(18, 2.6, 0.6), CFrame.new(0, 17, -14), Color3.fromRGB(226, 70, 70))

	-- 친구 초대판. 클라이언트가 이 안내의 이름을 보고 초대 창을 연다.
	local inviteBoard = addSign("💌 친구 초대하기", Vector3.new(12, 6, 0.6), CFrame.new(-17, 5, -8) * CFrame.Angles(0, math.rad(35), 0), Color3.fromRGB(255, 110, 150))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InvitePrompt"
	prompt.ObjectText = "같이 놀 친구"
	prompt.ActionText = "초대하기"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = inviteBoard
	addSign(
		"📖 놀이 방법\n💩 먹고 집에 똥 쌓기\n🎯 상대에게 똥 던지기\n게이지가 높은 팀이 승리!",
		Vector3.new(13, 8, 0.6),
		CFrame.new(17, 6, -8) * CFrame.Angles(0, math.rad(-35), 0),
		Color3.fromRGB(80, 130, 210)
	)

	-- 바깥으로 떨어지지 않게 막는 투명 벽
	for index = 1, 16 do
		local wall = addPart("LobbyWall", Vector3.new(23, 60, 2), CFrame.Angles(0, index / 16 * math.pi * 2, 0) * CFrame.new(0, 30, -RADIUS + 1), WHITE)
		wall.Transparency = 1
		wall.CastShadow = false
	end

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "LobbySpawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(14, 0.4, 10)
	spawnPad.CFrame = CENTER * CFrame.new(0, 0.3, 16)
	spawnPad.Color = GOLD
	spawnPad.Material = Enum.Material.SmoothPlastic
	spawnPad.Duration = 0
	spawnPad.Parent = folder

	folder.Parent = Workspace
	return { spawn = CENTER * CFrame.new(0, 4, 16), portal = portal }
end

return LobbyBuilder
