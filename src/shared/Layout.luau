-- City layout shared by server and client: block grid, sidewalks and key locations.
local Layout = {}

Layout.SEED = 20261205
Layout.SP = 160 -- distance between block centres
Layout.BLOCK = 120 -- block incl. sidewalk
Layout.HALF_BUILD = 52 -- buildings stay inside this half-size
Layout.HALF_WALK = 56 -- pedestrians walk on this ring
Layout.WALK_LEN = 448
Layout.CURB = 0.6 -- sidewalk height
Layout.BL = { -320, -160, 0, 160, 320 }
Layout.ROADS = { -400, -240, -80, 80, 240, 400 }
Layout.EDGE = 470
-- City limits: pigeons are turned back at LIMIT (a glowing wall marks it), the camera and minimap use it too
Layout.LIMIT = 400

Layout.PARK = Vector3.new(0, 0, 0)
Layout.NEST = Vector3.new(10, 4, 30)
Layout.CART = Vector3.new(24, Layout.CURB, 57)
Layout.PEST = Vector3.new(320, 0, -320)
Layout.PEST_SIZE = Vector3.new(88, 40, 80)
Layout.CAGE = Vector3.new(320, 41.6, -320)
Layout.CAGE_R = 16

-- Rooftop coops: one per player, on the lot of each block that faces the park.
Layout.PLOT_H = 36
Layout.PLOT_TOP = Layout.CURB + Layout.PLOT_H
Layout.PLOTS = {
	Vector3.new(134, 0, -26),
	Vector3.new(-134, 0, 26),
	Vector3.new(26, 0, 134),
	Vector3.new(-26, 0, -134),
	Vector3.new(134, 0, 134),
	Vector3.new(-134, 0, 134),
	Vector3.new(134, 0, -134),
	Vector3.new(-134, 0, -134),
	-- 9-12: the free lots on the four blocks next to the park (server size 12)
	Vector3.new(134, 0, 26),
	Vector3.new(26, 0, -134),
	Vector3.new(-186, 0, 26),
	Vector3.new(26, 0, 186),
}
Layout.PLOT_ZONE = 22

-- Coop slot positions (root of a standing pigeon), 4 columns x 3 rows.
function Layout.slotPos(plot: number, slot: number): Vector3
	local c = Layout.PLOTS[plot]
	local i = slot - 1
	local col = i % 4
	local row = math.floor(i / 4)
	return Vector3.new(c.X - 10.5 + col * 7, Layout.PLOT_TOP + 1.2 + 1.6, c.Z - 6 + row * 7)
end

-- Egg vault on the deck (opposite the breeding nest); egg i sits on top of it.
function Layout.vaultPos(plot: number): Vector3
	local c = Layout.PLOTS[plot]
	return Vector3.new(c.X - 17, Layout.PLOT_TOP + 0.4, c.Z + 11)
end

function Layout.vaultEggPos(plot: number, i: number): Vector3
	return Layout.vaultPos(plot) + Vector3.new((i - 3) * 1.35, 4.4 + 0.9, 0)
end

function Layout.plotSpawn(plot: number): Vector3
	local c = Layout.PLOTS[plot]
	return Vector3.new(c.X, Layout.PLOT_TOP + 1.6, c.Z + 16)
end

function Layout.plotAt(x: number, z: number): number?
	for i, p in Layout.PLOTS do
		if math.abs(p.X - x) < 1 and math.abs(p.Z - z) < 1 then
			return i
		end
	end
	return nil
end

function Layout.sidewalk(bx: number, bz: number, s: number): Vector3
	local L = 112
	local k = s % Layout.WALK_LEN
	local i = math.floor(k / L)
	local t = (k % L) - 56
	local h = Layout.HALF_WALK
	local y = Layout.CURB
	if i == 0 then
		return Vector3.new(bx + t, y, bz - h)
	elseif i == 1 then
		return Vector3.new(bx + h, y, bz + t)
	elseif i == 2 then
		return Vector3.new(bx - t, y, bz + h)
	else
		return Vector3.new(bx - h, y, bz - t)
	end
end

function Layout.isPark(bx: number, bz: number): boolean
	return bx == 0 and bz == 0
end

function Layout.isPest(bx: number, bz: number): boolean
	return bx == Layout.PEST.X and bz == Layout.PEST.Z
end

return Layout
