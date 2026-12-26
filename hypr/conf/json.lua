-- Minimal JSON reader for the config: ~/.config/atelier/settings.json and friends.
-- Objects become tables with string keys, arrays become 1-based lists, null becomes nil.
--   local json = dofile(".../conf/json.lua"); local t = json.decode(text); local t = json.read(path)
-- Errors (bad JSON) raise; json.read returns nil for a missing or broken file instead.
local M = {}

local escapes = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

local function fail(s, i, what) error(("json: %s at character %d"):format(what, i), 0) end

local function skip(s, i)
    local _, e = s:find("^[ \t\r\n]*", i)
    return e + 1
end

local value

local function str(s, i)                 -- s:sub(i, i) == '"'
    local out, j = {}, i + 1
    while true do
        local c = s:sub(j, j)
        if c == "" then fail(s, j, "unterminated string") end
        if c == '"' then return table.concat(out), j + 1 end
        if c == "\\" then
            local e = s:sub(j + 1, j + 1)
            if e == "u" then
                local hex = s:sub(j + 2, j + 5)
                if not hex:match("^%x%x%x%x$") then fail(s, j, "bad \\u escape") end
                local cp = tonumber(hex, 16)
                j = j + 6
                -- surrogate pair
                if cp >= 0xD800 and cp <= 0xDBFF and s:sub(j, j + 1) == "\\u" then
                    local lo = tonumber(s:sub(j + 2, j + 5), 16)
                    if lo and lo >= 0xDC00 and lo <= 0xDFFF then
                        cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
                        j = j + 6
                    end
                end
                out[#out + 1] = utf8.char(cp)
            else
                if not escapes[e] then fail(s, j, "bad escape") end
                out[#out + 1] = escapes[e]
                j = j + 2
            end
        else
            local k = s:find('["\\]', j)
            if not k then fail(s, j, "unterminated string") end
            out[#out + 1] = s:sub(j, k - 1)
            j = k
        end
    end
end

local function num(s, i)
    local lit = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
    local n = lit and tonumber(lit)
    if not n then fail(s, i, "bad number") end
    return n, i + #lit
end

local function arr(s, i)                 -- s:sub(i, i) == "["
    local t, n = {}, 0
    i = skip(s, i + 1)
    if s:sub(i, i) == "]" then return t, i + 1 end
    while true do
        local v
        v, i = value(s, i)
        n = n + 1
        t[n] = v
        i = skip(s, i)
        local c = s:sub(i, i)
        if c == "]" then return t, i + 1 end
        if c ~= "," then fail(s, i, "expected , or ]") end
        i = skip(s, i + 1)
    end
end

local function obj(s, i)                 -- s:sub(i, i) == "{"
    local t = {}
    i = skip(s, i + 1)
    if s:sub(i, i) == "}" then return t, i + 1 end
    while true do
        if s:sub(i, i) ~= '"' then fail(s, i, "expected a key") end
        local k
        k, i = str(s, i)
        i = skip(s, i)
        if s:sub(i, i) ~= ":" then fail(s, i, "expected :") end
        local v
        v, i = value(s, skip(s, i + 1))
        t[k] = v
        i = skip(s, i)
        local c = s:sub(i, i)
        if c == "}" then return t, i + 1 end
        if c ~= "," then fail(s, i, "expected , or }") end
        i = skip(s, i + 1)
    end
end

value = function(s, i)
    i = skip(s, i)
    local c = s:sub(i, i)
    if c == "{" then return obj(s, i) end
    if c == "[" then return arr(s, i) end
    if c == '"' then return str(s, i) end
    if c == "-" or c:match("%d") then return num(s, i) end
    if s:sub(i, i + 3) == "true" then return true, i + 4 end
    if s:sub(i, i + 4) == "false" then return false, i + 5 end
    if s:sub(i, i + 3) == "null" then return nil, i + 4 end
    fail(s, i, "unexpected " .. (c == "" and "end" or "'" .. c .. "'"))
end

function M.decode(s)
    local v, i = value(s, 1)
    i = skip(s, i)
    if i <= #s then fail(s, i, "trailing characters") end
    return v
end

function M.read(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("a")
    f:close()
    local ok, v = pcall(M.decode, text or "")
    if ok then return v end
end

return M
