--!strict
--[[
	One enemy in the world (story inimigos-e-ia/007): the glue between the brain
	(EnemyBrain), the warning (Telegraph), the attack tokens and a `Body` (the real
	Humanoid model, or a fake in the specs). It is the `Handle` the EnemyScheduler
	wakes, puts to sleep and asks to think.

	The brain only decides; this module does it. An attack starts the warning; the
	DefenderQueue (story combate/008) decides the hits when the warning ends. The
	enemy counts the strike as done `strikeFinishMargin` after that end, so the
	queue has already processed it (it runs every frame, before the scheduler).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyTypes = require(Shared:WaitForChild("Config"):WaitForChild("EnemyTypes"))
local HitShapes = require(Shared:WaitForChild("HitShapes"))
local CatalogTypes = require(Shared:WaitForChild("Catalog"):WaitForChild("CatalogTypes"))
local EnemyBrain = require(script.Parent:WaitForChild("EnemyBrain"))
local Telegraph = require(script.Parent.Parent:WaitForChild("Combat"):WaitForChild("Telegraph"))

export type Body = {
	position: (self: Body) -> Vector3,
	--- Position and size for the position history (rewind of hits).
	cframe: (self: Body) -> CFrame,
	size: (self: Body) -> Vector3,
	moveTo: (self: Body, target: Vector3) -> (),
	--- Stand still.
	stop: (self: Body) -> (),
	--- Turn toward a horizontal direction.
	face: (self: Body, direction: Vector3) -> (),
	--- Awake: the server simulates it. Asleep: frozen in place.
	setAwake: (self: Body, awake: boolean) -> (),
	--- Walking speed as a share of normal (0 = stopped, time control).
	setSpeedFactor: ((self: Body, factor: number) -> ())?,
	--- Shoves the body: `horizontal` studs/s along `direction` (flat) and `up` studs/s.
	push: (self: Body, direction: Vector3, horizontal: number, up: number) -> (),
}

--- What the enemy sees this turn, built by the world.
export type Perception = {
	players: { EnemyBrain.PlayerInfo },
	--- A neighbor of the same camp is already fighting.
	campAlerted: boolean,
	stunned: boolean,
}

--- The strike being (or just) delivered: what the DefenderQueue needs to judge it.
export type Strike = {
	shape: CatalogTypes.Shape,
	origin: Vector3,
	aimDir: Vector3,
	damage: number,
	reaction: EnemyTypes.Reaction,
}

export type Config = {
	strikeFinishMargin: number,
	--- A light hit cancels the warning only while its progress is under this (0-1).
	lightCancelBelow: number,
	pushLight: number,
	pushHeavyForward: number,
	pushHeavyUp: number,
}

export type Deps = {
	id: number,
	slotKey: string,
	campId: string,
	campPoint: Vector3,
	enemyType: EnemyTypes.EnemyType,
	brain: {
		think: (self: any, snapshot: EnemyBrain.Snapshot, now: number) -> { EnemyBrain.Action },
		strikeFinished: (self: any, now: number) -> (),
		interrupt: (self: any, now: number) -> (),
		reset: (self: any) -> (),
		mode: (self: any) -> EnemyBrain.Mode,
	},
	body: Body,
	telegraph: Telegraph.Telegraph,
	config: Config,
	lineHeight: number,
	perceive: (id: number, position: Vector3, now: number) -> Perception,
	--- The enemy started going back to camp (the world makes it invincible).
	onReturnStart: ((id: number) -> ())?,
	--- The enemy reached the camp again (the world heals it fully).
	onArrive: ((id: number) -> ())?,
}

export type EnemyHandle = {
	isBoss: boolean,
	id: number,
	slotKey: string,
	campId: string,
	enemyType: EnemyTypes.EnemyType,
	position: (self: EnemyHandle) -> Vector3,
	--- Where the enemy is and how big, for the position history.
	bodyCFrame: (self: EnemyHandle) -> (CFrame, Vector3),
	wake: (self: EnemyHandle) -> (),
	sleep: (self: EnemyHandle) -> (),
	think: (self: EnemyHandle, now: number) -> (),
	--- The enemy was stunned or hit hard: the warning in progress is cancelled.
	interrupt: (self: EnemyHandle, now: number) -> (),
	--- A player's hit landed: stun is applied elsewhere; this cancels the warning (a light
	--- hit only while it is under `lightCancelBelow`, a heavy one always) and shoves the body.
	onHit: (self: EnemyHandle, reaction: string, hitTime: number, aimDir: Vector3) -> (),
	--- The last strike started (kept until the next one, the defenders still judge it).
	strike: (self: EnemyHandle) -> Strike?,
	--- Brain mode, for the camp's alert and the specs.
	mode: (self: EnemyHandle) -> EnemyBrain.Mode,
	--- Time control: 0 stops the enemy and pauses its warning, 0.6 is a 40% slow, 1 normal.
	setTimeScale: (self: EnemyHandle, factor: number, now: number) -> (),
	--- Dead or removed: ends any warning and clears the brain.
	cleanup: (self: EnemyHandle) -> (),
}

type Internal = EnemyHandle & {
	deps: Deps,
	winding: boolean,
	--- A light hit past the cancel point landed during this warning: the strike goes out.
	keepStrike: boolean,
	lastStrike: Strike?,
	timeScale: number,
}

local EnemyHandle = {}
EnemyHandle.__index = EnemyHandle

--- Where the warning of a shape is drawn and how big it is.
function EnemyHandle.areaFor(
	shape: CatalogTypes.Shape,
	origin: Vector3,
	aimDir: Vector3,
	lineHeight: number
): (CFrame, Vector3)
	if shape.kind == "caixa" then
		return HitShapes.forwardBox(origin, aimDir, shape.offset, shape.size)
	elseif shape.kind == "esfera" then
		local diameter = shape.radius * 2
		return CFrame.new(origin), Vector3.new(diameter, diameter, diameter)
	else
		return HitShapes.forwardBox(
			origin,
			aimDir,
			shape.length / 2,
			Vector3.new(shape.width, lineHeight, shape.length)
		)
	end
end

--- Creates the enemy. It starts asleep (the scheduler wakes it).
function EnemyHandle.new(deps: Deps): EnemyHandle
	local self = {
		isBoss = false,
		id = deps.id,
		slotKey = deps.slotKey,
		campId = deps.campId,
		enemyType = deps.enemyType,
		deps = deps,
		winding = false,
		keepStrike = false,
		lastStrike = nil,
		timeScale = 1,
	}
	return setmetatable(self, EnemyHandle) :: any
end

function EnemyHandle.position(self: Internal): Vector3
	return self.deps.body:position()
end

function EnemyHandle.bodyCFrame(self: Internal): (CFrame, Vector3)
	return self.deps.body:cframe(), self.deps.body:size()
end

function EnemyHandle.wake(self: Internal)
	self.deps.body:setAwake(true)
end

function EnemyHandle.sleep(self: Internal)
	self.deps.body:setAwake(false)
end

function EnemyHandle.strike(self: Internal): Strike?
	return self.lastStrike
end

function EnemyHandle.mode(self: Internal): EnemyBrain.Mode
	return self.deps.brain:mode()
end

function EnemyHandle.interrupt(self: Internal, now: number)
	self.keepStrike = false
	if self.winding then
		self.winding = false
		self.deps.telegraph:stop(self.deps.id)
	end
	self.deps.brain:interrupt(now)
end

--- A player's hit landed (see the type). Stun comes from Damage.apply.
function EnemyHandle.onHit(self: Internal, reaction: string, hitTime: number, aimDir: Vector3)
	local deps = self.deps
	if reaction == "nenhuma" then
		return
	end
	if self.winding then
		local state = deps.telegraph:get(deps.id)
		local heavy = reaction == "pesado"
		if heavy or state == nil or Telegraph.progressAt(state, hitTime) < deps.config.lightCancelBelow then
			EnemyHandle.interrupt(self, hitTime)
		else
			self.keepStrike = true
		end
	end
	local flat = Vector3.new(aimDir.X, 0, aimDir.Z)
	if flat.Magnitude > 1e-4 then
		flat = flat.Unit
		if reaction == "pesado" then
			deps.body:push(flat, deps.config.pushHeavyForward, deps.config.pushHeavyUp)
		else
			deps.body:push(flat, deps.config.pushLight, 0)
		end
	end
end

local function startAttack(self: Internal, direction: Vector3, now: number)
	local deps = self.deps
	local attack = deps.enemyType.attack
	local origin = deps.body:position()
	local cframe, size = EnemyHandle.areaFor(attack.shape, origin, direction, deps.lineHeight)
	deps.body:stop()
	deps.body:face(direction)
	self.lastStrike = {
		shape = attack.shape,
		origin = origin,
		aimDir = direction,
		damage = attack.damage,
		reaction = attack.reaction,
	}
	self.winding = true
	self.keepStrike = false
	deps.telegraph:start(deps.id, {
		shape = attack.shape.kind,
		cframe = cframe,
		size = size,
		duration = attack.windup,
	}, now)
	if self.timeScale < 1 then
		deps.telegraph:setRate(deps.id, self.timeScale, now)
	end
end

-- The warning of this enemy has ended long enough ago: the strike is done.
local function checkStrikeDone(self: Internal, now: number)
	local state = self.deps.telegraph:get(self.deps.id)
	if state == nil then
		-- Stopped from outside (death, a Freeze that cancelled it): not a finished strike.
		self.winding = false
		self.deps.brain:interrupt(now)
		return
	end
	if state.rate <= 0 then
		return -- paused (frozen): the warning waits
	end
	local endsAt = state.at + (1 - state.progress) / state.rate
	if now >= endsAt + self.deps.config.strikeFinishMargin then
		self.winding = false
		self.deps.telegraph:stop(self.deps.id)
		self.deps.brain:strikeFinished(now)
	end
end

function EnemyHandle.setTimeScale(self: Internal, factor: number, now: number)
	local deps = self.deps
	self.timeScale = factor
	local setSpeed = deps.body.setSpeedFactor
	if setSpeed ~= nil then
		setSpeed(deps.body, factor)
	end
	if factor <= 0 then
		deps.body:stop()
	end
	deps.telegraph:setRate(deps.id, factor, now)
end

function EnemyHandle.think(self: Internal, now: number)
	local deps = self.deps
	if self.timeScale <= 0 then
		return -- time is stopped for this enemy: no walking, no new warning, the old one waits
	end
	local position = deps.body:position()
	local perception = deps.perceive(deps.id, position, now)

	if perception.stunned then
		-- A warning that survived the hit (light hit past the cancel point) still goes out.
		if self.winding and self.keepStrike then
			checkStrikeDone(self, now)
		else
			EnemyHandle.interrupt(self, now)
		end
		return
	end

	if self.winding then
		checkStrikeDone(self, now)
	end

	local actions = deps.brain:think({
		position = position,
		camp = deps.campPoint,
		players = perception.players,
		campAlerted = perception.campAlerted,
		stunned = false,
	}, now)

	for _, action in actions do
		if action.kind == "moveTo" then
			deps.body:moveTo(action.position)
		elseif action.kind == "hold" then
			deps.body:stop()
			if action.facing ~= nil and action.facing.Magnitude > 1e-6 then
				deps.body:face(action.facing)
			end
		elseif action.kind == "startAttack" then
			startAttack(self, action.direction, now)
		elseif action.kind == "returnToCamp" then
			if deps.onReturnStart ~= nil then
				deps.onReturnStart(deps.id)
			end
		elseif action.kind == "arrive" then
			deps.body:stop()
			if deps.onArrive ~= nil then
				deps.onArrive(deps.id)
			end
		end
		-- "alert" needs nothing here: the camp reads the mode of each member.
	end
end

function EnemyHandle.cleanup(self: Internal)
	if self.winding then
		self.winding = false
	end
	self.deps.telegraph:stop(self.deps.id)
	self.deps.brain:reset()
end

return EnemyHandle
