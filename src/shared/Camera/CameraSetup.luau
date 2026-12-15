--!strict
--[[
	Camera and menu limits of the player (story personagem-e-controles/003): zoom
	between `camMinZoom` and `camMaxZoom` (which also rules out first person), Shift
	Lock off, and no reset button in the Roblox menu (dying is the respawn queue's).
	The objects are passed in, so the rules run in the specs.
]]

export type Config = {
	camMinZoom: number,
	camMaxZoom: number,
}

export type PlayerLike = {
	CameraMinZoomDistance: number,
	CameraMaxZoomDistance: number,
	DevEnableMouseLock: boolean,
}

export type StarterGuiLike = {
	SetCore: (self: any, name: string, value: any) -> (),
}

local CameraSetup = {}

--- Applies the limits. `SetCore` of the reset button can fail while the core
--- scripts load, so it is tried a few times (`wait` between tries).
function CameraSetup.apply(
	player: PlayerLike,
	starterGui: StarterGuiLike,
	config: Config,
	wait: (seconds: number) -> ()
)
	player.CameraMinZoomDistance = config.camMinZoom
	player.CameraMaxZoomDistance = config.camMaxZoom
	player.DevEnableMouseLock = false
	for _ = 1, 10 do
		local ok = pcall(function()
			starterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			return
		end
		wait(0.5)
	end
end

return CameraSetup
