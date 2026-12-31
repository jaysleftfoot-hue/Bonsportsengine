class_name Player
extends RefCounted
## What a figure needs to know about the man it shows: his body, looks and gear. Nothing about how good he is.

var id := 0
var first_name := ""
var last_name := ""
var number := 0
## In inches and pounds.
var height := 75
var wingspan := 78
var weight := 195
var hand := "R"
var age := 24
var looks := {}
var gear := {}


func full_name() -> String:
	return "%s %s" % [first_name, last_name]
