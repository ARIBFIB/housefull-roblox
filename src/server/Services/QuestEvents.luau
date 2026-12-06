--!nonstrict
-- QuestEvents: services call QuestEvents.Fire(player, kind, amount) when a player does something.
-- QuestService listens. Services do not need to know about each other.

local bindable = Instance.new("BindableEvent")

local QuestEvents = {}

QuestEvents.Event = bindable.Event

function QuestEvents.Fire(player: Player, kind: string, amount: number?)
	bindable:Fire(player, kind, amount or 1)
end

return QuestEvents