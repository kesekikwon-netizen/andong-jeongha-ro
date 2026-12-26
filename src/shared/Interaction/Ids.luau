--!strict
-- 상호작용 ID 규칙: "구역_건물_객체_기능".
--   구역: 정하동 (지구 단위, 추후 확장 대비 문자열)
--   건물: blockId 또는 건물 이름(주소, 예: "강남1길55", "안동강남초등학교")
--   객체: 상호작용 대상물(정문, 교문, 계산대, 현관, 벤치, 자판기, 엘리베이터, 운동장)
--   기능: 영어 소문자 기능명(door, shop, seat, shift, play, vending, elevator)
-- ID는 ProximityPrompt 와 부착 파트의 "InteractionId" 속성으로 함께 쓰여,
-- PromptFactory 가 멱등성(중복 0)을 판정하고 InteractionServer 가 요청을 찾는 키가 된다.

local Ids = {}

export type Feature = "door" | "shop" | "seat" | "shift" | "play" | "vending" | "elevator"

local DISTRICT = "정하동"

local FEATURES: { [string]: boolean } = {
	door = true,
	shop = true,
	seat = true,
	shift = true,
	play = true,
	vending = true,
	elevator = true,
}

function Ids.district(): string
	return DISTRICT
end

-- "구역_건물_객체_기능" 조립. 빈 세그먼트는 건너뛴다.
function Ids.make(building: string, object: string, feature: Feature): string
	local parts = { DISTRICT }
	if building ~= "" then
		table.insert(parts, building)
	end
	if object ~= "" then
		table.insert(parts, object)
	end
	table.insert(parts, feature)
	return table.concat(parts, "_")
end

-- 규칙 적합 여부: 3~4 세그먼트, 첫 세그먼트는 구역, 마지막은 알려진 기능명.
function Ids.isValid(id: unknown): boolean
	if type(id) ~= "string" then
		return false
	end
	local segs = string.split(id, "_")
	if #segs < 3 or #segs > 4 then
		return false
	end
	if segs[1] ~= DISTRICT then
		return false
	end
	return FEATURES[segs[#segs]] == true
end

-- id → { district, building, object, feature }. 규칙 위반이면 nil.
function Ids.parse(
	id: string
): { district: string, building: string, object: string, feature: string }?
	if not Ids.isValid(id) then
		return nil
	end
	local segs = string.split(id, "_")
	local building = if #segs == 4 then segs[2] else ""
	local object = if #segs == 4 then segs[3] else segs[2]
	return {
		district = segs[1],
		building = building,
		object = object,
		feature = segs[#segs],
	}
end

return Ids
