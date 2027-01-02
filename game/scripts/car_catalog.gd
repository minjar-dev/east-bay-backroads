extends RefCounted

const DEFAULT := "gt-coupe"
const ORDER: Array[String] = [
	DEFAULT, "light-roadster", "rally-sedan", "supercharged-muscle", "sport-sedan",
	"rear-engine-sports", "v8-sports", "classic-pony", "luxury-muscle",
]
# Paper archetypes from docs/cars/. The existing red coupe has its own live
# calibration below. Top speeds for the new cars are provisional game targets.
const SPECS := {
	"gt-coupe": {
		"name": "GT Coupe", "mass": 1575.0, "hp": 276, "kw": 206.0,
		"drivetrain": "AWD", "front_drive": .40, "front_weight": .54,
		"wheelbase": 2.70, "radius": .32, "smoke_yield": .76, "com_height": .51,
		"reference_skidpad_g": Vector2(.90, .94),
		"grip": 1.10, "downforce": 1.10, "launch_target": Vector2(5.0, 5.3), "top_target": 155,
	},
	"light-roadster": {
		"name": "Light Roadster", "mass": 1000.0, "hp": 115, "kw": 86.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .53,
		"wheelbase": 2.27, "radius": .30, "smoke_yield": .84, "com_height": .47,
		"reference_skidpad_g": Vector2(.82, .86),
		"grip": 1.13, "downforce": 1.20, "launch_target": Vector2(8.0, 8.5), "top_target": 115,
		"track": 1.41, "inertia_scale": .92, "spring_hz": Vector2(1.95, 2.10),
		"engine": [136.0, 5500.0, 6500.0, 7000.0], "gears": [3.35, 1.72, 1.28, 1.00, .81],
		"final_drive": 4.35, "drag": .43, "clutch": .34, "launch_rpm": 4800.0, "low_end": .79,
	},
	"rally-sedan": {
		"name": "Rally Sedan", "mass": 1500.0, "hp": 280, "kw": 209.0,
		"drivetrain": "AWD", "front_drive": .48, "front_weight": .58,
		"wheelbase": 2.57, "radius": .32, "smoke_yield": .76, "com_height": .55,
		"reference_skidpad_g": Vector2(.88, .92),
		"grip": 1.23, "downforce": 1.65, "launch_target": Vector2(5.0, 5.5), "top_target": 150,
		"track": 1.50, "inertia_scale": .96, "spring_hz": Vector2(1.85, 1.95),
		"engine": [393.0, 4000.0, 6000.0, 7400.0], "gears": [3.17, 1.88, 1.30, .97, .74],
		"final_drive": 4.44, "drag": .52, "clutch": .76, "launch_rpm": 3650.0, "turbo": .24,
	},
	"supercharged-muscle": {
		"name": "Supercharged Muscle", "mass": 1650.0, "hp": 355, "kw": 265.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .56,
		"wheelbase": 2.77, "radius": .33, "smoke_yield": 1.42, "com_height": .57,
		"reference_skidpad_g": Vector2(.80, .84),
		"grip": 1.14, "downforce": 1.25, "launch_target": Vector2(6.0, 6.8), "top_target": 140,
		"track": 1.56, "inertia_scale": 1.12, "spring_hz": Vector2(1.68, 1.78),
		"engine": [570.0, 3200.0, 5400.0, 6200.0], "gears": [2.78, 1.93, 1.36, 1.00],
		"final_drive": 3.25, "drag": .74, "clutch": .72, "launch_rpm": 3120.0, "launch_grip": 0.0,
	},
	"sport-sedan": {
		"name": "Sport Sedan", "mass": 1725.0, "hp": 473, "kw": 353.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .51,
		"wheelbase": 2.85, "radius": .33, "smoke_yield": .88, "com_height": .54,
		"reference_skidpad_g": Vector2(.94, .98),
		"grip": 1.25, "downforce": 1.65, "launch_target": Vector2(3.8, 4.0), "top_target": 165,
		"track": 1.59, "inertia_scale": .99, "spring_hz": Vector2(2.05, 2.15),
		"engine": [550.0, 5500.0, 6250.0, 7200.0], "gears": [3.95, 2.39, 1.61, 1.26, 1.00, .85],
		"final_drive": 3.46, "drag": .65, "clutch": .28, "launch_rpm": 4150.0, "launch_grip": .99, "turbo": .15,
	},
	"rear-engine-sports": {
		"name": "Rear-Engine Sports", "mass": 1375.0, "hp": 282, "kw": 210.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .38,
		"wheelbase": 2.31, "radius": .31, "smoke_yield": .78, "com_height": .48,
		"reference_skidpad_g": Vector2(.87, .90),
		"grip": 1.18, "downforce": 1.45, "launch_target": Vector2(5.2, 5.7), "top_target": 165,
		"track": 1.46, "inertia_scale": .94, "spring_hz": Vector2(1.95, 2.14),
		"engine": [350.0, 5250.0, 6100.0, 6900.0], "gears": [3.50, 2.05, 1.41, 1.12, .93, .78],
		"final_drive": 3.44, "drag": .43, "clutch": .64, "launch_rpm": 4100.0,
	},
	"v8-sports": {
		"name": "V8 Sports", "mass": 1475.0, "hp": 345, "kw": 257.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .49,
		"wheelbase": 2.67, "radius": .33, "smoke_yield": .96, "com_height": .49,
		"reference_skidpad_g": Vector2(.90, .93),
		"grip": 1.22, "downforce": 1.60, "launch_target": Vector2(4.8, 5.2), "top_target": 170,
		"track": 1.58, "inertia_scale": .97, "spring_hz": Vector2(2.05, 2.08),
		"engine": [475.0, 4000.0, 5500.0, 6300.0], "gears": [2.97, 2.07, 1.43, 1.00, .84, .68],
		"final_drive": 3.42, "drag": .46, "clutch": .46, "launch_rpm": 3700.0, "launch_grip": 1.03,
	},
	"classic-pony": {
		"name": "Classic Pony", "mass": 1440.0, "hp": 290, "kw": 216.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .55,
		"wheelbase": 2.77, "radius": .33, "smoke_yield": 1.05, "com_height": .55,
		"reference_skidpad_g": Vector2(.80, .84),
		"grip": 1.12, "downforce": 1.20, "launch_target": Vector2(6.5, 7.5), "top_target": 130,
		"track": 1.52, "inertia_scale": 1.08, "spring_hz": Vector2(1.72, 1.82),
		"engine": [393.0, 3400.0, 5200.0, 6000.0], "gears": [2.78, 1.93, 1.36, 1.00],
		"final_drive": 3.50, "drag": .77, "clutch": .85, "launch_rpm": 3300.0,
	},
	"luxury-muscle": {
		"name": "Luxury Muscle", "mass": 1775.0, "hp": 451, "kw": 336.0,
		"drivetrain": "RWD", "front_drive": .0, "front_weight": .56,
		"wheelbase": 2.81, "radius": .33, "smoke_yield": 1.02, "com_height": .58,
		"reference_skidpad_g": Vector2(.90, .94),
		"grip": 1.20, "downforce": 1.50, "launch_target": Vector2(4.3, 4.6), "top_target": 165,
		"track": 1.61, "inertia_scale": 1.08, "spring_hz": Vector2(1.93, 2.00),
		"engine": [600.0, 5200.0, 6800.0, 7200.0], "gears": [4.38, 2.86, 1.92, 1.37, 1.00, .82, .73],
		"final_drive": 2.85, "drag": .62, "clutch": .32, "launch_rpm": 4300.0, "launch_grip": .99,
	},
}
const BASELINE := {
	"name": "GT Coupe", "mass": 1325.0, "hp": 360, "kw": 268.0,
	"drivetrain": "AWD", "front_drive": .40, "front_weight": .57,
	"wheelbase": 2.52, "radius": .315, "smoke_yield": .13, "com_height": .50,
	"grip": 1.10, "downforce": 1.10, "launch_target": Vector2(4.2, 4.8), "top_target": 160,
}

static func spec(id: String) -> Dictionary:
	return SPECS.get(id, SPECS[DEFAULT])

static func playable(id: String) -> Dictionary:
	return BASELINE if id == DEFAULT else spec(id)
