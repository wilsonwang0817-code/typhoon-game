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

Layout.PARK = Vector3.new(0, 0, 0)
Layout.NEST = Vector3.new(10, 4, 30)
Layout.CART = Vector3.new(24, Layout.CURB, 57)
Layout.PEST = Vector3.new(320, 0, -320)
Layout.PEST_SIZE = Vector3.new(88, 40, 80)
Layout.CAGE = Vector3.new(320, 41.6, -320)
Layout.CAGE_R = 16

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
