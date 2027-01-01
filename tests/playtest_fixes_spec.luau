--!strict
-- Run: lune run tests/playtest_fixes_spec.luau

local failures = 0

local function check(name: string, cond: boolean, detail: string?)
	if cond then
		print("PASS  " .. name)
	else
		failures += 1
		print("FAIL  " .. name .. (if detail then " — " .. detail else ""))
	end
end

local MineTargeting = require("../src/shared/MineTargeting")
local AlienConfig = require("../src/shared/Config/AlienConfig")

-- Bug 2: prefer nearest mineable meteor
local mixed = {
	{ Id = "iron", Distance = 6, MinPower = 4 },
	{ Id = "pebble", Distance = 10, MinPower = 1 },
}
local pick = MineTargeting.Pick(mixed, 18, 1)
check(
	"starter power prefers farther pebble over nearer iron",
	pick.Kind == "mine" and pick.Id == "pebble",
	pick.Kind .. " " .. tostring(pick.Id)
)

local onlyIron = {
	{ Id = "iron", Distance = 5, MinPower = 4 },
}
local blocked = MineTargeting.Pick(onlyIron, 18, 1)
check(
	"reports insufficient power only when no mineable meteor is in range",
	blocked.Kind == "insufficient" and blocked.Id == "iron" and blocked.RequiredPower == 4,
	blocked.Kind
)

local far = {
	{ Id = "pebble", Distance = 19, MinPower = 1 },
}
local none = MineTargeting.Pick(far, 18, 1)
check("out of range is none", none.Kind == "none")

local twoMineable = {
	{ Id = "near", Distance = 4, MinPower = 1 },
	{ Id = "farther", Distance = 9, MinPower = 1 },
}
local nearestMineable = MineTargeting.Pick(twoMineable, 18, 1)
check("picks nearest mineable", nearestMineable.Kind == "mine" and nearestMineable.Id == "near")

-- Bug 3: visual diameter stays inside pod glass while preserving size order
local glassInner = 3.4
local tiny = AlienConfig.BuildRolledAlien("Common Space Blob", "Normal", "Tiny")
local normal = AlienConfig.BuildRolledAlien("Common Space Blob", "Normal", "Normal")
local huge = AlienConfig.BuildRolledAlien("Common Space Blob", "Normal", "Huge")
local colossal = AlienConfig.BuildRolledAlien("Singularity Cosmic Devourer", "Normal", "Colossal")

local dTiny = AlienConfig.VisualDiameter(tiny.Scale)
local dNormal = AlienConfig.VisualDiameter(normal.Scale)
local dHuge = AlienConfig.VisualDiameter(huge.Scale)
local dColossal = AlienConfig.VisualDiameter(colossal.Scale)

check("tiny visual fits glass", dTiny < glassInner, tostring(dTiny))
check("colossal visual fits glass", dColossal < glassInner, tostring(dColossal))
check("size order tiny < normal < huge < colossal", dTiny < dNormal and dNormal < dHuge and dHuge < dColossal)
check("colossal is visibly larger than tiny", dColossal - dTiny >= 0.8, tostring(dColossal - dTiny))

if failures > 0 then
	error(string.format("%d test(s) failed", failures))
end
print("All playtest fix tests passed")
