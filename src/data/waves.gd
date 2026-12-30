class_name Waves
extends RefCounted
## How the horde grows through the night. Which enemies come, and how often,
## is in Enemies.

const MAX_ALIVE := 300
## Just outside the screen, whose corner is 367 pixels from the center.
const SPAWN_DISTANCE := 380.0
## Enemies left farther behind than this come back at SPAWN_DISTANCE.
const LOST_DISTANCE := 600.0

## Enemies per second, starting at each second of the night.
const RATES: Dictionary[float, float] = {
	0.0: 1.0,
	120.0: 2.0,
	240.0: 3.0,
	360.0: 4.5,
	480.0: 6.0,
}
