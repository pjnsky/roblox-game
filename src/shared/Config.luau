--!strict
-- 공용 설정 (ReplicatedStorage.Config)
-- 게임 밸런스는 바로 아래 Balance의 숫자만 바꾸면 된다. 모두 플레이 테스트 전 임시값이다.

local Balance = {
	-- ① 라운드 ------------------------------------------------------------
	RoundSeconds = 240, -- 한 판 시간(초)
	IntermissionSeconds = 12, -- 판과 판 사이 쉬는 시간(초)
	EndGraceSeconds = 10, -- 한 집만 남거나 사람이 모두 탈락한 뒤 판이 끝날 때까지 기다리는 시간(초). 이때 되살아날 수 있다

	-- ② 집 (똥 게이지) ------------------------------------------------------
	StartGauge = 150, -- 판을 시작할 때 게이지
	MaxGauge = 1000, -- 집 최대 게이지
	StartShieldSeconds = 20, -- 시작 직후 공격을 막아 주는 보호막(초)

	-- 집 업그레이드: 한 판 동안 모은 똥(충전한 게이지를 모두 더한 값)으로 단계가 오른다
	HouseNeed = { 0, 200, 500, 900 }, -- 나무집, 벽돌집, 돌집, 황금성이 되는 데 필요한 양
	HouseArmor = { 0, 15, 30, 45 }, -- 단계마다 줄여 주는 공격 피해(%)

	-- ③ 음식 --------------------------------------------------------------
	BellySize = 8, -- 배 속에 담을 수 있는 똥 개수
	FoodRespawnSeconds = { -- 먹은 뒤 음식이 다시 나오는 시간(초)
		trash = 8, -- 쓰레기통
		restaurant = 12, -- 음식점
		building = 15, -- 건물
		tree = 25, -- 나무 위
	},
	-- 음식이 어떤 똥이 될지 정하는 확률. 숫자가 클수록 잘 나오고, 한 줄의 합이 100이면 그대로 %가 된다.
	FoodChance = {
		trash = { normal = 50, gold = 5, rainbow = 0, diarrhea = 45 }, -- diarrhea가 쓰레기통 설사 확률
		restaurant = { normal = 80, gold = 20, rainbow = 0, diarrhea = 0 },
		building = { normal = 68, gold = 30, rainbow = 2, diarrhea = 0 },
		tree = { normal = 50, gold = 30, rainbow = 20, diarrhea = 0 }, -- gold와 rainbow가 고급 음식 확률
	},

	-- ④ 똥 색깔별 효과 ------------------------------------------------------
	PoopCooldown = 1.5, -- 똥을 한 번 싼 뒤 다시 쌀 때까지(초)
	NormalCharge = 8, -- 일반똥: 게이지 충전량
	GoldCharge = 20, -- 황금똥: 게이지 충전량
	GoldShieldSeconds = 12, -- 황금똥 숨은 스킬: 보호막 시간(초)
	RainbowCharge = 40, -- 레인보우똥: 게이지 충전량
	RainbowSpeedBonus = 12, -- 레인보우똥 숨은 스킬: 추가 이동 속도
	RainbowSpeedSeconds = 10, -- 레인보우똥 숨은 스킬: 빨라지는 시간(초)
	RainbowWaveDamage = 25, -- 레인보우똥 숨은 스킬: 상대 팀 집 게이지 감소 (이것만으로는 탈락하지 않음)

	-- ⑤ 설사 공격 -----------------------------------------------------------
	DiarrheaHitDamage = 8, -- 싸는 순간 줄어드는 게이지
	DiarrheaMeltPerSecond = 1.5, -- 웅덩이가 남아 있는 동안 1초마다 녹는 게이지
	DiarrheaPuddleSeconds = 12, -- 웅덩이가 남아 있는 시간(초)
	WipeHoldSeconds = 2, -- 집주인이 웅덩이 하나를 직접 닦을 때 누르고 있는 시간(초). 무료

	-- 똥 던지기
	ThrowFreezeSeconds = 5, -- 맞은 상대가 못 움직이는 시간(초)
	ThrowSafeSeconds = 3, -- 풀려난 뒤 다시 맞아도 굳지 않는 시간(초). 계속 묶이는 것을 막는다
	ThrowCooldown = 2, -- 한 번 던진 뒤 다시 던질 때까지(초)
	ThrowChargeSeconds = 1.2, -- 힘이 가득 찰 때까지 누르고 있는 시간(초)
	ThrowMinRange = 15, -- 살짝 눌렀을 때 날아가는 거리
	ThrowMaxRange = 80, -- 힘을 가득 모았을 때 날아가는 거리
	ThrowAngle = 30, -- 위로 던지는 각도(도). 클수록 높이 떠서 날아간다
	ThrowGravity = 100, -- 똥이 떨어지는 세기. 클수록 빨리 날아가 빨리 떨어진다

	-- 팀 탄약: 누구나 채우고 누구나 던질 때 쓴다
	AmmoPerPoop = 2, -- 집에 한 번 쌀 때마다 늘어나는 팀 탄약
	TeamAmmoStart = 5, -- 판을 시작할 때 팀 탄약
	TeamAmmoMax = 30, -- 팀 탄약 최대 개수

	-- ⑥ 이동 속도 -----------------------------------------------------------
	WalkSpeed = 18, -- 기본 이동 속도
	ShoesSpeedBonus = 6, -- 신발을 샀을 때 추가 속도

	-- ⑦ 상점 --------------------------------------------------------------
	PlungerCooldown = 10, -- 뚜러뻥을 쓴 뒤 다시 쓸 때까지(초)
	ReviveGauge = 150, -- 되살아났을 때 게이지
	ReviveShieldSeconds = 8, -- 되살아난 직후 보호막(초)
	-- 화면에 보여 주는 로벅스 가격. 실제 결제 가격은 Roblox 크리에이터 대시보드에서 똑같이 맞춰야 한다.
	RevivePrice = 25,
	ShoesPrice = 99,
	PlungerPrice = 15,

	-- ⑧ 봇 이웃 (혼자 테스트할 때 상대가 되어 준다) ------------------------------
	TeamSize = 5, -- 한 팀 인원
	FillWithBots = true, -- 모자란 자리를 봇으로 채운다. false면 봇을 쓰지 않는다
	BotWalkSpeed = 13, -- 봇이 걷는 속도
	BotThrowSeconds = 8, -- 봇이 똥을 던지는 평균 간격(초)
	BotThrowRange = 55, -- 봇이 상대를 알아보고 던지는 거리
	BotAimError = 20, -- 봇이 거리를 틀리는 정도(%). 클수록 못 맞힌다
	BotActionSeconds = 7, -- 봇이 한 번 행동하는 간격(초)
	BotCharge = 6, -- 봇이 자기 집에 쌓는 게이지
	BotAttackChance = 12, -- 봇이 쌓는 대신 남의 집에 설사 공격을 할 확률(%)
}

-- 상품 ID. 크리에이터 대시보드에서 상품을 만든 뒤 0을 그 번호로 바꾼다. 0이면 실제 서버에서 "준비 중"으로 나온다.
local ProductIds = {
	revive = 0, -- 되살아나기: 개발자 상품(Developer Product) ID
	shoes = 0, -- 신발: 게임패스(Game Pass) ID
	plunger = 0, -- 뚜러뻥: 개발자 상품(Developer Product) ID
}

-- true면 Roblox Studio에서만 로벅스 없이 가짜 구매가 된다. 실제 서버에서는 켜져 있어도 동작하지 않는다.
local StudioTestPurchase = true

----------------------------------------------------------------------------
-- 아래는 이름·그림·색 같은 내용 데이터다. 밸런스 조절에는 건드리지 않아도 된다.
----------------------------------------------------------------------------
export type PoopKind = "normal" | "gold" | "rainbow" | "diarrhea"
export type FoodSource = "trash" | "restaurant" | "building" | "tree"
export type ProductKey = "revive" | "shoes" | "plunger"

local Config = {
	GameName = "똥 만들기 게임",
	Version = "0.10.0",
	Balance = Balance,
	ProductIds = ProductIds,
	StudioTestPurchase = StudioTestPurchase,
	DataStoreName = "PoopGameV1",

	HouseLevels = {
		{ name = "나무집", icon = "🏠" },
		{ name = "벽돌집", icon = "🧱" },
		{ name = "돌집", icon = "🏰" },
		{ name = "황금성", icon = "👑" },
	},
	HomeScale = 1.6, -- 다섯 명이 함께 쓰는 팀 집 크기 (1이면 마당 한 변이 40)

	-- 1번은 북쪽 집, 2번은 남쪽 집
	Teams = {
		{ name = "빨강팀", icon = "🔴", color = Color3.fromRGB(226, 70, 70), brick = "Bright red" },
		{ name = "파랑팀", icon = "🔵", color = Color3.fromRGB(60, 120, 226), brick = "Bright blue" },
	},

	Poops = {
		normal = { name = "일반똥", icon = "💩", color = Color3.fromRGB(139, 90, 50) },
		gold = { name = "황금똥", icon = "🌟", color = Color3.fromRGB(255, 200, 40) },
		rainbow = { name = "레인보우똥", icon = "🌈", color = Color3.fromRGB(255, 110, 200) },
		diarrhea = { name = "설사똥", icon = "💦", color = Color3.fromRGB(150, 170, 60) },
	} :: { [string]: { name: string, icon: string, color: Color3 } },

	-- 장소마다, 나올 똥 종류에 맞춰 보여 줄 음식
	Foods = {
		trash = { normal = { "🍞 딱딱한 빵", "🍌 까만 바나나" }, gold = { "🍕 멀쩡한 피자" }, diarrhea = { "🐟 수상한 생선", "🥛 오래된 우유" } },
		restaurant = { normal = { "🍜 라면", "🍙 김밥", "🍗 치킨" }, gold = { "🍣 특선 초밥", "🥩 스테이크" } },
		building = { normal = { "🍪 쿠키", "🍩 도넛" }, gold = { "🍰 생일 케이크" }, rainbow = { "🧁 무지개 컵케이크" } },
		tree = { normal = { "🍎 사과", "🍊 귤" }, gold = { "🍯 황금 꿀" }, rainbow = { "🍭 무지개 열매" } },
	} :: { [string]: { [string]: { string } } },

	SourceNames = { trash = "쓰레기통", restaurant = "음식점", building = "건물", tree = "나무 위" } :: { [string]: string },

	-- 집 꾸미기 (공짜). key는 DecorService가 쓰는 이름이라 바꾸지 않는다.
	Decor = {
		{ key = "wall", name = "벽", options = {
			{ color = Color3.fromRGB(255, 158, 158) },
			{ color = Color3.fromRGB(255, 208, 120) },
			{ color = Color3.fromRGB(150, 214, 160) },
			{ color = Color3.fromRGB(140, 196, 250) },
			{ color = Color3.fromRGB(198, 168, 248) },
			{ color = Color3.fromRGB(255, 252, 244) },
		} },
		{ key = "roof", name = "지붕", options = {
			{ color = Color3.fromRGB(232, 92, 84) },
			{ color = Color3.fromRGB(255, 166, 56) },
			{ color = Color3.fromRGB(70, 160, 100) },
			{ color = Color3.fromRGB(70, 120, 210) },
			{ color = Color3.fromRGB(150, 100, 210) },
			{ color = Color3.fromRGB(139, 90, 50) },
		} },
		{ key = "fence", name = "울타리", options = {
			{ color = Color3.fromRGB(255, 252, 244) },
			{ color = Color3.fromRGB(156, 104, 62) },
			{ color = Color3.fromRGB(255, 150, 190) },
			{ color = Color3.fromRGB(255, 214, 80) },
			{ color = Color3.fromRGB(130, 210, 240) },
			{ color = Color3.fromRGB(70, 70, 80) },
		} },
		{ key = "yard", name = "마당", options = {
			{ key = "none", icon = "❌" },
			{ key = "flowers", icon = "🌷" },
			{ key = "balloons", icon = "🎈" },
			{ key = "snowman", icon = "⛄" },
			{ key = "toilet", icon = "🚽" },
			{ key = "rainbow", icon = "🌈" },
		} },
	} :: { { key: string, name: string, options: { { key: string?, icon: string?, color: Color3? } } } },

	Products = {
		{ key = "revive", icon = "💖", name = "되살아나기", info = "탈락해도 다시 도전!", price = Balance.RevivePrice },
		{ key = "shoes", icon = "👟", name = "신발", info = "한 번 사면 계속 빨라요", price = Balance.ShoesPrice },
		{ key = "plunger", icon = "🪠", name = "뚜러뻥", info = "우리 집 설사를 한 번에 청소", price = Balance.PlungerPrice },
	},
}

return table.freeze(Config)
