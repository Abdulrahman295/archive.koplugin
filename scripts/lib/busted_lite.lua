-- A small busted-compatible runner, used by scripts/test.sh when busted
-- itself is not installed. It supports the subset of busted the specs use:
-- describe, it, pending, before_each, after_each, and assert.equal / same /
-- is_true / is_false / truthy / falsy / is_nil / not_nil / matches /
-- has_error, plus the "are", "is" and "is_not" / "are_not" chains.
--
-- Usage: luajit scripts/lib/busted_lite.lua spec/a_spec.lua [spec/b_spec.lua ...]

local function serialize(value, indent, seen)
    indent = indent or ""
    seen = seen or {}
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) ~= "table" then return tostring(value) end
    if seen[value] then return "<cycle>" end
    seen[value] = true
    local keys = {}
    for k in pairs(value) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do
        parts[#parts + 1] = indent .. "  [" .. serialize(k) .. "] = "
            .. serialize(value[k], indent .. "  ", seen)
    end
    seen[value] = nil
    if #parts == 0 then return "{}" end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

local function deep_equal(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not deep_equal(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local checks = {
    equal = function(expected, actual)
        return expected == actual, "expected " .. serialize(expected) .. ", got " .. serialize(actual)
    end,
    same = function(expected, actual)
        return deep_equal(expected, actual),
            "expected (same)\n" .. serialize(expected) .. "\ngot\n" .. serialize(actual)
    end,
    is_true = function(value) return value == true, "expected true, got " .. serialize(value) end,
    is_false = function(value) return value == false, "expected false, got " .. serialize(value) end,
    truthy = function(value) return not not value, "expected truthy, got " .. serialize(value) end,
    falsy = function(value) return not value, "expected falsy, got " .. serialize(value) end,
    is_nil = function(value) return value == nil, "expected nil, got " .. serialize(value) end,
    not_nil = function(value) return value ~= nil, "expected a non-nil value" end,
    matches = function(pattern, str, init, plain)
        return type(str) == "string" and str:find(pattern, init, plain) ~= nil,
            "expected " .. serialize(str) .. " to match " .. serialize(pattern)
    end,
    has_error = function(fn)
        return not pcall(fn), "expected the function to raise an error"
    end,
}
checks["nil"] = checks.is_nil
checks["true"] = checks.is_true
checks["false"] = checks.is_false
checks.equals = checks.equal
checks.error = checks.has_error

local function make_assert(negate)
    local proxy = {}
    setmetatable(proxy, {
        __index = function(_, name)
            if name == "are" or name == "is" or name == "has" then return proxy end
            if name == "are_not" or name == "is_not" or name == "has_no" or name == "no" then
                return make_assert(not negate)
            end
            local check = checks[name]
            if not check then error("busted_lite: unsupported assertion '" .. name .. "'", 2) end
            return function(...)
                local ok, message = check(...)
                if negate then ok = not ok; message = "expected the negation of: " .. message end
                if not ok then error(message, 2) end
            end
        end,
        __call = function(_, value, message, ...)
            if negate then value = not value end
            if not value then error(message or "assertion failed!", 2) end
            return value, message, ...
        end,
    })
    return proxy
end

local root = { name = "", children = {}, before = {}, after = {} }
local current = root

local function add_block(name, fn)
    local block = { name = name, children = {}, before = {}, after = {}, parent = current }
    table.insert(current.children, block)
    local saved = current
    current = block
    fn()
    current = saved
end

local env = setmetatable({
    assert = make_assert(false),
    describe = add_block,
    context = add_block,
    it = function(name, fn) table.insert(current.children, { name = name, fn = fn, parent = current }) end,
    pending = function(name) table.insert(current.children, { name = name, pending = true, parent = current }) end,
    before_each = function(fn) table.insert(current.before, fn) end,
    after_each = function(fn) table.insert(current.after, fn) end,
}, { __index = _G })

local passed, failed, skipped = 0, 0, 0
local failures = {}

local function full_name(node)
    local names = {}
    while node and node.name ~= "" do
        table.insert(names, 1, node.name)
        node = node.parent
    end
    return table.concat(names, " ")
end

local function run_hooks(block, field, reverse)
    local chain = {}
    local node = block
    while node do
        table.insert(chain, 1, node)
        node = node.parent
    end
    if reverse then
        for i = #chain, 1, -1 do
            for _, hook in ipairs(chain[i][field]) do hook() end
        end
    else
        for _, block_node in ipairs(chain) do
            for _, hook in ipairs(block_node[field]) do hook() end
        end
    end
end

local function run(block)
    for _, child in ipairs(block.children) do
        if child.children then
            run(child)
        elseif child.pending then
            skipped = skipped + 1
            io.write("-")
        else
            local ok, err = xpcall(function()
                run_hooks(block, "before")
                child.fn()
            end, debug.traceback)
            local after_ok, after_err = pcall(run_hooks, block, "after", true)
            if ok and not after_ok then ok, err = false, after_err end
            if ok then
                passed = passed + 1
                io.write("+")
            else
                failed = failed + 1
                io.write("x")
                table.insert(failures, { name = full_name(child), err = err })
            end
        end
    end
end

for _, file in ipairs(arg) do
    local chunk, load_err = loadfile(file)
    if not chunk then
        io.stderr:write(load_err .. "\n")
        os.exit(1)
    end
    setfenv(chunk, env)
    local saved = current
    current = { name = "", children = {}, before = {}, after = {}, parent = nil }
    local file_root = current
    chunk()
    current = saved
    table.insert(root.children, file_root)
    file_root.parent = root
end

run(root)
io.write("\n")
for _, failure in ipairs(failures) do
    io.write("\nFAIL: " .. failure.name .. "\n" .. tostring(failure.err) .. "\n")
end
io.write(string.format("\n%d successes / %d failures / %d pending\n", passed, failed, skipped))
os.exit(failed == 0 and 0 or 1)
