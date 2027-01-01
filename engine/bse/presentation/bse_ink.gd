class_name BseInk
extends RefCounted
## The color sums: how readable a color is on another, and how to change it until it is.

## The least contrast for normal writing.
const READABLE := 4.5
const DARK_INK := Color("0a0e14")


static func luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return linear.r * 0.2126 + linear.g * 0.7152 + linear.b * 0.0722


## From 1, the same, to 21, black on white.
static func contrast(a: Color, b: Color) -> float:
	var first := luminance(a)
	var second := luminance(b)
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


## White or black, whichever is easier to read on this color.
static func ink_on(color: Color) -> Color:
	return Color.WHITE if contrast(Color.WHITE, color) >= contrast(DARK_INK, color) else DARK_INK


## The color itself, or as little lighter or darker as it takes to be read on `behind`.
static func readable(color: Color, behind: Color, wanted := READABLE) -> Color:
	var target := Color.WHITE if luminance(behind) < 0.18 else Color.BLACK
	for step in 20:
		var tried := color.lerp(target, step / 20.0)
		if contrast(tried, behind) >= wanted:
			return tried
	return target


## A team color that can fill a wide bar: never glaring, and always with readable writing on it.
static func bar_color(color: Color) -> Color:
	var bar := Color(color, 1.0)
	while luminance(bar) > 0.62:
		bar = bar.darkened(0.04)
	while contrast(ink_on(bar), bar) < READABLE + 0.3:
		bar = bar.darkened(0.04)
	return bar
