class_name CoreUnit
extends RefCounted

var id: int
var kind: String
var kind_index: int
var spec: Dictionary
var home: bool
var squad: CoreSquad = null
var slot := 0
var x: float
var y: float
var hp: float
var max_hp: float
var facing := 0.0
var wait := 0.0
var target: CoreUnit = null
var chase: CoreUnit = null  # a witch throwing from out of reach, worth leaving the line for
var moving := false
var fighting := false
var dead := false
var hurt_room := 0.0  # thick skin: how much more it can be hurt right now
var call_wait := 0.0  # a boss: seconds until it calls for more
var loot: Array[int] = []  # nests it has taken an egg from, one entry an egg
var away := false  # it got away: gone, but nobody beat it
var course := 0.0  # a ship: where on its way round the island. The mother: seconds since hunters last came
var post := -1  # a guard: the tile it stays near
## The mother dragon only.
var mode := ""
var angry := false  # she has come to fight, not just flying over
var down := false  # on the ground, where anyone can reach her
var burns := 0
var done := 0
var beach := false
var strip := {}
var row := -1  # the giant's lawn: which row a zombie walks, and on which side of the hill
var side := 0
var under := false  # digging: nobody can reach it
var stun := 0.0  # knocked over: seconds until it is up again
var fleeing := false  # the last of a squad, running for a house
var lane_x := 0.0
var lane_y := 0.0
