--!strict
-- Runs every case outside Studio with: lune run tests/run
local process = require("@lune/process")

local suites = {
	Hits = require("./Hits"),
	Guard = require("./Guard"),
	Effects = require("./Effects"),
	Body = require("./Body"),
	Fairness = require("./Fairness"),
	Setup = require("./Setup"),
}

local passed, failed = 0, 0

for suiteName, cases in suites :: { [string]: { [string]: () -> () } } do
	for caseName, runCase in cases do
		local succeeded, message = pcall(runCase)

		if succeeded then
			passed += 1
		else
			failed += 1
			print(`FAIL  {suiteName}: {caseName}\n      {message}`)
		end
	end
end

print(`{passed} passed, {failed} failed`)
process.exit(if failed == 0 then 0 else 1)
