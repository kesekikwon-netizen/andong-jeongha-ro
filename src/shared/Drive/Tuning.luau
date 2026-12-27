--!strict
-- 운전 감각 수치(미터·초). 동네 골목 크기에 맞춘 값이며 차종별 특성을 제공한다.

export type DriveSpec = {
	maxForward: number,
	maxReverse: number,
	accel: number,
	brake: number,
	coast: number,
	grip: number,
	handbrakeGrip: number,
	wheelbase: number,
	steerSlow: number,
	steerFast: number,
	steerRate: number,
}

local BASE: DriveSpec = table.freeze({
	maxForward = 21, -- 약 75 km/h
	maxReverse = 6,
	accel = 6.2,
	brake = 13,
	coast = 2.4, -- 발을 뗐을 때 감속
	grip = 7.5, -- 옆미끄럼을 잡는 세기(클수록 레일처럼)
	handbrakeGrip = 1.3,
	wheelbase = 2.75,
	steerSlow = math.rad(33), -- 저속 최대 조향각
	steerFast = math.rad(6), -- 최고 속도 조향각
	steerRate = 4.5,
})

local KIND_SPECS: { [string]: DriveSpec } = table.freeze({
	compact = table.freeze({
		maxForward = 19.5,
		maxReverse = 6,
		accel = 6.5,
		brake = 13.8,
		coast = 2.5,
		grip = 8.0,
		handbrakeGrip = 1.4,
		wheelbase = 2.38,
		steerSlow = math.rad(36),
		steerFast = math.rad(7),
		steerRate = 4.9,
	}),
	compact_box = table.freeze({
		maxForward = 18.8,
		maxReverse = 5.8,
		accel = 6.1,
		brake = 13.4,
		coast = 2.5,
		grip = 7.6,
		handbrakeGrip = 1.4,
		wheelbase = 2.45,
		steerSlow = math.rad(35),
		steerFast = math.rad(6.5),
		steerRate = 4.7,
	}),
	-- 대기실 탈것
	bubblekart = table.freeze({
		maxForward = 26,
		maxReverse = 9,
		accel = 14,
		brake = 20,
		coast = 3,
		grip = 9,
		handbrakeGrip = 1.6,
		wheelbase = 1.9,
		steerSlow = math.rad(36),
		steerFast = math.rad(8),
		steerRate = 6,
	}),
	rocketkart = table.freeze({
		maxForward = 38,
		maxReverse = 9,
		accel = 22,
		brake = 20,
		coast = 3,
		grip = 8,
		handbrakeGrip = 1.6,
		wheelbase = 1.9,
		steerSlow = math.rad(36),
		steerFast = math.rad(8),
		steerRate = 6,
	}),
	saucer = table.freeze({
		maxForward = 32,
		maxReverse = 9,
		accel = 17,
		brake = 20,
		coast = 3,
		grip = 5,
		handbrakeGrip = 1.6,
		wheelbase = 1.9,
		steerSlow = math.rad(36),
		steerFast = math.rad(8),
		steerRate = 6,
	}),
	sedan = BASE,
	taxi = table.freeze({
		maxForward = 21.5,
		maxReverse = 6.2,
		accel = 6.5,
		brake = 13.5,
		coast = 2.4,
		grip = 7.8,
		handbrakeGrip = 1.3,
		wheelbase = 2.76,
		steerSlow = math.rad(34),
		steerFast = math.rad(6),
		steerRate = 4.7,
	}),
	crossover = table.freeze({
		maxForward = 20.5,
		maxReverse = 6,
		accel = 6.1,
		brake = 13.0,
		coast = 2.4,
		grip = 7.5,
		handbrakeGrip = 1.3,
		wheelbase = 2.68,
		steerSlow = math.rad(33),
		steerFast = math.rad(6),
		steerRate = 4.5,
	}),
	suv = table.freeze({
		maxForward = 20.2,
		maxReverse = 5.8,
		accel = 5.8,
		brake = 12.6,
		coast = 2.3,
		grip = 7.2,
		handbrakeGrip = 1.25,
		wheelbase = 2.82,
		steerSlow = math.rad(32),
		steerFast = math.rad(5.8),
		steerRate = 4.3,
	}),
	van = table.freeze({
		maxForward = 19.0,
		maxReverse = 5.5,
		accel = 5.3,
		brake = 12.0,
		coast = 2.2,
		grip = 6.9,
		handbrakeGrip = 1.2,
		wheelbase = 3.05,
		steerSlow = math.rad(31),
		steerFast = math.rad(5.5),
		steerRate = 4.0,
	}),
	shuttle = table.freeze({
		maxForward = 18.2,
		maxReverse = 5.2,
		accel = 5.0,
		brake = 12.0,
		coast = 2.3,
		grip = 6.8,
		handbrakeGrip = 1.2,
		wheelbase = 3.1,
		steerSlow = math.rad(30),
		steerFast = math.rad(5.4),
		steerRate = 3.9,
	}),
	porter = table.freeze({
		maxForward = 18.0,
		maxReverse = 5.2,
		accel = 5.2,
		brake = 11.8,
		coast = 2.4,
		grip = 6.6,
		handbrakeGrip = 1.15,
		wheelbase = 2.8,
		steerSlow = math.rad(32),
		steerFast = math.rad(5.5),
		steerRate = 4.0,
	}),
	cargo_box = table.freeze({
		maxForward = 17.2,
		maxReverse = 5.0,
		accel = 4.8,
		brake = 11.4,
		coast = 2.4,
		grip = 6.4,
		handbrakeGrip = 1.1,
		wheelbase = 2.85,
		steerSlow = math.rad(31),
		steerFast = math.rad(5.2),
		steerRate = 3.8,
	}),
})

local KIND_LABELS: { [string]: string } = table.freeze({
	bubblekart = "방울 카트",
	rocketkart = "로켓 카트",
	saucer = "비행접시",
	compact = "경차",
	compact_box = "박스 경차",
	sedan = "승용차",
	taxi = "택시",
	crossover = "크로스오버",
	suv = "SUV",
	van = "승합차",
	shuttle = "학원 차량",
	porter = "1톤 트럭",
	cargo_box = "탑차",
})

local function forKind(kind: string?): DriveSpec
	if type(kind) == "string" then
		local found = KIND_SPECS[kind]
		if found then
			return found
		end
	end
	return BASE
end

local function labelFor(kind: string?): string
	if type(kind) == "string" then
		local found = KIND_LABELS[kind]
		if found then
			return found
		end
	end
	return "자동차"
end

return table.freeze({
	ENTER_DISTANCE_M = 3.2,
	MAX_FORWARD = BASE.maxForward,
	MAX_REVERSE = BASE.maxReverse,
	ACCEL = BASE.accel,
	BRAKE = BASE.brake,
	COAST = BASE.coast,
	GRIP = BASE.grip,
	HANDBRAKE_GRIP = BASE.handbrakeGrip,
	WHEELBASE = BASE.wheelbase,
	STEER_SLOW = BASE.steerSlow,
	STEER_FAST = BASE.steerFast,
	STEER_RATE = BASE.steerRate,
	FOV_BASE = 70,
	FOV_FAST = 84,
	KIND_LABELS = KIND_LABELS,
	forKind = forKind,
	labelFor = labelFor,
})
