--!strict
-- 안동 확장 건물 색인. 자식 모듈 = 법정동 단위 청크. 자동 생성(scripts/andong_fetch.py).
-- © OpenStreetMap contributors (ODbL) · VWorld. 사용: Buildings.load("Nambu") 또는 Buildings.loadDistrict("Wondoshim")

local Buildings = {}

Buildings.chunks = {
	{ module = "Okya", dong = "옥야동", district = "Downtown", priority = 1, count = 601 },
	{ module = "Jeongha", dong = "정하동", district = "Gangnam", priority = 1, count = 381 },
	{ module = "Jeongsang", dong = "정상동", district = "Gangnam", priority = 1, count = 268 },
	{ module = "Beopsang", dong = "법상동", district = "Wondoshim", priority = 1, count = 361 },
	{ module = "Daeseok", dong = "대석동", district = "Wondoshim", priority = 1, count = 121 },
	{ module = "Dongbu", dong = "동부동", district = "Wondoshim", priority = 1, count = 93 },
	{ module = "Mokseong", dong = "목성동", district = "Wondoshim", priority = 1, count = 78 },
	{ module = "Nambu", dong = "남부동", district = "Wondoshim", priority = 1, count = 86 },
	{ module = "Nammun", dong = "남문동", district = "Wondoshim", priority = 1, count = 188 },
	{ module = "Samsan", dong = "삼산동", district = "Wondoshim", priority = 1, count = 133 },
	{ module = "Seobu", dong = "서부동", district = "Wondoshim", priority = 1, count = 106 },
	{ module = "Unheung", dong = "운흥동", district = "Wondoshim", priority = 1, count = 312 },
	{ module = "Anheung", dong = "안흥동", district = "Downtown", priority = 2, count = 392 },
	{ module = "Beopheung", dong = "법흥동", district = "Downtown", priority = 2, count = 299 },
	{ module = "Cheolli", dong = "천리동", district = "Downtown", priority = 2, count = 139 },
	{ module = "Hwaseong", dong = "화성동", district = "Downtown", priority = 2, count = 211 },
	{ module = "Myeongnyun", dong = "명륜동", district = "Downtown", priority = 2, count = 168 },
	{ module = "Okjeong", dong = "옥정동", district = "Downtown", priority = 2, count = 217 },
	{ module = "Sinan", dong = "신안동", district = "Downtown", priority = 2, count = 416 },
	{ module = "Unan", dong = "운안동", district = "Downtown", priority = 2, count = 186 },
	{ module = "Yulse", dong = "율세동", district = "Downtown", priority = 2, count = 153 },
	{ module = "Susang", dong = "수상동", district = "Gangnam", priority = 2, count = 183 },
	{ module = "Bukmun", dong = "북문동", district = "Wondoshim", priority = 2, count = 116 },
	{ module = "Dongmun", dong = "동문동", district = "Wondoshim", priority = 2, count = 115 },
	{ module = "Sinse", dong = "신세동", district = "Wondoshim", priority = 2, count = 248 },
	{ module = "Sanga", dong = "상아동", district = "Gangnam", priority = 3, count = 19 },
	{ module = "Angi", dong = "안기동", district = "Outer", priority = 3, count = 819 },
	{ module = "Anmak", dong = "안막동", district = "Outer", priority = 3, count = 194 },
	{ module = "Dangbuk", dong = "당북동", district = "Outer", priority = 3, count = 494 },
	{ module = "Geumgok", dong = "금곡동", district = "Outer", priority = 3, count = 400 },
	{ module = "Gwangseok", dong = "광석동", district = "Outer", priority = 3, count = 219 },
	{ module = "Pyeonghwa", dong = "평화동", district = "Outer", priority = 3, count = 860 },
	{ module = "Taehwa", dong = "태화동", district = "Outer", priority = 3, count = 1438 },
	{ module = "Yongsang", dong = "용상동", district = "Outer", priority = 3, count = 667 },
}

function Buildings.load(name: string): { any }
	local m = script:FindFirstChild(name)
	assert(m and m:IsA("ModuleScript"), "no chunk " .. name)
	return (require :: any)(m)
end

function Buildings.loadDistrict(district: string): { any }
	local out = {}
	for _, c in Buildings.chunks do
		if c.district == district then
			for _, r in Buildings.load(c.module) do
				table.insert(out, r)
			end
		end
	end
	return out
end

return Buildings
