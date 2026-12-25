class_name CoreBuilding
extends RefCounted

var id: int
var kind: String
var spec: Dictionary
var tile: int
var hp: float
var owner := -1  # who built it, and so who may sell it
var spent := 0
var max_hp: float
var fire := 0.0  # seconds it still burns
var flames := 0.0  # and how badly
var wait := 0.0
var hushed := false  # a husher is near: no shooting
var targets: Array[CoreUnit] = []
var bonus: Array[String] = []
