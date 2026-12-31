class_name BseStamina
extends RefCounted
## How tired somebody is, from the work he really does. Lungs pay for easy running; what a sprint costs above that comes out of a
## store that is soon empty and slowly fills again. All in joules and watts for each kilogram, so size doesn't matter here.
##
## Running costs about 4 J for each kilogram and metre (di Prampero). A trained athlete's lungs give 14 to 22 W/kg, and the store
## holds about 900 J/kg, the oxygen debt of a hard 400 metres.

const RUN_COST := 4.0
## What standing about costs.
const REST := 1.6
const STORE := 900.0
## Of what the lungs have to spare, this share goes back into the store.
const REFILLS := 0.45
## Pushing against somebody without moving costs this for each newton a kilogram.
const STRAIN := 1.6

## What his lungs can pay for, in W/kg.
var lungs := 18.0
var store := STORE
var full := STORE


## `rating` from 0 to 99: 18 W/kg at 70, about 4 more or less at the ends.
static func lungs_of(rating: float) -> float:
	return 18.0 + (clampf(rating, 0.0, 99.0) - 70.0) * 0.13


## The power that takes now. `speed` in m/s, `gains` the change of his speed along his way in m/s², `holds` in N/kg against somebody.
static func costs(speed: float, gains := 0.0, holds := 0.0, run_cost := RUN_COST) -> float:
	# Speeding up is like running uphill, and braking costs little.
	return REST + run_cost * speed * (1.0 + clampf(gains, 0.0, 9.0) * 0.17) + maxf(holds, 0.0) * STRAIN


func spend(power: float, time: float) -> void:
	var over := power - lungs
	store = clampf(store - (over if over > 0.0 else over * REFILLS) * time, 0.0, full)


## From 0 for fresh to 1 for spent. The first third of the store nobody notices.
func tired() -> float:
	return smoothstep(0.0, 1.0, clampf(1.0 - store / (full * 0.67), 0.0, 1.0))


## What is left of a top speed, of strength and speeding up, and of balance and fine control.
func legs() -> float:
	return 1.0 - 0.22 * tired()


func strength() -> float:
	return 1.0 - 0.30 * tired()


func control() -> float:
	return 1.0 - 0.25 * tired()
