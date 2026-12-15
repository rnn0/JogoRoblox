--!strict
--[[
	Types for the code-built 3D models of the powers (design/art/brief-modelos.md,
	trilha A). A model is data only: a list of primitive parts around one origin.
	ModelBuilder turns it into Instances; tests read the same data for the budget.
]]

export type Shape = "Block" | "Cylinder" | "Ellipsoid"

export type PartSpec = {
	name: string,
	--- Block and Ellipsoid use `size` as is. Cylinder: X is the length (its axis), Y and Z the diameter.
	shape: Shape,
	size: Vector3,
	--- Position relative to the model origin, in studs at scale 1.
	offset: Vector3,
	--- Euler angles in degrees (X, Y, Z), applied in the Roblox order of CFrame.Angles.
	rotation: Vector3?,
	--- Key into the palette of Config/Models.
	color: string,
	material: Enum.Material?,
	transparency: number?,
}

export type Budget = {
	maxParts: number,
	--- Parts with the Neon material (art bible: 12 visible at once on a phone).
	maxNeon: number,
	--- Estimated triangles (see `triEstimate` in Config/Models).
	maxTris: number,
	--- Largest allowed size on each axis, in studs, at the model's own scale.
	maxExtent: Vector3,
}

export type ModelSpec = {
	id: string,
	displayName: string,
	--- Multiplier on every size and offset. The same parts can be a bigger model.
	scale: number,
	--- Name of the part the others are welded to; the model is moved by this part.
	primary: string,
	parts: { PartSpec },
	budget: Budget,
}

export type Stats = {
	parts: number,
	neon: number,
	tris: number,
	extent: Vector3,
}

return {}
