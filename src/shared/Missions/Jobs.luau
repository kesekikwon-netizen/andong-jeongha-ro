--!strict
-- 가게 미션(아르바이트) 정의. 자리 이름은 ShopFit 이 남긴 Station 속성과 같다.
--
-- - station: 같은 가게 안의 자리. "table*" 는 그 가게 식탁 중 무작위.
-- - to = "lobby": 근처 아파트 현관 배달, to = "shop": 같은 업종의 다른 가게.
-- - take: 손에 드는 물건, drop: 그 자리에 내려놓는다. hold: 누르고 있는 시간(초).

export type Step = {
	station: string?,
	to: string?,
	text: string,
	action: string,
	take: string?,
	drop: boolean?,
	hold: number?,
	-- 학교 미션
	room: string?, -- to = "room": 이 종류의 다른 방
	quiz: string?, -- 문제를 맞혀야 넘어간다
	gauge: boolean?, -- 움직이는 표시가 가운데 올 때 눌러야 넘어간다
	touch: boolean?, -- 가까이 가기만 하면 된다
	time: number?, -- 이 단계부터 남은 시간(초)
	keep: boolean?, -- 앞 단계의 남은 시간을 이어 간다
	effect: string?, -- 끝낸 자리에서 보이는 효과(client/Hud/MissionFx)
}

export type Job = {
	id: string,
	title: string,
	about: string,
	wage: number,
	kinds: { string },
	steps: { Step },
}

local SchoolJobs = require(script.Parent.SchoolJobs)

local Jobs = {}

Jobs.LIST = {
	{
		id = "stocking",
		title = "진열 아르바이트",
		about = "창고 상자를 꺼내 진열대를 채웁니다.",
		wage = 6000,
		kinds = { "mart" },
		steps = {
			{
				station = "stock",
				text = "창고 상자를 드세요",
				action = "상자 들기",
				take = "box",
			},
			{
				station = "shelf1",
				text = "첫 번째 진열대를 채우세요",
				action = "채우기",
				drop = true,
				hold = 1.5,
			},
			{
				station = "stock",
				text = "상자를 하나 더 드세요",
				action = "상자 들기",
				take = "box",
			},
			{
				station = "shelf2",
				text = "두 번째 진열대를 채우세요",
				action = "채우기",
				drop = true,
				hold = 1.5,
			},
			{
				station = "cooler",
				text = "음료 냉장고 앞줄을 맞추세요",
				action = "정리하기",
				hold = 2,
			},
			{
				station = "counter",
				text = "계산대에 끝났다고 알리세요",
				action = "보고하기",
			},
		},
	},
	{
		id = "serving",
		title = "홀 서빙",
		about = "주방에서 나온 음식을 식탁에 나르고 그릇을 치웁니다.",
		wage = 7000,
		kinds = { "restaurant", "snack" },
		steps = {
			{
				station = "pass",
				text = "배식대에서 음식을 받으세요",
				action = "쟁반 들기",
				take = "tray",
			},
			{
				station = "table*",
				text = "손님 식탁에 내려놓으세요",
				action = "내려놓기",
				drop = true,
				hold = 0.6,
			},
			{
				station = "pass",
				text = "다음 음식을 받으세요",
				action = "쟁반 들기",
				take = "tray",
			},
			{
				station = "table*",
				text = "손님 식탁에 내려놓으세요",
				action = "내려놓기",
				drop = true,
				hold = 0.6,
			},
			{
				station = "table*",
				text = "빈 그릇을 모으세요",
				action = "치우기",
				take = "dishes",
				hold = 1,
			},
			{
				station = "sink",
				text = "개수대에서 설거지하세요",
				action = "설거지",
				drop = true,
				hold = 2.5,
			},
			{
				station = "counter",
				text = "계산대에 끝났다고 알리세요",
				action = "보고하기",
			},
		},
	},
	{
		id = "cooking",
		title = "주방 보조",
		about = "불 앞에서 음식을 만들어 내보냅니다.",
		wage = 6500,
		kinds = { "restaurant", "snack" },
		steps = {
			{ station = "sink", text = "손을 씻으세요", action = "손 씻기", hold = 1 },
			{
				station = "stove",
				text = "화구에서 음식을 끓이세요",
				action = "조리하기",
				hold = 3,
				take = "tray",
			},
			{
				station = "pass",
				text = "배식대에 올리세요",
				action = "올리기",
				drop = true,
			},
			{
				station = "stove",
				text = "한 그릇 더 만드세요",
				action = "조리하기",
				hold = 3,
				take = "tray",
			},
			{
				station = "pass",
				text = "배식대에 올리세요",
				action = "올리기",
				drop = true,
			},
			{
				station = "counter",
				text = "계산대에 끝났다고 알리세요",
				action = "보고하기",
			},
		},
	},
	{
		id = "delivery",
		title = "음식 배달",
		about = "아파트 현관까지 식기 전에 배달합니다. 빨리 가면 웃돈을 줍니다.",
		wage = 8000,
		kinds = { "restaurant", "snack" },
		steps = {
			{
				station = "pass",
				text = "포장된 음식을 받으세요",
				action = "봉투 들기",
				take = "bag",
			},
			{
				to = "lobby",
				text = "아파트 현관으로 배달하세요",
				action = "전달하기",
				drop = true,
			},
		},
	},
	{
		id = "martDelivery",
		title = "장보기 배달",
		about = "주문한 물건을 아파트 현관까지 나릅니다.",
		wage = 8000,
		kinds = { "mart" },
		steps = {
			{
				station = "counter",
				text = "포장한 물건을 받으세요",
				action = "봉투 들기",
				take = "bag",
			},
			{
				to = "lobby",
				text = "아파트 현관으로 배달하세요",
				action = "전달하기",
				drop = true,
			},
		},
	},
	{
		id = "barista",
		title = "바리스타 보조",
		about = "커피를 내려 손님 자리로 가져다줍니다.",
		wage = 6000,
		kinds = { "cafe" },
		steps = {
			{
				station = "machine",
				text = "커피를 내리세요",
				action = "커피 내리기",
				take = "cup",
				hold = 2,
			},
			{
				station = "table*",
				text = "손님 자리에 가져다주세요",
				action = "내려놓기",
				drop = true,
			},
			{
				station = "machine",
				text = "한 잔 더 내리세요",
				action = "커피 내리기",
				take = "cup",
				hold = 2,
			},
			{
				station = "table*",
				text = "손님 자리에 가져다주세요",
				action = "내려놓기",
				drop = true,
			},
			{
				station = "counter",
				text = "카운터에 끝났다고 알리세요",
				action = "보고하기",
			},
		},
	},
	{
		id = "clinicHelp",
		title = "병원 심부름",
		about = "진료 기록을 전하고 약을 환자 집까지 가져다줍니다.",
		wage = 9000,
		kinds = { "clinic" },
		steps = {
			{
				station = "counter",
				text = "접수대에서 진료 기록을 받으세요",
				action = "기록 받기",
				take = "papers",
			},
			{
				station = "doctor",
				text = "진료실에 전달하세요",
				action = "전달하기",
				drop = true,
			},
			{
				station = "counter",
				text = "처방약 봉투를 받으세요",
				action = "약 받기",
				take = "bag",
			},
			{
				to = "lobby",
				text = "환자가 사는 아파트로 가져다주세요",
				action = "전달하기",
				drop = true,
			},
		},
	},
	{
		id = "documents",
		title = "서류 심부름",
		about = "서류를 다른 사무실에 전달합니다.",
		wage = 7000,
		kinds = { "office" },
		steps = {
			{
				station = "counter",
				text = "서류 봉투를 받으세요",
				action = "서류 받기",
				take = "papers",
			},
			{
				to = "shop",
				text = "다른 사무실에 전달하세요",
				action = "전달하기",
				drop = true,
			},
		},
	},
	{
		id = "sweeping",
		title = "미용실 보조",
		about = "머리카락을 쓸고 자리를 정리합니다.",
		wage = 5000,
		kinds = { "salon" },
		steps = {
			{
				station = "chair1",
				text = "첫 자리 바닥을 쓰세요",
				action = "쓸기",
				hold = 2,
			},
			{
				station = "chair2",
				text = "둘째 자리 바닥을 쓰세요",
				action = "쓸기",
				hold = 2,
			},
			{
				station = "chair3",
				text = "셋째 자리 바닥을 쓰세요",
				action = "쓸기",
				hold = 2,
			},
			{
				station = "counter",
				text = "카운터에 끝났다고 알리세요",
				action = "보고하기",
			},
		},
	},
	{
		id = "laundry",
		title = "세탁물 배달",
		about = "빨래를 꺼내 손님 집까지 가져다줍니다.",
		wage = 8000,
		kinds = { "laundry" },
		steps = {
			{
				station = "washer",
				text = "세탁기에서 빨래를 꺼내세요",
				action = "꺼내기",
				take = "laundry",
				hold = 1.5,
			},
			{
				to = "lobby",
				text = "아파트 현관으로 가져다주세요",
				action = "전달하기",
				drop = true,
			},
		},
	},
	{
		id = "tyres",
		title = "타이어 교체",
		about = "리프트에 올린 차의 바퀴를 새것으로 바꿉니다.",
		wage = 9000,
		kinds = { "garage" },
		steps = {
			{
				station = "tools",
				text = "공구함에서 렌치를 꺼내세요",
				action = "꺼내기",
				take = "wrench",
			},
			{
				station = "wheel1",
				text = "앞바퀴 볼트를 푸세요",
				action = "볼트 풀기",
				hold = 2,
			},
			{
				station = "tyres",
				text = "새 타이어를 드세요",
				action = "타이어 들기",
				take = "tyre",
			},
			{
				station = "wheel1",
				text = "앞바퀴를 끼우세요",
				action = "끼우기",
				hold = 2,
			},
			{
				station = "tyres",
				text = "타이어를 하나 더 드세요",
				action = "타이어 들기",
				take = "tyre",
			},
			{
				station = "wheel2",
				text = "뒷바퀴를 끼우세요",
				action = "끼우기",
				hold = 2,
			},
			{
				station = "tools",
				text = "공구를 제자리에 두세요",
				action = "정리하기",
				drop = true,
			},
		},
	},
} :: { Job }
for _, job in SchoolJobs :: { any } do
	table.insert(Jobs.LIST, job)
end

function Jobs.forKind(kind: string): { Job }
	local out: { Job } = {}
	for _, job in Jobs.LIST do
		if table.find(job.kinds, kind) then
			table.insert(out, job)
		end
	end
	return out
end

function Jobs.get(id: string): Job?
	for _, job in Jobs.LIST do
		if job.id == id then
			return job
		end
	end
	return nil
end

return Jobs
