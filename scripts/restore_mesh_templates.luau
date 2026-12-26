--!strict
-- Edit-mode Studio recovery script for Studio-only assets documented in docs/scene1/baseline.md.
-- Idempotent: skips any MeshTemplate or Lighting.ColorGrading that already exists.
-- Run via execute_luau (Edit) only if ReplicatedStorage.MeshTemplates is ever missing.

local InsertService = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TEMPLATES = {
	{ name = "Tree_Deciduous", assetId = 109322007512747, forwardYawDeg = 0 },
	{ name = "Tree_Ginkgo", assetId = 73019363453865, forwardYawDeg = 0 },
	{ name = "Tree_Pine", assetId = 124167655744965, forwardYawDeg = 0 },
	{ name = "Car_Sedan", assetId = 76914800095563, forwardYawDeg = 0 },
	{ name = "Car_SUV", assetId = 87058947700673, forwardYawDeg = 0 },
	{ name = "Car_Porter", assetId = 114963337819421, forwardYawDeg = 0 },
}

local folder = ReplicatedStorage:FindFirstChild("MeshTemplates")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "MeshTemplates"
	folder.Parent = ReplicatedStorage
end

local restored, skipped, failed = 0, 0, 0
for _, spec in TEMPLATES do
	if folder:FindFirstChild(spec.name) then
		skipped += 1
		continue
	end
	local ok, loaded = pcall(function()
		return InsertService:LoadAsset(spec.assetId)
	end)
	if ok and loaded then
		local child = loaded:GetChildren()[1]
		if child then
			child.Name = spec.name
			child:SetAttribute("ForwardYawDeg", spec.forwardYawDeg)
			child:SetAttribute("PublishedAssetId", tostring(spec.assetId))
			child.Parent = folder
			restored += 1
		else
			failed += 1
		end
		loaded:Destroy()
	else
		warn("[restore_mesh_templates] LoadAsset failed for", spec.name, loaded)
		failed += 1
	end
end

if not Lighting:FindFirstChild("ColorGrading") then
	local cg = Instance.new("ColorGradingEffect")
	cg.Name = "ColorGrading"
	cg.Enabled = true
	pcall(function()
		(cg :: any).TonemapperPreset = (Enum :: any).TonemapperPreset.Retro
	end)
	cg.Parent = Lighting
end

return string.format("restored=%d skipped=%d failed=%d", restored, skipped, failed)
