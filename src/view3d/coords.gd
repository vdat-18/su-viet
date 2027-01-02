extends RefCounted
## The one place that turns battle positions (Vector2, pixels, y down the screen) into the 3D world and back.
## Pure and static: no nodes, so tests can check it without a picture (tests/view3d_tests.gd).
##   battle (x, y) px  ->  world (x * M, height, y * M) metres.   10 px = 1 m.   East = +x, south (towards the player) = +z.
## The camera looks north: it never turns, so W / A / S / D stay straight up / left / down / right on the screen.

const M := 0.1                  # metres in one battle pixel
const TILT := deg_to_rad(39.5)  # how far the camera looks down in the fight (90 = straight from above)
const FOV := deg_to_rad(38.0)   # vertical: near ships loom, and far up the picture one still sees who is coming
const DIST := 58.0              # metres from the camera to what it looks at
const DIST_TOUCH := 51.0        # nearer on a phone: the boats must be big enough for a small screen
const NEAR := 10.0
const FAR := 340.0


static func to3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x * M, y, p.y * M)


static func to2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z) / M


## Turn about the up axis for a battle heading (radians, 0 = east, clockwise on the screen). Models look along -Z.
static func yaw(heading: float) -> float:
	return -heading - PI * 0.5


## The camera that looks at `focus` (metres) from `dist` away. Only the opening sweep looks along the river (`turn`: about
## the up axis, + = to the west) and lower (`tilt`); in the fight both stay as they are.
static func camera_at(focus: Vector3, dist := DIST, tilt := TILT, turn := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -tilt)
	return Transform3D(b, focus + b.z * dist)


## Where a world point lies on a canvas of `size`. Behind the camera: INF.
static func project(cam: Transform3D, size: Vector2, v: Vector3) -> Vector2:
	return project_in(cam.affine_inverse(), size, v)


## The same with the camera already inverted: for whoever asks many times a frame.
static func project_in(inverse: Transform3D, size: Vector2, v: Vector3) -> Vector2:
	var p := inverse * v
	if p.z > -0.01:
		return Vector2.INF
	var k := size.y * 0.5 / tan(FOV * 0.5) / -p.z
	return Vector2(size.x * 0.5 + p.x * k, size.y * 0.5 - p.y * k)


## Canvas pixels for one metre at world point `v`.
static func pixels_per_metre(cam: Transform3D, size: Vector2, v: Vector3) -> float:
	return size.y * 0.5 / tan(FOV * 0.5) / maxf(-(cam.affine_inverse() * v).z, 0.01)


## The ground point (battle pixels) under a canvas point, on the level plane at height `y`.
static func ground(cam: Transform3D, size: Vector2, at: Vector2, y := 0.0) -> Vector2:
	var t := tan(FOV * 0.5) / (size.y * 0.5)
	var d := cam.basis * Vector3((at.x - size.x * 0.5) * t, (size.y * 0.5 - at.y) * t, -1.0)
	if d.y > -0.001:   # above the horizon: as far as the picture goes
		d.y = -0.001
	return to2(cam.origin + d * ((y - cam.origin.y) / d.y))


## The part of the map on screen, as the rectangle that holds all four corners (battle pixels).
static func seen(cam: Transform3D, size: Vector2, y := 0.0) -> Rect2:
	var r := Rect2(ground(cam, size, Vector2.ZERO, y), Vector2.ZERO)
	for c: Vector2 in [Vector2(size.x, 0), size, Vector2(0, size.y)]:
		r = r.expand(ground(cam, size, c, y))
	return r
