--!strict
-- A small callback list. A listener that errors or yields never holds up the fight.
export type Listeners<T> = { [(T) -> ()]: boolean }

local Listeners = {}

function Listeners.add<T>(listeners: Listeners<T>, callback: (T) -> ()): () -> ()
	listeners[callback] = true

	return function()
		listeners[callback] = nil
	end
end

function Listeners.notify<T>(listeners: Listeners<T>, payload: T)
	for callback in table.clone(listeners) do
		local thread = coroutine.create(callback)
		local succeeded, message = coroutine.resume(thread, payload)

		if not succeeded then
			warn(`[Verdict] A listener failed: {message}\n{debug.traceback(thread)}`)
		end
	end
end

return Listeners
