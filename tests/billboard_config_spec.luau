--!strict
-- Run: lune run tests/billboard_config_spec.luau

local BillboardConfig = require("../src/shared/BillboardConfig")

local failures = 0
local function check(name: string, cond: boolean)
	if cond then
		print("PASS  " .. name)
	else
		failures += 1
		print("FAIL  " .. name)
	end
end

check("detail labels are close-range only", BillboardConfig.DetailMaxDistance <= 16)
check("train label is close-range only", BillboardConfig.TrainMaxDistance <= 18)
check("alien details are close-range only", BillboardConfig.AlienMaxDistance <= 14)
check(
	"meteor names stay visible farther than details",
	BillboardConfig.NameMaxDistance > BillboardConfig.DetailMaxDistance
)
check("labels are compact", BillboardConfig.NameHeight <= 20 and BillboardConfig.DetailHeight <= 32)

if failures > 0 then
	error(string.format("%d test(s) failed", failures))
end
print("All BillboardConfig tests passed")
