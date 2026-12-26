--!strict
-- 안동 확장 도로 중심선 (OSM highway). RoadNetwork.luau 와 같은 Road 스키마 + 추가 필드.
-- width = 차도 폭 추정치(widthSource 참고). 좌표 +X=동, +Z=남, 미터.
-- 구역: Bridges · 20개 구간
-- 
-- 자동 생성: scripts/andong_fetch.py build. 직접 수정 금지, 재생성으로 갱신.
-- 데이터: © OpenStreetMap contributors (ODbL 1.0), VWorld 국가공간정보(건물). docs/andong_data.md

type Road = { name: string, width: number, verified: boolean, points: { { number } }, class: string?, lanes: number?, oneway: boolean?, bridge: boolean?, bridgeName: string?, tunnel: boolean?, layer: number?, surface: string?, widthSource: string?, osmId: number?, inCore: boolean?, dong: string? }

local Roads = {
	{ name = "", width = 8.0, verified = false, points = { { 1249.5, -1446.0 }, { 1168.0, -1520.5 }, { 1132.6, -1547.6 }, { 1111.4, -1560.6 }, { 1084.4, -1573.0 }, { 1054.3, -1583.6 }, { 1025.2, -1588.8 }, { 996.3, -1592.5 }, { 859.5, -1606.5 }, { 790.5, -1612.4 }, { 763.4, -1612.7 }, { 737.5, -1610.7 } }, class = "tertiary", bridge = true, bridgeName = "법흥교", layer = 1, widthSource = "class-default", osmId = 28210310, dong = "법흥동" },
	{ name = "", width = 6.0, verified = false, points = { { 1249.5, -1446.0 }, { 1219.7, -1483.5 }, { 1153.6, -1546.2 }, { 1126.0, -1567.3 } }, class = "tertiary_link", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 28210311, dong = "법흥동" },
	{ name = "", width = 8.0, verified = false, points = { { -430.4, -1121.8 }, { -453.2, -1467.7 } }, class = "tertiary", bridge = true, bridgeName = "천리고가교", layer = 2, widthSource = "class-default", osmId = 31761969, dong = "천리동" },
	{ name = "", width = 8.0, verified = false, points = { { 219.2, -1085.1 }, { 408.1, -490.8 } }, class = "tertiary", bridge = true, bridgeName = "영가대교", layer = 1, widthSource = "class-default", osmId = 32721418, dong = "정하동" },
	{ name = "", width = 8.0, verified = false, points = { { 1249.5, -1446.0 }, { 1276.3, -1417.1 }, { 1359.3, -1342.0 } }, class = "tertiary", oneway = true, bridge = true, bridgeName = "법흥교", layer = 1, widthSource = "class-default", osmId = 480700570, dong = "용상동" },
	{ name = "", width = 8.0, verified = false, points = { { 1366.7, -1349.6 }, { 1281.8, -1424.3 }, { 1249.5, -1446.0 } }, class = "tertiary", oneway = true, bridge = true, bridgeName = "법흥교", layer = 1, widthSource = "class-default", osmId = 480700571, dong = "용상동" },
	{ name = "", width = 8.0, verified = false, points = { { 1004.4, 775.9 }, { 982.2, 739.8 } }, class = "tertiary", bridge = true, bridgeName = "정상IC교", layer = 1, surface = "asphalt", widthSource = "class-default", osmId = 480706357, dong = "정상동" },
	{ name = "", width = 8.0, verified = false, points = { { -917.7, -362.2 }, { -920.2, -917.4 } }, class = "tertiary", oneway = true, bridge = true, bridgeName = "영호대교", layer = 1, widthSource = "class-default", osmId = 480917258, dong = "옥야동" },
	{ name = "", width = 8.0, verified = false, points = { { -931.3, -916.2 }, { -929.2, -361.5 } }, class = "tertiary", oneway = true, bridge = true, bridgeName = "영호대교", layer = 1, widthSource = "class-default", osmId = 480917261, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { -1019.2, 1029.4 }, { -804.6, 979.3 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 480940996, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { -806.0, 969.1 }, { -1022.2, 1018.0 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 480940997, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { -441.8, 898.1 }, { -358.3, 879.1 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 480940999, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { -360.9, 867.7 }, { -445.5, 887.2 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 480941002, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { 1344.4, 787.4 }, { 1461.5, 794.5 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 481615612, dong = "정상동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { 1460.9, 783.6 }, { 1343.6, 775.5 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 481615615, dong = "정상동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { 549.3, 735.2 }, { 614.3, 738.6 }, { 685.1, 743.8 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 481615622, dong = "정하동" },
	{ name = "남순환로", width = 14.0, verified = false, points = { { 684.9, 730.7 }, { 548.0, 724.0 } }, class = "trunk", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 481615625, dong = "정하동" },
	{ name = "", width = 6.0, verified = false, points = { { 1081.5, -1539.7 }, { 1104.2, -1551.9 }, { 1111.1, -1551.5 }, { 1129.3, -1538.1 }, { 1208.5, -1472.1 }, { 1249.5, -1446.0 } }, class = "tertiary_link", oneway = true, bridge = true, layer = 1, widthSource = "class-default", osmId = 793198688, dong = "법흥동" },
	{ name = "", width = 8.0, verified = false, points = { { 687.9, -1255.5 }, { 840.4, -1031.3 }, { 858.1, -1001.5 }, { 874.9, -977.0 }, { 919.2, -916.0 } }, class = "tertiary", bridge = true, bridgeName = "낙천교", layer = 1, widthSource = "class-default", osmId = 868483406, dong = "용상동" },
	{ name = "", width = 8.0, verified = false, points = { { 1385.1, -702.3 }, { 1496.8, -656.0 } }, class = "tertiary", bridge = true, layer = 1, surface = "concrete", widthSource = "class-default", osmId = 868484241, dong = "용상동" },
}

return Roads
