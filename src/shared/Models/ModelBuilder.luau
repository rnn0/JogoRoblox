--!strict
--[[
	Builds a Model from a ModelSpec (Config/Models) and measures it. `stats` is pure
	(no Instances), so the budget can be checked in a unit test; `build` makes the
	Instances. A built model is only looks: no collision, no queries, no touch, and
	every part is welded to the primary part, so the caller moves it with PivotTo
	or welds the primary part to a character.
]]

local ModelTypes = require(script.Parent.ModelTypes)

local ModelBuilder = {}

local function partCFrame(part: ModelTypes.PartSpec, scale: number): CFrame
	local rot = part.rotation or Vector3.zero
	return CFrame.new(part.offset * scale) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

--- Parts, Neon parts, estimated triangles and the real size of a model (the box that
--- holds every part, turned ones included), at the model's own scale.
function ModelBuilder.stats(
	spec: ModelTypes.ModelSpec,
	triEstimate: { [string]: number },
	scale: number?
): ModelTypes.Stats
	local s = scale or spec.scale
	local neon, tris = 0, 0
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, part in spec.parts do
		if part.material == Enum.Material.Neon then
			neon += 1
		end
		tris += triEstimate[part.shape] or 0
		local cf = partCFrame(part, s)
		local half = part.size * s / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local corner = cf:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
					lo = lo:Min(corner)
					hi = hi:Max(corner)
				end
			end
		end
	end
	return { parts = #spec.parts, neon = neon, tris = tris, extent = hi - lo }
end

--- Makes the model. `palette` maps colour keys to hex strings. The model is not
--- parented: the caller places and parents it.
function ModelBuilder.build(spec: ModelTypes.ModelSpec, palette: { [string]: string }, scale: number?): Model
	local s = scale or spec.scale
	local model = Instance.new("Model")
	model.Name = spec.id

	local primary: BasePart? = nil
	for _, partSpec in spec.parts do
		local part = Instance.new("Part")
		part.Name = partSpec.name
		part.Size = partSpec.size * s
		part.CFrame = partCFrame(partSpec, s)
		part.Color = Color3.fromHex(palette[partSpec.color])
		part.Material = partSpec.material or Enum.Material.SmoothPlastic
		part.Transparency = partSpec.transparency or 0
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if partSpec.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif partSpec.shape == "Ellipsoid" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = model
		if partSpec.name == spec.primary then
			primary = part
		else
			part.Massless = true
		end
	end

	assert(primary ~= nil, `model {spec.id}: primary part "{spec.primary}" not found`)
	model.PrimaryPart = primary
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= primary then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = child
			weld.Parent = child
		end
	end
	return model
end

return ModelBuilder
