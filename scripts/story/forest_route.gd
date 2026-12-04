extends RefCounted

const BOUNDS := Rect2(-640, -700, 9280, 1400)
const TRAIL: Array[Vector2] = [
	Vector2(-640, 125), Vector2(-420, 105), Vector2(-158, -2), Vector2(160, 45),
	Vector2(440, 105), Vector2(690, 137), Vector2(905, 80), Vector2(1160, -25),
	Vector2(1400, -183), Vector2(1690, -173), Vector2(1920, -141), Vector2(2140, -94),
	Vector2(2375, 56), Vector2(2630, 192), Vector2(2940, 151), Vector2(3150, 145),
	Vector2(3420, 123), Vector2(3670, -24), Vector2(3910, -160), Vector2(4200, -150),
	Vector2(4430, -127), Vector2(4680, -55), Vector2(4940, 36), Vector2(5220, 159),
	Vector2(5450, 175), Vector2(5700, 164), Vector2(5940, 83), Vector2(6180, 0),
	Vector2(6450, -108), Vector2(6710, -128), Vector2(6960, -123), Vector2(7190, -78),
	Vector2(7440, 18), Vector2(7700, 105), Vector2(7945, 52), Vector2(8220, 13),
	Vector2(8500, -22), Vector2(8640, -34),
]
const CLEARINGS: Array[Rect2] = [
	Rect2(160, -125, 560, 460), Rect2(1380, -411, 620, 476),
	Rect2(2600, -102, 680, 506), Rect2(3840, -414, 720, 528),
	Rect2(5070, -101, 760, 552), Rect2(6310, -422, 800, 588),
	Rect2(7535, -258, 820, 620),
]
## Where each fight reward appears, in order: outpost record, three recipes,
## seal, signed order, and the Ruins entry.
const REWARD_SPOTS: Array[Vector2] = [
	Vector2(905, 80), Vector2(2140, -94), Vector2(3420, 123), Vector2(4680, -55),
	Vector2(5940, 83), Vector2(7190, -78), Vector2(8500, -22),
]
## Set-dressed areas that trees and undergrowth stay out of.
const LANDMARKS: Array[Rect2] = [
	Rect2(-640, -60, 360, 90), Rect2(-640, 230, 420, 170), Rect2(-200, -260, 300, 160),
	Rect2(680, -140, 450, 260),
]


static func trail_y(x: float) -> float:
	for i in range(1, TRAIL.size()):
		var from := TRAIL[i - 1]
		var to := TRAIL[i]
		if x <= to.x:
			return lerpf(from.y, to.y, clampf(inverse_lerp(from.x, to.x, x), 0.0, 1.0))
	return TRAIL[-1].y
