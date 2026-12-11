-- CupReader v1.1 (stable): 酒杯数字读取
-- 原理: GlassPlacementHandler.GlassesOnBoard 的每个玻璃杯对象携带自己的 DrinkData.Alcohol,
--       杯子换位时对象的实时世界坐标 X 跟随变化, 按坐标排序即屏幕左/中/右。
-- 仅读取内存, 不写入游戏。
local statePath = "CupState.txt"
local debugLog = "CupReader.log"

local function writeState(s)
    local f = io.open(statePath, "w")
    if f then f:write(s) f:close() end
end

local function dlog(s)
    local f = io.open(debugLog, "a")
    if f then f:write(os.date("%H:%M:%S ") .. tostring(s) .. "\n") f:close() end
end

-- 上一次轮询的稳定化缓存(防抖动): X 坐标连续两次一致才认为槽位落定
local lastEntries = nil

local function readState()
    local sub = FindFirstOf("BCS_MainGameSubsystem")
    if not sub or not sub:IsValid() then return nil end
    local okH, handler = pcall(function() return sub.GlassPlacementHandler end)
    if not okH or not handler or not handler:IsValid() then return nil end
    local arr = handler.GlassesOnBoard
    if not arr then return nil end
    local n = 0
    pcall(function() n = arr:ArrayNum() end)
    if n == 0 then pcall(function() n = #arr end) end
    if n ~= 3 then
        -- 不在酒杯环节: 清空状态文件, 悬浮窗回到等待态
        writeState("")
        return nil
    end

    local entries = {}
    local valid = true
    for i = 1, 3 do
        local g = nil
        pcall(function() g = arr[i] end)
        if g and g:IsValid() then
            local alc = "?"
            pcall(function()
                local dd = g.DrinkData
                if dd and dd:IsValid() then
                    alc = dd.Alcohol
                    local fin = dd.FinalAlcohol
                    if type(fin) == "number" and fin ~= 0 then alc = fin end
                end
            end)
            local x = nil
            pcall(function() x = g:K2_GetActorLocation().X end)
            entries[#entries + 1] = { x = tonumber(x), v = tostring(alc) }
            if tonumber(x) == nil then valid = false end
        else
            valid = false
        end
    end

    if not valid then return nil end

    -- 防抖: 与上次轮询的 X 完全一致才落定写入
    local sig = string.format("%.2f|%.2f|%.2f", entries[1].x, entries[2].x, entries[3].x)
    if lastEntries ~= nil and lastEntries ~= sig then
        lastEntries = sig
        return nil -- 槽位仍在变化(倒酒/换位动画), 本轮不写
    end
    if lastEntries == nil then
        lastEntries = sig
        return nil -- 第一次读到, 下一次确认稳定后再写
    end

    table.sort(entries, function(p, q) return p.x < q.x end)
    local vals = {}
    for _, e in ipairs(entries) do vals[#vals + 1] = e.v end
    local line = table.concat(vals, ",")
    if not line:find("?") then
        writeState(line)
        return line
    end
    return nil
end

local lastLine = ""
LoopAsync(300, function()
    local ok, s = pcall(readState)
    if ok and s and s ~= lastLine then
        lastLine = s
        dlog(s)
        print("[CupReader] " .. s)
    end
    if not ok and s then
        dlog("ERR " .. tostring(s))
    end
end)

print("[CupReader] v1.1 loaded")
