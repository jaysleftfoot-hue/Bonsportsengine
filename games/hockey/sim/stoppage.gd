class_name Stoppage
extends RefCounted
## A stop in play that is worth looking at, for the cameras: how long it takes, where to look and which close-ups to show.
## LiveDirector makes one. It changes nothing about the game.

## Seconds since the whistle.
var time := 0.0
## How long to wait before everyone lines up.
var pause := 2.2
## The least time for lining up after that.
var line_up := 3.4
## The most interesting place on the ice, for the camera.
var interest := Vector2.ZERO
## Close-ups worth showing: { who (player id), from, until, wide (whether to show the players around him), facing (which way he'll look, or zero) }
var shots: Array[Dictionary] = []
## The side whose bench is waiting for the scorers to skate past, or -1.
var saluting := -1
