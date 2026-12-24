--!strict
-- Keeps cooldowns outside the fighter, so leaving combat and coming back never clears them.
export type Cooldowns = {
	attackReadyAt: { [string]: number },
	dodgeReadyAt: number,
	fighterCount: number,
}

export type CooldownBook = { [any]: Cooldowns }

local CooldownBook = {}

local function isFinished(cooldowns: Cooldowns, now: number): boolean
	if now < cooldowns.dodgeReadyAt then
		return false
	end

	for _, readyAt in cooldowns.attackReadyAt do
		if now < readyAt then
			return false
		end
	end

	return true
end

-- Forgets owners who left and have nothing to wait for.
local function forgetFinished(book: CooldownBook, now: number)
	for owner, cooldowns in table.clone(book) do
		if cooldowns.fighterCount == 0 and isFinished(cooldowns, now) then
			book[owner] = nil
		end
	end
end

function CooldownBook.open(book: CooldownBook, owner: any, now: number): Cooldowns
	forgetFinished(book, now)

	local cooldowns = book[owner] or { attackReadyAt = {}, dodgeReadyAt = 0, fighterCount = 0 }
	cooldowns.fighterCount += 1
	book[owner] = cooldowns

	return cooldowns
end

function CooldownBook.close(book: CooldownBook, owner: any, now: number)
	local cooldowns = book[owner]

	if cooldowns then
		cooldowns.fighterCount -= 1
	end

	forgetFinished(book, now)
end

return CooldownBook
