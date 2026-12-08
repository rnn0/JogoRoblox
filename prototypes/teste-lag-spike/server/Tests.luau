--!strict
-- PROTOTYPE - NOT FOR PRODUCTION
-- Question: Does ADR-0001 (bounded rewind + defender grace) make hits and dodges match the screen up to ~250 ms ping?
-- Date: 2026-12-08
-- Unit tests for the pure modules. Run at server start; results go to Output.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LagComp = require(script.Parent.LagComp)
local PositionHistory = require(script.Parent.PositionHistory)
local RttEstimator = require(script.Parent.RttEstimator)
local HitShapes = require(ReplicatedStorage:WaitForChild("LagTestShared"):WaitForChild("HitShapes"))

-- Fixed fixture, independent of the live Config the game uses.
local function fixture(): LagComp.Config
	return {
		maxRewind = 0.25,
		rewindMargin = 0.05,
		rttCapMargin = 0.10,
		maxDefenderGrace = 0.25,
		defenderGraceMargin = 0.03,
		interpAllowance = 0.10,
		lateDodgeGrace = 0.03,
		formatPastLimit = 2,
		formatFutureLimit = 0.5,
		dodgeIFrames = 0.4,
		perfectWindow = 0.15,
	}
end

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local Tests = {}

function Tests.run(): (number, number, { string })
	local passed, failed = 0, 0
	local lines = {}

	local function check(name: string, ok: boolean)
		if ok then
			passed += 1
		else
			failed += 1
			table.insert(lines, "[TesteLag] FALHOU: " .. name)
		end
	end

	local cfg = fixture()

	-- acceptedTime
	do
		local t, ok = LagComp.acceptedTime(9.5, 10, 1.0, cfg)
		check("acceptedTime corta em 0,25 s com ping alto", ok and near(t, 9.75))
		t, ok = LagComp.acceptedTime(9.8, 10, 0.04, cfg)
		check("acceptedTime com ping 40 ms volta só 0,07 s", ok and near(t, 9.93))
		t, ok = LagComp.acceptedTime(9.95, 10, 0.2, cfg)
		check("acceptedTime aceita hora dentro do limite", ok and near(t, 9.95))
		t, ok = LagComp.acceptedTime(10.2, 10, 0.2, cfg)
		check("acceptedTime nunca no futuro", ok and near(t, 10))
		t, ok = LagComp.acceptedTime(5, 10, 0.2, cfg)
		check("acceptedTime 5 s no passado é formato inválido", not ok and near(t, 10))
		t, ok = LagComp.acceptedTime(0 / 0, 10, 0.2, cfg)
		check("acceptedTime NaN é formato inválido", not ok and near(t, 10))
	end

	-- viewTime
	do
		local v = LagComp.viewTime(10, 10, 0.1, cfg)
		check("viewTime com 100 ms = 10 - 0,05 - 0,10", near(v, 9.85))
		v = LagComp.viewTime(10, 10, 1.0, cfg)
		check("viewTime nunca volta mais que 0,25 s", near(v, 9.75))
		v = LagComp.viewTime(10.5, 10, 0.1, cfg)
		check("viewTime nunca depois da chegada", near(v, 10))
	end

	-- defenderGrace
	do
		check("defenderGrace com 100 ms = 0,08", near(LagComp.defenderGrace(0.1, cfg), 0.08))
		check("defenderGrace nunca passa de 0,25", near(LagComp.defenderGrace(2, cfg), 0.25))
		check("defenderGrace com ping 0 = margem", near(LagComp.defenderGrace(0, cfg), 0.03))
	end

	-- dodgeCovers (casos do GDD de Combate)
	do
		local safe, perfect = LagComp.dodgeCovers(9.90, 10, cfg)
		check("esquiva 0,10 s antes: salva e perfeita", safe and perfect)
		safe, perfect = LagComp.dodgeCovers(9.70, 10, cfg)
		check("esquiva 0,30 s antes: salva, não perfeita", safe and not perfect)
		safe = LagComp.dodgeCovers(9.55, 10, cfg)
		check("esquiva 0,45 s antes: i-frames acabaram", not safe)
		safe = LagComp.dodgeCovers(10.02, 10, cfg)
		check("esquiva 0,02 s depois: dentro da folga", safe)
		safe = LagComp.dodgeCovers(10.05, 10, cfg)
		check("esquiva 0,05 s depois: tarde demais", not safe)
	end

	-- capRtt
	do
		check("capRtt no Studio usa o eco", near(LagComp.capRtt(0.4, nil, cfg), 0.4))
		check("capRtt publicado limita pelo ping da engine", near(LagComp.capRtt(0.9, 0.08, cfg), 0.18))
		check("capRtt mantém eco menor", near(LagComp.capRtt(0.1, 0.08, cfg), 0.1))
	end

	-- PositionHistory
	do
		local h = PositionHistory.new(4)
		check("histórico vazio devolve nil", h:sampleAt(1) == nil)
		for i = 0, 5 do
			h:record(i * 0.05, CFrame.new(i * 10, 0, 0), Vector3.new(4, 4, 4))
		end
		-- capacity 4 keeps samples 2..5 (t = 0.10 .. 0.25)
		local cf = h:sampleAt(0.125)
		check("interpola entre amostras", cf ~= nil and math.abs(cf.Position.X - 25) < 1e-4)
		cf = h:sampleAt(0)
		check("antes do buffer usa a mais antiga", cf ~= nil and math.abs(cf.Position.X - 20) < 1e-4)
		cf = h:sampleAt(9)
		check("depois do buffer usa a mais nova", cf ~= nil and math.abs(cf.Position.X - 50) < 1e-4)
	end

	-- RttEstimator
	do
		local r = RttEstimator.new(0.2)
		check("rtt começa em 0", r:get() == 0)
		r:addSample(0.1)
		check("primeira amostra vira o valor", near(r:get(), 0.1))
		r:addSample(0.2)
		check("média móvel 0,2", near(r:get(), 0.12))
		r:addSample(0 / 0)
		check("ignora NaN", near(r:get(), 0.12))
	end

	-- HitShapes
	do
		local box = Vector3.new(4, 4, 4)
		check("caixas encostando acertam", HitShapes.boxOverlapsBox(CFrame.new(0, 0, 0), box, CFrame.new(3.9, 0, 0), box, 0))
		check("caixas separadas erram", not HitShapes.boxOverlapsBox(CFrame.new(0, 0, 0), box, CFrame.new(5, 0, 0), box, 0))
		check("tolerância de 1 stud alcança", HitShapes.boxOverlapsBox(CFrame.new(0, 0, 0), box, CFrame.new(5, 0, 0), box, 1))
		local rotated = CFrame.new(5.2, 0, 0) * CFrame.Angles(0, math.rad(45), 0)
		check("caixa girada 45° perto da quina erra", not HitShapes.boxOverlapsBox(CFrame.new(0, 0, 0), box, rotated, box, 0))
		check("esfera toca caixa", HitShapes.sphereOverlapsBox(Vector3.new(4, 0, 0), 2.1, CFrame.new(0, 0, 0), box, 0))
		check("esfera longe da caixa", not HitShapes.sphereOverlapsBox(Vector3.new(5, 0, 0), 2.9, CFrame.new(0, 0, 0), box, 0))
		check("ponto no círculo do aviso", HitShapes.pointInFlatCircle(Vector3.new(7, 30, 0), Vector3.zero, 8))
		check("ponto fora do círculo do aviso", not HitShapes.pointInFlatCircle(Vector3.new(6, 0, 6), Vector3.zero, 8))
		local cf, size = HitShapes.m1Box(Vector3.zero, Vector3.new(0, 0, -1), 7, 5, 5)
		check("caixa do M1 fica na frente", math.abs(cf.Position.Z + 3.5) < 1e-4 and size.Z == 7)
	end

	return passed, failed, lines
end

return Tests
