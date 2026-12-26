--!strict
-- 철도 (OSM railway). 옛 중앙선(2020 이설) 폐선 구간 포함: kind=abandoned.
-- 자동 생성: scripts/andong_fetch.py build. 직접 수정 금지, 재생성으로 갱신.
-- 데이터: © OpenStreetMap contributors (ODbL 1.0), VWorld 국가공간정보(건물). docs/andong_data.md

local Railways = {
	{ name = "중앙선", kind = "abandoned", verified = false, bridge = true, points = { { -1410.5, -175.0 }, { -1172.2, -935.3 }, { -1160.7, -958.6 }, { -1146.4, -982.0 }, { -1118.1, -1017.4 } }, osmId = 28445048 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -1118.1, -1017.4 }, { -1084.3, -1050.7 }, { -1060.7, -1070.5 }, { -1039.1, -1087.2 }, { -1019.0, -1101.4 }, { -983.7, -1119.9 }, { -951.9, -1130.4 } }, osmId = 28445050 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -445.9, -1243.3 }, { -431.3, -1246.6 } }, osmId = 31761967 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -431.3, -1246.6 }, { 919.1, -1555.6 }, { 1002.7, -1576.2 }, { 1065.8, -1593.7 }, { 1125.4, -1617.8 }, { 1219.3, -1674.2 }, { 1352.9, -1776.7 }, { 1462.0, -1870.7 }, { 1496.8, -1899.7 } }, osmId = 31761968 },
	{ name = "중앙선", kind = "abandoned", verified = false, bridge = true, points = { { -951.9, -1130.4 }, { -913.1, -1140.8 } }, osmId = 31761981 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -913.1, -1140.8 }, { -861.4, -1149.9 }, { -790.7, -1164.3 }, { -488.1, -1233.6 } }, osmId = 31761982 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -1722.6, 195.0 }, { -1683.2, 164.4 }, { -1584.8, 78.2 }, { -1554.4, 54.9 }, { -1477.4, -25.8 }, { -1447.1, -75.5 }, { -1410.5, -175.0 } }, osmId = 32003762 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -480.9, -1235.1 }, { -460.0, -1240.0 } }, osmId = 34579942 },
	{ name = "중앙선", kind = "abandoned", verified = false, bridge = true, points = { { -488.1, -1233.6 }, { -480.9, -1235.1 } }, osmId = 34579944 },
	{ name = "중앙선", kind = "abandoned", verified = false, points = { { -448.7, -1242.6 }, { -445.9, -1243.3 } }, osmId = 792383779 },
	{ name = "중앙선", kind = "abandoned", verified = false, bridge = true, points = { { -460.0, -1240.0 }, { -448.7, -1242.6 } }, osmId = 792383780 },
	{ name = "", kind = "abandoned", verified = false, points = { { -125.6, -1316.5 }, { -18.2, -1323.8 }, { 40.1, -1325.3 }, { 113.9, -1323.4 }, { 256.9, -1325.7 }, { 314.5, -1339.3 }, { 375.4, -1351.7 }, { 418.6, -1372.9 }, { 483.6, -1420.0 }, { 536.4, -1454.6 }, { 596.8, -1473.2 }, { 689.9, -1498.9 }, { 697.3, -1504.9 } }, osmId = 883060032 },
	{ name = "", kind = "abandoned", verified = false, points = { { 207.3, -1319.6 }, { 277.3, -1315.0 }, { 380.0, -1306.5 }, { 436.8, -1316.2 }, { 471.3, -1338.1 } }, osmId = 883060033 },
	{ name = "", kind = "abandoned", verified = false, points = { { -221.7, -1294.5 }, { -116.8, -1284.5 }, { -12.7, -1271.9 }, { 34.6, -1270.7 }, { 174.2, -1284.3 } }, osmId = 883060034 },
	{ name = "", kind = "abandoned", verified = false, points = { { -12.7, -1271.9 }, { 49.9, -1264.1 }, { 72.9, -1263.8 }, { 176.6, -1274.3 } }, osmId = 883060035 },
	{ name = "", kind = "abandoned", verified = false, points = { { 34.5, -1266.0 }, { 174.4, -1279.3 } }, osmId = 883060036 },
	{ name = "", kind = "abandoned", verified = false, points = { { -79.0, -1280.0 }, { 84.2, -1296.2 }, { 266.6, -1315.8 } }, osmId = 883060037 },
	{ name = "", kind = "abandoned", verified = false, points = { { -150.4, -1292.2 }, { -79.8, -1295.1 }, { 177.5, -1316.0 }, { 207.3, -1319.6 } }, osmId = 883060038 },
	{ name = "", kind = "abandoned", verified = false, points = { { 207.3, -1319.6 }, { 156.2, -1324.2 } }, osmId = 883060039 },
	{ name = "", kind = "abandoned", verified = false, points = { { 106.6, -1323.6 }, { 181.7, -1333.0 }, { 276.4, -1356.8 } }, osmId = 883060040 },
	{ name = "", kind = "abandoned", verified = false, points = { { -150.4, -1292.2 }, { -198.0, -1292.3 } }, osmId = 883060041 },
	{ name = "", kind = "abandoned", verified = false, points = { { 227.0, -1318.4 }, { 154.3, -1309.2 }, { -75.2, -1285.8 }, { -130.0, -1285.8 } }, osmId = 883060042 },
	{ name = "", kind = "abandoned", verified = false, points = { { -100.2, -1318.3 }, { -26.6, -1332.7 }, { 127.0, -1346.6 }, { 362.0, -1403.7 }, { 435.9, -1422.5 }, { 492.5, -1443.7 }, { 584.6, -1474.0 }, { 596.7, -1481.8 } }, osmId = 883060043 },
	{ name = "", kind = "abandoned", verified = false, points = { { 473.2, -1436.5 }, { 451.7, -1433.2 }, { 124.1, -1353.0 }, { 75.1, -1342.0 } }, osmId = 883060044 },
	{ name = "", kind = "abandoned", verified = false, points = { { 532.8, -1457.2 }, { 466.4, -1442.0 }, { 77.3, -1348.2 }, { 58.9, -1340.6 } }, osmId = 883060045 },
	{ name = "", kind = "abandoned", verified = false, points = { { -6.7, -1334.6 }, { 65.8, -1349.2 }, { 498.8, -1454.2 }, { 568.8, -1472.5 }, { 578.9, -1472.1 } }, osmId = 883060046 },
	{ name = "", kind = "abandoned", verified = false, points = { { -26.6, -1332.7 }, { -60.2, -1331.5 }, { -124.2, -1323.5 }, { -176.2, -1312.7 }, { -214.4, -1299.4 }, { -221.7, -1294.5 } }, osmId = 883060047 },
	{ name = "", kind = "abandoned", verified = false, points = { { -455.7, -1174.7 }, { -403.4, -1222.0 }, { -354.5, -1254.0 }, { -310.2, -1274.3 } }, osmId = 883060048 },
	{ name = "", kind = "abandoned", verified = false, points = { { -209.1, -1311.3 }, { -35.7, -1353.6 }, { 33.8, -1373.1 }, { 114.8, -1401.0 }, { 371.1, -1461.3 }, { 462.7, -1482.0 }, { 592.6, -1488.6 }, { 643.5, -1492.5 } }, osmId = 883060049 },
	{ name = "", kind = "abandoned", verified = false, points = { { 580.5, -1488.0 }, { 427.6, -1452.3 }, { -96.1, -1332.9 }, { -124.2, -1323.5 } }, osmId = 883060050 },
	{ name = "", kind = "abandoned", verified = false, points = { { -72.8, -1338.2 }, { -29.0, -1351.8 }, { 438.8, -1464.6 }, { 489.0, -1473.3 }, { 527.8, -1475.7 } }, osmId = 883060051 },
	{ name = "", kind = "abandoned", verified = false, points = { { 567.8, -1487.4 }, { 469.0, -1498.2 }, { 382.3, -1503.6 } }, osmId = 883060052 },
	{ name = "", kind = "abandoned", verified = false, points = { { 198.0, -1420.4 }, { 221.2, -1434.6 }, { 303.1, -1458.0 }, { 454.2, -1491.6 }, { 511.3, -1493.6 } }, osmId = 883060053 },
	{ name = "", kind = "abandoned", verified = false, points = { { 215.9, -1431.4 }, { 454.8, -1486.2 }, { 511.3, -1493.6 } }, osmId = 883060054 },
}

return Railways
