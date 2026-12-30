class_name TvDesk
extends RefCounted
## When lower thirds come up and how long they stay. LiveTv goes by these.

## With the match faster than this nobody could read them, and the score graphic tells the news.
const MOST_RATE := 2.0
## Seconds before the puck drops by which the picture is clear again.
const CLEAR := 1.35
## Game seconds between two quiet ones, and how long one stays, in seconds.
const QUIET_GAP := 300.0
## Game seconds without a quiet one after a goal or penalty.
const AFTER_NEWS := 60.0
const QUIET_TIME := 6.0
const GOAL_TIME := 6.5
const PENALTY_TIME := 5.0
