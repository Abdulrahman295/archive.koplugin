-- Syntax-checks the Lua files given as arguments, without running them.
local failed = false
for _, file in ipairs(arg) do
    local ok, err = loadfile(file)
    if not ok then print(err); failed = true end
end
if failed then os.exit(1) end
print(#arg .. " files OK")
