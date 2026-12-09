--!strict
--[[
	Power catalog of the MVP: 2 styles, 4 powers, 12 abilities, 5 rarities.
	Values come from design/gdd/catalogo-de-poderes.md and design/gdd/habilidades-qer.md.
	Names are provisional (Renan may rename them). Ids never change and are never
	deleted, because saves keep only ids.
	Effects that belong to the abilities themselves (slow, freeze, shield, launch)
	are not here: the Habilidades Q/E/R epic adds them.
]]

local CatalogTypes = require(script.Parent.Parent.Catalog.CatalogTypes)

local catalog: CatalogTypes.Catalog = {
	budget = {
		target = 40,
		tolerance = 0.10,
		critBonus = 0.025,
	},

	styles = {
		{
			id = "espirito",
			displayName = "Espírito Guardião",
			color = "#22E3D0",
			worldId = "mundo_espirito",
			m1Mode = "a_distancia",
			active = true,
		},
		{
			id = "broca",
			displayName = "Broca Espiral",
			color = "#2BE36B",
			worldId = "mundo_broca",
			m1Mode = "perto",
			active = true,
		},
	},

	rarities = {
		{ id = "comum", displayName = "Comum", order = 1, color = "#A3A8B0", rarityMult = 1.00 },
		{ id = "raro", displayName = "Raro", order = 2, color = "#3A62FF", rarityMult = 1.05 },
		{ id = "epico", displayName = "Épico", order = 3, color = "#9A4DFF", rarityMult = 1.10 },
		{ id = "lendario", displayName = "Lendário", order = 4, color = "#FFB21F", rarityMult = 1.18 },
		{
			id = "insano",
			displayName = "Insano",
			order = 5,
			color = "#100C18", -- Prisma Negro
			borderColor = "#FFFFFF", -- iridescent white border
			rarityMult = 1.25,
		},
	},

	fragmentTypes = {
		{ id = "poder", displayName = "Fragmento de Poder", rule = "todos" },
		{
			id = "mundo_espirito",
			displayName = "Fragmento do Mundo do Espírito",
			rule = "estilo",
			styleId = "espirito",
		},
		{ id = "mundo_broca", displayName = "Fragmento do Mundo da Broca", rule = "estilo", styleId = "broca" },
	},

	powers = {
		{
			id = "espirito_punho",
			styleId = "espirito",
			displayName = "Guardião de Punho",
			description = "Seu espírito luta à distância, com socos rápidos e um contra-ataque.",
			m1 = {
				comboDamage = { 5, 5, 5, 10 },
				strikeInterval = 0.3,
				shape = { kind = "caixa", size = Vector3.new(5, 5, 6), offset = 7 },
			},
			abilities = {
				{
					key = "Q",
					displayName = "Rajada",
					kind = "dano",
					baseDamage = 6,
					hits = 8,
					cooldown = 6,
					windup = 0.1,
					budgetFactor = 1,
					shape = { kind = "caixa", size = Vector3.new(6, 6, 8), offset = 7 },
				},
				{
					key = "E",
					displayName = "Soco Distante",
					kind = "dano",
					baseDamage = 30,
					hits = 1,
					cooldown = 4,
					windup = 0.25,
					budgetFactor = 1,
					shape = { kind = "linha", width = 3, length = 14 },
				},
				{
					key = "R",
					displayName = "Contra-ataque",
					kind = "contra-ataque",
					baseDamage = 40,
					hits = 1,
					cooldown = 8,
					windup = 0,
					budgetFactor = 0.5, -- only deals damage if an enemy attacks inside the 1 s window
				},
			},
			awakenForms = { { id = "espirito_punho_desperto" } },
			rollWeight = 1,
			active = true,
		},
		{
			id = "espirito_tempo",
			styleId = "espirito",
			displayName = "Guardião do Tempo",
			description = "Seu espírito controla o tempo: atrasa, congela e cobra o dano de uma vez.",
			m1 = {
				comboDamage = { 5, 5, 5, 10 },
				strikeInterval = 0.3,
				shape = { kind = "caixa", size = Vector3.new(5, 5, 6), offset = 7 },
			},
			abilities = {
				{
					key = "Q",
					displayName = "Lâminas Suspensas",
					kind = "dano",
					baseDamage = 10,
					hits = 3, -- about 3 of the 5 blades hit a single target
					cooldown = 5,
					windup = 0.15,
					budgetFactor = 1,
					shape = { kind = "linha", width = 2, length = 25 },
					projectile = { speed = 100, pierce = false, count = 5, spreadDeg = 30 },
				},
				{
					key = "E",
					displayName = "Soco Temporal",
					kind = "dano",
					baseDamage = 35,
					hits = 1,
					cooldown = 5,
					windup = 0.2,
					budgetFactor = 1,
					shape = { kind = "linha", width = 3, length = 10 },
				},
				{
					key = "R",
					displayName = "Tempo Parado",
					kind = "dano",
					baseDamage = 8,
					hits = 10,
					cooldown = 16,
					windup = 0.5,
					budgetFactor = 1,
					shape = { kind = "esfera", radius = 14 },
				},
			},
			awakenForms = { { id = "espirito_tempo_desperto" } },
			rollWeight = 1,
			active = true,
		},
		{
			id = "broca_espiral",
			styleId = "broca",
			displayName = "Broca Espiral",
			description = "Luta de perto, com avanços e uma broca que cresce.",
			m1 = {
				comboDamage = { 6, 6, 6, 12 },
				strikeInterval = 0.3,
				shape = { kind = "caixa", size = Vector3.new(6, 6, 6), offset = 4 },
			},
			abilities = {
				{
					key = "Q",
					displayName = "Investida",
					kind = "movimento",
					baseDamage = 18,
					hits = 1,
					cooldown = 6,
					windup = 0.1,
					budgetFactor = 1,
					shape = { kind = "linha", width = 5, length = 28 },
				},
				{
					key = "E",
					displayName = "Broca Ascendente",
					kind = "dano",
					baseDamage = 30,
					hits = 1,
					cooldown = 5,
					windup = 0.3,
					budgetFactor = 1,
					shape = { kind = "esfera", radius = 6 },
				},
				{
					key = "R",
					displayName = "Broca Gigante",
					kind = "dano",
					baseDamage = 12,
					hits = 5,
					cooldown = 12,
					windup = 0.6,
					budgetFactor = 1,
					shape = { kind = "caixa", size = Vector3.new(8, 8, 12), offset = 6 },
				},
			},
			awakenForms = { { id = "broca_espiral_desperto" } },
			rollWeight = 1,
			active = true,
		},
		{
			id = "broca_nucleo",
			styleId = "broca",
			displayName = "Núcleo Espiral",
			description = "Luta de perto, com punhos que atravessam e um escudo giratório.",
			m1 = {
				comboDamage = { 6, 6, 6, 12 },
				strikeInterval = 0.3,
				shape = { kind = "caixa", size = Vector3.new(6, 6, 6), offset = 4 },
			},
			abilities = {
				{
					key = "Q",
					displayName = "Punho Foguete",
					kind = "dano",
					baseDamage = 28,
					hits = 1,
					cooldown = 5,
					windup = 0.2,
					budgetFactor = 1,
					shape = { kind = "linha", width = 3, length = 20 },
					projectile = { speed = 90, pierce = true, count = 1, spreadDeg = 0 },
				},
				{
					key = "E",
					displayName = "Escudo Giratório",
					kind = "dano",
					baseDamage = 4,
					hits = 6,
					cooldown = 8,
					windup = 0,
					budgetFactor = 1,
					shape = { kind = "esfera", radius = 5 },
				},
				{
					key = "R",
					displayName = "Perfuração Total",
					kind = "movimento",
					baseDamage = 14,
					hits = 4,
					cooldown = 12,
					windup = 0.4,
					budgetFactor = 1,
					shape = { kind = "linha", width = 6, length = 12 },
				},
			},
			awakenForms = { { id = "broca_nucleo_desperto" } },
			rollWeight = 1,
			active = true,
		},
	},
}

return catalog
