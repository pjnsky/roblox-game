--!strict
-- 던지기 포물선 계산 (ReplicatedStorage.ThrowMath)
-- 서버의 실제 똥과 클라이언트의 조준 표시가 같은 식을 써야 표시한 자리에 떨어진다.
local Config = require(script.Parent:WaitForChild("Config") :: ModuleScript) :: any
local Balance = Config.Balance

local ThrowMath = {}

ThrowMath.GRAVITY = Vector3.yAxis * -Balance.ThrowGravity
ThrowMath.ORIGIN_OFFSET = Vector3.yAxis * 1.5 -- 캐릭터 중심에서 똥이 나오는 높이
ThrowMath.MAX_FLIGHT_SECONDS = 4

-- 누르고 있던 시간(초) → 날아갈 거리
function ThrowMath.rangeFor(heldSeconds: number): number
	local power = math.clamp(heldSeconds / Balance.ThrowChargeSeconds, 0, 1)
	return Balance.ThrowMinRange + (Balance.ThrowMaxRange - Balance.ThrowMinRange) * power
end

-- 평평한 땅에서 range만큼 날아가는 처음 속도. direction은 수평 단위 벡터
function ThrowMath.launchVelocity(direction: Vector3, range: number): Vector3
	local angle = math.rad(Balance.ThrowAngle)
	local speed = math.sqrt(range * Balance.ThrowGravity / math.sin(2 * angle))
	return direction * speed * math.cos(angle) + Vector3.yAxis * speed * math.sin(angle)
end

-- deltaTime 동안 움직이는 벡터
function ThrowMath.step(velocity: Vector3, deltaTime: number): Vector3
	return velocity * deltaTime + ThrowMath.GRAVITY * (deltaTime * deltaTime / 2)
end

return ThrowMath
