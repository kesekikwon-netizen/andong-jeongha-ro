--!strict
-- 아파트 단지 대지(Data/Sites/*) 및 외곽 경계지(Kits/EdgeLand) 공용 타입 정의.
-- ENGINEERING.md Domain A: 공유 데이터 타입을 사용하는 모듈보다 먼저 단일 파일에 선언한다.

export type Vec2 = { number } -- { x, z } 미터

export type BuildingFootprint = {
	id: string,
	x: number,
	z: number,
	w: number,
	d: number,
	rotDeg: number,
}

export type GroundPad = {
	center: Vec2,
	size: Vec2, -- { widthM, depthM }
	yawDeg: number,
	kind: "asphalt" | "paving" | "concrete" | "grass" | "soil" | "rubber",
}

export type WaySpec = {
	name: string,
	widthM: number,
	points: { Vec2 },
	kind: "drive" | "walkway",
	curbs: boolean?,
	speedBumps: { number }?, -- 경로 진행 비율 0..1
}

export type ParkingRowSpec = {
	name: string,
	origin: Vec2, -- 1번(서쪽 끝) 구획 중심(m)
	yawDeg: number, -- 구획열 기준 격자 회전각(도, 항상 +X_local 동쪽으로 전개, 건물 rotationY 와 동일 부호)
	facingSign: number?, -- 1 = 차량 전면이 +Z_local(남쪽 차로), -1 = -Z_local(북쪽 차로), 기본 1
	count: number,
	bayWidthM: number?, -- 기본 2.5m
	bayDepthM: number?, -- 기본 5.0m
	fillRate: number?, -- 주차 밀도 0..1 (기본 0.65)
	startNumber: number?, -- 표시 시작 번호 (기본 1)
	accessibleBays: { number }?, -- 장애인 전용 구획 인덱스(1-based)
	evBays: { number }?, -- 전기차 전용 구획 인덱스(1-based)
	wheelStops: boolean?, -- 기본 true
	verified: boolean?,
	observation: string?, -- 관측 근거(로드뷰/항공사진/추정)
}

export type PlantingBedSpec = {
	center: Vec2,
	size: Vec2, -- { w, d }
	yawDeg: number,
	curb: boolean?,
	hedge: boolean?,
	trees: { { dx: number, dz: number, species: string, age: string? } }?,
}

export type FenceRunSpec = {
	a: Vec2,
	b: Vec2,
	style: "brown_ornate" | "stone_wall" | "mesh_green" | "white_picket",
	heightM: number?,
}

export type GateSpec = {
	name: string,
	pos: Vec2,
	yawDeg: number,
	widthM: number,
	label: string,
	hasGuardHouse: boolean?,
	hasBarrierArm: boolean?,
}

export type AmenitySpec = {
	kind: "playground"
		| "guard_house"
		| "waste_shelter"
		| "bike_rack"
		| "entrance_plaza"
		| "bench_court",
	pos: Vec2,
	yawDeg: number,
	size: Vec2?, -- { w, d }
	label: string?,
}

export type SiteSpec = {
	id: string,
	name: string,
	verified: boolean,
	sources: { string },
	gridYawDeg: number,
	buildings: { BuildingFootprint }, -- AABB 겹침 방지용 기존 건물 목록
	pads: { GroundPad },
	ways: { WaySpec },
	parkingRows: { ParkingRowSpec },
	plantingBeds: { PlantingBedSpec },
	fences: { FenceRunSpec },
	gates: { GateSpec },
	amenities: { AmenitySpec },
}

export type EdgeParcelSpec = {
	id: string,
	edge: "North" | "South" | "East" | "West" | "WestSouthStep" | "InnerStep",
	kind: "parking_lot"
		| "farm_field"
		| "orchard"
		| "sloped_green"
		| "retaining_terrace"
		| "courtyard"
		| "park",
	center: Vec2,
	size: Vec2,
	yawDeg: number,
	verified: boolean,
	source: string,
	trees: string?, -- 주 수종
	fenceStyle: ("brown_ornate" | "stone_wall" | "mesh_green" | "white_picket")?,
}

return {}
