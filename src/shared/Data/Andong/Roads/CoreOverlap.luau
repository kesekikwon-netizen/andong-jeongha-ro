--!strict
-- 안동 확장 도로 중심선 (OSM highway). RoadNetwork.luau 와 같은 Road 스키마 + 추가 필드.
-- width = 차도 폭 추정치(widthSource 참고). 좌표 +X=동, +Z=남, 미터.
-- 구역: CoreOverlap · 39개 구간
-- 기존 RoadNetwork/Streets 범위(코어) 안 도로 — 기본 배선 금지, 대조용.
-- 자동 생성: scripts/andong_fetch.py build. 직접 수정 금지, 재생성으로 갱신.
-- 데이터: © OpenStreetMap contributors (ODbL 1.0), VWorld 국가공간정보(건물). docs/andong_data.md

type Road = { name: string, width: number, verified: boolean, points: { { number } }, class: string?, lanes: number?, oneway: boolean?, bridge: boolean?, bridgeName: string?, tunnel: boolean?, layer: number?, surface: string?, widthSource: string?, osmId: number?, inCore: boolean?, dong: string? }

local Roads = {
	{ name = "강남2길", width = 6.0, verified = false, points = { { 442.2, -264.1 }, { 90.8, -224.8 } }, class = "residential", widthSource = "class-default", osmId = 31952276, inCore = true, dong = "정하동" },
	{ name = "", width = 6.0, verified = false, points = { { 215.4, -238.7 }, { 237.9, -41.2 } }, class = "residential", widthSource = "class-default", osmId = 31952278, inCore = true, dong = "정상동" },
	{ name = "강남8길", width = 6.0, verified = false, points = { { 256.7, 123.6 }, { 353.1, 111.3 } }, class = "residential", widthSource = "class-default", osmId = 31952279, inCore = true, dong = "정상동" },
	{ name = "강남8길", width = 6.0, verified = false, points = { { 291.4, 119.2 }, { 301.7, 198.7 }, { 319.1, 204.8 } }, class = "residential", widthSource = "class-default", osmId = 31952280, inCore = true, dong = "정하동" },
	{ name = "", width = 6.0, verified = false, points = { { 497.4, -289.6 }, { 466.0, -286.4 } }, class = "residential", widthSource = "class-default", osmId = 31952282, inCore = true, dong = "정상동" },
	{ name = "강남5길", width = 6.0, verified = false, points = { { 353.0, -103.3 }, { 333.4, -252.0 } }, class = "residential", widthSource = "class-default", osmId = 31952288, inCore = true, dong = "정하동" },
	{ name = "", width = 6.0, verified = false, points = { { 402.1, -170.8 }, { 395.7, -161.6 }, { 346.1, -156.0 } }, class = "residential", widthSource = "class-default", osmId = 31952289, inCore = true, dong = "정상동" },
	{ name = "강남3길", width = 6.0, verified = false, points = { { 96.6, -175.5 }, { 339.8, -203.3 } }, class = "residential", widthSource = "class-default", osmId = 31952290, inCore = true, dong = "정하동" },
	{ name = "강남7길", width = 6.0, verified = false, points = { { 296.0, -47.5 }, { 268.5, 32.9 }, { 207.7, 40.3 }, { 123.1, 51.7 } }, class = "residential", widthSource = "class-default", osmId = 31952291, inCore = true, dong = "정상동" },
	{ name = "강남1길", width = 6.0, verified = false, points = { { -106.7, 27.0 }, { -101.2, 67.1 }, { -90.5, 88.1 }, { -77.1, 100.3 }, { -62.8, 109.1 }, { -40.9, 111.5 }, { 3.0, 108.5 }, { 175.9, 88.7 }, { 251.5, 78.3 }, { 343.2, 67.1 }, { 366.5, 73.7 }, { 413.0, 92.5 } }, class = "residential", widthSource = "class-default", osmId = 31952294, inCore = true, dong = "정하동" },
	{ name = "", width = 3.0, verified = false, points = { { -111.1, 189.8 }, { -124.5, 175.4 }, { -147.7, 158.8 }, { -154.9, 146.7 }, { -157.6, 135.6 }, { -153.1, 114.6 }, { -137.9, 102.5 }, { -137.9, 82.6 }, { -143.3, 61.6 }, { -129.8, 42.8 }, { -119.1, 36.1 }, { -106.7, 27.0 } }, class = "track", widthSource = "class-default", osmId = 31952295, inCore = true, dong = "정하동" },
	{ name = "강남7길", width = 6.0, verified = false, points = { { 159.0, -32.6 }, { 168.0, 45.6 } }, class = "residential", widthSource = "class-default", osmId = 31952296, inCore = true, dong = "?" },
	{ name = "강남7길", width = 6.0, verified = false, points = { { 197.3, -36.8 }, { 207.7, 40.3 } }, class = "residential", widthSource = "class-default", osmId = 31952297, inCore = true, dong = "정상동" },
	{ name = "강남1길", width = 6.0, verified = false, points = { { 366.5, 73.7 }, { 404.9, -35.7 }, { 404.9, -54.5 }, { 400.5, -58.6 }, { 349.5, -53.4 } }, class = "residential", widthSource = "class-default", osmId = 31952322, inCore = true, dong = "정상동" },
	{ name = "", width = 6.0, verified = false, points = { { 3.0, 108.5 }, { -0.8, 64.3 }, { -13.5, -62.0 } }, class = "residential", widthSource = "class-default", osmId = 31952332, inCore = true, dong = "정하동" },
	{ name = "", width = 6.0, verified = false, points = { { 512.2, -120.8 }, { 460.7, -115.3 } }, class = "residential", widthSource = "class-default", osmId = 480921540, inCore = true, dong = "정상동" },
	{ name = "", width = 4.0, verified = false, points = { { 175.9, 88.7 }, { 182.7, 135.2 }, { 220.7, 131.5 }, { 222.7, 148.8 }, { 184.6, 152.2 }, { 187.9, 183.3 }, { 185.1, 211.0 }, { 189.4, 256.9 }, { 125.1, 265.3 }, { 122.7, 246.7 }, { 238.5, 232.2 }, { 240.3, 250.7 }, { 189.4, 256.9 } }, class = "service", widthSource = "class-default", osmId = 621876129, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { 184.6, 152.2 }, { 182.7, 135.2 }, { 152.2, 138.6 }, { 154.5, 155.3 }, { 184.6, 152.2 } }, class = "service", widthSource = "class-default", osmId = 621876130, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { 187.9, 183.3 }, { 125.1, 189.5 }, { 127.2, 209.1 }, { 236.0, 196.9 }, { 235.0, 178.4 }, { 187.9, 183.3 } }, class = "service", widthSource = "class-default", osmId = 621876131, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { -110.0, -51.5 }, { -114.5, -89.4 }, { -165.6, -84.5 }, { -169.0, -119.2 }, { -118.7, -124.4 }, { -114.5, -89.4 } }, class = "service", widthSource = "class-default", osmId = 627163708, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { -167.7, -105.6 }, { -155.2, -106.7 } }, class = "service", widthSource = "class-default", osmId = 627170886, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { 235.0, 178.4 }, { 240.5, 178.0 } }, class = "service", widthSource = "class-default", osmId = 627312322, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { 122.7, 246.7 }, { 117.5, 247.3 } }, class = "service", widthSource = "class-default", osmId = 627312323, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { 346.1, -156.0 }, { 339.5, -160.3 } }, class = "service", widthSource = "class-default", osmId = 627312324, inCore = true, dong = "정상동" },
	{ name = "강남7길", width = 6.0, verified = false, points = { { 237.9, -41.2 }, { 246.6, 35.6 } }, class = "residential", widthSource = "class-default", osmId = 664030675, inCore = true, dong = "정상동" },
	{ name = "", width = 6.0, verified = false, points = { { 123.1, 51.7 }, { -0.8, 64.3 } }, class = "residential", widthSource = "class-default", osmId = 664030676, inCore = true, dong = "정하동" },
	{ name = "강남4길", width = 6.0, verified = false, points = { { 346.1, -156.0 }, { 102.2, -127.5 } }, class = "residential", widthSource = "class-default", osmId = 664030678, inCore = true, dong = "정하동" },
	{ name = "강남2길", width = 6.0, verified = false, points = { { 389.9, -258.3 }, { 402.1, -170.8 } }, class = "residential", widthSource = "class-default", osmId = 664030679, inCore = true, dong = "정상동" },
	{ name = "", width = 6.0, verified = false, points = { { 495.3, -270.0 }, { 442.2, -264.1 } }, class = "residential", widthSource = "class-default", osmId = 664030681, inCore = true, dong = "정상동" },
	{ name = "강남1길", width = 6.0, verified = false, points = { { 349.5, -53.4 }, { 353.0, -103.3 } }, class = "residential", widthSource = "class-default", osmId = 664030682, inCore = true, dong = "정상동" },
	{ name = "강남1길", width = 6.0, verified = false, points = { { 306.2, 72.0 }, { 349.5, -53.4 } }, class = "residential", widthSource = "class-default", osmId = 664030683, inCore = true, dong = "정상동" },
	{ name = "강남6길", width = 6.0, verified = false, points = { { 349.5, -53.4 }, { 113.8, -27.7 } }, class = "residential", widthSource = "class-default", osmId = 664030684, inCore = true, dong = "정하동" },
	{ name = "강남8길", width = 6.0, verified = false, points = { { 270.8, 247.5 }, { 304.9, 245.9 }, { 366.5, 73.7 } }, class = "residential", widthSource = "class-default", osmId = 664030685, inCore = true, dong = "정하동" },
	{ name = "강남8길", width = 6.0, verified = false, points = { { 251.5, 78.3 }, { 270.8, 247.5 } }, class = "residential", widthSource = "class-default", osmId = 664030686, inCore = true, dong = "정하동" },
	{ name = "강남1길", width = 6.0, verified = false, points = { { 246.6, 35.6 }, { 251.5, 78.3 } }, class = "residential", widthSource = "class-default", osmId = 664030687, inCore = true, dong = "정상동" },
	{ name = "", width = 6.0, verified = false, points = { { -114.2, -50.3 }, { -106.7, 27.0 } }, class = "residential", widthSource = "class-default", osmId = 664030688, inCore = true, dong = "정하동" },
	{ name = "강남10길", width = 6.0, verified = false, points = { { 420.1, 204.7 }, { 456.1, 202.2 }, { 479.0, 190.4 }, { 499.5, 170.2 } }, class = "residential", widthSource = "class-default", osmId = 664030690, inCore = true, dong = "정하동" },
	{ name = "강남10길", width = 6.0, verified = false, points = { { 456.1, 109.9 }, { 402.5, 251.0 } }, class = "residential", widthSource = "class-default", osmId = 664030691, inCore = true, dong = "정하동" },
	{ name = "", width = 4.0, verified = false, points = { { -20.4, -118.9 }, { -13.5, -62.0 } }, class = "service", widthSource = "class-default", osmId = 793198705, inCore = true, dong = "정하동" },
}

return Roads
