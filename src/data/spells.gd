class_name Spells
extends RefCounted
## Numbers of the Onmyodo powers. Ranks add talismans, fires or bolts, and
## never change these, save for the waits, which Kuji-in and Kekkai shorten.

const OFUDA_DAMAGE := 10.0
const OFUDA_COOLDOWN := 1.0
const OFUDA_SPEED := 180.0
## How far a talisman looks for a target.
const OFUDA_RANGE := 200.0

const KITSUNEBI_DAMAGE := 6.0
## Seconds before the same fire can burn the same enemy again.
const KITSUNEBI_COOLDOWN := 0.5
const KITSUNEBI_ORBIT := 40.0
const KITSUNEBI_RADIUS := 6.0
## Seconds to go once around the hero.
const KITSUNEBI_TURN := 2.0

const RAIJIN_DAMAGE := 25.0
const RAIJIN_COOLDOWN := 3.0
const RAIJIN_RANGE := 160.0
## Size of the area that each bolt hurts.
const RAIJIN_RADIUS := 24.0

## Seconds until a broken barrier is back, at the first rank.
const KEKKAI_COOLDOWN := 20.0
