extends RefCounted

# Two slick compounds and two treaded rain tyres. Grip is a share of a new, warm soft tyre on
# a dry road. Treads clear water, so a slick loses most grip as the road gets wet, an
# intermediate the least on a damp road, and a full wet the least in standing water; in the
# dry the treaded tyres grip less, overheat and wear quickly. The values are game tuning
# loosely based on real racing tyres.
enum { SOFT, HARD, INTER, WET }
const NAMES: Array[String] = ["Soft","Hard","Intermediate","Wet"]
const SHORT_NAMES: Array[String] = ["SOFT","HARD","INTER","WET"]
const GRIP: Array[float] = [1.0,0.96,0.88,0.80]
const WEAR: Array[float] = [1.0,0.50,1.4,2.0]
const COLOURS := [Color("#ed3649"),Color("#e9e6d9"),Color("#3fae49"),Color("#2a7fd4")]
# Observed soft wear on a clean lap. Stint estimates end where the grip drop steepens.
const CLEAN_LAP_WEAR := 0.14
const CLIFF := 0.70
# Water on the road, from 0 (dry) to 1 (standing water): the grip each compound loses at full
# water, and how fast that loss arrives (a power of the water share; below 1 it comes early).
const WATER_LOSS: Array[float] = [0.45,0.47,0.22,0.08]
const WATER_CURVE: Array[float] = [0.8,0.8,1.5,2.0]
# Above STANDING_WATER, a tyre floats on the water from its aquaplaning speed (m/s) upward,
# losing up to AQUAPLANE_LOSS of its grip over the next AQUAPLANE_SPAN m/s.
const STANDING_WATER := 0.6
const AQUAPLANE_SPEED: Array[float] = [40.0,40.0,55.0,70.0]
const AQUAPLANE_SPAN := 25.0
const AQUAPLANE_LOSS := 0.45
# Wear falls on a wet road, where water cools and lubricates the tread.
const WATER_WEAR := 0.5
# Temperature, in °C. Each compound grips fully inside its window. Below it the grip falls by
# up to COLD_LOSS over COLD_SPAN degrees; above it by up to HOT_LOSS over HOT_SPAN degrees, and
# wear rises by a further 1 for every HOT_WEAR_SPAN degrees.
const WINDOW: Array[Vector2] = [Vector2(80,112),Vector2(85,118),Vector2(50,85),Vector2(35,70)]
const COLD_LOSS := 0.22
const COLD_SPAN := 50.0
const HOT_LOSS := 0.25
const HOT_SPAN := 40.0
const HOT_WEAR_SPAN := 12.0
# Treaded tyres flex more and build heat faster.
const HEAT: Array[float] = [1.0,1.0,1.2,1.4]
# Tyre blankets heat a slick to this before it is fitted; rain tyres go on at their window.
const BLANKET := 70.0
# Road water above which each rain tyre suits the road better than the one below it.
const INTER_FROM := 0.25
const WET_FROM := 0.65

static func is_slick(compound: int) -> bool:
	return compound==SOFT or compound==HARD

# Grip of a warm, new tyre at this road water share.
static func road_grip(compound: int, water: float) -> float:
	if water<=0.0: return GRIP[compound]
	return GRIP[compound]-WATER_LOSS[compound]*pow(clampf(water,0.0,1.0),WATER_CURVE[compound])

# Share of grip kept at this speed in this much water: above STANDING_WATER the tyre can float.
static func aquaplane_keep(compound: int, water: float, speed: float) -> float:
	var depth := clampf((water-STANDING_WATER)/(1.0-STANDING_WATER),0.0,1.0)
	if depth<=0.0: return 1.0
	return 1.0-AQUAPLANE_LOSS*depth*smoothstep(AQUAPLANE_SPEED[compound],AQUAPLANE_SPEED[compound]+AQUAPLANE_SPAN,speed)

# Share of grip kept at this temperature.
static func temperature_keep(compound: int, celsius: float) -> float:
	var window: Vector2 = WINDOW[compound]
	if celsius<window.x: return 1.0-COLD_LOSS*clampf((window.x-celsius)/COLD_SPAN,0.0,1.0)
	if celsius>window.y: return 1.0-HOT_LOSS*clampf((celsius-window.y)/HOT_SPAN,0.0,1.0)
	return 1.0

# Wear rate multiplier at this temperature and road water.
static func wear_factor(compound: int, celsius: float, water: float) -> float:
	return (1.0+maxf(0.0,celsius-WINDOW[compound].y)/HOT_WEAR_SPAN)*(1.0-WATER_WEAR*clampf(water,0.0,1.0))

static func window_centre(compound: int) -> float:
	return (WINDOW[compound].x+WINDOW[compound].y)*0.5

# Temperature of a set just fitted from the blankets.
static func fitted_temperature(compound: int) -> float:
	return minf(BLANKET,window_centre(compound))

# The compound that suits this much road water: the given slick on a dry road.
static func suited(water: float, slick := SOFT) -> int:
	if water>=WET_FROM: return WET
	if water>=INTER_FROM: return INTER
	return slick

static func estimated_laps(compound: int) -> int:
	return roundi(CLIFF/(CLEAN_LAP_WEAR*WEAR[compound]))

static func description(compound: int) -> String:
	match compound:
		SOFT: return "Soft · more grip · about %d laps" % estimated_laps(compound)
		HARD: return "Hard · longer life · about %d laps" % estimated_laps(compound)
		INTER: return "Intermediate · for a damp road"
	return "Wet · for standing water"
