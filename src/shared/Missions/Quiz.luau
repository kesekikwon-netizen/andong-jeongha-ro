--!strict
-- 교실 퀴즈. 서버가 문제를 내고 답도 서버가 맞춰 본다.

local Quiz = {}

export type Question = { text: string, choices: { string }, answer: number }

-- 첫 보기가 답이다(낼 때 섞는다)
local BOOK: { [string]: { { any } } } = {
	andong = {
		{ "안동 하회마을을 휘감아 도는 강은?", "낙동강", "한강", "금강" },
		{
			"하회마을에서 전해 오는 놀이는?",
			"하회별신굿탈놀이",
			"강강술래",
			"차전놀이",
		},
		{
			"도산서원과 관계가 깊은 학자는?",
			"퇴계 이황",
			"다산 정약용",
			"세종대왕",
		},
		{
			"나무로 만든 안동의 긴 보행자 다리는?",
			"월영교",
			"광안대교",
			"오작교",
		},
		{ "안동은 어느 도에 있을까요?", "경상북도", "전라남도", "강원도" },
		{
			"안동에서 이름난 음식은?",
			"안동찜닭",
			"춘천닭갈비",
			"전주비빔밥",
		},
	},
	safety = {
		{
			"횡단보도를 건널 때는?",
			"초록불에 좌우를 살핀다",
			"빨간불에 뛰어간다",
			"전화를 보며 걷는다",
		},
		{ "불이 나면 신고하는 번호는?", "119", "114", "131" },
		{
			"지진이 나면 교실에서는 먼저?",
			"책상 아래로 숨는다",
			"창문에 매달린다",
			"승강기를 탄다",
		},
		{ "자전거를 탈 때 꼭 쓰는 것은?", "안전모", "선글라스", "이어폰" },
		{
			"어린이 보호구역에서 차는?",
			"천천히 간다",
			"빨리 지나간다",
			"경적을 계속 울린다",
		},
	},
}

local function mix(rng: Random, text: string, list: { string }): Question
	local right = list[1]
	local choices = table.clone(list)
	rng:Shuffle(choices)
	return { text = text, choices = choices, answer = table.find(choices, right) :: number }
end

local function near(rng: Random, n: number, step: number): { string }
	local a = n + step * rng:NextInteger(1, 2)
	local b = if n > step * 2 then n - step * rng:NextInteger(1, 2) else n + step * 3
	return { tostring(n), tostring(a), tostring(b) }
end

function Quiz.make(kind: string, rng: Random): Question
	if kind == "math" then
		local a, b = rng:NextInteger(12, 48), rng:NextInteger(13, 49)
		return mix(rng, string.format("%d + %d = ?", a, b), near(rng, a + b, 1))
	elseif kind == "hard" then
		local a, b = rng:NextInteger(6, 9), rng:NextInteger(6, 9)
		local c = rng:NextInteger(3, 9)
		return mix(rng, string.format("%d × %d + %d = ?", a, b, c), near(rng, a * b + c, 2))
	end
	local book = BOOK[kind]
	local q = book[rng:NextInteger(1, #book)] :: { string }
	return mix(rng, q[1], { q[2], q[3], q[4] })
end

return Quiz
