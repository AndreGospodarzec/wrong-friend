--!strict
-- Feats: one place where the game's modules say "this player did that". It decides nothing.
-- Progress listens to it for rewards and achievements, and Analytics for the statistics.
--
-- Kinds: Pick, Job, Mark, Escape, Catch, RightName, Touch, Fool, Cracked, Guess
-- Some of these are secret during a round, so nothing here may be sent to a device before the Reveal.

type Listener = (kind: string, player: Player) -> ()

local listeners: { Listener } = {}

local Feats = {}

function Feats.report(kind: string, player: Player)
	for _, listener in listeners do
		task.spawn(listener, kind, player)
	end
end

function Feats.listen(listener: Listener)
	table.insert(listeners, listener)
end

return Feats
