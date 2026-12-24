class_name CoreSquad
extends RefCounted

var id: int
var owner: int  # player id, or -1 when its player left: anyone may lead it
var kind: String
var tile: int
var heal := 0.0
var wait := 0.0  # a dragon catching its breath
var level := 1  # grows as the squad beats raiders and gets through waves
var deeds := 0
var song := 0.0  # until the healing song brings another soldier
var idle := 0.0  # how long a rested dragon has waited to be told where to FOOM
var goal_x := -1.0  # where a dragon is diving to, or -1
var goal_y := -1.0
var nudge := 0.0  # moves a squad over a little when two share a tile
var members: Array[CoreUnit] = []
## In the campaign: who leads it, and its number at home. "" and 0 for squads hired on the spot.
var leader := ""
var sid := 0
var beaten := false  # it was wiped out at least once, even if it was brought back: it will need a rest
var villagers := false  # locals who fight beside you on an expedition: anyone may lead them, they never join a player
