--!strict
-- 건물을 도로에 맞추는 보정. scripts/place_buildings_on_roads.py 자동 생성, 직접 수정 금지.
-- dx·dz: 도로 부지로 나온 건물의 이동량(m). cut: 외접 사각형의 폭·깊이를 줄인 양(m). facing·quarterTurn: 정면이 볼 쪽(주소의 도로명으로 추정).

export type Placement = { dx: number?, dz: number?, cut: number?, facing: string?, quarterTurn: boolean? }

local BuildingPlacement: { [string]: Placement } = {
	["vw-011-015343"] = { facing = "north", quarterTurn = true }, -- 강남14길 52
	["vw-012-047164"] = { facing = "south", quarterTurn = true }, -- 강남14길 52
	["vw-014-098609"] = { facing = "south", quarterTurn = true }, -- 강남14길 62
	["vw-015-000001"] = { facing = "north", quarterTurn = true }, -- 강남14길 65
	["vw-016-046548"] = { facing = "north", quarterTurn = true }, -- 강남14길 66
	["vw-020-000001"] = { facing = "south", quarterTurn = true }, -- 강남14길 16
	["vw-021-000001"] = { facing = "south", quarterTurn = true }, -- 강남14길 28
	["vw-022-000002"] = { facing = "south", quarterTurn = true }, -- 강남14길 34
	["vw-027-011871"] = { facing = "north", quarterTurn = true }, -- 강남2길 20
	["vw-028-004163"] = { facing = "north", quarterTurn = true }, -- 강남2길 22
	["vw-029-014330"] = { dx = 0.75, dz = 0.05, facing = "north", quarterTurn = true }, -- 강남2길 26
	["vw-032-015331"] = { facing = "north", quarterTurn = true }, -- 강남2길 36
	["vw-033-016876"] = { dx = -0.64, dz = 0.65, facing = "north" }, -- 강남2길 54
	["vw-034-016877"] = { facing = "north" }, -- 강남2길 64
	["vw-036-022065"] = { facing = "north", quarterTurn = true }, -- 강남9길 23
	["vw-037-022064"] = { facing = "north", quarterTurn = true }, -- 강남9길 25
	["vw-038-000001"] = { facing = "north", quarterTurn = true }, -- 강남9길 27
	["vw-039-013792"] = { facing = "north" }, -- 강남9길 36-19
	["vw-047-013291"] = { facing = "south", quarterTurn = true }, -- 강남10길 18
	["vw-048-000001"] = { facing = "north" }, -- 강남10길 30
	["vw-052-000001"] = { dx = 1.16, dz = 0.14 }, -- 강남1길 37
	["vw-053-016359"] = { dx = 0.62, dz = -0.07 }, -- 강남1길 39
	["vw-054-016357"] = { facing = "north", quarterTurn = true }, -- 강남1길 45
	["vw-055-047335"] = { facing = "north", quarterTurn = true }, -- 강남1길 45
	["vw-056-000001"] = { dx = 1.02, dz = -0.51 }, -- 강남1길 49
	["vw-057-016872"] = { dx = 0.0, dz = 0.0 }, -- 강남1길 55
	["vw-058-016870"] = { dx = 0.0, dz = 0.0 }, -- 강남1길 57
	["vw-059-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 67
	["vw-060-016869"] = { dx = 0.6, dz = -0.07 }, -- 강남1길 69
	["vw-061-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 75
	["vw-062-016867"] = { facing = "north", quarterTurn = true }, -- 강남1길 77
	["vw-063-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 81
	["vw-064-014810"] = { facing = "north", quarterTurn = true }, -- 강남1길 83
	["vw-067-015855"] = { facing = "south", quarterTurn = true }, -- 강남1길 101
	["vw-068-014807"] = { dx = 1.67, dz = 1.23 }, -- 화성드림파크(정면은 RoadviewShops)
	["vw-069-022066"] = { facing = "south", quarterTurn = true }, -- 강남1길 105
	["vw-070-012305"] = { facing = "south", quarterTurn = true }, -- 강남1길 107
	["vw-073-050510"] = { facing = "north" }, -- 화성드림파크
	["vw-074-047320"] = { facing = "south", quarterTurn = true }, -- 화성드림파크
	["vw-083-000001"] = { facing = "south", quarterTurn = true }, -- 강남1길 113
	["vw-085-016348"] = { dx = -0.5, dz = 0.06 }, -- 강남1길 119
	["vw-087-015854"] = { dx = 0.47, dz = -0.05 }, -- 강남1길 124
	["vw-095-015860"] = { dx = 0.0, dz = 0.0 }, -- 강남1길 143
	["vw-096-013295"] = { dx = -0.58, dz = 0.7 }, -- 강남1길 144
	["vw-098-016353"] = { facing = "north", quarterTurn = true }, -- 강남4길 2
	["vw-099-000001"] = { facing = "north", quarterTurn = true }, -- 강남4길 8
	["vw-102-016358"] = { dx = 0.59, dz = -0.07 }, -- 강남4길 13
	["vw-105-000001"] = { facing = "north", quarterTurn = true }, -- 강남4길 18
	["vw-106-000001"] = { dx = -1.41, dz = 0.16 }, -- 강남4길 20
	["vw-107-000001"] = { dx = 1.05, dz = -0.12 }, -- 강남4길 25
	["vw-109-000001"] = { dx = 0.62, dz = -0.07 }, -- 강남4길 28
	["vw-116-000001"] = { dx = 1.58, dz = -0.43, facing = "north", quarterTurn = true }, -- 강남8길 7
	["vw-117-000001"] = { dx = 0.28, dz = -0.03, facing = "north", quarterTurn = true }, -- 강남8길 13
	["vw-118-016863"] = { facing = "north", quarterTurn = true }, -- 강남8길 15
	["vw-119-015848"] = { dx = 0.79, dz = -0.09 }, -- 강남8길 19
	["vw-120-015847"] = { dx = 0.75, dz = -0.09 }, -- 강남8길 23
	["vw-121-000001"] = { dx = 0.75, dz = -0.09 }, -- 강남8길 27
	["vw-122-098597"] = { facing = "north", quarterTurn = true }, -- 강남8길 34
	["vw-123-011857"] = { dx = 0.52, dz = -0.62 }, -- 강남8길 35
	["vw-125-000001"] = { dx = -0.35, dz = -0.44, cut = 1.0, facing = "south", quarterTurn = true }, -- 강남8길 41
	["vw-128-000001"] = { dx = -0.17, dz = 0.02, cut = 1.0 }, -- 강남8길 45
	["vw-129-013793"] = { facing = "north", quarterTurn = true }, -- 강남8길 46
	["vw-130-000001"] = { dx = 0.38, dz = -1.77, facing = "north", quarterTurn = true }, -- 강남8길 49
	["vw-131-003629"] = { facing = "north", quarterTurn = true }, -- 강남8길 52
	["vw-132-000001"] = { dx = -1.75, dz = -0.65, facing = "north" }, -- 강남8길 53
	["vw-133-000001"] = { facing = "north", quarterTurn = true }, -- 강남8길 56
	["vw-137-011865"] = { dx = 0.48, dz = -0.06 }, -- 강남6길 26
	["vw-142-015853"] = { dx = -1.64, dz = -0.61, cut = 1.0 }, -- 강남8길 69
	["vw-146-013293"] = { dx = 0.07, dz = 0.05, cut = 0.5, facing = "north", quarterTurn = true }, -- 강남11길 13
	["vw-149-000001"] = { facing = "south", quarterTurn = true }, -- 강남11길 22
	["vw-150-000001"] = { facing = "south", quarterTurn = true }, -- 강남11길 30
	["vw-151-000001"] = { facing = "south", quarterTurn = true }, -- 강남11길 32
	["vw-156-011856"] = { facing = "south", quarterTurn = true }, -- 강남11길 48
	["vw-157-000001"] = { dx = 0.65, dz = 0.25 }, -- 강남11길 50
	["vw-158-000001"] = { facing = "south", quarterTurn = true }, -- 강남6길 5
	["vw-159-000001"] = { facing = "north" }, -- 강남6길 6
	["vw-160-000001"] = { facing = "south", quarterTurn = true }, -- 강남6길 7
	["vw-162-098602"] = { facing = "north" }, -- 강남6길 10
	["vw-163-000001"] = { dx = -0.83, dz = 0.1, facing = "north" }, -- 강남6길 14
	["vw-164-000001"] = { facing = "south", quarterTurn = true }, -- 강남6길 15
	["vw-165-014815"] = { facing = "north" }, -- 강남6길 18
	["vw-166-015323"] = { facing = "south", quarterTurn = true }, -- 강남6길 19
	["vw-167-015324"] = { dx = -0.88, dz = 0.1 }, -- 강남6길 23
	["vw-171-000001"] = { dx = -1.26, dz = -0.7, facing = "north" }, -- 강남6길 32
	["vw-173-003631"] = { facing = "south", quarterTurn = true }, -- 강남6길 37
	["vw-174-016868"] = { dx = 0.19, dz = 0.83 }, -- 강남6길 38
	["vw-176-015323"] = { dx = -2.4, dz = 0.4, facing = "south", quarterTurn = true }, -- 강남6길 42
	["vw-178-015327"] = { dx = 0.0, dz = 0.0 }, -- 강남5길 5
	["vw-181-003634"] = { dx = 0.25, dz = -0.01 }, -- 강남5길 15
	["vw-182-022069"] = { facing = "north" }, -- 안동강남동우체국
	["vw-183-003272"] = { facing = "north" }, -- 강남5길 25
	["vw-193-098603"] = { facing = "north", quarterTurn = true }, -- 강남5길 39
	["vw-194-000001"] = { dx = 0.54, dz = -0.06 }, -- 강남5길 40
	["vw-195-003632"] = { dx = -1.23, dz = 0.14, facing = "north" }, -- 강남5길 45
	["vw-196-098604"] = { dx = -0.29, dz = 0.03, facing = "north" }, -- 강남5길 46
	["vw-197-015869"] = { facing = "north", quarterTurn = true }, -- 강남5길 47
	["vw-198-014818"] = { facing = "south", quarterTurn = true }, -- 강남5길 48
	["vw-199-014816"] = { facing = "north" }, -- 강남5길 49
	["vw-200-004162"] = { facing = "south", quarterTurn = true }, -- 강남5길 50
	["vw-201-000001"] = { facing = "south", quarterTurn = true }, -- 강남5길 52
	["vw-202-014815"] = { facing = "south", quarterTurn = true }, -- 강남5길 53
	["vw-203-048498"] = { facing = "north", quarterTurn = true }, -- 강남5길 53
	["vw-204-016871"] = { facing = "south", quarterTurn = true }, -- 강남5길 54
	["vw-205-000001"] = { facing = "north" }, -- 강남5길 55
	["vw-206-014817"] = { facing = "south", quarterTurn = true }, -- 강남5길 58
	["vw-207-023023"] = { facing = "north" }, -- 강남5길 59
	["vw-208-011866"] = { facing = "south", quarterTurn = true }, -- 강남5길 60
	["vw-210-013299"] = { facing = "south", quarterTurn = true }, -- 강남5길 62
	["vw-213-049315"] = { facing = "south", quarterTurn = true }, -- 현진에버빌
	["vw-235-015318"] = { facing = "north", quarterTurn = true }, -- 강남7길 8
	["vw-237-012306"] = { facing = "north" }, -- 강남7길 12
	["vw-238-014809"] = { facing = "south", quarterTurn = true }, -- 강남7길 13
	["vw-239-000001"] = { facing = "north" }, -- 강남7길 16
	["vw-240-013296"] = { dx = 0.76, dz = -0.09 }, -- 강남7길 17
	["vw-241-000001"] = { facing = "north" }, -- 강남7길 18
	["vw-242-012787"] = { dx = -0.52, dz = 0.06 }, -- 강남7길 21
	["vw-243-014313"] = { dx = 0.5, dz = -0.06 }, -- 강남7길 26
	["vw-244-000001"] = { dx = 0.39, dz = -0.18, facing = "north", quarterTurn = true }, -- 강남7길 31
	["vw-245-014314"] = { dx = -0.85, dz = -0.32 }, -- 강남7길 33
	["vw-247-000001"] = { facing = "south", quarterTurn = true }, -- 강남7길 37
	["vw-250-000001"] = { facing = "north", quarterTurn = true }, -- 강남7길 42
	["vw-251-011873"] = { facing = "south", quarterTurn = true }, -- 강남13길 29
	["vw-252-011874"] = { facing = "south", quarterTurn = true }, -- 강남13길 31
	["vw-253-022546"] = { facing = "south", quarterTurn = true }, -- 강남13길 35
	["vw-256-046547"] = { facing = "north", quarterTurn = true }, -- 강남13길 36
	["vw-263-049325"] = { facing = "north", quarterTurn = true }, -- 고등학교
	["vw-275-000174"] = { facing = "north", quarterTurn = true }, -- 충효로 4430
	["vw-276-000001"] = { facing = "north", quarterTurn = true }, -- 충효로 4440
	["vw-279-047165"] = { dx = -1.2, dz = 0.08, facing = "south", quarterTurn = true }, -- 충효로 4452
	["vw-280-011875"] = { dx = -1.5, dz = 0.1, facing = "south", quarterTurn = true }, -- 충효로 4454
	["vw-281-097666"] = { facing = "north", quarterTurn = true }, -- 충효로 4454
	["vw-282-013294"] = { dx = -1.39, dz = -0.75 }, -- 충효로 4421
	["vw-283-013796"] = { facing = "north" }, -- 충효로 4423
	["vw-286-000001"] = { facing = "south", quarterTurn = true }, -- 충효로 4433
	["vw-287-013297"] = { facing = "south", quarterTurn = true }, -- 충효로 4439
	["vw-289-013798"] = { facing = "south", quarterTurn = true }, -- 충효로 4445
	["vw-290-016350"] = { dx = 0.58, dz = 0.15 }, -- 충효로 4447
	["vw-292-016874"] = { facing = "north", quarterTurn = true }, -- 충효로 4462
	["vw-294-000006"] = { facing = "south", quarterTurn = true }, -- 충효로 4465
	["vw-295-000001"] = { facing = "north", quarterTurn = true }, -- 충효로 4468
	["vw-296-000001"] = { facing = "north", quarterTurn = true }, -- 강남3길 4
	["vw-297-000001"] = { facing = "south", quarterTurn = true }, -- 강남3길 5
	["vw-300-000001"] = { facing = "south", quarterTurn = true }, -- 강남3길 13
	["vw-302-000001"] = { dx = -0.74, dz = 0.09 }, -- 강남3길 21
	["vw-303-000001"] = { dx = 0.52, dz = -0.06 }, -- 강남3길 25
	["vw-306-015329"] = { facing = "south", quarterTurn = true }, -- 강남3길 29
	["vw-311-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 88-13
	["vw-312-000001"] = { facing = "south", quarterTurn = true }, -- 강남1길 88-3
	["vw-313-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 88-5
	["vw-314-015315"] = { facing = "north", quarterTurn = true }, -- 강남1길 88-7
	["vw-315-000001"] = { facing = "north", quarterTurn = true }, -- 강남1길 88-15
	["vw-316-003180"] = { facing = "north", quarterTurn = true }, -- 강남1길 88-17
	["vw-318-000001"] = { facing = "south", quarterTurn = true }, -- 강남1길 98-6
	["vw-322-024581"] = { facing = "south", quarterTurn = true }, -- 강남1길 98-16
	["vw-325-012786"] = { facing = "south", quarterTurn = true }, -- 강남1길 98-22
	["vw-338-015319"] = { dx = -0.46, dz = 0.05, facing = "south", quarterTurn = true }, -- 강남1길 121-5
	["vw-339-012307"] = { dx = -0.29, dz = -0.1 }, -- 강남1길 133-3
	["vw-340-000001"] = { dx = 0.0, dz = 0.0 }, -- 강남1길 133-4
	["vw-344-000234"] = { dx = -0.55, dz = -0.2 }, -- 강남1길 133-13
	["vw-345-000001"] = { facing = "south", quarterTurn = true }, -- 강남7길 7-7
	["vw-348-016349"] = { dx = -1.39, dz = -0.49 }, -- 강남1길 133-19
	["vw-349-047323"] = { facing = "north", quarterTurn = true }, -- 강남1길 133-20
	["vw-351-047323"] = { facing = "north" }, -- 강남1길 133-26
	["vw-352-014317"] = { dx = 0.0, dz = 0.0 }, -- 강남1길 133-26
	["vw-353-003633"] = { dx = 0.7, dz = -0.04 }, -- 강남1길 133-32
	["vw-355-014812"] = { dx = -0.37, dz = -0.14 }, -- 강남1길 145-7
	["vw-358-000002"] = { facing = "north", quarterTurn = true }, -- 강남1길 145-12
	["vw-360-017403"] = { dx = -0.29, dz = -0.08 }, -- 강남1길 145-19
	["vw-361-017404"] = { dx = -0.82, dz = 2.58 }, -- 강남1길 145-23
	["vw-362-015859"] = { facing = "south", quarterTurn = true }, -- 강남7길 7-5
	["vw-363-015320"] = { facing = "north", quarterTurn = true }, -- 강남7길 7-6
	["vw-364-000001"] = { facing = "north", quarterTurn = true }, -- 강남7길 7-8
	["vw-367-014315"] = { dx = -0.7, dz = 0.08 }, -- 강남7길 23-9
	["vw-370-000001"] = { dx = 0.0, dz = 0.0 }, -- 강남8길 7-4
	["vw-378-000001"] = { dx = 0.0, dz = 0.0 }, -- 강남8길 47-7
	["vw-382-000001"] = { dx = 0.86, dz = -0.1 }, -- 강남8길 47-14
	["vw-383-000001"] = { dx = 0.0, dz = 0.0, facing = "north" }, -- 강남8길 47-17
	["vw-390-098598"] = { dx = 0.66, dz = 0.79 }, -- 강남10길 19-16
	["vw-392-016875"] = { dx = 0.0, dz = 0.0 }, -- 강남5길 20-26
	["vw-393-015330"] = { dx = -0.47, dz = 0.05 }, -- 안동새마을금고
	["vw-394-000001"] = { dx = -0.54, dz = 0.06 }, -- 강남2길 60-16
	["vw-400-000001"] = { dx = 0.04, dz = -0.01, facing = "north", quarterTurn = true }, -- 강남7길 15-8
	["vw-402-000001"] = { facing = "south", quarterTurn = true }, -- 강남7길 15-11
}

return BuildingPlacement
