--!strict
-- 2026-12-25 roadview 대조로 uncovered core node를 메우기 위한 Andong OSM 도로 9개.
-- 출처: src/shared/Data/Andong/Roads/Gangnam.luau (© OpenStreetMap contributors, ODbL 1.0)
-- Round 3: 충효로 480706359, 강남14길 31952325 (coverage 620→748/991).
-- Round 4 additions: #13 강남2길계열 track, #81/#57/#108 강남2길, #53 강남로, #19 강남11길, #6 강남13길.
-- 선택: uncovered core node 커버리지 greedy, 기존 도로와 겹침 <=32%인 레코드만.
return {
	-- index 36 충효로 (tertiary, OSM 480706359)
	{
		dong = "정상동",
		surface = "asphalt",
		osmId = 480706359,
		class = "tertiary",
		width = 8,
		name = "충효로",
		widthSource = "class-default",
		verified = false,
		points = { { 982.2, 739.8 }, { 935.6, 665.2 }, { 906.3, 620.8 }, { 883.2, 592 }, { 858.2, 568.5 }, { 832.6, 551.3 }, { 731.3, 474.9 }, { 702, 444.8 }, { 658.6, 382.3 }, { 616, 313.6 }, { 586.2, 256.3 }, { 540.9, 158.6 }, { 525.6, 137.6 }, { 413, 92.5 }, { 450.5, -6.4 }, { 457.1, -39.6 }, { 460.9, -68.8 }, { 460.7, -115.3 }, { 425.8, -401.4 }, { 415.1, -462.9 } },
	},
	-- index 20 강남14길 (residential, OSM 31952325)
	{
		dong = "정상동",
		class = "residential",
		name = "강남14길",
		osmId = 31952325,
		widthSource = "class-default",
		verified = false,
		points = { { 488.9, -368.1 }, { 497.4, -289.6 }, { 495.3, -270 }, { 518.5, -68.9 }, { 508.1, -28.2 }, { 489.3, 25.1 }, { 456.1, 109.9 } },
		width = 6,
	},
	-- index 13 (unnamed) (track, OSM 31952309)
	{
		dong = "정하동",
		class = "track",
		name = "",
		osmId = 31952309,
		widthSource = "class-default",
		verified = false,
		points = { { -233.6, 417.5 }, { -246.1, 403.1 }, { -247, 396.5 }, { -247, 361.1 }, { -253.3, 344.6 }, { -256.8, 330.2 }, { -264.9, 315.8 }, { -270.3, 309.2 }, { -289.9, 301.4 }, { -298.9, 297 }, { -308.7, 280.4 }, { -322.1, 251.7 }, { -327.5, 232.9 }, { -327.5, 204.2 }, { -332, 192 }, { -341.8, 175.4 }, { -357, 161.1 }, { -375.8, 145.6 }, { -393.7, 123.5 }, { -417.8, 109.1 } },
		width = 3,
	},
	-- index 81 강남2길 (residential, OSM 31952276)
	{
		dong = "정하동",
		inCore = true,
		osmId = 31952276,
		class = "residential",
		width = 6,
		name = "강남2길",
		widthSource = "class-default",
		verified = false,
		points = { { 442.2, -264.1 }, { 90.8, -224.8 } },
	},
	-- index 53 강남로 (tertiary, OSM 531647788)
	{
		dong = "정하동",
		class = "tertiary",
		name = "강남로",
		osmId = 531647788,
		widthSource = "class-default",
		verified = false,
		points = { { 415.1, -462.9 }, { 356, -444.2 }, { 309.8, -432 }, { 264, -423.3 }, { 219.9, -417 }, { -9.9, -393.1 }, { -74.6, -384.8 }, { -254.6, -350 }, { -303.3, -346.9 }, { -397.1, -348.7 }, { -494.2, -334.8 }, { -574.7, -320 }, { -716.1, -286.9 }, { -774.7, -272.3 }, { -832.8, -260.1 }, { -867.5, -258.1 }, { -900.8, -259 }, { -936.5, -263.3 }, { -972.8, -272.6 } },
		width = 8,
	},
	-- index 57 강남2길 (residential, OSM 664030680)
	{
		dong = "정하동",
		class = "residential",
		name = "강남2길",
		osmId = 664030680,
		widthSource = "class-default",
		verified = false,
		points = { { 333.4, -252 }, { 309.8, -432 } },
		width = 6,
	},
	-- index 19 강남11길 (residential, OSM 31952324)
	{
		dong = "정하동",
		class = "residential",
		name = "강남11길",
		osmId = 31952324,
		widthSource = "class-default",
		verified = false,
		points = { { 531.9, 235.1 }, { 499.5, 170.2 }, { 442, 147.1 } },
		width = 6,
	},
	-- index 6 강남13길 (residential, OSM 31952285)
	{
		dong = "정상동",
		class = "residential",
		name = "강남13길",
		osmId = 31952285,
		widthSource = "class-default",
		verified = false,
		points = { { 474.1, 64.9 }, { 557.7, 100.7 }, { 591.5, 160.8 }, { 589.6, 164.6 }, { 552.4, 183.9 } },
		width = 6,
	},
	-- index 108 강남2길 (residential, OSM 664030679)
	{
		dong = "정상동",
		inCore = true,
		osmId = 664030679,
		class = "residential",
		width = 6,
		name = "강남2길",
		widthSource = "class-default",
		verified = false,
		points = { { 389.9, -258.3 }, { 402.1, -170.8 } },
	},

	-- Round 5 OSM road centerline; width estimated, endpoint snapped to existing RoadJoint.
	{name="강남5길",osmId=31952287,class="tertiary",width=8,widthSource="class-default",verified=false,points={{-199.800, -35.500}, {-214.550, -30.850}, {-233.700, -25.600}, {-259.700, -16.800}, {-284.000, -6.900}, {-304.600, 3.400}, {-334.100, 22.500}, {-359.200, 45.200}, {-380.510, 68.440}}},

	-- Round 6 OSM centerline, existing endpoint; estimated width.
	{name="강남9길",osmId=31952331,class="residential",width=6,widthSource="class-default",verified=false,points={{366.00,277.20}, {381.11,278.86}, {511.26,264.54}}},

	-- Round 7 OSM centerline, existing RoadJoint endpoint; width estimated.
	{name="강남3길",osmId=31952290,class="residential",width=6,widthSource="class-default",verified=false,points={{96.6,-175.5},{146.5,-182.0}}},

	-- Round 8: 20 continuous Mar17 roadview camera positions and 33 KFS tree records on both sides establish corridor. Midpoint/8m width are estimates, not measured.
	{name="강남1길",sourceTag="gangnam1north-roadview-kfs",class="collector",width=8,widthSource="adjacent-existing-road-estimate",verified=false,centerlineSource="2026-03-17 roadview camera trajectory and KFS 2025-08-26 two-sided tree alignment; endpoints existing",points={{90.8,-224.8},{70.8,-401.5}}},
	-- Round9: March 20 2026 camera route and direct asphalt imagery (1207647653,7683,7754,7806,7855). Internal route observed; width and centerline estimated, no exterior connection inferred.
	{name="강남2길 internal",sourceTag="gangnam2-internal-roadview-round9-1",class="residential",surface="asphalt",width=6,widthSource="estimated-adjacent-road-width",verified=false,centerlineSource="2026-03-20 camera route; asphalt directly observed; extent limited to known path",points={{406.5,-376.5},{400.2,-376.2},{330.6,-368.3},{231.3,-357.3},{221.7,-355.5},{217.5,-347.2},{223,-297.7},{231.4,-293.6},{310.6,-300.5}}},
	{name="강남2길 internal",sourceTag="gangnam2-internal-roadview-round9-2",class="residential",surface="asphalt",width=6,widthSource="estimated-adjacent-road-width",verified=false,centerlineSource="2026-03-20 camera route; asphalt directly observed; extent limited to known path",points={{404.9,-391.6},{406.5,-376.5},{413.1,-314.2}}},

}
