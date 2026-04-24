extends Node

signal player_health_changed(value: int)
signal player_died(value: int)
signal gold_changed(value: int)
signal diamond_changed(value: int)
signal shop_health_progress(value: int)
signal skeleton_killed
signal mushroom_killed

var player = null
var shop = null
