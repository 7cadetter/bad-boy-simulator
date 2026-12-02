extends Node

signal gesture_detected(gesture: StringName, quality: float)
signal attacker_hit(strength: float)
signal attacker_play(anim: StringName)
signal attacker_finished(anim: StringName)
signal attacker_grab_contact(side: StringName)
signal lesson_started(id: StringName)
signal lesson_completed(id: StringName, score: float)
