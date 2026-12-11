# Bad Boy Simulator

Name: Anmool Shah, Aron Mooney, Rachel Barry

Student Number: 
- Anmool Shah C23304331
- Aron Mooney C23378476
- Rachel Barry C23502299

Video: [https://youtu.be/om5uKI2ptl0](https://youtu.be/om5uKI2ptl0)

# Description of the project

Bad Boy Simulator is a mixed reality game for the Meta Quest, built in Godot 4.7 with OpenXR. The game teaches self-defence to the player through a series of small courses. It uses hand tracking and passthrough, so a life-sized attacker stands in your real room and the player practices on him with their own hands.

The game informs the player what to do in an encounter with a dangerous individual (the titular "bad boy"). It teaches that getting into a fight is always the last option. The first scenario is about holding your guard and getting away. It then teaches the player about blocking punches, escaping a wrist grab and striking the weak points of the body. The final scenario chains all of the lessons together, and the Free Play mode lets you hit the attacker for points.

Each lesson starts with an instruction screen that explains the goal and the recommended actions, and has an on-screen countdown until the step fails.

The six menu options are:

| Scenario | Lesson |
|-----------|-----------|
| Guard & Retreat | Raise both hands with your palms out, hold your guard while he shouts, then step back |
| Block a Punch | Block a punch with your left hand, then your right, then cover your stomach for a body shot (the punch is slowed down so you can react) |
| Wrist Grab | Bad boy grabs your left wrist, you twist and pull it free, then strike back with your palm |
| Weak Points | Strike the nose, the solar plexus and the groin as they are highlighted |
| Final Scenario | Guard, block a punch, break a wrist grab, strike and retreat |
| Free Play - Defensive | De-escalate, protect yourself, and escape. Keep defending until you miss, the timer counts up from zero. |
| Free Play - Offensive | 60 seconds to hit the bad boy, weak spots and faster strikes score more |
| Free Play - Expert | De-escalate, protect yourself, and try to hit bad boy. Game runs until hit is taken |

# Instructions for use

**On the Meta Quest**

1. Install Bad Boy Simulator onto the Meta Quest headset.
2. Enable hand tracking in the Meta Quest settings. 
3. Put the headset on in a room with a space of about 2m in front of you.
3. Start the game and press the MENU button on the intro screen by touching it with your hand.
4. Touch a lesson panel with your hand to open its instruction screen, then touch the green START button to begin the lesson. Free Play is the red panel under the others.
5. Follow the on-screen text and the timer. When a scenario ends the menu comes back.
6. To re-centre the view, hold your hand out with your palm facing you and pich your index finger and thumb. The game follows the headset's recenter.

**On desktop (testing, no headset)**

| Key | Action |
|-----------|-----------|
| M | Open the menu |
| 1 - 8 | Pick a scenario |
| P | Open Progress Screen from menu |
| I | View instructions before starting scenario |
| Enter / Space | Start from the instruction screen |
| Q | Hold to allow left hand movement with mouse |
| E | Hold to allow right hand movement with mouse |
| R | Hold to simulate twisting hand |
| K | Hold to simulate a block |
| T | Hold to simulate stepping away |
| B | Start the wrist grab scenario directly |
| Z | Show the weak-point hit zones |

# How it works

**Structure.** The game is one scene (`scenes/main.tscn`) with an `XROrigin3D` holding the camera and the hands, the attacker, the menu and a `ScenarioRunner` node. Scripts talk to each other through a signal bus (`scripts/core/events.gd`, an autoload called `Events`), for example `lesson_started`, `attacker_zone_hit`, `feedback` and `countdown`, so the menu, the scenarios, the attacker and the on-screen text never reference each other directly.

**Hands and hit detection.** `scripts/hand.gd` wraps each hand: it follows the tracked hand (`XRNode3D` with `XRHandModifier3D` hand models) when hand tracking data is available, otherwise the controller, and measures the hand's velocity every frame. Each hand has an `Area3D`. The attacker has small `Area3D` hit zones (`scenes/attacker/hit_zone.gd`) attached to his skeleton bones, so they follow the animation. Every physics frame a zone checks which hand areas overlap it, and if the hand is moving faster than a minimum speed it emits `attacker_zone_hit(zone, speed)`, plays a spark effect and a hurt sound.

**The attacker.** `scenes/attacker/attacker.gd` plays the motion-captured animations (idle, walk, shouting, punch left/right, body shot, wrist grab, step back, hit reaction, walk away) in response to `attacker_play` signals. It turns to face the player, limits how far he can back off so you can still reach him, and slows the animation down (slow motion) just before a punch lands to give the player time to block.

**Scenarios.** `scripts/scenarios/scenario_runner.gd` builds every scenario by chaining reusable steps (`approach`, `guard`, `punch_left`, `punch_right`, `punch_body`, `wrist`, `strike`, `target`, `retreat`). Each step shows instructions, starts a countdown, waits for the player's action (a guard pose, a hand near the head, a wrist twist, a fast palm strike on the right zone, or distance walked) and returns a score from 0 to 1. The scenario score is the average of its steps.

**Free Play scoring.** Points per hit = zone base x speed multiplier. The weak spots (nose, solar plexus, groin) are worth 50, the head 40, the body 20 and anything else 10. The speed multiplier goes from 0.5x for a slow hit (1.5 m/s) to 2x for a fast one (5 m/s or more). If one punch touches two overlapping zones, only the best one scores.

**Mixed reality.** The project uses the OpenXR Vendors plugin. Hand tracking and passthrough are enabled in the project settings and the Meta Quest export preset. At start-up `scripts/main.gd` turns on passthrough (transparent background, alpha blend), and hides the virtual floor so the real floor shows. `scripts/player_tracker.gd` recentres the player on the headset at start-up and whenever the headset recentres.

**Menu.** `scripts/menu/home_menu.gd` builds the intro screen, the scenario panels and the instruction screens at runtime from a list of scenarios, so adding a scenario is one entry in that list plus a sequence in the scenario runner.

# List of classes/assets in the project

| Class/asset | Source |
|-----------|-----------|
| scripts/core/events.gd | Self written |
| scripts/main.gd | Self written |
| scripts/player_tracker.gd | Self written |
| scripts/hand.gd | Self written |
| scripts/scenarios/scenario_runner.gd | Self written |
| scripts/menu/home_menu.gd | Self written |
| scripts/ui/countdown_label.gd | Self written |
| scripts/ui/feedback_label.gd | Self written |
| scripts/interaction/gesture_detector.gd | Self written |
| scripts/interaction/wrist_escape.gd | Self written |
| scenes/attacker/attacker.gd | Self written |
| scenes/attacker/hit_zone.gd | Self written |
| scenes/effects/impact_burst.gd | Self written |
| assets/models/attacker/attacker_body.fbx | "Ch08" from Mixamo (Adobe), mixamo.com |
| assets/animations/grab_wrist.fbx | Wrist grab, recorded by me with [Mimem](https://mimem.ai) (AI motion capture from video) |
| assets/animations/shouting.fbx | Shout, recorded by me with [Mimem](https://mimem.ai) (AI motion capture from video). |
| assets/animations/idle.fbx | Idle, from [Mixamo](https://www.mixamo.com). |
| assets/animations/guard_walk.fbx | Approach walk, from [Mixamo](https://www.mixamo.com). |
| assets/animations/strutwalk.fbx | Pacing walk, from [Mixamo](https://www.mixamo.com). |
| assets/animations/walk_away.res | Walk away, a copy of the Mixamo approach walk |
| assets/animations/hit_reaction.fbx | Stagger, from [Mixamo](https://www.mixamo.com). |
| assets/animations/step_back.fbx | Step back, from [Mixamo](https://www.mixamo.com). |
| assets/animations/back_off.fbx | Back off, from [Mixamo](https://www.mixamo.com). |
| assets/animations/body_shot.fbx | Body shot punch, from [Mixamo](https://www.mixamo.com). |
| assets/animations/punch_left.fbx | Left-side head punch, from [Mixamo](https://www.mixamo.com). |
| assets/animations/punch_left_edit.res | Edited copy of punch_left. |
| assets/animations/punch_right.fbx | Right-side head punch, from [Mixamo](https://www.mixamo.com). |
| assets/animations/punch_right_edit.res | Edited copy of punch_right |
| audio/music/menu_music.ogg | "Dramatic Phonk (60s)" from [Pixabay](https://pixabay.com/music/phonk-dramatic-phonk-60s-646208/) |
| audio/music/game_music.ogg | "Urban - Urban Beat" from [Pixabay](https://pixabay.com/music/alternative-hip-hop-urban-urban-beat-635486/) |
| audio/sound-effects/button-click.wav, classic_hurt.wav | From [Myinstants](https://www.myinstants.com/en/index/ie/) |
| addons/godot-xr-tools | From [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools) |
| addons/godotopenxrvendors | From [Godot OpenXR Vendors plugin](https://github.com/GodotVR/godot_openxr_vendors) |
| addons/hand_pose_detector | From [Godot XR Tools hand pose detector](https://github.com/GodotVR/godot-xr-tools) |
| addons/xr-simulator | TODO: source |
| audio/voice/backaway.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/freeplay_defensive.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/freeplay_offensive.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/hands.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/handsup.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/hit.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_backaway.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_blocked.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_hands.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_handsup.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_strike.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/missed_wrist.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch_body.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch_left.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch_right.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch2_body.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch2_left.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/punch2_right.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/strike.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_backaway.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_blocked.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_hands.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_handsup.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_strike.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/success_wrist.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/target_groin.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/target_nose.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/target_solar.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/walking_toward.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/wrist.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/wrist_again.wav | From [TTSFree](https://ttsfree.com/#try-now) |
| audio/voice/wrong_target.wav | From [TTSFree](https://ttsfree.com/#try-now) |

# References

* [Godot XR documentation](https://docs.godotengine.org/en/stable/tutorials/xr/index.html)
* [Godot OpenXR Vendors plugin](https://github.com/GodotVR/godot_openxr_vendors)
* [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools)
* [Self-defence tips: focus on the eyes, nose, throat and groin - Healthline](https://www.healthline.com/health/womens-health/self-defense-tips-escape)
* [Building an arsenal: target areas - YMAA](https://ftp.ymaa.com/articles/2023/03/building-arsenal-target-areas)
* [Godot Tutorials](https://www.youtube.com/@Brackeys)
* [Self Defence Techniques for Beginners](https://www.fusionkungfu.co.uk/self-defence-techniques-for-beginners/)
* [Pixabay](https://pixabay.com/)
* [Myinstants](https://www.myinstants.com/en/index/ie/)
* [TTSFree](https://ttsfree.com/#try-now)

# What I am most proud of in the assignment

Anmool: I was in charge of the animations and hit detection. I'm proud of my work in the animations because I feel that the animations really make a big part of the game. When I had friends test out the game they felt it was really immersive and I think the animations are a huge part of that. For the animations, I imported some of them from Mixamo and some of them I used Mimem.ai which is a motion capture AI tool that created animations based on movements I was doing. While I was working on it, there were some issues that arised such as the characters T-posing because Mimem used different bone names. I was able to work out that it needed its own BoneMap, trimmed the clip with an import slice and timed animations to make sure they fit in the scene and removed parts of the animations that weren't necessary. The difference between having the placeholder clips and the final animation deck is amazing as now you can really feel immersed into Bad Boy Simulator. Another part I'm really proud of is that the bad boy will look at you instead of looking off into space. I added a LookAtModifier3D to the attacker's head bone and set the target to follow the player's headset camera every frame. He doesn't look at you when he's walking away or when he's hit.

Aron: I am proud of the Free Play mode since I was mainly in charge of implementing it. I think the final result is very entertaining
while also being quite informational, and I would say it was my favourite part of the project, both to implement and to play. I am also proud of coming up with the five lessons/scenarios that should be in the game, because I think they represent some of the key scenarios that you would need to consider in an actual encounter with a bad boy. 

Rachel: I am proud of the work I did helping implement the overall UI, progress tracking, free play modes, and audio/voice overs. I think these parts helped make the game feel more complete and entertaining for the player. I especially enjoyed working on the UI because I wanted the menus, instructions, and progress screens to be clear and easy to understand. My favourite part of this project was helping implement the free play modes, as they give players more freedom to practise and replay the skills they learned in the main scenarios. Adding audio and voice overs also helped make the game feel more immersive, and gave the player feedback during gameplay without the player having to stop to ready in the middle of a scenario.

# What I learned

Anmool: In general I learned Godot and GDScript a lot better. At the start the idea of making a game felt really overwhelming especially in an engine I didn't use much before. The whole idea of using nodes was new to me and I've never made a 3D game before. I learned how to use signals which is good for connecting my work and my teammates' work. I used tweens for small changes such as the hit marker pulsing and slerp for turning him around. I learned that for VR, it's important to consider triangle counts and texture sizes of assets for the performance. I'm not new to using branches, creating pull requests and merging them but there were a few clashes in our work when I tried to merge so I learned how to work through merge conflicts and push my work optimally without messing up my teammates' work. Overall, I learned a lot in this project and I had a lot of fun working on it. My friends tested it out and seeing how much fun they had using it was really worth it!

Aron: I learned a lot about Godot and GDScript throughout this project. I got first-hand experience working with mixed reality on the Quest, including hand tracking, passthrough, and recentering. I learned how to use signals to connect separate parts of a game without making them depend on each other, and how to use `await` to run a scenario one step at a time. I also learned how to make hit detection follow a character's animation. I learned that some problems only show up on the headset, so it's important to consistently check the real device throughout implementation. I also gained more experience working in a team using Git, including branches, pull requests and merge conflicts.

Rachel: I learned a lot about developing a VR game in Godot and became much more comfortable with GDScript and learned how to work with nodes, signals, scenes, UI elements, and saving data. One thing I learned was how important it is to think about the player's experience and not just whether the code works.  I had to consider how the player moves between the menu, instructions, scenarios, and progress screen, and make sure each part was easy to understand. I also learned more about working with Git as part of a team. We were all working on different parts of the game at the same time, so I learned how to use branches, pull requests, merge changes, etc. I also learned that testing in VR is very important because something that works well on a computer can have issues when playing with the headset.

# Proposal submitted earlier can go here:

## Bad Boy Simulator Proposal

Idea: Bad Boy Simulator is a VR experience that will teach you tips on self defence and how to stay safe when confronted by dangerous individuals.

## This experience will be broken down into 3 stages; 

- Stage 1: Risk Assessment
- Stage 2: De-escalation
- Stage 3: Self Defence

While it is important to have the skills to defend yourself in case of an attack, it is also crucial to be able to assess your surroundings and try de-escalate a situation to keep safe. 

## Stage 1: Risk Assessment
In this stage, the player will be taught to recognise threats, pre-attack indicators and techniques to improve situational awareness.

This experience will cover;
- Signs to watch out for in case of an attack
- Mistakes to avoid
- Situational awareness

## Stage 2: De-escalation
In this stage, the player will be taught how to work through high stress and aggressive situations with de-escalation techniques while prioritising safety. 

## Stage 3: Self Defence
In this stage, the player will be taught some basic self defence techniques as a last resort. The player will be taught how to defend themselves from the bad boys with basic self defence techniques. This will include a scripted scenario where you will test out what you have learned and defeat the bad boys.

## Technology used:
- Godot
- Android Studio
- Motion Capture Technology
- Meta Quest
- OpenXR Vendors
- XR Tools

## Team: 
- Anmool Shah C23304331
- Aron Mooney C23378476
- Rachel Barry C23502299
