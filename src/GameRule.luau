--!strict
local GameRule = {}

-- Asks a function written by the game, and uses the fallback when it breaks.
-- Waiting counts as breaking: in the meantime the same swing could land again.
function GameRule.ask(name: string, fallback: any, rule: (...any) -> any, ...: any): any
	local thread = coroutine.create(rule)
	local succeeded, result = coroutine.resume(thread, ...)

	if not succeeded then
		warn(`[Verdict] {name} failed: {result}`)
		return fallback
	end

	if coroutine.status(thread) ~= "dead" then
		warn(`[Verdict] {name} must answer right away, without waiting`)
		return fallback
	end

	return result
end

return GameRule
