extends Resource
class_name WeaponData
## بيانات كل سلاح بدرجة الندرة وخصائص الإطلاق والألوان النيون.

@export var weapon_name: String = "Neon Pulse Rifle"
@export var weapon_type: String = "rifle" # rifle, shotgun, sniper
@export var rarity: String = "Common" # Common, Uncommon, Rare, Epic, Legendary
@export var damage: float = 20.0
@export var fire_rate: float = 0.14 # ثانية بين كل طلقة
@export var max_range: float = 110.0
@export var mag_size: int = 30
@export var reload_time: float = 1.6
@export var spread_deg: float = 1.2
@export var pellets: int = 1
@export var accent_color: Color = Color(0.0, 0.96, 1.0)
@export var current_ammo: int = 30


static func rarity_color(rarity_name: String) -> Color:
	match rarity_name:
		"Uncommon":
			return Color(0.2, 1.0, 0.45)
		"Rare":
			return Color(0.0, 0.92, 1.0)
		"Epic":
			return Color(0.75, 0.25, 1.0)
		"Legendary":
			return Color(1.0, 0.82, 0.15)
		_:
			return Color(0.82, 0.86, 0.94)


static func create_preset(kind: String, rarity_name: String = "Common") -> WeaponData:
	var mult := 1.0
	match rarity_name:
		"Uncommon":
			mult = 1.12
		"Rare":
			mult = 1.25
		"Epic":
			mult = 1.4
		"Legendary":
			mult = 1.6

	var w := WeaponData.new()
	w.rarity = rarity_name
	w.accent_color = rarity_color(rarity_name)
	w.weapon_type = kind

	match kind:
		"shotgun":
			w.weapon_name = "Plasma Shotgun"
			w.damage = roundf(11.0 * mult)
			w.fire_rate = 0.72
			w.max_range = 28.0
			w.mag_size = 6
			w.reload_time = 2.0
			w.spread_deg = 6.2
			w.pellets = 7
		"sniper":
			w.weapon_name = "Rail Sniper"
			w.damage = roundf(62.0 * mult)
			w.fire_rate = 1.15
			w.max_range = 220.0
			w.mag_size = 5
			w.reload_time = 2.3
			w.spread_deg = 0.15
			w.pellets = 1
		_:
			w.weapon_name = "Neon Pulse Rifle"
			w.weapon_type = "rifle"
			w.damage = roundf(18.0 * mult)
			w.fire_rate = 0.13
			w.max_range = 120.0
			w.mag_size = 30
			w.reload_time = 1.5
			w.spread_deg = 1.4
			w.pellets = 1

	w.current_ammo = w.mag_size
	return w
