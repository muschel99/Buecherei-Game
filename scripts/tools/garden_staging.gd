class_name GardenStaging
extends RefCounted
## Prüfwerkzeug (seit Zettel 04 der Oase): stellt ein paar Draußen-Sachen in den großen Garten – Bänke, Bistrotisch mit Stühlen,
## Holztisch mit Klappstühlen, Laternen und Kübelpflanzen –, damit Testbilder (screenshot_tour --garden) und das Straßenleben
## (street_life_check --garden) Gartenmöbel vorfinden. Was dort nicht stehen darf, wird mit Grund ausgelassen.

## id, Stelle (x/z wie unter „Outside“), Drehung (Grad, 0 = Vorderseite nach +z)
const ITEMS := [
	["out_garden_bench", Vector2(1.0, 9.35), 0.0],
	["out_storm_lantern", Vector2(2.05, 9.25), 0.0],
	["out_hydrangea_tub", Vector2(-0.25, 9.2), 0.0],
	["out_bistro_table", Vector2(4.6, 10.4), 0.0],
	["out_bistro_chair", Vector2(4.0, 10.4), 90.0],
	["out_bistro_chair", Vector2(5.2, 10.4), -90.0],
	["out_lavender_pot", Vector2(5.8, 9.3), 0.0],
	["out_park_bench", Vector2(-6.0, 16.6), 90.0],
	["out_wood_table", Vector2(-3.4, 17.4), 0.0],
	["out_folding_chair", Vector2(-3.4, 16.75), 0.0],
	["out_folding_chair", Vector2(-3.4, 18.05), 180.0],
	["out_lantern_candle", Vector2(-2.6, 17.4), 0.0],
	["out_garden_chair", Vector2(8.0, 6.2), 200.0],
	["out_olive_tub", Vector2(8.9, 5.1), 0.0],
]


## Stellt die Sachen in den Draußen-Raum room und gibt aus, was nicht gepasst hat (Grund). Liefert die Zahl der aufgestellten.
static func place(room: Room) -> int:
	var placed := 0
	for entry: Array in ITEMS:
		var data := Catalog.get_furniture(String(entry[0]))
		var at: Vector2 = entry[1]
		var world := Vector3(at.x, room.global_position.y + room.floor_height, at.y)
		if data == null:
			print("Garten-Test: %s gibt es nicht" % entry[0])
			continue
		if not room.is_inside_build_area(world):
			print("Garten-Test: %s bei %s nicht erlaubt – %s" % [entry[0], at, room.build_refusal(world)])
			continue
		room.add_furniture(data, Transform3D(Basis(Vector3.UP, deg_to_rad(float(entry[2]))), world), null)
		placed += 1
	return placed
