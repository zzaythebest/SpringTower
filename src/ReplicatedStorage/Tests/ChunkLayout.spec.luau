--!strict
return function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local ChunkLayout = require(ReplicatedStorage.Shared.ChunkLayout)

    describe("ChunkLayout.generate", function()
        it("is deterministic: same seed and chunk index produce identical layout", function()
            local a = ChunkLayout.generate(12345, 0)
            local b = ChunkLayout.generate(12345, 0)
            expect(#a).to.equal(#b)
            for i = 1, #a do
                expect(a[i].X).to.equal(b[i].X)
                expect(a[i].Y).to.equal(b[i].Y)
                expect(a[i].Z).to.equal(b[i].Z)
            end
        end)

        it("produces different layouts for different chunk indices with the same seed", function()
            local a = ChunkLayout.generate(12345, 0)
            local b = ChunkLayout.generate(12345, 1)
            -- At least one position must differ; compare Ys (different chunks live at different Y)
            expect(a[1].Y == b[1].Y).to.equal(false)
        end)

        it("places between SPRINGS_PER_CHUNK_MIN and SPRINGS_PER_CHUNK_MAX springs per chunk inclusive", function()
            local Constants = require(ReplicatedStorage.Shared.Constants)
            for idx = 0, 19 do
                local layout = ChunkLayout.generate(42, idx)
                expect(#layout >= Constants.SPRINGS_PER_CHUNK_MIN).to.equal(true)
                expect(#layout <= Constants.SPRINGS_PER_CHUNK_MAX).to.equal(true)
            end
        end)

        it("places springs within the chunk's Y band and XZ spawn range", function()
            local Constants = require(ReplicatedStorage.Shared.Constants)
            local chunkIndex = 3
            local layout = ChunkLayout.generate(999, chunkIndex)
            local yLow = chunkIndex * Constants.CHUNK_HEIGHT
            local yHigh = yLow + Constants.CHUNK_HEIGHT
            local range = Constants.SPAWN_RANGE_XZ
            for _, pos in layout do
                expect(pos.Y >= yLow).to.equal(true)
                expect(pos.Y <= yHigh).to.equal(true)
                expect(pos.X >= -range).to.equal(true)
                expect(pos.X <= range).to.equal(true)
                expect(pos.Z >= -range).to.equal(true)
                expect(pos.Z <= range).to.equal(true)
            end
        end)
    end)
end
