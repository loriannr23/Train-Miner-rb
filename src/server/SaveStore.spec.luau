local SaveStore = require(script.Parent.SaveStore)

return function()
	local record
	local failures = 0
	local clock = 100
	local store = {}
	function store:UpdateAsync(_, transform)
		if failures > 0 then
			failures -= 1
			error("simulated outage")
		end
		local updated = transform(record)
		if updated then
			record = updated
		end
		return updated
	end
	local saves = SaveStore.new(store, function() return clock end, function() end)

	record = { version = 1, data = { balance = 75 } }
	local migrated = saves:acquire("42", "first")
	assert(migrated.version == 2 and migrated.data.balance == 75 and migrated.session.token == "first")
	assert(not saves:acquire("42", "other"))
	failures = 2
	assert(saves:save("42", "first", { balance = 125 }, false).data.balance == 125)
	failures = 3
	local result, reason = saves:save("42", "first", { balance = 0 }, false)
	assert(not result and reason == "unavailable" and record.data.balance == 125)
	clock += SaveStore.leaseSeconds
	assert(saves:acquire("42", "other").data.balance == 125)
	assert(not saves:save("42", "first", { balance = 0 }, true))
	assert(saves:save("42", "other", { balance = 150 }, true))
	assert(saves:acquire("42", "third").data.balance == 150)
end
