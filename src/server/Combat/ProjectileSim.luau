--!strict
--[[
	Projectiles of the player's abilities, simulated on the server (GDD habilidades-qer
	rule 5, story 004): each frame a projectile moves `speed × dt` along its direction and
	the strip it crossed is checked with the same HitQuery as every other strike. It hits
	the first enemy (or every one, if `pierce`), each at most once, stops at a wall or at
	its range, and keeps flying when its owner dies. Pure: world and clock come in as Deps.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"):WaitForChild("Combat"))
local ProjectileFan = require(Shared:WaitForChild("Input"):WaitForChild("ProjectileFan"))

--- One use of a projectile ability, already resolved from the Catálogo.
export type Spec = {
	abilityId: string,
	count: number,
	spreadDeg: number,
	speed: number,
	range: number,
	width: number,
	pierce: boolean,
	amount: number,
	reaction: "leve" | "pesado" | "nenhuma",
}

export type Deps = {
	hitQuery: {
		query: (
			self: any,
			area: { shape: any, aimDir: Vector3 },
			origin: Vector3,
			viewTime: number,
			candidates: { Types.EntityId }
		) -> { Types.EntityId },
	},
	damage: { apply: (self: any, hit: Types.DamageHit) -> Types.DamageOutcome },
	candidates: () -> { Types.EntityId },
	--- Distance from `from` to the entity, to pick the nearest one.
	distance: (id: Types.EntityId, from: Vector3) -> number,
	--- A wall of the Map group lies between the two points.
	blocked: (from: Vector3, to: Vector3) -> boolean,
	onHit: ((
		attackerId: number,
		target: Types.EntityId,
		reaction: string,
		aimDir: Vector3,
		origin: Vector3,
		at: number
	) -> ())?,
}

export type ProjectileSim = {
	--- The ability goes off at `launchAt` from where the owner stands then (`position`).
	schedule: (self: ProjectileSim, ownerId: number, launchAt: number, aimDir: Vector3, spec: Spec) -> (),
	--- A dodge before the launch cancels what was not launched yet.
	cancel: (self: ProjectileSim, ownerId: number) -> (),
	step: (self: ProjectileSim, now: number) -> (),
	flying: (self: ProjectileSim) -> number,
}

type Waiting = { owner: number, at: number, aimDir: Vector3, spec: Spec }
type Flying = {
	owner: number,
	spec: Spec,
	dir: Vector3,
	position: Vector3,
	travelled: number,
	lastAt: number,
	hit: { [number]: boolean },
}

type Internal = ProjectileSim & {
	deps: Deps,
	position: (playerId: number) -> Vector3?,
	waiting: { Waiting },
	live: { Flying },
}

local ProjectileSim = {}
ProjectileSim.__index = ProjectileSim

--- `position(ownerId)` tells where the owner is at the launch.
function ProjectileSim.new(deps: Deps, position: (ownerId: number) -> Vector3?): ProjectileSim
	return (
		setmetatable({ deps = deps, position = position, waiting = {}, live = {} }, ProjectileSim) :: any
	) :: ProjectileSim
end

function ProjectileSim.schedule(self: Internal, ownerId: number, launchAt: number, aimDir: Vector3, spec: Spec)
	table.insert(self.waiting, { owner = ownerId, at = launchAt, aimDir = aimDir, spec = spec })
end

function ProjectileSim.cancel(self: Internal, ownerId: number)
	for index = #self.waiting, 1, -1 do
		if self.waiting[index].owner == ownerId then
			table.remove(self.waiting, index)
		end
	end
end

function ProjectileSim.flying(self: Internal): number
	return #self.live
end

local function launch(self: Internal, entry: Waiting)
	local origin = self.position(entry.owner)
	if origin == nil then
		return
	end
	for _, dir in ProjectileFan.directions(entry.aimDir, entry.spec.count, entry.spec.spreadDeg) do
		table.insert(self.live, {
			owner = entry.owner,
			spec = entry.spec,
			dir = dir,
			position = origin,
			travelled = 0,
			lastAt = entry.at,
			hit = {},
		})
	end
end

-- Moves one projectile to `now`; false when it is over.
local function advance(self: Internal, p: Flying, now: number): boolean
	local deps = self.deps
	local spec = p.spec
	local distance = math.min(spec.speed * math.max(now - p.lastAt, 0), spec.range - p.travelled)
	p.lastAt = now
	if distance <= 0 then
		return p.travelled < spec.range
	end
	local from = p.position
	local to = from + p.dir * distance
	if deps.blocked(from, to) then
		return false
	end
	local targets = deps.hitQuery:query(
		{ shape = { kind = "linha", width = spec.width, length = distance }, aimDir = p.dir },
		from,
		now,
		deps.candidates()
	)
	local fresh: { Types.EntityId } = {}
	for _, id in targets do
		if not p.hit[id] then
			table.insert(fresh, id)
		end
	end
	if not spec.pierce and #fresh > 1 then
		table.sort(fresh, function(a, b)
			return deps.distance(a, from) < deps.distance(b, from)
		end)
	end
	for _, id in fresh do
		p.hit[id] = true
		local outcome = deps.damage:apply({
			attacker = p.owner,
			target = id,
			abilityId = spec.abilityId,
			baseAmount = spec.amount,
			reaction = spec.reaction,
			hitTime = now,
			fromPlayer = true,
		})
		if outcome.blocked == nil and deps.onHit ~= nil then
			deps.onHit(p.owner, id, spec.reaction, p.dir, from, now)
		end
		if not spec.pierce then
			return false
		end
	end
	p.position = to
	p.travelled += distance
	return p.travelled < spec.range
end

function ProjectileSim.step(self: Internal, now: number)
	for index = #self.waiting, 1, -1 do
		local entry = self.waiting[index]
		if entry.at <= now then
			table.remove(self.waiting, index)
			launch(self, entry)
		end
	end
	for index = #self.live, 1, -1 do
		if not advance(self, self.live[index], now) then
			table.remove(self.live, index)
		end
	end
end

return ProjectileSim
