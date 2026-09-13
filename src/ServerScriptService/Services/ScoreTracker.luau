--!strict
local ScoreTracker = {}

type Entry = {
    maxHeight: number,
    dirty: boolean,
}

local entries: {[number]: Entry} = {}

function ScoreTracker.reset()
    entries = {}
end

function ScoreTracker.register(userId: number, initialY: number)
    entries[userId] = { maxHeight = initialY, dirty = false }
end

function ScoreTracker.unregister(userId: number)
    entries[userId] = nil
end

function ScoreTracker.update(userId: number, y: number): boolean
    local entry = entries[userId]
    if not entry then
        return false
    end
    if y > entry.maxHeight then
        entry.maxHeight = y
        entry.dirty = true
        return true
    end
    return false
end

function ScoreTracker.getMaxHeight(userId: number): number?
    local entry = entries[userId]
    return if entry then entry.maxHeight else nil
end

function ScoreTracker.flushDirty(): {[number]: number}
    local updates: {[number]: number} = {}
    for userId, entry in entries do
        if entry.dirty then
            updates[userId] = entry.maxHeight
            entry.dirty = false
        end
    end
    return updates
end

function ScoreTracker.getRankings(): {{userId: number, maxHeight: number}}
    local list = {}
    for userId, entry in entries do
        table.insert(list, { userId = userId, maxHeight = entry.maxHeight })
    end
    table.sort(list, function(a, b)
        return a.maxHeight > b.maxHeight
    end)
    return list
end

return ScoreTracker
