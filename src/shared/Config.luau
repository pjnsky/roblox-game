--!strict
-- 공용 설정 (ReplicatedStorage.Config)
-- 밸런스 수치는 모두 플레이 테스트 전 임시값이다. 조정은 이 파일에서만 한다.
export type Item = { id: string, name: string, hint: string }

-- 고객 니즈 아이템과 힌트. 힌트 하나에 답이 하나만 떠오르게 쓴다.
local items: { Item } = {
	{ id = "apple", name = "🍎 사과", hint = "빨갛고 아삭한 과일이에요. 백설공주가 한입 베어 물었죠." },
	{ id = "banana", name = "🍌 바나나", hint = "노란 껍질을 벗겨 먹는 길쭉한 과일이에요." },
	{ id = "car", name = "🚗 자동차", hint = "바퀴가 네 개예요. 운전면허가 있어야 몰 수 있어요." },
	{ id = "house", name = "🏠 집", hint = "하루를 마치면 돌아가 쉬는 곳이에요." },
	{ id = "friend", name = "🧑‍🤝‍🧑 친구", hint = "같이 놀고 비밀도 나누는 사이예요." },
	{ id = "dog", name = "🐶 강아지", hint = "꼬리를 흔들며 반겨 주고, 산책을 정말 좋아해요." },
	{ id = "cat", name = "🐱 고양이", hint = "야옹 하고 울고, 상자만 보면 들어가요." },
	{ id = "phone", name = "📱 휴대폰", hint = "전화도 하고 사진도 찍어요. 매일 충전해야 해요." },
	{ id = "umbrella", name = "☂️ 우산", hint = "비 오는 날 꼭 챙겨야 해요." },
	{ id = "glasses", name = "👓 안경", hint = "눈이 나쁘면 콧등에 걸쳐 써요." },
	{ id = "watch", name = "⌚ 손목시계", hint = "손목에 차고 시간을 확인해요." },
	{ id = "bicycle", name = "🚲 자전거", hint = "두 바퀴로 달려요. 페달을 밟아야 앞으로 가요." },
	{ id = "airplane", name = "✈️ 비행기", hint = "하늘을 날아 먼 나라로 데려다줘요." },
	{ id = "bed", name = "🛏️ 침대", hint = "푹신한 이곳에 누워 잠을 자요." },
	{ id = "book", name = "📚 책", hint = "한 장씩 넘기며 글을 읽어요. 도서관에 가득해요." },
	{ id = "guitar", name = "🎸 기타", hint = "줄 여섯 개를 튕겨 연주해요." },
	{ id = "kimbap", name = "🍙 김밥", hint = "밥과 속재료를 김으로 돌돌 말았어요. 소풍 단골 메뉴예요." },
	{ id = "coffee", name = "☕ 커피", hint = "쓴맛이 나는 까만 음료예요. 마시면 잠이 달아나요." },
	{ id = "ring", name = "💍 반지", hint = "손가락에 끼워요. 청혼할 때 건네기도 해요." },
	{ id = "tooth", name = "🦷 치아", hint = "하루 세 번 닦아야 해요. 썩으면 치과에 가요." },
}

local Config = {
	Items = items,

	GameName = "서울 보험왕",
	Version = "0.3.0",
	Debug = true,

	-- 고객
	MaxCustomers = 12,
	CustomerRespawnSeconds = 4,
	StageCount = 5, -- 승인까지 순서대로 맞혀야 하는 니즈 수
	StageSeconds = 15, -- 단계마다 새로 주어지는 시간
	Hearts = 3, -- 상담 전체에서 틀릴 수 있는 기회
	OptionCount = 4, -- 단계마다 나오는 보기 수
	PromptDistance = 10,
	AnswerDistance = 25,

	-- 보상
	StreakBonus = 0.1, -- 연속 계약 1회당 추가 비율
	MaxStreakBonusCount = 5,

	-- 라운드 (오늘의 보험왕)
	RoundSeconds = 180,
	IntermissionSeconds = 15,
	RoundWinnerBonus = 1000,

	-- 강화
	BaseWalkSpeed = 16,
	SpeedPerShoesLevel = 2,
	BonusPerTrainingLevel = 0.15,
	MaxUpgradeLevel = 5,
	UpgradeBaseCost = 500,
	UpgradeCostGrowth = 2,

	-- 저장
	DataStoreName = "PlayerDataV1",
	AutoSaveSeconds = 120,
}

return table.freeze(Config)
