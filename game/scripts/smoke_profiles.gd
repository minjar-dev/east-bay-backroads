extends RefCounted

const Catalog := preload("res://scripts/car_catalog.gd")
const DEFAULT := "current-coupe"

static func scale_for(archetype: String, mass_kg := 0.0, rated_kw := 0.0) -> float:
	var reference := Catalog.BASELINE
	var profile := Catalog.SPECS.get(archetype, reference) as Dictionary
	var mass_ratio: float = (mass_kg if mass_kg > 0.0 else profile.mass) / reference.mass
	var power_ratio: float = (rated_kw if rated_kw > 0.0 else profile.kw) / reference.kw
	return clampf(float(profile.smoke_yield) * sqrt(mass_ratio * power_ratio), .05, 1.65)
