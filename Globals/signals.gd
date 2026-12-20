extends Node

signal player_health_changed(value: int)
signal player_died(value: int)
signal life_fill_changed(value: float)
signal gold_changed(value: int)
signal diamond_changed(value: int)
signal shop_health_progress(value: int)
signal shop_destroyed
signal skeleton_killed
signal mushroom_killed
signal tokens_changed(value: int)
signal laser_changed(unlocked: bool, charged: bool, spare: int)
signal boss_health_changed(value: int, max_value: int)
signal horde_changed(left: int, total: int)

var player = null
var shop = null
