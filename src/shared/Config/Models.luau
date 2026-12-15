--!strict
--[[
	Code-built models of the powers (design/art/brief-modelos.md, stage 1):
	Espírito Guardião (variants Punho and Tempo), Broca Espiral (and Broca Gigante,
	the same parts at a bigger scale) and the Lâmina Suspensa of the Guardião do Tempo.

	Shapes follow the art bible: the Espírito is curve and drop (ellipsoids, tail that
	tapers instead of legs, translucent); the Broca is triangle and spiral (tapering
	disks with angled fins). Rarity never changes a model, only the aura colour.
	Axes: the model looks toward -Z (the Roblox front), up is +Y.
]]

local ModelTypes = require(script.Parent.Parent.Models.ModelTypes)

type PartSpec = ModelTypes.PartSpec
type ModelSpec = ModelTypes.ModelSpec

local SMOOTH = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon

local SPIRIT_ALPHA = 0.35
local SPIRIT_SCALE = 0.7

--- Colours by role. Hex values are the art bible's (section 4); the dark and light
--- ones are shades of those, used for volume only.
local palette: { [string]: string } = {
	espirito = "#22E3D0",
	espiritoClaro = "#9CF5EC",
	espiritoEscuro = "#138A80",
	olhos = "#E8FFFC",
	broca = "#2BE36B",
	brocaEscura = "#17753A",
}

--- Rough triangle cost per shape, used only to check the budget. These are estimates:
--- the real number is read in Studio (Stats > Triangles) and these are corrected then.
local triEstimate: { [string]: number } = {
	Block = 12,
	Cylinder = 64,
	Ellipsoid = 192,
}

local function ellipsoid(name: string, size: Vector3, offset: Vector3, color: string, alpha: number?): PartSpec
	return {
		name = name,
		shape = "Ellipsoid",
		size = size,
		offset = offset,
		color = color,
		material = SMOOTH,
		transparency = alpha,
	}
end

--- The Espírito: shoulders wide, head with two glowing eyes, a tail that thins out.
--- `fist` is the diameter of the fists, `shoulderW` the shoulder width: the Punho
--- variant has them bigger.
local function spiritBody(fist: number, shoulderW: number): { PartSpec }
	local parts: { PartSpec } = {
		ellipsoid("torso", Vector3.new(3.2, 3.4, 1.8), Vector3.new(0, 0, 0), "espirito", SPIRIT_ALPHA),
		ellipsoid("ombros", Vector3.new(shoulderW, 1.3, 1.6), Vector3.new(0, 1.1, 0), "espiritoClaro", SPIRIT_ALPHA),
		ellipsoid("cabeca", Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, 2.3, 0), "espirito", SPIRIT_ALPHA),
		ellipsoid("cauda1", Vector3.new(2.0, 2.2, 1.2), Vector3.new(0, -2.0, 0), "espirito", SPIRIT_ALPHA),
		ellipsoid("cauda2", Vector3.new(1.2, 2.0, 0.8), Vector3.new(0, -3.6, 0), "espiritoEscuro", SPIRIT_ALPHA),
		ellipsoid("cauda3", Vector3.new(0.5, 1.4, 0.4), Vector3.new(0, -4.8, 0), "espiritoEscuro", SPIRIT_ALPHA),
		{
			name = "olhoEsq",
			shape = "Block",
			size = Vector3.new(0.35, 0.18, 0.1),
			offset = Vector3.new(-0.33, 2.4, -0.7),
			color = "olhos",
			material = NEON,
		},
		{
			name = "olhoDir",
			shape = "Block",
			size = Vector3.new(0.35, 0.18, 0.1),
			offset = Vector3.new(0.33, 2.4, -0.7),
			color = "olhos",
			material = NEON,
		},
	}
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "Esq" else "Dir"
		table.insert(
			parts,
			ellipsoid(
				"braco" .. tag,
				Vector3.new(0.9, 1.8, 0.9),
				Vector3.new(side * (shoulderW / 2), 0.3, 0),
				"espirito",
				SPIRIT_ALPHA
			)
		)
		table.insert(
			parts,
			ellipsoid(
				"punho" .. tag,
				Vector3.new(fist, fist, fist),
				Vector3.new(side * (shoulderW / 2 + 0.2), -1.0, -0.4),
				"espiritoClaro",
				SPIRIT_ALPHA
			)
		)
	end
	return parts
end

--- The ring of the Guardião do Tempo behind the back: 12 ticks and two neon hands.
local function clockRing(): { PartSpec }
	local centerY = 0.8
	local radius = 2.6
	local backZ = 1.4
	local parts: { PartSpec } = {}
	for i = 0, 11 do
		local angle = math.rad(i * 30)
		table.insert(parts, {
			name = "marca" .. i,
			shape = "Block",
			size = Vector3.new(0.3, 0.7, 0.2),
			offset = Vector3.new(radius * math.sin(angle), centerY + radius * math.cos(angle), backZ),
			rotation = Vector3.new(0, 0, -i * 30),
			color = "espiritoEscuro",
			material = METAL,
		})
	end
	-- Hands: a long one up and a short one at 120 degrees.
	local function hand(name: string, length: number, degrees: number): PartSpec
		local angle = math.rad(degrees)
		return {
			name = name,
			shape = "Block",
			size = Vector3.new(0.22, length, 0.18),
			offset = Vector3.new((length / 2) * math.sin(angle), centerY + (length / 2) * math.cos(angle), backZ - 0.1),
			rotation = Vector3.new(0, 0, -degrees),
			color = "espiritoClaro",
			material = NEON,
		}
	end
	table.insert(parts, hand("ponteiroLongo", 1.9, 0))
	table.insert(parts, hand("ponteiroCurto", 1.3, 120))
	return parts
end

local function concat(a: { PartSpec }, b: { PartSpec }): { PartSpec }
	local out = table.clone(a)
	for _, p in b do
		table.insert(out, p)
	end
	return out
end

--- The Broca: 6 disks that taper to a tip, 2 opposite fins on each one turning 50
--- degrees per disk (the spiral), and a neon core at the back. The tip points to -Z.
local function drill(): { PartSpec }
	local parts: { PartSpec } = {}
	for i = 0, 5 do
		local diameter = 2.0 - i * 0.34
		local z = -i * 0.65
		table.insert(parts, {
			name = if i == 0 then "base" else "disco" .. i,
			shape = "Cylinder",
			size = Vector3.new(0.7, diameter, diameter),
			offset = Vector3.new(0, 0, z),
			rotation = Vector3.new(0, 90, 0),
			color = "brocaEscura",
			material = METAL,
		})
		for k = 0, 1 do
			local degrees = i * 50 + k * 180
			local angle = math.rad(degrees)
			local radius = diameter / 2
			table.insert(parts, {
				name = "aleta" .. i .. "_" .. k,
				shape = "Block",
				size = Vector3.new(0.2, 0.7, 0.75),
				offset = Vector3.new(radius * math.sin(angle), radius * math.cos(angle), z),
				rotation = Vector3.new(0, 0, -degrees),
				color = "broca",
				material = SMOOTH,
			})
		end
	end
	table.insert(parts, {
		name = "nucleo",
		shape = "Ellipsoid",
		size = Vector3.new(1.0, 1.0, 1.0),
		offset = Vector3.new(0, 0, 0.55),
		color = "broca",
		material = NEON,
	})
	return parts
end

local spiritBudget = {
	maxParts = 40,
	maxNeon = 4,
	maxTris = 3000,
	maxExtent = Vector3.new(5.5, 6.6, 3),
}

local punho: ModelSpec = {
	id = "espirito_punho",
	displayName = "Guardião de Punho",
	scale = SPIRIT_SCALE,
	primary = "torso",
	parts = spiritBody(1.9, 5.0),
	budget = spiritBudget,
}

local tempo: ModelSpec = {
	id = "espirito_tempo",
	displayName = "Guardião do Tempo",
	scale = SPIRIT_SCALE,
	primary = "torso",
	parts = concat(spiritBody(1.3, 4.6), clockRing()),
	budget = spiritBudget,
}

local drillParts = drill()

local brocaEspiral: ModelSpec = {
	id = "broca_espiral",
	displayName = "Broca Espiral",
	scale = 1,
	primary = "base",
	parts = drillParts,
	budget = {
		maxParts = 20,
		maxNeon = 1,
		maxTris = 1500,
		maxExtent = Vector3.new(3, 3, 5),
	},
}

local brocaGigante: ModelSpec = {
	id = "broca_gigante",
	displayName = "Broca Gigante",
	scale = 3,
	primary = "base",
	parts = drillParts,
	budget = {
		maxParts = 20,
		maxNeon = 1,
		maxTris = 1500,
		maxExtent = Vector3.new(9, 9, 15),
	},
}

local lamina: ModelSpec = {
	id = "lamina_suspensa",
	displayName = "Lâmina Suspensa",
	scale = 1,
	primary = "corpo",
	parts = {
		{
			name = "corpo",
			shape = "Block",
			size = Vector3.new(0.15, 0.45, 1.3),
			offset = Vector3.new(0, 0, 0.2),
			color = "espirito",
			material = SMOOTH,
			transparency = 0.15,
		},
		{
			name = "ponta",
			shape = "Block",
			size = Vector3.new(0.15, 0.32, 0.32),
			offset = Vector3.new(0, 0, -0.65),
			rotation = Vector3.new(45, 0, 0),
			color = "espiritoClaro",
			material = SMOOTH,
			transparency = 0.15,
		},
	},
	budget = {
		maxParts = 3,
		maxNeon = 0,
		maxTris = 150,
		maxExtent = Vector3.new(0.5, 1.5, 2),
	},
}

local Models = {
	palette = palette,
	triEstimate = triEstimate,
	--- All models by id.
	models = {
		[punho.id] = punho,
		[tempo.id] = tempo,
		[brocaEspiral.id] = brocaEspiral,
		[brocaGigante.id] = brocaGigante,
		[lamina.id] = lamina,
	} :: { [string]: ModelSpec },
}

return Models
