extends RefCounted
## How a man holds himself when he waits, aims and strikes: the table toon.gdshader reads (uniform `pose`). It is here and
## not in the shader because there it cost the browser a second of compiling. Walking, rowing, drumming, being hurt and
## falling are movements and stay in the shader.
##
## Four stances (MeshKit.stance: 0 sword, 1 bow, 2 spear, 3 crossbow), three poses each (at rest, drawn back, struck), three
## rows each:  right arm, left arm = [shoulder forward, shoulder sideways (+ = to his left), elbow, tilt of what the hand holds
## (0 = up, -1.57 = straight ahead)];   body = [lean, turn of the chest (- = right shoulder back), knees, stride].

const POSE: Array[Vector4] = [
	# sword: up over the shoulder, then down and through
	Vector4(0.30, 0.0, 0.55, -0.35), Vector4(0.15, 0.1, 0.45, 0.0), Vector4(0.03, 0.0, 0.12, 0.10),
	Vector4(2.7, -0.2, 0.9, 0.9), Vector4(1.2, 0.2, 0.3, 0.0), Vector4(-0.22, -0.6, 0.25, -0.15),
	Vector4(0.75, 0.3, 0.1, -2.1), Vector4(-0.6, 0.0, 0.6, 0.0), Vector4(0.5, 0.55, 0.35, -0.5),
	# bow: side on, the bow arm out, the string hand back to the jaw, then flung open
	Vector4(0.25, 0.0, 0.7, -2.5), Vector4(0.45, 0.1, 0.5, -0.35), Vector4(0.02, -0.25, 0.12, 0.12),
	Vector4(1.35, -0.75, 2.35, -1.57), Vector4(1.5, 1.05, 0.05, 0.0), Vector4(-0.10, -1.15, 0.2, 0.32),
	Vector4(1.1, -1.7, 0.7, -1.57), Vector4(1.45, 1.1, 0.0, -0.4), Vector4(0.06, -1.25, 0.16, 0.36),
	# spear, a shield before him: drawn back to the hip, then a long thrust
	Vector4(0.45, -0.1, 0.8, -0.12), Vector4(0.55, -0.1, 1.0, 0.0), Vector4(0.05, -0.15, 0.15, 0.15),
	Vector4(-0.75, 0.0, 1.9, -1.45), Vector4(1.1, 0.2, 0.5, 0.0), Vector4(-0.05, -0.85, 0.38, 0.12),
	Vector4(1.4, -0.5, 0.05, -1.62), Vector4(0.3, 0.5, 1.2, 0.0), Vector4(0.42, 0.65, 0.3, 0.62),
	# crossbow: to the shoulder with both hands, then the kick
	Vector4(0.35, 0.0, 0.95, -1.15), Vector4(0.75, -0.6, 0.75, 0.0), Vector4(0.04, -0.15, 0.12, 0.12),
	Vector4(0.95, -0.1, 1.15, -1.57), Vector4(1.45, -0.45, 0.1, 0.0), Vector4(0.10, -0.35, 0.28, 0.35),
	Vector4(0.75, -0.1, 1.5, -1.1), Vector4(1.7, -0.45, 0.3, 0.0), Vector4(-0.18, -0.45, 0.2, 0.3),
]
