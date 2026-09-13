--!strict
-- Runs TestEZ specs on server start when in Studio.
-- All files matching *.spec.luau under ReplicatedStorage/Tests are auto-discovered.

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
    return
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local testsRoot = ReplicatedStorage:WaitForChild("Tests")

local TestEZ = require(testsRoot:WaitForChild("TestEZ"))

local results = TestEZ.TestBootstrap:run({ testsRoot }, TestEZ.Reporters.TextReporter)

if results.failureCount > 0 then
    local totalCount = results.successCount + results.failureCount + results.skippedCount
    warn(("[TestEZ] %d failure(s) out of %d"):format(results.failureCount, totalCount))
else
    print(("[TestEZ] all %d tests passed"):format(results.successCount))
end
