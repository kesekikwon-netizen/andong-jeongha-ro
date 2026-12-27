--!strict
-- 방울총 도구. 모양은 shared/Night/WeaponModel 이 만든다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local WeaponModel = require(ReplicatedStorage.Shared.Night.WeaponModel)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)

local BubbleGunTool = {}

function BubbleGunTool.create(id: number): Tool
	local spec = Weapons.of(id)
	local tool = Instance.new("Tool")
	tool.Name = Rules.GUN_NAME
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = spec.grade .. " · " .. spec.name
	tool:SetAttribute(Weapons.ATTR, id)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.36, 0.9, 0.44)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool
	WeaponModel.build(tool, handle, id)
	return tool
end

return BubbleGunTool
