--!strict
--[[
	The combat signals (ADR-0007 §4). Created once in `Main.server` and passed to
	whoever fires or listens. Listeners must never yield.
]]

local Signal = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Signal"))
local Types =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("Combat"))

export type CombatEvents = {
	--- A kill, with who earned credit.
	Killed: Signal.Signal<Types.KillInfo>,
	PerfectDodge: Signal.Signal<Player>,
	CounterHit: Signal.Signal<Player>,
	PlayerDied: Signal.Signal<Player>,
}

local CombatEvents = {}

--- `onError` receives errors thrown by listeners (the Output in the game).
function CombatEvents.new(onError: ((message: string) -> ())?): CombatEvents
	return {
		Killed = Signal.new(onError),
		PerfectDodge = Signal.new(onError),
		CounterHit = Signal.new(onError),
		PlayerDied = Signal.new(onError),
	}
end

return CombatEvents
