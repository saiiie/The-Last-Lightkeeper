extends RefCounted

const LENGTH_SCALE := 1.30
const BOUNDS := Rect2(-640, -700, 9280 * LENGTH_SCALE, 1400)
const TRAIL: Array[Vector2] = [
	Vector2(-640, 125), Vector2(-354, 105), Vector2(-13.4, -2), Vector2(400, 45),
	Vector2(764, 105), Vector2(1089, 137), Vector2(1368.5, 80), Vector2(1700, -25),
	Vector2(2012, -183), Vector2(2389, -173), Vector2(2688, -141), Vector2(2974, -94),
	Vector2(3279.5, 56), Vector2(3611, 192), Vector2(4014, 151), Vector2(4287, 145),
	Vector2(4638, 123), Vector2(4963, -24), Vector2(5275, -160), Vector2(5652, -150),
	Vector2(5951, -127), Vector2(6276, -55), Vector2(6614, 36), Vector2(6978, 159),
	Vector2(7277, 175), Vector2(7602, 164), Vector2(7914, 83), Vector2(8226, 0),
	Vector2(8577, -108), Vector2(8915, -128), Vector2(9240, -123), Vector2(9539, -78),
	Vector2(9864, 18), Vector2(10202, 105), Vector2(10520.5, 52), Vector2(10878, 13),
	Vector2(11242, -22), Vector2(11424, -34),
]
const CLEARINGS: Array[Rect2] = [
	Rect2(400, -125, 728, 460), Rect2(1986, -411, 806, 476),
	Rect2(3572, -102, 884, 506), Rect2(5184, -414, 936, 528),
	Rect2(6783, -101, 988, 552), Rect2(8395, -422, 1040, 588),
	Rect2(9987.5, -258, 1066, 620),
]
## Where each fight reward appears, in order: outpost record, three recipes,
## seal, signed order, and the Ruins entry. Rewards sit at the trail's north edge.
const REWARD_SPOTS: Array[Vector2] = [
	Vector2(1368.5, 8), Vector2(2974, -166), Vector2(4638, 51), Vector2(6276, -127),
	Vector2(7914, 11), Vector2(9539, -150), Vector2(11242, -22),
]
## Set-dressed areas that trees and undergrowth stay out of.
const LANDMARKS: Array[Rect2] = [
	Rect2(-718, -140, 676, 150), Rect2(-666, 200, 572, 240), Rect2(-94, -170, 221, 120),
	Rect2(1024, -430, 728, 480),
	Rect2(2831, -260, 286, 130), Rect2(4495, -40, 286, 130), Rect2(6133, -220, 286, 130),
	Rect2(7771, -80, 286, 130), Rect2(9396, -240, 286, 130),
	Rect2(10644, -420, 832, 600),
]


## Convert an authored trail-art x coordinate to its position on the longer route.
static func extend_x(x: float) -> float:
	return BOUNDS.position.x + (x - BOUNDS.position.x) * LENGTH_SCALE


static func trail_y(x: float) -> float:
	for i in range(1, TRAIL.size()):
		var from := TRAIL[i - 1]
		var to := TRAIL[i]
		if x <= to.x:
			return lerpf(from.y, to.y, clampf(inverse_lerp(from.x, to.x, x), 0.0, 1.0))
	return TRAIL[-1].y
