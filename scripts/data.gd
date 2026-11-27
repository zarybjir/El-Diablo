extends RefCounted
class_name Data
## Herní čísla na jednom místě. Ladění obtížnosti nemá vyžadovat zásah do logiky.

## Hratelné postavy. `attack`: "melee" (oblouk), "fireball" (výbuch), "arrow" (průstřel).
const CLASSES := {
	"warrior": {
		"name": "Válečník",
		"weapon": "Meč",
		"desc": "Útočí na blízko v širokém oblouku. Vydrží nejvíc.",
		"attack": "melee",
		"hp": 130, "hp_per_level": 20,
		"damage": 22, "damage_per_level": 4,
		"speed": 215.0, "cooldown": 0.35,
		"color": Color(0.35, 0.55, 0.9),
	},
	"sorcerer": {
		"name": "Čaroděj",
		"weapon": "Ohnivá koule",
		"desc": "Ohnivé koule vybuchují a zasáhnou všechny nepřátele v okolí. Vydrží nejméně.",
		"attack": "fireball",
		"hp": 80, "hp_per_level": 10,
		"damage": 18, "damage_per_level": 4,
		"speed": 215.0, "cooldown": 0.65,
		"color": Color(0.85, 0.55, 0.15),
	},
	"amazon": {
		"name": "Amazonka",
		"weapon": "Luk",
		"desc": "Rychlé šípy na dálku, každý prostřelí až dva nepřátele. Nejrychlejší pohyb.",
		"attack": "arrow",
		"hp": 100, "hp_per_level": 14,
		"damage": 13, "damage_per_level": 3,
		"speed": 240.0, "cooldown": 0.3,
		"color": Color(0.2, 0.65, 0.6),
	},
}
const CLASS_ORDER := ["warrior", "sorcerer", "amazon"]

## Střely postav.
const FIREBALL := {"speed": 360.0, "splash": 64.0, "life": 1.4}
const ARROW := {"speed": 640.0, "pierce": 2, "life": 0.9}
