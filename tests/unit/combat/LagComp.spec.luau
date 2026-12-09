--!strict
-- LagComp time rules (story combate/001, ADR-0001 §1-3). Times and pings are numbers
-- passed in; the config is the game's LagCompConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(ServerStorage:WaitForChild("Tests"):WaitForChild("TestKit"))
local LagComp = require(ServerScriptService:WaitForChild("Server"):WaitForChild("Combat"):WaitForChild("LagComp"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LagComp"))

local RECEIVE = 1000 -- any server time; only differences matter
local EPS = 1e-9

return function(t: TestKit.Kit)
	t.describe("LagComp.acceptedTime", function()
		t.it("rtt 0,08 e pressTime 0,20 s antes: aceita receiveTime − 0,09", function()
			local accepted, formatOk = LagComp.acceptedTime(RECEIVE - 0.20, RECEIVE, 0.08, Config)
			t.expect(formatOk):toBe(true)
			t.expect(accepted):toBeNear(RECEIVE - 0.09, EPS)
		end)

		t.it("pressTime dentro do que o ping explica fica como veio", function()
			local accepted = LagComp.acceptedTime(RECEIVE - 0.05, RECEIVE, 0.08, Config)
			t.expect(accepted):toBeNear(RECEIVE - 0.05, EPS)
		end)

		t.it("pressTime 3 s no passado: devolve receiveTime e formatoOk = false", function()
			local accepted, formatOk = LagComp.acceptedTime(RECEIVE - 3, RECEIVE, 0.08, Config)
			t.expect(accepted):toBe(RECEIVE)
			t.expect(formatOk):toBe(false)
		end)

		t.it("pressTime no futuro: até 0,5 s vira receiveTime; além disso é formato inválido", function()
			local near, okNear = LagComp.acceptedTime(RECEIVE + 0.3, RECEIVE, 0.08, Config)
			local far, okFar = LagComp.acceptedTime(RECEIVE + 0.6, RECEIVE, 0.08, Config)
			t.expect(near):toBe(RECEIVE)
			t.expect(okNear):toBe(true)
			t.expect(far):toBe(RECEIVE)
			t.expect(okFar):toBe(false)
		end)

		t.it("pressTime NaN ou infinito é formato inválido", function()
			local _, okNan = LagComp.acceptedTime(0 / 0, RECEIVE, 0.08, Config)
			local _, okInf = LagComp.acceptedTime(math.huge, RECEIVE, 0.08, Config)
			t.expect(okNan):toBe(false)
			t.expect(okInf):toBe(false)
		end)

		t.it("rtt 0: só a margem de 0,05 s", function()
			local accepted = LagComp.acceptedTime(RECEIVE - 0.20, RECEIVE, 0, Config)
			t.expect(accepted):toBeNear(RECEIVE - Config.rewindMargin, EPS)
		end)
	end)

	t.describe("LagComp limites", function()
		t.it("rtt 1,0: playerRewind, viewRewind e defenderGrace não passam de 0,25", function()
			t.expect(LagComp.playerRewind(1.0, Config) <= 0.25):toBe(true)
			t.expect(LagComp.viewRewind(1.0, Config) <= 0.25):toBe(true)
			t.expect(LagComp.defenderGrace(1.0, Config) <= 0.25):toBe(true)
			local accepted = LagComp.acceptedTime(RECEIVE - 1.0, RECEIVE, 1.0, Config)
			t.expect(accepted >= RECEIVE - 0.25 - EPS):toBe(true)
		end)

		t.it("viewTime fica entre receiveTime − viewRewind e receiveTime", function()
			local seen = LagComp.viewTime(RECEIVE - 0.05, RECEIVE, 0.08, Config)
			t.expect(seen >= RECEIVE - LagComp.viewRewind(0.08, Config) - EPS):toBe(true)
			t.expect(seen <= RECEIVE):toBe(true)
		end)
	end)

	t.describe("LagComp.dodgeCovers", function()
		t.it("golpe 0,1 s depois da esquiva: invencível e perfeita", function()
			local covered, perfect = LagComp.dodgeCovers(10, 10.1, Config)
			t.expect(covered):toBe(true)
			t.expect(perfect):toBe(true)
		end)

		t.it("golpe 0,3 s depois: invencível, não perfeita; 0,4 s depois: acertado", function()
			local covered, perfect = LagComp.dodgeCovers(10, 10.3, Config)
			t.expect(covered):toBe(true)
			t.expect(perfect):toBe(false)
			t.expect((LagComp.dodgeCovers(10, 10 + Config.dodgeIFrames, Config))):toBe(false)
		end)

		t.it("esquiva até 0,03 s depois do golpe ainda vale; 0,05 s depois não", function()
			t.expect((LagComp.dodgeCovers(10.02, 10, Config))):toBe(true)
			t.expect((LagComp.dodgeCovers(10.05, 10, Config))):toBe(false)
		end)
	end)

	t.describe("LagComp.capRtt", function()
		t.it("eco de 0,6 s com GetNetworkPing 0,05: usa no máximo 0,15", function()
			t.expect(LagComp.capRtt(0.6, 0.05, Config) <= 0.15 + EPS):toBe(true)
		end)

		t.it("no Studio (ping 0 ou nil) não limita", function()
			t.expect(LagComp.capRtt(0.6, 0, Config)):toBe(0.6)
			t.expect(LagComp.capRtt(0.6, nil, Config)):toBe(0.6)
		end)
	end)
end
