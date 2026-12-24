--!strict
-- A deliberately small box hitbox. Swap in any hitbox module you like; Verdict only needs the targets.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BOX_SIZE = Vector3.new(6, 6, 7)
local BOX_OFFSET = CFrame.new(0, 0, -4)

local Hitbox = {}

-- Reports every character touched in front of the attacker until the time runs out.
function Hitbox.sweep(character: Model, duration: number, onTouched: (target: Model) -> ())
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = { character }

	local endsAt = os.clock() + duration

	while os.clock() < endsAt and character.Parent do
		local touched: { [Model]: boolean } = {}

		for _, part in Workspace:GetPartBoundsInBox(character:GetPivot() * BOX_OFFSET, BOX_SIZE, overlapParams) do
			local model = part:FindFirstAncestorOfClass("Model")

			if model and model:FindFirstChildOfClass("Humanoid") then
				touched[model] = true
			end
		end

		for model in touched do
			onTouched(model)
		end

		RunService.Heartbeat:Wait()
	end
end

return Hitbox
