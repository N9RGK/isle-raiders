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
var fleeing := false  # the last of a squad, running for a house
var lane_x := 0.0
var lane_y := 0.0
