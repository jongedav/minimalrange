-- Run from the repository root. See README.md for changelog maintenance.
local outputPath = "Settings/ChangelogData.lua"
local lines = {
    "-- Generated from CHANGELOG.md by docs/generate-changelog.lua. Do not edit.",
    "local _, addon = ...",
    "",
    "addon.Changelog = {",
}

local version
local changeCount = 0
local function FinishRelease()
    if version then
        assert(changeCount > 0, "No changes for " .. version)
        lines[#lines + 1] = "    },"
    end
end

for line in io.lines("CHANGELOG.md") do
    local heading = line:match("^## (v%d+%.%d+%.%d+)%s*$")
    local change = line:match("^%- (%S.-)%s*$")
    if heading then
        FinishRelease()
        version, changeCount = heading, 0
        lines[#lines + 1] = ("    {version = %q,"):format(version)
    elseif change and version then
        lines[#lines + 1] = ("        %q,"):format(change)
        changeCount = changeCount + 1
    else
        assert(line:match("^%s*$") or line:match("^# Changelog%s*$"), "Unsupported changelog line: " .. line)
    end
end
assert(version, "No release headings in CHANGELOG.md")
FinishRelease()
lines[#lines + 1] = "}"
lines[#lines + 1] = ""

local generated = table.concat(lines, "\n")
if arg[1] == "--check" then
    local file = assert(io.open(outputPath, "rb"))
    local current = file:read("*a")
    file:close()
    assert(current == generated, "Run lua docs/generate-changelog.lua to update " .. outputPath)
else
    local file = assert(io.open(outputPath, "wb"))
    assert(file:write(generated))
    assert(file:close())
end
