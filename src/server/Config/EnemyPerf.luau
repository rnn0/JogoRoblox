--!strict
--[[
	Enemy performance settings (ADR-0005 §3, `EnemyPerfConfig`). Server only.
	Never hardcode these in code.
]]

return table.freeze({
	maxAwakeEnemies = 60, -- awake at once (the boss comes on top)
	economyAwakeEnemies = 45, -- while the PerfMonitor's economy mode is on
	thinkInterval = 0.2, -- seconds between the decisions of one enemy
	economyThinkInterval = 0.4,
	thinkSlots = 12, -- the enemies are split into this many turns
	maxTurnsPerFrame = 2, -- turns run in one frame when the server is late
})
