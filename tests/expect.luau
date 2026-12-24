--!strict
-- Fails the current case when two values differ. Numbers may be off by a rounding error.
return function(actual: any, expected: any, label: string?)
	if type(actual) == "number" and type(expected) == "number" and math.abs(actual - expected) < 1e-6 then
		return
	end

	if actual ~= expected then
		error(`{label or "Value"}: expected {expected}, got {actual}`, 2)
	end
end
