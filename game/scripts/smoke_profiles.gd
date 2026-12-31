extends RefCounted

const DEFAULT := "current-coupe"

# Mass in kg, rated engine power in kW, and smoke yield. See docs/fx-smoke-physics.md.
const VEHICLES := {
	DEFAULT: Vector3(1325.0, 268.0, .13),
	"light-roadster": Vector3(1000.0, 86.0, .84),
	"rally-sedan": Vector3(1500.0, 209.0, .76),
	"gt-coupe": Vector3(1575.0, 206.0, .76),
	"sport-sedan": Vector3(1725.0, 353.0, .88),
	"rear-engine-sports": Vector3(1375.0, 210.0, .78),
	"v8-sports": Vector3(1475.0, 257.0, .96),
	"classic-pony": Vector3(1440.0, 216.0, 1.05),
	"supercharged-muscle": Vector3(1650.0, 265.0, 1.42),
	"luxury-muscle": Vector3(1775.0, 336.0, 1.02),
}

static func scale_for(archetype: String, mass_kg := 0.0, rated_kw := 0.0) -> float:
	var profile: Vector3 = VEHICLES.get(archetype, VEHICLES[DEFAULT])
	var reference: Vector3 = VEHICLES[DEFAULT]
	var mass_ratio := (mass_kg if mass_kg > 0.0 else profile.x) / reference.x
	var power_ratio := (rated_kw if rated_kw > 0.0 else profile.y) / reference.y
	return clampf(profile.z * sqrt(mass_ratio * power_ratio), .05, 1.65)
