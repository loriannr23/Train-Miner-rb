local SaveStore = {}
SaveStore.__index = SaveStore
SaveStore.leaseSeconds = 180

function SaveStore.new(store, clock, sleep)
	return setmetatable({ store = store, clock = clock, sleep = sleep }, SaveStore)
end

function SaveStore:update(key, transform)
	for attempt = 1, 3 do
		local ok, value = pcall(self.store.UpdateAsync, self.store, key, transform)
		if ok then
			return value
		end
		if attempt < 3 then
			self.sleep(2 ^ (attempt - 1))
		end
	end
	return nil, "unavailable"
end

function SaveStore:acquire(key, token)
	local value, reason = self:update(key, function(record)
		local now = self.clock()
		if record then
			if type(record) ~= "table" or (record.version ~= 1 and record.version ~= 2) then
				return nil
			end
			if record.session and record.session.token ~= token and record.session.expires > now then
				return nil
			end
		end
		return {
			version = 2,
			data = if record then record.data else nil,
			session = { token = token, expires = now + SaveStore.leaseSeconds },
		}
	end)
	if not value then
		return nil, reason or "locked or invalid"
	end
	return value
end

function SaveStore:save(key, token, data, release)
	local value, reason = self:update(key, function(record)
		local now = self.clock()
		local session = record and record.session
		if not session or session.token ~= token or session.expires <= now then
			return nil
		end
		return {
			version = 2,
			data = data,
			session = if release then nil else { token = token, expires = now + SaveStore.leaseSeconds },
		}
	end)
	return value, reason or (if value then nil else "session lost")
end

return SaveStore
