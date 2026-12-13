@tool
class_name ExpansionData
extends Resource
## Eine Erweiterung der Bücherei (seit der Story „Das Buch der Torgasse“): ein Ort, der am Anfang gesperrt ist und den man über die
## Tablet-App „Lindemann & Co.“ herrichten lässt. Datenblätter: data/expansions/<id>.tres. Was sich in der Welt ändert, macht
## ExpansionSites (nach der id); den Stand führt das Autoload Expansions.

## Eindeutiger Name (wird gespeichert): terrace, garden, conservatory, cottage
@export var id: String = ""
@export var display_name: String = ""
## Frau Lindemanns Notiz im Exposé
@export_multiline var description: String = ""
## Was man davon hat (kurze Stichpunkte, eine Zeile je Punkt)
@export_multiline var benefits: String = ""
## Frau Lindemanns Messung (eine Zeile, z. B. „4,20 m × 1,60 m“)
@export var measured: String = ""
@export var price: int = 0
## Reihenfolge in der App
@export var order: int = 0
## Diese Erweiterung (id) muss vorher fertig sein (leer = keine)
@export var requires: String = ""
