extends Node

signal gesture_detected(gesture: StringName, quality: float)
signal attacker_hit(strength: float)
signal attacker_play(anim: StringName)
signal attacker_finished(anim: StringName)
signal attacker_grab_contact(side: StringName)
signal lesson_started(id: StringName)
signal lesson_completed(id: StringName, score: float)
signal scenario_selected(id: StringName)
signal attacker_reset
signal feedback(text: String, good: bool)
signal attacker_zone_hit(zone: StringName, strength: float)
signal attacker_attack_impact(kind: StringName)
signal countdown(seconds: float)   # 0 hides the on-screen timer
signal defensive_timer(seconds: float)   # 0 hides the defensive timer
signal attack_blocked(where: Vector3)
signal free_play_score(score: int)
signal defensive_finished(seconds: float)
signal expert_free_play_score(score: int)
signal lesson_cancelled   # M pressed: stop the running scenario
signal player_hit   # the player failed to block: flash the screen red
