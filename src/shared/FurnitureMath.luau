--!nonstrict
-- 2D helpers for furniture footprints. Coordinates are relative to the plot floor center.

local FurnitureMath = {}

-- Footprint (width along X, depth along Z) after rotating by rot * 90 degrees.
function FurnitureMath.Footprint(def, rot: number)
	if rot % 2 == 1 then
		return def.Footprint.Y, def.Footprint.X
	end
	return def.Footprint.X, def.Footprint.Y
end

-- Is the whole footprint inside the plot (with a small margin)?
function FurnitureMath.InBounds(x: number, z: number, fx: number, fz: number, plotSize: number): boolean
	local limit = plotSize / 2 - 0.5
	return math.abs(x) + fx / 2 <= limit + 1e-6 and math.abs(z) + fz / 2 <= limit + 1e-6
end

-- Do two footprints overlap? (tiny tolerance so items can sit side by side)
function FurnitureMath.Overlaps(ax, az, afx, afz, bx, bz, bfx, bfz): boolean
	local e = 0.05
	return math.abs(ax - bx) < (afx + bfx) / 2 - e and math.abs(az - bz) < (afz + bfz) / 2 - e
end

return FurnitureMath