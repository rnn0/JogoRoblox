--!strict
--[[
	Controls settings (GDD personagem-e-controles, Tuning Knobs and formulas 1-3).
	The client uses them for the immediate answer on screen; the real cooldowns are
	checked on the server (rede-e-validacao). Never hardcode these in code.
]]

local Controls = {
	aimMinDist = 0.5, -- studs: closer than this the mouse direction is not reliable

	comboLength = 4, -- hits in the M1 combo
	m1Cooldown = 0.3, -- seconds between M1 hits
	comboReset = 1.0, -- seconds without a click and the combo starts again
	inputBuffer = 0.15, -- seconds before the end of an action that a key press is kept

	dodgeSpeed = 60, -- studs per second
	dodgeDuration = 0.22, -- seconds of the impulse
	dodgeIFrames = 0.4, -- invulnerability, longer than the impulse on purpose
	dodgeCooldown = 1.2,
	m1WalkFactor = 0.5, -- walking share while a M1 hit is delivered (GDD state table)

	camMinZoom = 10, -- studs
	camMaxZoom = 28,
	walkSpeed = 16,
	interactRange = 8, -- studs for the "F" prompts
	swapTime = 0.5, -- seconds to change the equipped power
}

export type ControlsConfig = typeof(Controls)

--- Checks the ranges of GDD formulas 2 and 3. Returns what is wrong, or an empty
--- list when the settings hold together. Run by a unit test.
function Controls.check(config: ControlsConfig): { string }
	local problems: { string } = {}
	local function range(name: string, value: number, low: number, high: number)
		if not (value >= low and value <= high) then
			problems[#problems + 1] = `{name} {value} is outside {low}-{high}`
		end
	end
	range("dodgeSpeed", config.dodgeSpeed, 40, 80)
	range("dodgeDuration", config.dodgeDuration, 0.15, 0.3)
	range("comboLength", config.comboLength, 3, 5)
	range("m1Cooldown", config.m1Cooldown, 0.25, 0.45)
	range("comboReset", config.comboReset, 0.8, 1.5)
	if not (config.comboReset > config.m1Cooldown) then
		problems[#problems + 1] = "comboReset must be greater than m1Cooldown"
	end
	if not (config.dodgeIFrames > config.dodgeDuration) then
		problems[#problems + 1] = "dodgeIFrames must outlast dodgeDuration"
	end
	if not (config.camMinZoom < config.camMaxZoom) then
		problems[#problems + 1] = "camMinZoom must be below camMaxZoom"
	end
	return problems
end

return table.freeze(Controls)
