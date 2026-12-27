--!strict
-- 중앙분리대의 축(m). 울타리를 세우는 쪽(Landmarks/ChunghyoMedian)과
-- 차가 넘지 못하게 하는 쪽(Traffic)이 같은 선을 쓴다.
-- 근거: 네이버 거리뷰 u9Mb8, Bt31w, h38IL, PXRwM, 7DZPJ, yft87, K3lCa — 골목 앞에서도 끊기지 않고
-- 횡단보도에서 횡단보도까지 이어진다.

local Median = {}

Median.RUNS = {
	{
		Vector3.new(416.6, 0, 68.2),
		Vector3.new(438.94, 0, 15.07),
		Vector3.new(443.2, 0, 4.37),
		Vector3.new(452.6, 0, -28.6),
		Vector3.new(455.22, 0, -62.16),
		Vector3.new(456.11, 0, -73.62),
		Vector3.new(457.35, 0, -90.0),
	},
	{
		Vector3.new(452.85, 0, -139.5),
		Vector3.new(451.14, 0, -155.46),
		Vector3.new(449.82, 0, -166.88),
		Vector3.new(439.9, 0, -252.0),
	},
	-- 학교 앞 강남5길(거리뷰 qNPP0, a0-29, oJ9s9, uHgZw, gjzfX, CHpGu)
	{ Vector3.new(-101, 0, -51.57), Vector3.new(-36, 0, -58.96) },
	{ Vector3.new(-4.5, 0, -62.54), Vector3.new(59, 0, -69.75) },
	{ Vector3.new(65, 0, -70.43), Vector3.new(95, 0, -73.84) },
}

local function near(p: Vector3): boolean
	for _, run in Median.RUNS do
		for i = 1, #run - 1 do
			local a, b = run[i], run[i + 1]
			local ab = b - a
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			if (a + ab * t - p).Magnitude < 3 then
				return true
			end
		end
	end
	return false
end

-- 이 교차점에서 dirIn 으로 들어와 dirOut 으로 나가면 분리대를 넘는가 (우측통행이므로 좌회전이 넘는다)
function Median.blocks(at: Vector3, dirIn: Vector3, dirOut: Vector3): boolean
	local left = dirIn.Z * dirOut.X - dirIn.X * dirOut.Z
	return left > 0.5 and near(Vector3.new(at.X, 0, at.Z))
end

return Median
