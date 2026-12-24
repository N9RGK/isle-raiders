class_name CoreSquad
extends RefCounted

var id: int
var owner: int  # player id, or -1 when its player left: anyone may lead it
var kind: String
var tile: int
var heal := 0.0
var wait := 0.0  # a dragon catching its breath
var idle := 0.0  # how long a rested dragon has waited to be told where to FOOM
var goal_x := -1.0  # where a dragon is diving to, or -1
var goal_y := -1.0
var nudge := 0.0  # moves a squad over a little when two share a tile
var members: Array[CoreUnit] = []
var villagers := false  # locals who fight beside you on an expedition: anyone may lead them, they never join a player
