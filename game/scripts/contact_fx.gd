extends RefCounted

# Instantaneous dissipated work rate (N × m/s) at the contact patch.
static func powered_work(wheel, slip: float) -> float:
	return absf(wheel.tire.force.x) * slip * maxf(1.5, absf(wheel.velocity.x))

static func lateral_work(wheel) -> float:
	return absf(wheel.tire.force.y * wheel.velocity.y)
