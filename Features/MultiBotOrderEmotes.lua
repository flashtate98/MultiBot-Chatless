-- FlashWOW: your character plays an emote when you give the bots an order (Follow, Stay, Attack, Flee, ...),
-- so ordering them around looks like commanding them. Toggled in the options ("Play an emote when giving orders").
--
-- It wraps MultiBot.ActionToGroup, ActionToTarget and ActionToTargetOrGroup: when one of them sends an order that
-- has an emote below and the order went out, DoEmote plays it. The emote isn't aimed at anyone ("none"), so it
-- reads "You motion for everyone to follow" rather than at your current target.

MultiBot = MultiBot or {}

-- Order (lower case, any "@tank " style audience removed) -> emote token (DoEmote). Edit freely; an order not
-- listed plays nothing.
MultiBot.ORDER_EMOTES = {
	["follow"] = "FOLLOW",
	["stay"] = "WAIT",
	["do attack my target"] = "ATTACKMYTARGET",
	["flee"] = "FLEE",
	["grind"] = "CHARGE",
	["summon"] = "BECKON",
}

-- One emote per this many seconds at most, so an order that passes through two of the wrapped functions (or a
-- button clicked twice) doesn't play it twice.
local MIN_GAP = 1.0
local lastEmoteAt = -MIN_GAP

function MultiBot.GetOrderEmotesEnabled()
	local mainBar = MultiBot.Store and MultiBot.Store.GetMainBarStore and MultiBot.Store.GetMainBarStore()
	local value = mainBar and mainBar.orderEmotes
	if type(value) == "boolean" then
		return value
	end
	return true
end

function MultiBot.SetOrderEmotesEnabled(value)
	local mainBar = MultiBot.Store and MultiBot.Store.EnsureMainBarStore and MultiBot.Store.EnsureMainBarStore()
	if not mainBar then
		return true
	end
	mainBar.orderEmotes = value and true or false
	return mainBar.orderEmotes
end

local function emoteFor(action)
	if type(action) ~= "string" then
		return nil
	end
	local order = string.lower(action)
	order = string.gsub(order, "^@%a+%s+", "")
	return MultiBot.ORDER_EMOTES[order]
end

function MultiBot.PlayOrderEmote(action)
	if not MultiBot.GetOrderEmotesEnabled() then
		return
	end
	local token = emoteFor(action)
	if not token or UnitIsDeadOrGhost("player") then
		return
	end
	local now = GetTime()
	if now - lastEmoteAt < MIN_GAP then
		return
	end
	lastEmoteAt = now
	DoEmote(token, "none")
end

local function wrap(name)
	local original = MultiBot[name]
	if type(original) ~= "function" then
		return
	end
	MultiBot[name] = function(action, ...)
		local sent, how, token = original(action, ...)
		if sent then
			MultiBot.PlayOrderEmote(action)
		end
		return sent, how, token
	end
end

wrap("ActionToGroup")
wrap("ActionToTarget")
wrap("ActionToTargetOrGroup")
