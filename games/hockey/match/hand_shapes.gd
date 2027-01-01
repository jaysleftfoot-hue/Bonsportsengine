extends RefCounted
## What a gloved hand looks like, as plain data: shut round a shaft, and hanging open. The code that plays it is in
## SkaterFigure.Footing, so these numbers can be swapped for a recorded or hand-keyed hand without touching that.
##
## Places are in the space of the hand, in metres, for a left one: x out of the palm, y out from the wrist, z along the shaft towards
## the thumb. The middle of the shaft is at y 0.10. A right hand has x the other way round.

## The joints of a thumb as the glove is modelled, from its root to its tip: it lies outside the fingers and ends in the air.
const THUMB_MODELLED: Array[Vector3] = [Vector3(0, 0.0222, 0.041), Vector3(0.0262, 0.0621, 0.049), Vector3(0.0535, 0.086, 0.034), Vector3(0.0585, 0.096, 0.006)]
## And shut: round the shaft the other way from the fingers, flat on it, beside the first of them.
const THUMB_SHUT: Array[Vector3] = [Vector3(0, 0.0222, 0.041), Vector3(0.0118, 0.0641, 0.062), Vector3(0.0374, 0.0949, 0.064), Vector3(0.0336, 0.1246, 0.058)]
## How far a relaxed hand opens at each joint from the way it is modelled, in radians. The thumb only swings aside.
const OPENS := {"fingers_1": 0.50, "fingers_2": 0.85, "fingers_3": 0.55, "thumb_1": 0.45, "thumb_2": 0.35}
