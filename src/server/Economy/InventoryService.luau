--!strict
-- 소지품 서비스. 서버가 원본 인벤토리를 갖고, 클라이언트에는 복사본을 준다.
-- - 슬롯 대신 목록형(최대 PlayerSchema.INVENTORY_LIMIT 개)
-- - 소모품 사용은 Ledger.useItem 이 처리하고, 여기서 Tool 을 지급·회수한다
-- - Tool 원본은 ServerStorage.EconomyTools 에 두고 복제해 지급한다(없으면 스킵)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerSchema = require(ReplicatedStorage.Shared.Economy.PlayerSchema)

export type PlayerProfile = PlayerSchema.PlayerProfile

local InventoryService = {}

local TOOL_CONTAINER_NAME = "EconomyTools"

local function toolContainer(): Instance?
	local folder = ServerStorage:FindFirstChild(TOOL_CONTAINER_NAME)
	if folder and folder:IsA("Folder") then
		return folder
	end
	return nil
end

local function findHeldTool(player: Player, toolName: string): Tool?
	local character = player.Character
	if character and character.Parent ~= nil then
		local inChar = character:FindFirstChild(toolName)
		if inChar and inChar:IsA("Tool") then
			return inChar
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		local inBackpack = backpack:FindFirstChild(toolName)
		if inBackpack and inBackpack:IsA("Tool") then
			return inBackpack
		end
	end
	return nil
end

-- ── 스냅샷 ─────────────────────────────────────────────────────────────────

function InventoryService.snapshot(profile: PlayerProfile): { any }
	local out: { any } = {}
	for _, item in profile.inventory do
		table.insert(out, table.clone(item))
	end
	return out
end

function InventoryService.count(profile: PlayerProfile): number
	return #profile.inventory
end

-- ── Tool 지급 ──────────────────────────────────────────────────────────────

-- item.toolName 으로 지정된 Tool 을 ServerStorage.EconomyTools 에서 복제해 지급.
-- Backpack 우선 지급으로 이중 장착·리스폰 직전 유실을 막는다.
function InventoryService.giveTool(player: Player, toolName: string?): boolean
	if type(toolName) ~= "string" or toolName == "" then
		return false
	end
	local container = toolContainer()
	if not container then
		return false
	end
	local original = container:FindFirstChild(toolName)
	if not original or not original:IsA("Tool") then
		return false
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack and backpack.Parent ~= nil then
		local clone = original:Clone()
		clone.Parent = backpack
		return true
	end
	local character = player.Character
	if not character or character.Parent == nil then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return false
	end
	local clone = original:Clone()
	clone.Parent = character
	return true
end

-- Character 와 Backpack 양쪽을 모두 확인해 같은 Tool 이 이미 있으면 중복 지급하지 않는다.
function InventoryService.giveToolOnce(player: Player, toolName: string?): boolean
	if type(toolName) ~= "string" or toolName == "" then
		return false
	end
	if findHeldTool(player, toolName) ~= nil then
		return true
	end
	return InventoryService.giveTool(player, toolName)
end

-- Character 와 Backpack 에서 Tool 을 회수한다(리스폰 중 Character == nil 이어도 Backpack 정리).
function InventoryService.takeTool(player: Player, toolName: string?): boolean
	if type(toolName) ~= "string" or toolName == "" then
		return false
	end
	local removed = false
	local character = player.Character
	if character and character.Parent ~= nil then
		local tool = character:FindFirstChild(toolName)
		if tool and tool:IsA("Tool") then
			tool:Destroy()
			removed = true
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		local held = backpack:FindFirstChild(toolName)
		if held and held:IsA("Tool") then
			held:Destroy()
			removed = true
		end
	end
	return removed
end

-- ── 지갑·인벤토리 이벤트 발송 ───────────────────────────────────────────────

function InventoryService.clientPayload(profile: PlayerProfile): { any }
	return {
		walletKrw = profile.coins,
		inventory = InventoryService.snapshot(profile),
	}
end

return InventoryService
