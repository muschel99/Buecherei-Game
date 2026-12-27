extends Node
## Zentrale Spiel-Einstellungen.
##
## Dieses Script ist ein "Autoload": Godot lädt es beim Spielstart automatisch,
## und jedes andere Script kann darauf zugreifen, z. B. mit GameConfig.walk_speed.
## Hier kannst du Werte gefahrlos ändern, um das Spielgefühl anzupassen.


# --- Spielfigur: Bewegung ---

## Laufgeschwindigkeit in Metern pro Sekunde (gemütliches Schlendern ≈ 2.5).
var walk_speed: float = 2.6
## Laufgeschwindigkeit beim schnellen Laufen (Umschalttaste gedrückt halten).
var sprint_speed: float = 4.85
## Wie sanft zwischen normalem und schnellem Laufen gewechselt wird
## (Meter pro Sekunde, um die sich das Tempo pro Sekunde ändern darf; kleiner = sanfter).
var sprint_blend_rate: float = 3.5
## Wie schnell die Figur auf volle Geschwindigkeit kommt (höher = direkter).
var acceleration: float = 9.0
## Wie schnell die Figur wieder stehen bleibt (höher = abrupter).
var deceleration: float = 11.0
## Augenhöhe der Kamera über dem Boden in Metern.
var eye_height: float = 1.45

# --- Spielfigur: Springen und Hocken ---

## Wie hoch die Figur springt (in Metern). 0.8 reicht für Sessel, Sofa und Tisch.
var jump_height: float = 0.8
## Schwerkraft in der Luft im Verhältnis zur normalen (kleiner = weicher, schwebender Sprung).
## Gilt beim Springen und Fallen, damit sich beides gemütlich anfühlt.
var air_gravity_scale: float = 0.7
## Augenhöhe in der Hocke (in Metern über dem Boden).
var crouch_eye_height: float = 0.85
## Körperhöhe in der Hocke (in Metern) – so niedrig kann man sich bücken.
var crouch_body_height: float = 1.0
## Laufgeschwindigkeit in der Hocke (Meter pro Sekunde).
var crouch_speed: float = 1.3
## Wie schnell sich die Kamera beim Hocken senkt und hebt (Meter pro Sekunde).
var crouch_transition_speed: float = 3.0
## Augenhöhe im Sitzen, gemessen über der Sitzfläche (in Metern).
var seated_eye_height: float = 0.62
## Wie lange das Hinsetzen bzw. Aufstehen dauert (in Sekunden).
var sit_transition_time: float = 0.6


# --- Spielfigur: Kamera und Maus ---

## Mausempfindlichkeit in Grad pro Pixel Mausbewegung.
var mouse_sensitivity: float = 0.12
## true = Maus nach oben schaut nach unten (wie in Flugsimulatoren).
var invert_mouse_y: bool = false
## Wie weit man maximal nach oben/unten schauen kann (in Grad).
var max_look_angle: float = 85.0
## Sichtfeld der Kamera nach oben/unten in Grad (größer = mehr Weitwinkel) – gilt, solange das Bild nicht
## zu breit wird (siehe camera_max_horizontal_fov).
var camera_fov: float = 72.0
## Höchstens so breit (in Grad, von links nach rechts) darf das Sichtfeld werden – je Stufe der
## Einstellung „Sichtfeld“ (Eng, Normal, Weit). Auf breiten Bildschirmen (21:9, 32:9) wird sonst das
## Bild an den Rändern stark gestreckt (Fischauge); dann wird stattdessen oben/unten etwas weniger gezeigt.
var camera_max_horizontal_fov: Array[float] = [88.0, 98.0, 108.0]
## Stärke des sanften Kopfwippens beim Laufen in Metern (0 = aus).
var head_bob_amount: float = 0.02
## Schritte je Sekunde beim Gehen und beim Rennen (seit Etappe 6f; bestimmt Schrittgeräusch und Kamerawippen –
## ersetzt das frühere head_bob_frequency)
var footstep_rate_walk: float = 2.2
var footstep_rate_sprint: float = 2.67


# --- Interaktion ---

## Bis zu dieser Entfernung (in Metern) kann man Dinge mit E benutzen.
var interaction_distance: float = 2.5
## Größere Reichweite für schwer erreichbare Dinge wie Deckenlampen (in Metern).
var long_interaction_distance: float = 4.0
## Dauer, in der eine Lampe sanft an- oder ausgeht (in Sekunden).
var light_fade_time: float = 0.35
## Dauer, in der eine Kerzen- oder Laternenflamme erlischt bzw. aufflammt (in Sekunden).
var flame_fade_time: float = 0.6
## Funken über einem Kaminfeuer (seit Etappe 6f): wie viele gleichzeitig, wie lange einer glüht (Sekunden), wie
## schnell er aufsteigt (m/s) – so gewählt, dass sie unter der Decke der Brennkammer verglühen
var fire_spark_amount: int = 12
var fire_spark_lifetime: float = 0.7
var fire_spark_speed: float = 0.32
## So stark flackert das Licht einer Flamme (Kerze, Laterne, Kamin; 0 = ruhig, 0,12 = sanft) – seit Etappe 6d
var flame_light_flicker: float = 0.12
## Soll der Lichtschalter auch Kerzen und Laternen mitschalten? (Standard: nur elektrische Lampen)
var light_switch_includes_flames: bool = false
## So lange muss man E gedrückt halten (z. B. am Regal: Regal-Menü öffnen), in Sekunden.
var interact_hold_time: float = 0.45
## So lange muss man die linke Maustaste gedrückt halten, um am Regal alle passenden
## getragenen Bücher einzuräumen (in Sekunden). Kürzer = ein Buch abstellen.
var place_all_hold_time: float = 0.5
## So weit öffnet sich die Eingangstür (in Grad).
var door_open_angle: float = 90.0
## So lange dauert das Öffnen bzw. Schließen der Tür (in Sekunden).
var door_open_time: float = 0.9


# --- Raum ---

## Raumhöhe vom Boden bis zur Decke in Metern (vorher 3,0 m). Wände, Decke, Wandabschnitte
## und Deckenbelag passen sich beim Start daran an. Am besten ein Vielfaches von 1/3 m nahe
## dem Wunschwert wählen – muss aber nicht.
var room_height: float = 3.2

## Eckladen (seit Etappe 4a): So weit (in Metern) ist die vordere linke Ecke abgeschrägt –
## dort sitzt die schräge Eingangswand mit der Ladentür. Dieser Wert legt fest, welcher
## Bereich im Raum bebaubar ist: die abgeschnittene Ecke bleibt frei (dort lässt sich nichts
## aufstellen). Die sichtbare Wand, die Fenster und die Tür sind in
## scenes/rooms/ground_floor_room.tscn für genau diesen Wert (2,0 m) gebaut – änderst du ihn
## stark, solltest du die Wand dort entsprechend anpassen.
var corner_cut: float = 2.0

## Obergeschosse über dem Laden (seit Etappe 4c): So viele Etagen hat das Haus über dem
## Erdgeschoss. Vorerst sind sie nur eine geschlossene Außenhülle mit Fenster-Platzhaltern
## (nicht betretbar); später lassen sie sich als Etage freischalten. 0 = Dach direkt über dem
## Laden. Gebaut werden sie von scripts/rooms/upper_floors.gd.
var upper_floor_count: int = 1
## Höhe eines Obergeschosses in Metern (vom eigenen Fußboden bis zum nächsten, also mit Decke).
var upper_floor_height: float = 3.0

## Tiefe der inneren Fensterbänke (seit Etappe 4d) in Metern, gemessen von der Scheibe bis
## zur vorderen Kante. Die Wand ist 0,2 m dick, die Scheibe sitzt in der Mitte: Bei 0,32 m
## ragt die Fensterbank also 0,22 m in den Raum. Davon sind gut 25 cm Ablage für Deko und
## Bücher. Das Fenster selbst bleibt gleich groß.
var window_sill_depth: float = 0.32


# --- Draußen: Straße, Gasse, Platz und Eingangstreppe (Etappe 4d) ---
# Alle Maße in Metern. Gebaut wird alles beim Start von den Scripts in scripts/world/
# (Übersicht der Lage: StreetLayout). Der Ladenboden bleibt auf Höhe 0 – stattdessen liegt
# draußen alles um shop_floor_rise tiefer. So bleiben Möbel, Bücher und Deko genau an ihrem
# Platz, und der Raum ist innen unverändert.

## So viel höher als der Gehweg liegt der Ladenboden.
var shop_floor_rise: float = 0.5
## Zahl der Stufen vor dem Podest (das Podest selbst ist die oberste Stufe). Alle Stufen
## sind gleich hoch: shop_floor_rise / (entrance_step_count + 1).
var entrance_step_count: int = 3
## Tiefe jeder Stufe vorn (Auftritt).
var entrance_step_depth: float = 0.28
## Breite jeder Stufe an den beiden Seiten. Die ganze Treppe ist genau so breit wie die
## schräge Wand; das Podest ist darum so breit wie die Wand minus die seitlichen Stufen
## (bei 3 Stufen à 0,2 m: etwa 1,8 m – breiter als der Türrahmen).
var entrance_side_step_depth: float = 0.2
## Tiefe des Podests vor der Tür.
var entrance_podium_depth: float = 0.7
## So weit steht der Sockel des Hauses unten vor der Wand.
var plinth_proud: float = 0.03

## Gehweg vor der Bücherei (von der Hauswand bis zur Bordsteinkante; seit der Nachbesserung 3 von 6h 30 % breiter, damit
## Paare nebeneinander gehen – die Straße blieb gleich breit, die Häuser gegenüber rückten nach außen).
var sidewalk_width: float = 3.38
## Gehweg auf der gegenüberliegenden Straßenseite (ebenfalls 30 % breiter).
var opposite_sidewalk_width: float = 2.73
## Fahrbahn (seit Etappe 4e etwa 50 % breiter als vorher, Gehwege etwa 30 %).
var street_width: float = 5.1
## So viel tiefer als der Gehweg liegt die Fahrbahn (Höhe des Bordsteins).
var curb_height: float = 0.12
## Welches Straßenende geradeaus weiterläuft (seit Etappe 4e; das andere biegt ab):
## "east" = die Seite, wo die Nachbarhäuser bündig neben der Bücherei stehen (Standard),
## "west" = die Seite mit der Gasse und den zurückversetzten Häusern.
var straight_street_end: String = "east"
## Am geraden Ende (seit Etappe 4f): So viele Meter hinter dem Ende der festen Nachbarhäuser
## steht die unsichtbare Grenze quer über Straße und Gehwegen (bis dahin kann man laufen).
var straight_bound_offset: float = 6.0
## Am geraden Ende (seit Etappe 4f rund): So viele Meter hinter der Grenze beginnt die Kurve, in
## der die Straße um 90° zur Bücherei-Seite hin abbiegt (Radius in der Straßenmitte). Danach
## läuft sie noch straight_side_street_length Meter weiter bis zu quer stehenden Häusern.
## Innen in der Kurve steht ein Eckhaus mit abgeschrägter Ecke (straight_corner_house).
## So gewählt, dass man von der Grenze aus gerade eben nicht um die Kurve schauen kann (das
## Ende der Seitenstraße bleibt immer verdeckt).
var straight_street_length: float = 8.0
## Seit der Nachbesserung 3 von 6h (Gehwege 30 % breiter, die Häuser gegenüber rückten nach außen): so viel später (m)
## beginnt die Kurve am geraden Ende – das Eckhaus innen bleibt so, wo es war; die Reihe gegenüber endet weiter an der
## alten Stelle, von dort folgen die Häuser außen der Kurve.
var straight_curve_delay: float = 0.78
var straight_curve_radius: float = 8.0
## (seit der Nachbesserung 3 von 6h 12 m und ein Haus mehr außen: vom breiteren Gehweg gegenüber sieht man an der
## Grenze weiter in die Seitenstraße hinein; so schließen die Häuser lückenlos aneinander)
var straight_side_street_length: float = 12.0
var straight_corner_house: String = "corner_90"
## Am abbiegenden Ende (seit Etappe 4f): Die Straße läuft geradeaus weiter und macht
## gate_bend_offset Meter hinter den festen Nachbarhäusern eine sanfte Kurve (Winkel in Grad,
## Radius in der Straßenmitte) von der Bücherei-Seite weg. gate_approach_length Meter nach
## der Kurve steht quer das Torhaus. So gewählt, dass man das Torhaus von der Ladentür aus zu
## etwa 80 % sieht (der Rest verschwindet hinter dem Eckhaus innen in der Kurve,
## gate_corner_house). Laufen kann man bis an den Bogen des Torhauses.
var gate_bend_offset: float = 9.5
var gate_bend_angle: float = 30.0
## (seit der Nachbesserung 3 von 6h 0,78 m kleiner: so bleibt die Kurve der Hausfronten auf der Bücherei-Seite genau, wo
## sie war, obwohl der Gehweg breiter wurde – die Straßenmitte rückte um so viel zur Innenseite)
var gate_bend_radius: float = 11.22
var gate_approach_length: float = 4.0
var gate_corner_house: String = "corner_30"
## Torhaus am abbiegenden Ende: Haustyp (Szene scenes/world/houses/<id>.tscn, Breite und
## Bogen siehe dort). Hinter dem Bogen läuft die Straße noch so viele Meter geradeaus, biegt
## dann in einer Kurve (Radius in der Straßenmitte, Winkel in Grad) weiter in dieselbe Richtung ab und
## läuft danach noch ein Stück weiter bis zu quer stehenden Häusern. Gehwege hinter dem Bogen:
## gate_sidewalk_width (unter dem Bogen sind sie schmaler, so breit, wie der Bogen erlaubt).
var gatehouse_type: String = "gatehouse"
var gate_road_before_curve: float = 1.5
var gate_curve_radius: float = 9.0
var gate_curve_angle: float = 90.0
var gate_road_after_curve: float = 6.0
var gate_sidewalk_width: float = 1.6
## Kleiner Park statt Häusern (Testrunde nach Etappe 8d, Wunsch der Entwicklerin: „in der Stadt ist kein Platz für Bäume –
## hinter dem Torhaus ein oder zwei Häuser durch einen kleinen Park ersetzen“). Haus (Gruppe/Name wie in houses.tscn) → sein
## bisheriger Haustyp: Dort steht kein Haus mehr, geplant wird der Platz aber weiter mit diesem Typ (HousesLayout), damit die
## Nachbarn bleiben, wo sie sind. Den Park baut tools/blender/build_storybook_park.py (Lage aus export_layout).
var street_parks: Dictionary = {"GateStreet/BehindOuter4": "terrace_45", "GateStreet/BehindOuter5": "terrace_45"}

## Gasse neben der Bücherei (an der Seite mit der Schräge): Breite und begehbare Tiefe.
var alley_width: float = 2.8
var alley_depth: float = 18.0
## Garten am Ende der Gasse (seit Etappe 4g): so weit reicht er seitlich über die Gasse hinaus
## (zur Seite des Nachbarhauses) und so tief ist er (das letzte Stück der Gasse).
var alley_garden_extra_width: float = 3.2
var alley_garden_depth: float = 6.0
## Höhe der Hauswände entlang der Gassen (Rückseiten der Häuser, seit Etappe 4g).
var alley_wall_height: float = 7.0
## Torbogen mit Gartentor in der Gasse (seit Zettel 04b der Oase, AlleyGate): so weit hinter der Rückwand der Bücherei stehen die
## Vorderseiten der Pfeiler (m; an der Ecke stehen Sockel, Gesimsband und Schildbalken der Fassade bis 12 cm vor). Ändert sich das,
## auch das Efeu-Loch am Pub (build_storybook_pub.py, ARCH_HOLE) anpassen.
var alley_gate_setback: float = 0.13
## Hat die Spielfigur das Tor zugemacht, geht es für Spaziergänger und Katzen auf, die so nah davor oder dahinter sind (m), und
## so lange nach dem Letzten wieder zu (Sekunden); so lange dauert das Auf- bzw. Zugehen (Sekunden).
var alley_gate_reach: float = 2.2
var alley_gate_hold_time: float = 1.5
var alley_gate_swing_time: float = 1.1
## Der große Garten hinter Bücherei und Pub (seit Etappe 8d, „Die Oase hinter der Bücherei“, Skizze der Entwicklerin; x/z
## unter "Outside", + x = Richtung Modeladen). Nur durch die Gasse erreichbar (keine Türen anderer Häuser). Rechts endet er an der
## Gartenmauer hinter dem Pub-Nachbarn (Kante = rechte Seite des Pubs), links an einer Mauer bei backyard_left_x, hinten bei
## backyard_back_wall_z; vorn liegen die Rückseiten der Häuser. Gartenmauern so hoch (m).
var backyard_left_x: float = 10.2
## Deko auch in der Gasse (seit der Testrunde nach 8d, Wunsch der Entwicklerin): ein Streifen entlang der rechten Seitenwand der
## Bücherei (x/z unter Main: x ab der Wand nach außen, z von kurz hinter der Mündung bis vor den Blumentopf an der hinteren Ecke);
## daneben bleibt der Weg in den Garten frei (Gasse 2,8 m breit).
var outdoor_alley_strip: Rect2 = Rect2(-4.05, -1.6, 0.85, 4.9)
var backyard_back_wall_z: float = 24.0
var backyard_wall_height: float = 2.6
## Bach (seit der Testrunde nach 8d im Bogen): Mittellinie von links vorn (Tunnel in der linken Mauer) nach rechts hinten (Tunnel
## in der rechten Mauer) – die ersten und letzten Punkte liegen in den Tunneln; das Modell rundet die Linie. Breite (m).
## Bach (seit dem Lageplan der Entwicklerin nach der Testrunde 8d): kommt vorn links aus dem Tunnel, läuft im Bogen nach hinten,
## genau vor der Haustür des Häuschens vorbei (parallel zu seiner Vorderseite, unter der Brücke hindurch) und hinten rechts in der
## Ecke in den Tunnel – auf der Bücherei-Seite bleibt eine große Wiese für Deko und den Glasanbau.
var backyard_stream: PackedVector2Array = PackedVector2Array([Vector2(12.6, 7.6), Vector2(10.2, 7.6), Vector2(8.6, 8.6),
	Vector2(7.6, 10.6), Vector2(7.0, 13.0), Vector2(6.3, 15.2), Vector2(5.2, 16.74), Vector2(4.07, 17.87), Vector2(2.95, 19.0),
	Vector2(1.2, 20.2), Vector2(-1.5, 21.1), Vector2(-4.5, 21.7), Vector2(-8.0, 22.3), Vector2(-11.6, 22.6), Vector2(-14.0, 22.7)])
var backyard_stream_width: float = 1.3
## Bachbett (seit dem Feinschliff am Garten, Wunsch der Entwicklerin: durchsichtiges Wasser, Steine am Grund): Wasserspiegel (m über
## dem Gehweg, knapp unter dem Rasen) und tiefste Stelle des Betts in der Mitte (m unter dem Rasen). Das Modell baut die Mulde mit
## Kies und Kieseln (tools/blender/build_storybook_backyard.py über export_layout).
var backyard_water_level: float = -0.03
var backyard_stream_depth: float = 0.26
## Wasser (assets/materials/stream_water.tres, Shader stream_water.gdshader): Farben und Wellen stehen im Material.
## Fische im Bach (StreamFish): so viele, so tief unter dem Wasserspiegel (m), Geschwindigkeit beim Schwimmen (m/s, von … bis),
## Pause dazwischen (s, von … bis); ab und zu schwimmt einer in einen Tunnel und bleibt eine Weile weg (Chance je Strecke, s weg).
var stream_fish_count: int = 2
## Seerosen im Bach (seit der Design-Runde „22 Verbesserungen“, WaterLilies): Plätze (x/z unter „Outside“; sie werden auf den Bach
## geschoben, die Seite der Mitte bleibt), Blätter je Grüppchen (von … bis), Blüten je Grüppchen (von … bis; im Herbst jede zweite).
## Nicht an der Brücke und nicht an den Gartenmauern (dort lässt das Spiel einen Platz aus).
var stream_lily_spots: Array[Vector2] = [Vector2(7.75, 11.9), Vector2(-3.0, 21.75), Vector2(-9.8, 22.1)]
var stream_lily_pads: Vector2i = Vector2i(3, 5)
var stream_lily_flowers: Vector2i = Vector2i(1, 2)
## Libellen über dem Bach (Dragonflies): so viele im Sommer, so viele im Herbst; nur bei Sonne oder heiterem Wetter zwischen diesen
## Uhrzeiten (h); Fluggeschwindigkeit (m/s, von … bis), Flughöhe über dem Wasser (m, von … bis), Chance, sich auf ein
## Seerosenblatt zu setzen.
var dragonfly_count: int = 3
var dragonfly_autumn_count: int = 1
var dragonfly_hours: Vector2 = Vector2(10.0, 18.5)
var dragonfly_speed: Vector2 = Vector2(1.4, 2.6)
var dragonfly_height: Vector2 = Vector2(0.2, 0.8)
var dragonfly_rest_chance: float = 0.25
## Sonnenglitzer auf dem Bach (seit der Design-Runde „22 Verbesserungen“): winzige Funken, wo die Wellen die Sonne zur Kamera
## spiegeln – nur bei Sonne (nachts, bei Regen, Nebel und dichten Wolken keins). Stärke (0 = aus).
var stream_glint: float = 1.0
var stream_fish_depth: float = 0.1
var stream_fish_speed: Vector2 = Vector2(0.18, 0.5)
var stream_fish_pause: Vector2 = Vector2(1.5, 6.0)
var stream_fish_tunnel_chance: float = 0.12
var stream_fish_away: Vector2 = Vector2(25.0, 70.0)
## Glühwürmchen nachts im Garten (Fireflies): Schwärme (Mitte x/z unter „Outside“, Halbmesser m), Glühwürmchen je Schwarm, Höhe über
## dem Boden (m, von … bis); sie leuchten ab DayCycle.night > fireflies_from (0 = Tag … 1 = Nacht).
## Zwei Schwärme am Bach und einer am Baum mit der Rundbank; die an der Brücke (3.2, 15.4) und am Glasanbau (-0.5, 10.5) sind seit
## der Testrunde nach Zettel 04 der Oase weg (Wunsch der Entwicklerin: „sieht überladen aus“).
var fireflies_swarms: Array[Vector3] = [Vector3(-3.5, 20.0, 1.8), Vector3(8.2, 11.0, 1.4), Vector3(-9.0, 12.0, 1.5)]
var fireflies_per_swarm: int = 22
var fireflies_height: Vector2 = Vector2(0.3, 1.6)
var fireflies_from: float = 0.55
## Großer Gartenbaum mit der Rundbank (x/z unter „Outside“; seit dem Lageplan der Entwicklerin nahe an der Rückseite des Pubs –
## vorher in der Mitte des alten Hofs am Ende der Gasse)
var backyard_tree: Vector2 = Vector2(-9.4, 9.4)
## Große Wiese vor dem Bach (x/z): dort picken auch Vögel und streifen Katzen umher (Leben im ganzen Garten); seit dem Glasanbau
## beginnt sie hinter seinen Stufen
var backyard_open_lawn: Rect2 = Rect2(-5.0, 9.1, 8.5, 3.5)
## Holzbrücke über den Bach: Mitte (x/z), Richtung über den Bach (Grad um die Hochachse, 0 = nach +z), Länge, Breite, Höhe der
## Wölbung in der Mitte (m).
## Brücke: führt direkt auf die Veranda des Häuschens (ihr Ende liegt vor der Steinstufe)
var backyard_bridge_center: Vector2 = Vector2(4.07, 17.87)
var backyard_bridge_turn: float = 45.0
var backyard_bridge_size: Vector3 = Vector3(3.2, 1.1, 0.32)
## Holzhäuschen (Zettel 05; nach dem Lageplan der Entwicklerin): übers Eck in der hinteren linken Gartenecke, die Gartenmauern
## stoßen an seine Seitenwände (keine Lücken), die Veranda zeigt zum Bach – Mitte (x/z), Grundfläche (Breite, Tiefe; größer, damit
## man genug Platz zum Einrichten hat), Drehung (Grad um die Hochachse; 45 = Vorderseite schräg zum Garten). Mauern ragen so weit
## (m) in die Seitenwand hinein, dass keine Fuge bleibt.
var backyard_cottage_center: Vector2 = Vector2(7.8, 21.6)
var backyard_cottage_size: Vector2 = Vector2(5.8, 4.4)
var backyard_cottage_turn: float = 45.0
var backyard_wall_into_cottage: float = 0.25
## Glasanbau (Wintergarten) hinter der Bücherei (Etappe 8d, Zettel 03 der Oase; seit dem Umbau nach der Testrunde, Wunsch der
## Entwicklerin: ebenerdig, größer, 1 m zur Seite, mit der Ecke des Hinterzimmers darin, zwei abgeschrägte Ecken, Walmdach, Tür
## auf der schrägen Ecke zur Gasse). Maße im Raum des Ladens (m): Außenkanten links/rechts (x), Tiefe ab der Rückwand der
## Bücherei bis zur Außenkante der Vorderwand, Schenkel der abgeschrägten Ecken; Durchgang in der Ladenrückwand: Mitte (x) und
## lichte Breite (oben ein flacher Bogen). Das Modell baut tools/blender/build_storybook_conservatory.py (Maße über
## export_layout); Raum, Türen, Stufen und Kollision setzt scripts/rooms/conservatory.gd. Der Boden liegt auf Höhe des Gartens,
## vom Durchgang führen halbrunde Stufen hinunter. Seit der Testrunde nach Zettel 04 der Oase größer (Wunsch der Entwicklerin:
## mehr Platz zum Einrichten und für Gäste): rechts bis an die Außenkante des Hinterzimmers (6,83), 0,9 m tiefer in den Garten.
var conservatory_x: Vector2 = Vector2(-1.85, 6.83)
var conservatory_depth: float = 5.0
var conservatory_chamfer: float = 1.2
var conservatory_passage_x: float = 0.5
var conservatory_passage_width: float = 2.4
## Weiches Tageslicht für Möbel im Glasanbau (Anteil von window_daylight_energy; der Bau selbst hat das Himmelslicht wie draußen)
var conservatory_daylight: float = 1.0
## Kleine Gasse in der Häuserreihe gegenüber (seit Etappe 4f), damit die lange Front nicht so
## einheitlich wirkt: Mitte (x, 0 = Mitte der Bücherei, + = Richtung gerades Straßenende),
## Breite und Tiefe (8 m = bis zur Rückseite der Häuser; dort Mauer mit Tor). Breite 0 = keine.
var opposite_alley_x: float = 4.2
var opposite_alley_width: float = 1.8
var opposite_alley_depth: float = 8.0
## Hinter dem Ende der kleinen Gasse gegenüber geht es (nur zum Anschauen, seit Etappe 4g)
## noch so weit zwischen Steinbögen weiter – bis zu einer Tür, aus der Passanten kommen.
var opposite_alley_back_depth: float = 13.0
## Unsichtbare Grenze in der Bogengasse: so weit vor der Tür ganz hinten (m)
var opposite_alley_bound_before_door: float = 3.0
## Passanten erscheinen in Gassen nur, wenn die Spielfigur mindestens so weit weg ist (m)
var passerby_spawn_player_distance: float = 7.0

## Häuser (seit Etappe 4e): Jedes Haus ist ein Haustyp = eine Szene mit festen Maßen in
## scenes/world/houses/<id>.tscn (z. B. "terrace_50", "pub"). Die Häuser selbst stehen fest in
## scenes/world/houses.tscn – nach Änderungen hier neu erzeugen (siehe docs/ASSET_GUIDE.md,
## Abschnitt „Außenwelt“).
## Nachbarhäuser auf der Bücherei-Seite, von der Bücherei nach außen gezählt: neben der
## Bücherei (bündig mit ihrer Vorderwand) und hinter der Gasse (zurückversetzt – ihre
## Vorderkante liegt genau dort, wo die schräge Wand auf die Seitenwand an der Gasse trifft).
var neighbor_house_types: Array[String] = ["fashion_shop", "terrace_55"]
var alley_house_types: Array[String] = ["pub", "terrace_50"]
## Dieses Haus steht gegenüber, möglichst genau vor der Ladentür der Bücherei ("" = keins).
var opposite_feature_house: String = "residential"
## Aus diesen Reihenhaus-Typen werden alle übrigen Häuserreihen lückenlos zusammengesetzt.
var terrace_house_types: Array[String] = ["terrace_50", "terrace_45", "terrace_55", "terrace_60"]
## Häuser werfen bis zu dieser Entfernung (von der Bücherei-Tür) Schatten. Seit Etappe 4g
## werfen alle Häuser an der Straße Schatten (Wunsch: Schatten so weit wie die Straße).
var house_shadow_distance: float = 120.0


# --- Leben auf der Straße (Etappe 5a) ---
# Passanten, Fahrräder, Autos und der Lieferwagen (scripts/street_life/, Knoten
# "Outside/StreetLife"). Grundregel: Niemand erscheint oder verschwindet sichtbar – nur an
# festen Orten außer Sicht und nur, wenn man gerade nicht hinsieht. Startwerte: ruhig und
# gemütlich, keine volle Innenstadt. Draußen wird nichts gespeichert (außer der laufenden
# Lieferung).

## Straßenleben ein- oder ausschalten (aus = leere Straße, die Kartons kommen wie früher ohne
## Lieferwagen).
var street_life_enabled: bool = true
## Weiche Bewegung zwischen den Physik-Schritten (seit der Überarbeitung, gegen Mikroruckler): Spielfigur,
## Passanten, Fahrzeuge und Tiere werden in jedem Bild zwischen ihren letzten beiden Lagen gezeigt
## (MotionSmoother). false = wie früher (alles springt im Physik-Takt).
var smooth_motion: bool = true
## Ruckel-Protokoll (HitchLog): Bilder, die länger dauern als so viele Sekunden, werden mit Ursache nach
## user://hitches.log geschrieben (Fedora: ~/.local/share/godot/app_userdata/Cozy Bücherei/hitches.log).
var hitch_log_enabled: bool = true
var hitch_log_threshold: float = 0.05
## Wie belebt die Straße ist (1 = normal, 0.5 = halb so viele, 2 = doppelt so viele). Gilt für
## Passanten, Fahrräder und Autos. Später hängt das zusätzlich von der Tageszeit ab
## (StreetLife.activity()).
var street_activity: float = 1.0

## So viele Passanten sind höchstens gleichzeitig unterwegs (auf der ganzen Straße).
var passerby_count: int = 12
## Abstand zwischen zwei neuen Passanten (Sekunden, zufällig zwischen den beiden Werten; seit der Nachbesserung von 6h
## belebter: 12 statt 8 gleichzeitig, öfter neue).
var passerby_spawn_interval: Vector2 = Vector2(2.5, 7.0)
## Gehtempo (m/s, jeder Passant zufällig dazwischen; die Spielfigur geht 2,6).
var passerby_speed_range: Vector2 = Vector2(0.95, 1.45)
## Größe der Passanten (1 = 1,72 m, jeder zufällig dazwischen).
var passerby_height_range: Vector2 = Vector2(0.92, 1.08)
## Wie oft jemand vor einem Schaufenster stehen bleibt (0 = nie, 1 = jeder, der vorbeikommt)
## und wie lange (Sekunden, zufällig dazwischen).
var passerby_window_chance: float = 0.3
var passerby_window_time: Vector2 = Vector2(3.0, 8.0)
## Wie oft jemand über die Straße geht (0 = nie, 1 = jeder).
var passerby_cross_chance: float = 0.3
## Wie oft jemand aus der kleinen Gasse gegenüber kommt bzw. in sie hineingeht (0 = nie,
## 1 = jeder). Seit Etappe 4g seltener.
var passerby_alley_chance: float = 0.07
## Wie oft jemand, der an der Gasse neben der Bücherei vorbeikommt, in den Garten geht und sich
## eine Weile auf die runde Bank unter dem Baum setzt (seit Etappe 4g) – und wie lange (Sekunden).
var passerby_garden_chance: float = 0.06
var passerby_garden_time: Vector2 = Vector2(20.0, 50.0)
## Bänke an der Straße und Stühle vor dem Pub (StreetSeat, seit Etappe 5c): wie oft sich jemand, der
## daran vorbeikommt, hinsetzt – und wie lange (Sekunden).
var passerby_seat_chance: float = 0.3
var passerby_seat_time: Vector2 = Vector2(15.0, 40.0)
## Vor den Schaufenstern dieser Haustypen bleiben Passanten stehen (dazu die Punkte unter
## "Outside/StreetLife/WindowSpots" in der Hauptszene, z. B. vor dem Fenster der Bücherei).
var passerby_window_house_types: Array[String] = ["fashion_shop", "pub"]
## Szenen der Passanten (eigene Figuren hier eintragen, mehrere = abwechselnd; siehe
## docs/ASSET_GUIDE.md, „Eigene Passanten“).
var passerby_scenes: Array[String] = ["res://scenes/street_life/passerby_chibi.tscn"]

## --- Anwohner und Türen (seit Etappe 6i) ---
## Türen an Häusern und Läden: Öffnungswinkel (Grad), Dauer des Auf- und Zuschwingens (s), so lange bleibt sie nach dem
## Letzten noch offen (s), Lautstärken (dB) und so lange (s) läuft die Hand-zur-Tür-Bewegung höchstens.
var house_door_open_angle: float = 98.0
var house_door_swing_time: float = 0.75
var house_door_hold_time: float = 0.6
var house_door_volume_db: float = -6.0
var house_door_bell_volume_db: float = -9.0
## Abschnitt der Animationen door_in/door_out mit der Hand an der Tür: Anfang (s), Länge (s).
var house_door_clip_in: Vector2 = Vector2(2.3, 1.5)
var house_door_clip_out: Vector2 = Vector2(0.3, 1.5)
## So weit vor der Türmitte steht man draußen (m), so weit dahinter ist man drinnen (m).
var house_door_front_step: float = 0.95
var house_door_inside_step: float = 0.95
## Wie viele Anwohner es gibt (zusätzlich zu den Passanten; jeder wohnt in einem anderen Haus) und wie lange sie im Haus
## bleiben, bevor sie wieder etwas unternehmen (Sekunden).
var resident_count: int = 7
var resident_home_time: Vector2 = Vector2(8.0, 30.0)
## Was sie dann tun (Gewichte): "errand" = aus dem Haus gehen und später wiederkommen, "water" = Blumen gießen,
## "sweep" = vor der Tür fegen, "window" = aus dem Fenster schauen.
## Seit Testrunde 7b ohne Gießen ("water") und Fegen ("sweep") – Wunsch der Entwicklerin (die Bewegungen bleiben im Code).
var resident_activity_weights: Dictionary = {"errand": 3.0, "window": 2.0}
## Unterwegs (Sekunden, bis sie wieder heimkommen), Dauer der Arbeiten und des Fensterblicks.
var resident_away_time: Vector2 = Vector2(20.0, 60.0)
var resident_water_time: Vector2 = Vector2(9.0, 16.0)
var resident_sweep_time: Vector2 = Vector2(8.0, 14.0)
var resident_window_time: Vector2 = Vector2(18.0, 40.0)
## Gießen: Abschnitt der Animation "water" (s), der hin und her läuft (der Arm mit der Kanne wiegt sich).
var chore_water_hold: Vector2 = Vector2(1.4, 4.0)
## Gegenstände in der Hand: Modelle und wie sie in der rechten Hand liegen (Lage/Drehung relativ zum Handknochen).
var passerby_prop_models: Dictionary = {"can": "res://assets/models/characters/props/watering_can.glb",
	"broom": "res://assets/models/characters/props/broom.glb", "mug": "res://assets/models/characters/props/mug.glb",
	"cup": "res://assets/models/characters/props/tea_cup.glb", "cake": "res://assets/models/characters/props/cake_plate.glb",
	"book": "res://scenes/street_life/props/held_book.tscn", "card": "res://scenes/street_life/props/library_card.tscn",
	"lantern": "res://scenes/street_life/props/hand_lantern.tscn"}
## Hand-Achsen: +y Finger, +z Handrücken (Handfläche -z), Daumen rechts -x: Kanne hängt unter der Hand, Tülle in Fingerrichtung.
var passerby_prop_hold: Dictionary = {
	"can": {"pos": Vector3(0.0, 0.07, -0.02), "basis": Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), "scale": 0.8},
	# Laterne am Drahtbügel (Lichterfest): hängt in den Fingern, HandLantern hält sie senkrecht
	"lantern": {"pos": Vector3(0.0, 0.075, -0.02), "basis": Basis.IDENTITY, "scale": 1.0},
	# Becher/Tasse am Henkel (seit dem zweiten Nachtest der Überarbeitung): Henkel (+z des Modells) in den gekrümmten Fingern, zum
	# Handgelenk hin; der Becher steht aufrecht (oben = Daumen, -x) jenseits der Finger. Vorher hing er neben der Faust.
	"mug": {"pos": Vector3(0.045, 0.12, -0.02), "basis": Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), "scale": 1.0},
	"cup": {"pos": Vector3(0.045, 0.12, -0.02), "basis": Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), "scale": 1.0},
	"cake": {"pos": Vector3(-0.02, 0.05, -0.05), "basis": Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), "scale": 0.5},
	# Kuchengabel (ChibiPasserbyModel.make_fork; seit der Testrunde nach 8d nach dem Foto der Entwicklerin): quer in der Hand – sie
	# liegt in der Mulde zwischen Daumen und Zeigefinger, das Stielende ragt über den Handrücken (+z) hinaus, die Zinken kommen auf
	# der Seite der Handfläche (-z) zwischen Daumenspitze und Zeigefinger heraus; Daumen oben drauf, Zeigefinger darunter eingerollt
	"fork": {"pos": Vector3(-0.019, 0.045, 0.05), "basis": Basis(Vector3(0.094, 0.936, 0.338), Vector3(-0.2506, 0.3509, -0.9023),
		Vector3(-0.963, 0.0, 0.2676)), "scale": 1.0},
	# Bücherei (seit Etappe 7): Buch flach in der Hand, Leseausweis zwischen Daumen und Fingern
	"book": {"pos": Vector3(0.0, 0.07, -0.035), "basis": Basis.IDENTITY, "scale": 1.0},
	# Leseausweis hinhalten (seit der Testrunde nach 8d, Foto und Beschreibung der Entwicklerin): wie ein Schlüssel zwischen Daumen
	# und der Seite des Zeigefingers, die Karte liegt in Fingerrichtung und ragt zur Handfläche (Hand-Z negativ) heraus. Beim
	# Hinhalten steht der Daumen oben (ChibiGestureModifier._apply_show) – dann liegt die Karte flach, Daumen oben, Finger darunter.
	"card": {"pos": Vector3(-0.031, 0.093, -0.023), "basis": Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), "scale": 1.0},
}

## --- Begegnungen (seit Etappe 6i) ---
## Umarmen zur Begrüßung statt Händeschütteln (Chance, Dauer in Sekunden, Abstand nebeneinander in Metern), nach dem Plaudern ein
## Stück zusammen weitergehen, über die Straße winken (Chance, höchstens so weit versetzt in Metern).
var passerby_hug_chance: float = 0.25
var passerby_hug_time: float = 3.2
var passerby_hug_gap: float = 0.5
var passerby_walk_together_chance: float = 0.3
var passerby_street_wave_chance: float = 0.35
var passerby_street_wave_distance: float = 5.0

## --- Läden (seit Etappe 6i) ---
## Wie oft jemand, der an einem Laden vorbeikommt, hineingeht, wie viele Kunden höchstens drinnen sind, wie lange sie stöbern und
## an der Theke stehen (Sekunden). Tüten je Laden (Teil des Modellnamens → Modell der Tüte).
var shop_visit_chance: float = 0.32
var shop_capacity: int = 2
var shop_browse_time: Vector2 = Vector2(4.0, 10.0)
var shop_counter_time: Vector2 = Vector2(4.0, 8.0)
var shop_bag_models: Dictionary = {"bakery": "res://assets/models/characters/props/shopping_bag_paper.glb",
	"flower": "res://assets/models/characters/props/shopping_bag_tote.glb",
	"fashion": "res://assets/models/characters/props/shopping_bag_tote.glb",
	"tea": "res://assets/models/characters/props/shopping_bag_paper.glb",
	"wool": "res://assets/models/characters/props/shopping_bag_tote.glb"}
## Verkäufer kommen morgens die Straße entlang und gehen abends wieder (seit dem zweiten Nachtest der Überarbeitung): Weg
## hinter der Theke hervor (Punkte im Hausmodell, Blender-Koordinaten x/y – in Blender mit Sichtstrahlen als frei ausgemessen;
## Schlüssel wie bei shop_bag_models) und wie viele Sekunden nach Ladenöffnung/-schluss jeder losgeht (von–bis).
var shop_staff_ways: Dictionary = {
	"bakery": [Vector2(1.1, 3.3), Vector2(1.1, 2.15)],
	"flower": [Vector2(1.0, 3.45), Vector2(1.0, 2.2)],
	"tea": [Vector2(-2.05, 2.5), Vector2(-0.75, 2.5)],
	"wool": [Vector2(-0.8, 6.38), Vector2(-0.8, 5.05)],
	"pub": [Vector2(-1.7, 5.02), Vector2(-1.7, 3.45)],
	"fashion": [Vector2(0.35, 4.5), Vector2(0.35, 3.2)],
}
var shop_vendor_stagger: Vector2 = Vector2(2.0, 25.0)
## Verkäuferinnen und Verkäufer: Pause zwischen kleinen Bewegungen (Sekunden) und welche (Gewichte).
var shop_vendor_pause: Vector2 = Vector2(8.0, 22.0)
var shop_vendor_clips: Dictionary = {"look_around": 2.0, "nod_think": 1.0, "stretch_neck": 1.0, "idle_happy": 1.0}
## Pub: feste Gäste (sitzen schon beim Start), Getränk oder Kuchen (Gewichte), Abstand zwischen zwei Schlucken (Sekunden),
## wie oft Besucher sich setzen statt an den Tresen zu gehen, wie lange sie bleiben, Abstand vor dem Sitz beim Hinsetzen (m).
var pub_guest_count: int = 5
var pub_table_weights: Dictionary = {"mug": 3.0, "cup": 2.0, "cake": 2.0}
var pub_sip_interval: Vector2 = Vector2(7.0, 18.0)
var pub_sit_chance: float = 0.8
var pub_visit_time: Vector2 = Vector2(30.0, 75.0)
var pub_seat_front: float = 0.25

## Fahrräder: So viele Sekunden (zufällig dazwischen) vergehen zwischen zwei Fahrrädern, und so
## schnell fahren sie (m/s).
var bike_interval: Vector2 = Vector2(25.0, 70.0)
var bike_speed_range: Vector2 = Vector2(3.4, 4.6)
## Autos: höchstens so viele gleichzeitig, Abstand zwischen zwei Autos (Sekunden) und Tempo (m/s).
var car_count: int = 3
var car_interval: Vector2 = Vector2(30.0, 90.0)
var car_speed: float = 6.0
## Farben der Autos (je Auto zufällig eine).
var car_colors: Array[Color] = [Color(0.55, 0.68, 0.62), Color(0.78, 0.36, 0.3), Color(0.86, 0.8, 0.62),
	Color(0.36, 0.44, 0.58), Color(0.92, 0.9, 0.84), Color(0.42, 0.32, 0.28)]
## Szenen der Fahrzeuge (austauschbar, Anleitung in docs/ASSET_GUIDE.md).
var bike_scene: String = "res://scenes/street_life/cyclist.tscn"
var car_scene: String = "res://scenes/street_life/car.tscn"
## Die Autos auf der Straße (seit Etappe 5b): je Eintrag ein Wagen im Vorrat, der Reihe nach
## (mehr Einträge als car_count: es fahren nur die ersten). Leer = car_scene.
var car_scenes: Array[String] = ["res://scenes/street_life/car_taxi.tscn", "res://scenes/street_life/car_mini.tscn",
	"res://scenes/street_life/car_traveller.tscn"]

## Lieferwagen: Tempo (m/s), Abstand der Kartons beim Ausladen (Sekunden) und Farbe.
var delivery_van_speed: float = 4.5
var delivery_unload_interval: float = 0.55
var delivery_van_color: Color = Color(0.56, 0.74, 0.7)
var delivery_van_scene: String = "res://scenes/street_life/delivery_van.tscn"

## Ab dieser Entfernung (Meter) zeigen Figuren und Fahrzeuge nur noch eine vereinfachte Form
## ohne Bewegung. Schatten werfen sie nur in der Nähe (je Grafikstufe: graphics_presets,
## "street_shadow_distance").
var street_detail_distance: float = 28.0
## Leistung (seit Etappe 6d): die fensterlosen Wände der Bücherei verdecken, was hinter ihnen liegt
## (Occlusion Culling, main.gd; in Häusern mit Fenstern seit 6f keine Verdecker mehr – dort verschwand sonst
## alles hinter dem Glas);
## Pflanzenteile, die niedriger als plant_shadow_min_height (Meter) sind – Blumen in Kästen, Gras,
## kleine Topfpflanzen –, werfen keinen Sonnenschatten (ihr Schatten ist kaum zu sehen, kostet aber
## etwa ein Drittel aller Zeichenaufrufe draußen; 0 = alle Pflanzen werfen Schatten)
var library_occluders: bool = true
var plant_shadow_min_height: float = 0.5
## Geräusche (seit Etappe 6d, Audio-System): Lautstärke der eigenen Schritte und des Automotors (dB,
## zusätzlich zu den Reglern in den Einstellungen)
var footstep_volume_db: float = -10.0
## Landen nach dem Sprung (innen Holz, draußen Stein), Hinsetzen, Rascheln an Pflanzen (seit Etappe 6h)
var land_volume_db: float = -9.0
var sit_down_volume_db: float = -17.0
## Dauergeräusch von Lichtquellen (Kaminfeuer, LightSource.loop_sound; dB, seit der Nachbesserung von 6h dezenter)
var light_loop_volume_db: float = -7.0
var plant_rustle_volume_db: float = -15.0
## Höchstens so oft raschelt es (s) – Spielfigur bzw. Katze
## Efeu an Häusern: so weit (m) um eine ausgemessene Efeu-Stelle raschelt es beim Vorbeigehen
var ivy_rustle_radius: float = 0.4
var plant_rustle_cooldown: float = 0.9
## So nah (m, Abstand zum Rand der Pflanze) muss die Spielfigur an einer Pflanze sein, damit es raschelt
var player_radius_for_plants: float = 0.32
var cat_plant_rustle_cooldown: float = 2.5
## Kerzen und Kamin anzünden/löschen, Kaufen am Tablet („Kaching“)
var candle_sound_volume_db: float = -12.0
var kaching_volume_db: float = -10.0
var car_engine_volume_db: float = -7.0
## Räumliche Geräusche (seit Etappe 6f): bis zu dieser Entfernung (m) volle Lautstärke, danach leiser; ab
## audio_max_distance (m) nicht mehr zu hören (play_at)
var audio_unit_size: float = 3.0
var audio_max_distance: float = 40.0
## Rumpeln der Reifen auf dem Kopfsteinpflaster (vehicles/road_rumble, wird mit dem Tempo lauter; dB bei 9 m/s)
var road_rumble_volume_db: float = -9.0
## Musik (seit Etappe 6f): so viele Sekunden blendet das nächste Stück über das Ende des laufenden (keine Pause)
var music_crossfade: float = 5.0
## Fahrzeuge federn weich (seit Etappe 6c, VehicleModel): Nicken je m/s² Beschleunigung und Neigen je m/s²
## Querbeschleunigung (Bogenmaß), Federhärte und Dämpfung (kleiner = schwingt länger nach), größter
## Lenkeinschlag der Vorderräder; Fahrräder legen sich in Kurven (cyclist_lean_factor, 1 = wie in echt)
var vehicle_pitch_per_accel: float = 0.008
var vehicle_roll_per_accel: float = 0.008
var vehicle_spring: float = 60.0
var vehicle_damping: float = 9.0
var vehicle_max_steer: float = 0.45
var cyclist_lean_factor: float = 0.8
## Fahrzeuge bremsen und klingeln nur für Menschen, die mit dem Körper mindestens so weit (Meter) auf die
## Fahrbahn ragen oder sie überqueren (seit Etappe 6f; wer am Bordstein auf dem Gehweg steht, zählt nicht)
var road_person_margin: float = 0.15
## Rand um das Bild (in Grad), der für die Sichtprüfung noch als „sichtbar“ zählt – so
## erscheint auch knapp neben dem Bildrand niemand (z. B. beim schnellen Umdrehen).
var street_view_margin: float = 12.0


# --- Gestaltungsmodus (Etappe 2) ---

## Dinge an der Tür (Türkranz) rasten in dieser Höhe (Meter über der Unterkante des Türblatts) mittig ein
var door_hang_height: float = 1.55

## Kantenlänge eines Rasterfelds in Metern. Mit eingeschaltetem Einrasten (G)
## rasten Möbel auf diesem Raster ein. 1/9 m (≈ 11,1 cm) = 9 Felder pro Meter.
## So gehen Raumbreite (6 m) und Raumtiefe (8 m) ohne Rest in Abschnitte von
## 3 Feldern (= 1/3 m) auf.
var grid_cell_size: float = 1.0 / 9.0
## Ist das Einrasten beim Start des Spiels eingeschaltet? (Umschalten mit G)
var grid_enabled_at_start: bool = false
## Drehschritt in Grad pro Mausrad-Raste, wenn das Einrasten an ist.
var rotation_step_grid: float = 15.0
## Drehschritt in Grad pro Mausrad-Raste beim freien Platzieren (klein = fast stufenlos).
var rotation_step_free: float = 5.0
## Breite eines Wandabschnitts in Metern (jeder Abschnitt wird einzeln gestrichen).
var wall_segment_width: float = 1.0
## Boden und Decke werden in Abschnitten gestaltet: so viele Rasterfelder je Seite
## (3 = Abschnitte aus 3 x 3 Feldern, also 1/3 m x 1/3 m).
var floor_section_cells: int = 3
## Bis zu dieser Entfernung (in Metern) erscheint beim Streichen der Farbroller bzw. Teppich.
var paint_reach: float = 6.0
## Bis zu dieser Entfernung (in Metern) kann man im Gestaltungsmodus Möbel platzieren.
var build_reach: float = 9.0
## Wie stark die Cover-Kacheln in der Bücherauswahl in der Farbe ihres Genres hinterlegt sind
## (0 = gar nicht, 1 = ganz in der Genre-Farbe).
var book_picker_tint: float = 0.3
## Vorschau beim Platzieren (seit der Design-Runde, Wunsch der Entwicklerin: das blaue Leuchten gefiel ihr nicht):
## Möbel zeigen sich echt – in ihren Farben, im Licht des Raums, mit Schatten – und tragen nur eine dünne Schicht
## (assets/shaders/preview_ghost.gdshader): passt = feiner warmer Rand, der langsam atmet; passt nicht = sanft
## korallrot. Bücher zeigen ein Kästchen wie mit Bleistift skizziert (assets/shaders/blueprint.gdshader).
## Deckkraft des Buch-Kästchens (0 = unsichtbar, 1 = voll sichtbar).
var preview_opacity: float = 0.62
## Farbe, wenn das Möbel bzw. Buch an diese Stelle passt (warmes Papierweiß).
var preview_color_valid: Color = Color(1.0, 0.93, 0.8)
## Farbe, wenn es hier nicht stehen kann (sanftes Korallrot).
var preview_color_invalid: Color = Color(0.93, 0.42, 0.36)
## Möbel-Vorschau: Tönung der ganzen Fläche (passt / passt nicht; 0 = keine), Stärke des Rands, wie schnell der Rand
## atmet (pro Sekunde) und wie stark, und wie schnell die Farbe zwischen passt und passt nicht wechselt (pro Sekunde).
var preview_fill_valid: float = 0.07
var preview_fill_invalid: float = 0.42
var preview_rim_strength: float = 0.75
var preview_breathe_speed: float = 0.45
var preview_breathe: float = 0.4
var preview_tint_speed: float = 8.0
## Hervorhebung von Objekten (im Gestaltungsmodus und bei allem, was man mit E benutzen kann):
## Aufhellung des ganzen Objekts (0 = keine, 0.3 = deutlich).
## Dinge beim normalen Umschauen aufhellen? Seit dem Nachtest der Überarbeitung aus, seit dem zweiten Nachtest für alles
## (Türen, Rückgabekasten, Kartons …) – Wunsch der Entwicklerin; das Tastensymbol unten reicht. Der Gestaltungsmodus hebt
## weiter selbst hervor.
var look_highlight: bool = false
var highlight_brightness: float = 0.06
## Heller Schimmer am Rand des Objekts (0 = kein Rand, 1 = sehr hell).
var highlight_rim_strength: float = 0.45
## Im Gestaltungsmodus (seit Etappe 6b): das angeschaute Möbelstück wird hervorgehoben – Aufhellung, Rand, Farbe und
## wie stark der Rand langsam atmet (seit der Design-Runde zarter: vorher 0.11 / 0.7 und ohne Atmen).
var build_highlight_brightness: float = 0.04
var build_highlight_rim_strength: float = 0.5
var build_highlight_color: Color = Color(1.0, 0.86, 0.62)
var build_highlight_breathe: float = 0.35
## Regal-Menü: Ein Fach, dessen Auswahl ich anfahre, leuchtet so hell auf (Fläche, Kanten).
var fach_highlight_fill: float = 0.07
var fach_highlight_edge: float = 0.5
## Regal-Menü: So weit (in Grad) darf die Ansicht höchstens herauszoomen, damit das ganze
## Regal neben das Tablet passt; so lange (in Sekunden) gleitet die Ansicht dorthin.
var shelf_menu_max_fov: float = 100.0
var shelf_menu_view_time: float = 0.35


# --- Geld, Shop und Lieferung ---

## Name der Währung, wie er im Spiel angezeigt wird.
var currency_name: String = "Taler"
## Kontostand beim allerersten Start (neues Spiel).
var start_money: int = 500
## Anteil des Preises, den man beim Verkaufen zurückbekommt (0.5 = 50 %).
var sell_price_share: float = 0.5
## So viele Sekunden nach dem Bestellen fährt der Lieferwagen los (mit der Fahrt sind es
## etwa 10–20 s, bis der Karton vor der Tür steht; ohne Straßenleben steht er dann da).
var delivery_time: float = 2.0
## So lange dauert das Auspacken eines Kartons (die kleine Animation, in Sekunden).
var unpack_time: float = 0.7
## Kartons am Bordstein vor der Bücherei (seit „Draußen gestalten“): so viele Stapel nebeneinander (danach eine Reihe dahinter).
var delivery_stacks_per_row: int = 6
## Eingangstreppe (seit „Draußen gestalten“): so weit (m) zu jeder Seite der Türmitte bleibt der Laufweg frei – nur außerhalb
## davon darf man kleine Deko auf die Stufen und neben die Tür stellen
var entrance_free_half: float = 0.7
## So viele Kartons höchstens übereinander (ist alles voll, wird trotzdem weiter gestapelt).
var delivery_stack_height: int = 3
## Kartons stehen leicht schief, damit es natürlich aussieht: größte Drehung in Grad.
var delivery_box_turn: float = 8.0
## Lager-Anzeige unten rechts: Abstand zwischen zwei Symbolen, wenn mehrere Dinge kurz
## hintereinander ins Lager gehen (in Sekunden). Kleiner = schneller hintereinander.
var storage_icon_interval: float = 0.7
## So lange bleibt das Lager-Symbol nach dem letzten Einlagern sichtbar (in Sekunden).
var storage_hide_delay: float = 2.5
## So lange bleibt ein Hinweis wie "Deine Lieferung ist da" zu sehen (in Sekunden).
var notice_time: float = 4.0


# --- Bücher und Regale (Etappe 3) ---

## So viele Bücher stecken in einem Bücherpaket aus dem Shop (der Preis steht im Genre-Datenblatt).
var books_per_package: int = 10
## So viele Bücher je freigeschaltetem Genre liegen beim allerersten Start im Lager.
var start_books_per_genre: int = 12
## Das besitze ich zum Start zusätzlich im Inventar (id aus data/furniture/ -> Anzahl).
## Kommt auch in ältere Spielstände, aber nur einmal. (Der Rückgabekasten ist seit Etappe 3l
## fest in der Wand eingebaut und kein Geschenk mehr.) Seit Etappe 7: eine Stehlampe fürs Hinterzimmer (nachts dunkel).
var start_furniture_gifts: Dictionary = {"floor_lamp_country": 1}
## Ein Buch gleitet in so vielen Sekunden ins Regal (bzw. heraus).
var book_slide_time: float = 0.35
## Abstand zwischen zwei Büchern, die nacheinander ins Regal gleiten (in Sekunden).
## Kleiner = schneller hintereinander. Viele Bücher auf einmal werden automatisch schneller.
var book_slide_interval: float = 0.035
## So lange dauert das Einräumen höchstens, egal wie viele Bücher es sind (in Sekunden).
var book_slide_max_total: float = 2.5
## Buchgrößen im Regal in Metern: Höhe, Dicke (Rücken) und Tiefe – jeweils von bis.
## Jedes Buch bekommt feste Werte dazwischen (passend zur Fachhöhe).
var book_height_range: Vector2 = Vector2(0.21, 0.33)
var book_thickness_range: Vector2 = Vector2(0.03, 0.064)
var book_depth_range: Vector2 = Vector2(0.165, 0.23)
## Wie stark der Farbton der Buchrücken schwankt (0 = alle Bücher eines Genres gleich).
var book_color_variation: float = 1.0
## Ein Hauch Wärme (seit Etappe 8): so viel wird jede Einbandfarbe zu warmem Creme hin gemischt (0 = ganz kräftig).
## Seit dem Wunsch „süßer, mehr Farbe, weniger Weiß“ nur noch wenig – die Farben kommen aus den Genre-Paletten.
var book_soften: float = 0.04
var book_soft_color: Color = Color(0.97, 0.93, 0.86)
## Jedes Buch bleibt farbig: Sättigung mindestens so viel, Helligkeit zwischen x und y (nie fast Weiß, nie fast Schwarz).
var book_min_saturation: float = 0.36
var book_value_range: Vector2 = Vector2(0.45, 0.9)
## Helle Felder (Titelschild, Streifen, Abzeichen) in einem Pastell der zweiten Buchfarbe statt Papierweiß:
## so viel wird zu Hell gemischt (0 = volle Farbe, 1 = Weiß).
var book_label_lightness: float = 0.42
## Buchschnitt in der Farbe des Einbands (Farbschnitt): so viel Einbandfarbe kommt in die Seiten (0 = Papier).
var book_page_tint: float = 0.42
## Goldprägung auf klassischen Buchrücken (seit der Design-Runde): wie metallisch und wie glatt das Gold glänzt (0–1), und
## wie abgegriffen alte Bücher an Kopf, Fuß, Falzen und Ecken sind (0 = wie neu, 1 = sehr)
var book_foil_metallic: float = 0.5
var book_foil_roughness: float = 0.3
var book_wear_strength: float = 0.6

## So viele Bücher kann ich höchstens gleichzeitig tragen.
var max_carried_books: int = 7
## So lange Q gedrückt halten, um alle getragenen Bücher ins Lager zu legen (in Sekunden).
var store_books_hold_time: float = 0.6

## So lange (in Sekunden) muss ich ein Buch anschauen, bis seine kleine Infokarte erscheint
## (nicht bei jedem flüchtigen Blick).
var book_info_delay: float = 0.5
## So lange (in Sekunden) zeigt die Infokarte ein neues Buch obenauf in meiner Hand
## (z. B. nach dem Nehmen oder Blättern mit E).
var book_info_hand_time: float = 2.5

## Bücher frei ablegen (Tisch, Theke, Boden …): So weit (in Grad) liegt ein Buch zufällig
## schräg, damit es natürlich wirkt.
var loose_book_yaw_jitter: float = 6.0
## So viele Bücher passen höchstens übereinander auf einen Stapel.
var loose_book_stack_max: int = 10
## So weit lehnt ein Buch an der Wand nach hinten (in Grad).
var loose_book_lean_angle: float = 10.0
## Drehen mit dem Mausrad vor dem Ablegen: Schritt in Grad pro Mausrad-Raste
## (z. B. 5 = fast stufenlos, 90 = nur gerade Lagen).
var book_turn_step: float = 15.0
## An die Wand gelehnte Bücher lassen sich höchstens so weit (in Grad) zur Seite drehen –
## weiter wäre das Cover nicht mehr zu sehen.
var loose_book_lean_max_turn: float = 30.0
## Schaue ich auf eine Wand oder Möbelseite, wird bis so weit darunter (in Metern) ein Boden
## oder eine Ablage gesucht, auf die das Buch kommt.
var loose_book_ground_reach: float = 0.8

## Das angeschaute Buch rutscht ein Stück aus dem Regal (in Metern).
var book_hover_pull: float = 0.015
## So weit vor dem Regal schwebt die Vorschau, wenn das Buch zwischen andere geschoben wird
## (in Metern). An einer freien Stelle steht die Vorschau genau dort, wo das Buch hinkommt.
var book_insert_preview_pull: float = 0.06
## Feines Raster auf jedem Regalbrett: Bücher werden in diesen Schritten abgestellt (in Metern).
var shelf_grid_step: float = 0.01
## Steht ein Buch näher als das an einem Nachbarn (Buch, Deko, Seitenwand), rückt es bündig
## heran (in Metern).
var shelf_snap_distance: float = 0.025
## Stelle ich ein Buch so nah neben eine Buchstütze (auf Tisch, Boden …), steht es aufrecht
## und bündig daran (in Metern). Die Buchstütze selbst rastet nie an Büchern ein.
var bookend_snap_distance: float = 0.05


# --- Speichern ---

## Datei, in der die Einrichtung gespeichert wird ("user://" = Benutzerdatenordner von Godot).
var save_file_path: String = "user://savegame.json"
## So viele Sekunden nach einer Änderung wird automatisch gespeichert.
var autosave_delay: float = 1.5


# --- Grafikstufen (Leistung) ---

## Was die Grafikstufen Niedrig (0), Mittel (1) und Hoch (2) einschalten.
## Welche Stufe gilt, wählt man im Spiel unter Esc → Einstellungen → Grafik.
##   ssao            Umgebungsverdeckung (weiche Schatten in Ecken)
##   ssao_half_size  SSAO in halber Auflösung berechnen (spart viel, sieht fast gleich aus)
##   ssil            Indirektes Licht (Licht wird von Flächen zurückgeworfen) – sehr teuer
##   volumetric_fog  Lichtstrahlen im Staub (z. B. am Fenster)
##   fog_volume_size Genauigkeit der Lichtstrahlen (kleiner = schneller)
##   msaa            Kantenglättung 0 / 2 / 4 (teurer), fxaa = einfache, günstige Glättung
##   shadow_size     Schattenauflösung der Lampen in Pixeln (größer = schärfer, teurer)
##   sun_shadow_size Schattenauflösung der Sonne in Pixeln (Fensterlicht)
##   soft_shadows    Weichheit der Schattenkanten 0 = hart, 1 = sehr niedrig, 2 = niedrig, 3 = mittel
##   lamp_shadows    0 = Lampen ohne Schatten, 1 = nur wichtige Lampen (Steh- und Tischlampen),
##                   2 = auch Deckenlampen. Nie Schatten: Kerzen, Laternen, Kronleuchter und
##                   Rattan-Hängelampe (ihr Licht sitzt zwischen vielen Teilen – deren Schatten
##                   sähen seltsam aus). Einstellung je Lampe: LightSource.shadow_importance.
##   cube_shadows    Lampenschatten in voller Qualität (6 statt 2 Durchgänge je Lampe)
##   sun_cascades    Schattenstufen der Sonne: 2 (schneller) oder 4 (schärfer in der Nähe).
##                   Die Übergänge werden immer weich überblendet (sonst Linie im Fensterlicht).
##   dust_amount     Anteil der Staubteilchen im Lichtstrahl (1 = alle)
##   render_scale    Auflösung der 3D-Ansicht (1 = voll, 0.8 = etwas weicher, schneller)
##   plant_shadows   Pflanzen (Greenery) werfen Schatten
##   plant_distance  Faktor für die Entfernung, ab der kleine Pflanzen ausgeblendet werden
##   lod_threshold   Ab wie vielen Bildpunkten Abweichung Godot vereinfachte Fassungen (LODs) der
##                   Modelle nimmt (seit dem Stil-Umbau: größer = früher einfacher, schneller)
##   street_shadow_distance  Passanten und Fahrzeuge werfen nur bis zu dieser Entfernung
##                   Schatten (Meter, 0 = nie; seit Etappe 5a)
##   street_shadow_detail  Bis zu dieser Entfernung (Meter) werfen Passanten Schatten mit bewegten
##                   Armen und Beinen, weiter weg einen einfachen in Grundhaltung (viel günstiger)
##   taa             Zeitliche Kantenglättung (TAA): verrechnet mehrere Bilder – glättet Kanten, feine Muster
##                   in der Ferne und das Punkt-Rauschen weicher Schatten/Umgebungsverschattung (sonst pixelig)
##   soft_dof        Bildstil „Weich“: leichte Unschärfe in der Ferne (GameConfig.soft_dof_*)
##   ssr             Spiegelungen auf glatten Flächen (Pfützen, nasse Steine) zeigen, was im Bild ist – Häuser, Laternen,
##                   Leute (seit der Design-Runde; Werte ssr_*)
##   paint_radius    Pinselgröße des Malfilters „Aquarell“ (Bildpunkte bei 1080 Bildzeilen; 0 = aus und
##                   scharf – Wunsch der Entwicklerin; je größer, desto flächiger und weicher gemalt)
var graphics_presets: Array[Dictionary] = [
	{"ssao": false, "ssao_half_size": true, "ssil": false, "volumetric_fog": false, "fog_volume_size": 48,
		"msaa": 0, "fxaa": true, "taa": false, "shadow_size": 1024, "sun_shadow_size": 2048, "soft_shadows": 1, "lamp_shadows": 0,
		"cube_shadows": false, "sun_cascades": 2, "dust_amount": 0.5, "render_scale": 0.8, "lod_threshold": 4.0, "plant_shadows": false, "plant_distance": 0.6,
		"street_shadow_distance": 15.0, "street_shadow_detail": 0.0, "paint_radius": 0.0, "soft_dof": false, "ssr": false},
	{"ssao": true, "ssao_half_size": true, "ssil": false, "volumetric_fog": true, "fog_volume_size": 48,
		"msaa": 0, "fxaa": false, "taa": true, "shadow_size": 2048, "sun_shadow_size": 2048, "soft_shadows": 2, "lamp_shadows": 1,
		"cube_shadows": false, "sun_cascades": 4, "dust_amount": 1.0, "render_scale": 1.0, "lod_threshold": 2.0, "plant_shadows": true, "plant_distance": 1.0,
		"street_shadow_distance": 35.0, "street_shadow_detail": 8.0, "paint_radius": 0.0, "soft_dof": true, "ssr": true},
	{"ssao": true, "ssao_half_size": false, "ssil": true, "volumetric_fog": true, "fog_volume_size": 64,
		"msaa": 2, "fxaa": false, "taa": true, "shadow_size": 4096, "sun_shadow_size": 4096, "soft_shadows": 3, "lamp_shadows": 2,
		"cube_shadows": true, "sun_cascades": 4, "dust_amount": 1.0, "render_scale": 1.0, "lod_threshold": 1.0, "plant_shadows": true, "plant_distance": 1.4,
		"street_shadow_distance": 60.0, "street_shadow_detail": 15.0, "paint_radius": 0.0, "soft_dof": true, "ssr": true},
]

## Spiegelungen auf glatten Flächen (Grafikstufen mit "ssr"): Suchschritte (mehr = genauer, langsamer), Toleranz in der
## Tiefe (m), Einblenden nah an der Fläche und Ausblenden in der Ferne (wie Godot: fade_in, fade_out).
var ssr_max_steps: int = 48
var ssr_depth_tolerance: float = 0.3
var ssr_fade_in: float = 0.15
var ssr_fade_out: float = 2.0

# --- Bildstil „Weich“ (Design-Runde, Wunsch der Entwicklerin: statt Aquarell; Einstellung Grafik → Bildstil, F4) ---
# Wie ein warmes, altes Foto einer Miniaturwelt (scripts/rendering/image_style.gd, soft_look_effect.gd,
# assets/shaders/soft/soft_look.glsl).
## Ecken: Stärke (0 = keine), wo sie beginnen (0 = Bildmitte, 1 = Ecke), Farbton (warmes Braun statt Grau).
var soft_vignette: float = 0.32
var soft_vignette_start: float = 0.42
var soft_vignette_color: Color = Color(0.6, 0.47, 0.38)
## Körnung wie Fotopapier (0 = glatt).
var soft_grain: float = 0.022
## Tiefen leicht angehoben und warm getönt (0 = aus): wie stark und welcher Farbton.
var soft_lift: float = 0.012
var soft_lift_color: Color = Color(1.0, 0.82, 0.66)
## Sättigung (1 = unverändert) und Wärme (0 = neutral).
var soft_saturation: float = 1.03
var soft_warmth: float = 0.22
## Weiches Leuchten um helle Stellen (Godot-Glow): Stärke, Schleier über das ganze Bild (bloom), ab welcher Helligkeit
## es leuchtet (kleiner = mehr leuchtet), und wie weit: Gewicht der Glow-Stufen 1–7 (große Stufen = weiter, weicher
## Lichthof; Godot-Standard, wie bei „Klar“: 0 / 0.8 / 0.4 / 0.1 / 0 / 0 / 0).
var soft_glow_intensity: float = 0.75
var soft_glow_bloom: float = 0.1
var soft_glow_threshold: float = 0.8
var soft_glow_levels: Array[float] = [0.0, 0.45, 0.55, 0.45, 0.3, 0.12, 0.0]
## Leichte Unschärfe in der Ferne wie bei einer Miniaturwelt (ab dieser Entfernung in m, Übergang in m, Stärke; 0 = aus).
## Nur in den Grafikstufen mit "soft_dof".
var soft_dof_distance: float = 24.0
var soft_dof_transition: float = 22.0
var soft_dof_amount: float = 0.05

# --- Malfilter „Aquarell“ (Gezeichnet-Look; Einstellung Grafik → Bildstil, Testtaste F4) ---
# Malt das 3D-Bild wie mit Aquarell/Gouache: Pinselflächen, dunklere Farbränder, Tuschelinien,
# Papier, warme Farbstimmung (scripts/rendering/paint_filter_effect.gd, assets/shaders/paint/).
## Pinselgröße, falls die Grafikstufe keine eigene hat (graphics_presets "paint_radius").
var paint_brush_radius: float = 0.0
## Tuschelinien an Kanten: Deckkraft (0 = keine), Abstand der Kantensuche (Bildpunkte), Farbton (Braun –
## nie Schwarz), Helligkeit im Verhältnis zur Fläche darunter (kleiner = dunkler), Schwankung des
## Strichdrucks (0 = gleichmäßig) und Entfernung (m), ab der sie ganz verschwunden sind.
var paint_line_strength: float = 0.68
var paint_line_width: float = 1.0
var paint_line_color: Color = Color(0.4, 0.24, 0.13)
var paint_line_darkness: float = 0.3
var paint_line_pressure: float = 0.15
var paint_line_fade_distance: float = 24.0
## Tusche nachts – der Tagesablauf blendet dorthin über (Testrunde 7b: Braun sah nachts komisch aus, erst Dunkelblau;
## seit dem Nachtest von Etappe 8 Schwarz, Wunsch der Entwicklerin)
var paint_night_line_color: Color = Color(0.02, 0.02, 0.025)
## Helligkeit der Tusche nachts im Verhältnis zur Fläche darunter (wie paint_line_darkness; klein = fast schwarz)
var paint_night_line_darkness: float = 0.05
## Papierstruktur (ungleichmäßig aufgetragene Farbe, Körnung, Fasern; 0 = glatt).
var paint_paper_strength: float = 0.8
## Farbränder dunkler wie bei getrocknetem Aquarell (0 = aus).
var paint_edge_darkening: float = 0.4
## Zittern der Tuschelinien wie von Hand (Bildpunkte; 0 = gerade und ordentlich – Wunsch der Entwicklerin).
var paint_wobble: float = 0.0
## Farbstimmung: warm (0 = neutral), Sättigung (1 = unverändert), Papierton in den Schatten.
var paint_warmth: float = 0.5
var paint_saturation: float = 1.04
var paint_wash: float = 0.12
## Stand der Sonne (seit Etappe 4h, Wunsch: höher und etwas nach rechts): Höhe über dem Horizont
## in Grad (90 = genau von oben) und Richtung in Grad – 0 = genau hinter den Häusern gegenüber der
## Bücherei, positiv = nach rechts (vom Laden aus auf die Straße geschaut). Vorher 35 und 15.
## Seit Etappe 6j etwas tiefer und weiter rechts (vorher 47 und 30): längere Schatten, das Licht streift die Fassaden
## und fällt tiefer in den Laden – die Bücherei-Seite und ihr Gehweg bleiben in der Sonne.
var sun_elevation: float = 42.0
var sun_azimuth: float = 36.0
## Lichtstimmung (seit Etappe 6j, vorher fest in main.tscn; alte Werte jeweils dahinter): warme Nachmittagssonne
## (etwa 3500 K), kühleres Licht in den Schatten, blauerer Himmel, etwas kräftigere Farben, sanftes Leuchten.
## Rückmeldung beim Gestalten (seit der großen Überarbeitung, BuildFeedback): Bewegungen und Teilchen an/aus, Fallhöhe
## beim Abstellen (m), Stauchen (Anteil), Dauer des Streich-Effekts (s), Lautstärken (dB)
var feedback_animations: bool = true
var feedback_drop_height: float = 0.1
var feedback_squash: float = 0.035
## Möbel abstellen (seit dem Nachtest der Überarbeitung): Dauer (s), Kippeln nach dem Aufsetzen (Grad), Drehung beim Herabschweben
## (Grad); Wand-/Deckendinge: Dauer des Ausschwingens (s), Ausschlag (Grad)
var feedback_settle_time: float = 0.62
var feedback_tilt: float = 2.2
var feedback_turn: float = 7.0
var feedback_swing_time: float = 1.1
var feedback_swing: float = 3.5
## Bücher ablegen (seit dem Nachtest der Überarbeitung): im Regal kippen sie beim Hineingleiten so weit zur Seite (Grad) und
## stellen sich gerade; frei abgelegt fallen sie aus dieser Höhe (m), schräg (Grad) und gedreht (Grad), in dieser Zeit (s)
var book_place_tilt: float = 9.0
var book_drop_height: float = 0.07
var book_drop_tilt: float = 12.0
var book_drop_turn: float = 10.0
var book_drop_time: float = 0.42
var feedback_paint_time: float = 0.45
var feedback_place_db: float = -4.0
var feedback_pick_db: float = -8.0
var feedback_paint_db: float = -9.0
## Geld-Anzeige: so lange zählt sie zum neuen Kontostand (s); Lautstärke der Münzen bei Einnahmen (dB)
var money_count_time: float = 0.6
var coins_volume_db: float = -9.0
## Sitzhöhe für die Chibi-Figuren (seit der großen Überarbeitung mit längeren Beinen: ihre Sitz-Animation sitzt auf
## 0,27–0,33 m; vorher 0,25). Bänke, Stühle im Pub, Gartenbank und Möbel im Laden sind so hoch gebaut.
var chibi_seat_height: float = 0.3
## Knöpfe in den Tablets federn: so groß beim Drüberfahren, so klein beim Drücken (1 = aus)
var ui_hover_scale: float = 1.035
var ui_press_scale: float = 0.95

## Farbabstimmung „Bilderbuch“ (seit der großen Überarbeitung, CozyGrade): Farbtabelle nach dem Tonemapping.
var grade_enabled: bool = true
## S-Kurve (0 = aus, 1 = stark): mehr Tiefe
var grade_contrast: float = 0.42
## Mitteltöne satter (Anteil), sehr helle Stellen ruhiger (Anteil)
var grade_mid_saturation: float = 0.2
var grade_highlight_calm: float = 0.35
## Schatten Lavendel, Lichter Honig (Farbe + Stärke)
var grade_shadow_tint: Color = Color(0.62, 0.6, 0.9)
var grade_shadow_amount: float = 0.26
var grade_highlight_tint: Color = Color(1.0, 0.84, 0.62)
var grade_highlight_amount: float = 0.2
## Schwarz wird zu dieser Farbe (weiche Tiefen wie Druckfarbe)
var grade_black_lift: Color = Color(0.05, 0.035, 0.06)
## Dunst in der Ferne (Luftperspektive, seit der Überarbeitung): Dichte draußen, Anteil drinnen (im Laden kaum Dunst),
## wie stark der Himmel durchscheint (0–1), wie schnell beim Hinein-/Hinausgehen gewechselt wird
var haze_density: float = 0.0045
var haze_inside_share: float = 0.1
var haze_aerial: float = 0.55
var haze_blend_speed: float = 1.5
## Feiner Staub im Laden, in dem man die Sonnenstrahlen durchs Fenster sieht (volumetrischer Nebel; 0 = aus)
var room_haze_density: float = 0.03
## Tiefenunschärfe in der Ferne: ab so vielen Metern, Übergang (m), Stärke (0 = aus). Seit dem zweiten Nachtest der
## Überarbeitung aus (Wunsch der Entwicklerin): sie machte auch den Himmel unscharf, und am Bildrand rechnet Godot die
## Entfernung entlang der Blickrichtung – dort wurde dieselbe Straße plötzlich wieder scharf.
var dof_far_distance: float = 38.0
var dof_far_transition: float = 30.0
var dof_far_amount: float = 0.0

## Jahreszeiten (seit der großen Überarbeitung, Autoload Season): so viele Sekunden dauert der Übergang beim Umschalten.
var season_blend_time: float = 2.5
## Herbstlaub (AutumnLeaves): fallende Blätter rund um die Spielfigur (Anzahl, Kasten-Halbmesser in m, Höhe der Mitte
## über der Kamera, Lebensdauer in s, Fallgeschwindigkeit m/s, Wind m/s, Flattern), je Baum, Laub am Boden (Schritt
## entlang der Straße in m, Dichte in der Rinne/an Wänden 0–1, vereinzelt 0–1)
var autumn_fall_count: int = 420
## An ruhigen Tagen fällt dieser Anteil davon (an windigen alle – seit dem Wetter).
var autumn_calm_share: float = 0.76
var autumn_fall_radius: float = 18.0
var autumn_fall_height: float = 7.0
var autumn_fall_lifetime: float = 24.0
var autumn_fall_speed: float = 0.55
var autumn_wind: Vector3 = Vector3(0.5, 0.0, 0.22)
var autumn_flutter: float = 0.45
var autumn_tree_count: int = 220
var autumn_tree_lifetime: float = 40.0
var autumn_litter_step: float = 0.1
var autumn_litter_density: float = 0.85
var autumn_litter_scatter: float = 0.1
## Laub unter jedem Baum (Blätter je Baum) und Größe der Blätter (m, von–bis)
var autumn_tree_litter: int = 260
## Laub auf dem Rasen liegt so viel höher als der Boden (der Rasen ist ein flacher Körper ohne Kollision)
var autumn_lawn_lift: float = 0.028
var autumn_leaf_size: Vector2 = Vector2(0.075, 0.13)
## Hauptmenü im Herbst: so viele Blätter segeln gleichzeitig aus dem Baum
var title_leaf_count: int = 24
## Durchs Laub gehen: Lautstärke des Raschelns (dB)
var autumn_kick_volume_db: float = -14.0
## Kürbis-Gruppen an den Hauswänden (AutumnDecor): Abstand der Prüfstellen entlang der Straße (m), Chance je Stelle
var autumn_decor_step: float = 4.0
var autumn_decor_chance: float = 0.5

## Winter (seit dem 22.12.2026, `.scratch/winter/`; Wünsche der Entwicklerin: dicke Schneedecke wie im Wintermärchen, Gehwege
## festgetreten, Fahrspuren auf der Straße, Laubbäume kahl mit Schnee auf den Ästen, Immergrünes bleibt grün).
## So viel Schnee liegt im Winter (0–1; 1 = dicke Decke). Später regelt das Wetter, wie viel gerade liegt.
var snow_cover_winter: float = 1.0
## Schnee-Höhenkarte (SnowMap): Eine Kamera schaut einmal senkrecht von oben auf alles Feste draußen (Boden, Häuser, Dächer,
## Markisen …; ohne Pflanzen, Leute und Fahrzeuge) und merkt sich je Bildpunkt die Höhe der obersten Fläche. Schnee liegt nur
## auf Flächen, die selbst ganz oben sind – nie drinnen, unter Dächern oder Markisen. Gebiet in der Welt (x, z, Breite, Tiefe
## in m), Bildpunkte über die Breite (die Tiefe im selben Maßstab), Höhen von–bis (m). Außerhalb des Gebiets (Landschaft, ferner
## Rasen) liegt Schnee auf allem, was nach oben zeigt.
var snow_map_area: Rect2 = Rect2(-66.0, -46.0, 128.0, 96.0)
var snow_map_pixels: int = 2048
var snow_map_heights: Vector2 = Vector2(-6.0, 34.0)
## Schräg fallender Schnee weht auch etwas unter Kanten (Traufe, Markise, Balkon) – so bekommen Fensterbänke unter dem Dach auch
## welchen: x = kurze Reichweite (m), y = weite Reichweite (m, nur unter hohen Dächern), z = so weit weht er je Meter Höhe des
## Dachs über der Stelle seitwärts (unter einer Bank kaum, unter einer hohen Traufe die ganze Reichweite), w = ab dieser Höhe des
## Dachs über der Stelle gilt die weite Reichweite (m; darunter z. B. Telefonzelle, Markise: nur die kurze).
var snow_reach: Vector4 = Vector4(0.25, 0.75, 0.45, 3.0)
## Zahl der Prüfstellen je Bildpunkt beim Aufnehmen der Karte (kurze, weite Reichweite): mehr = genauer, aber langsamer
var snow_reach_samples: Vector2i = Vector2i(16, 40)
## Schnee in den Shadern: Farbe (leicht kühles Weiß), ab welcher Neigung er liegen bleibt (y der Flächen-Normalen, von–bis,
## weich), Glitzern in der Sonne (0 = keins).
var snow_color: Color = Color(0.88, 0.9, 0.94)
var snow_slope: Vector2 = Vector2(0.3, 0.6)
var snow_sparkle: float = 0.6
## Spuren im Schnee (SnowMap, Bild „Trampelpfade“): Gehwege in der Mitte festgetreten (0–1: so viel), über die Straße an den
## Stellen zum Überqueren, in den Gassen; Fahrspuren der Autos (halber Abstand der Räder in m, Breite einer Spur in m, Abstand
## des Fahrwegs von der Straßenmitte in m – wie StreetVehicle.lane_offset). Bildpunkte über die Breite des Gebiets.
var snow_trodden: float = 0.75
var snow_track_half_gauge: float = 0.62
var snow_track_width: float = 0.36
var snow_track_lane: float = 1.25
var snow_trail_pixels: int = 1024
## Pflanzen im Winter (Greenery): Diese Arten und Pflanzen bleiben grün (das Laub bleibt, die Blüten fallen ab; Hecken verdecken
## oft Wege, auf denen Passanten erscheinen). Diese blühen sogar im Winter (Heide, Winter-Stiefmütterchen, die Blumen-Eimer vor
## dem Blumenladen). Alles andere draußen wird kahl: Laub und Blüten verschwinden, Stamm und Äste bleiben (Material „immergrün“
## bleibt immer grün, z. B. Efeu an den Wänden).
var winter_green_kinds: Array[String] = ["hedge", "tubtree"]
var winter_green_plants: Array[String] = ["pot_boxball", "potfill_boxball", "bed_boxball", "pot_olive", "potfill_olive",
	"pot_citrus", "potfill_citrus", "potfill_orange", "potfill_rosemary", "pot_lavender", "potfill_lavender",
	"potfill_lavender_dark", "bed_lavender", "box_ivy", "rim_ivy", "rim_ivy_long", "pot_cone"]
var winter_bloom_kinds: Array[String] = ["bucket"]
var winter_bloom_plants: Array[String] = ["box_heather", "box_heather_white", "potfill_heather", "potfill_heather_white",
	"box_pansy", "bed_pansy", "potfill_pansy"]
## Dasselbe für Möbel draußen (Kategorie OUTDOOR, ids aus data/furniture/): Diese bleiben grün (samt dichtem Kern der Krone),
## diese blühen weiter. Alle anderen Pflanzen-Möbel draußen ruhen im Winter (nur Immergrünes wie Efeu bleibt).
var winter_green_furniture: Array[String] = ["out_bay_standard", "out_box_cone", "out_boxball_pot", "out_small_boxball",
	"out_olive_tub", "out_ivy_trellis", "out_fern_bucket", "out_lavender_pot", "out_small_lavender", "out_rosemary_pot"]
var winter_bloom_furniture: Array[String] = ["out_small_heather"]
## Winterlicht (DayCycle): Die Sonne steht tiefer (Faktor auf ihre größte Höhe), Sonne und Himmel sind kühler und klarer (0–1),
## mehr Umgebungslicht (der Schnee wirft Licht zurück), etwas weniger Belichtung (sonst strahlt der Schnee zu hell); Laternen
## gehen so viele Stunden früher an.
var winter_sun_elevation: float = 0.72
var winter_cool: float = 0.35
var winter_ambient_boost: float = 0.25
var winter_exposure: float = 0.9
var winter_lanterns_earlier: float = 1.5

var light_sun_color: Color = Color(1.0, 0.82, 0.6)          # vorher (1, 0.85, 0.66)
var light_sun_energy: float = 1.6                            # vorher 2.05 (zweiter Nachtest der Überarbeitung: zu hell)
var light_ambient_color: Color = Color(0.56, 0.54, 0.52)     # vorher (0.58, 0.52, 0.46)
var light_ambient_energy: float = 0.7                        # vorher 0.7
var light_exposure: float = 1.0                              # vorher 1.1 (helle Gehwege waren fast weiß)
var light_saturation: float = 1.16                           # vorher 1.08
var light_contrast: float = 1.06                             # vorher 1.05
var light_glow_intensity: float = 0.7                        # vorher 0.6
var light_glow_bloom: float = 0.1                            # vorher 0.06

var light_ssao_intensity: float = 3.0                        # vorher 2.5 (mehr Schatten in Ecken)
var light_ssao_radius: float = 1.4                           # vorher 1.2
var light_sky_top_color: Color = Color(0.3, 0.52, 0.84)      # vorher (0.42, 0.58, 0.78)
var light_sky_horizon_color: Color = Color(0.96, 0.84, 0.68) # vorher (0.86, 0.8, 0.72)
## Rauch aus den Schornsteinen (seit Etappe 6j, ChimneySmoke): an/aus, Anteil der Häuser, Wölkchen je Schornstein,
## Lebensdauer (s), Steigtempo (m/s), Wind (m/s² – trägt den Rauch zur Seite), Größe am Ende (m), Farbe mit Deckkraft.
var chimney_smoke_enabled: bool = true
var chimney_smoke_share: float = 0.4
## An kalten, trüben, nassen Tagen und abends rauchen so viele Schornsteine (seit dem Wetter); Wölkchen je Schornstein bei
## voller Dichte (an warmen Tagen 60 % davon).
var chimney_smoke_share_cold: float = 0.75
var chimney_smoke_amount: int = 16
var chimney_smoke_lifetime: float = 7.0
var chimney_smoke_speed: float = 0.42
var chimney_smoke_wind: Vector3 = Vector3(0.09, 0.03, 0.03)
var chimney_smoke_size: float = 1.5
var chimney_smoke_color: Color = Color(0.95, 0.93, 0.9, 0.2)
## Brennen die Straßen- und Wandlaternen? Am Tag nicht (seit Etappe 6j; vorher leuchteten sie in der Mittagssonne) –
## der spätere Tagesablauf schaltet sie abends ein (main.gd set_street_lanterns). Farbe des Glases, wenn sie aus sind.
var street_lanterns_lit: bool = false
var lantern_glass_off_color: Color = Color(0.86, 0.87, 0.82)
var light_sky_curve: float = 0.12                            # (wie schnell der Himmel nach oben blau wird; Godot: 0.15)
## Bis zu dieser Entfernung (in Metern) wirft die Sonne Schatten. Seit Etappe 4g so weit wie
## die Straße (vorher 20 m). Die erste Schattenstufe bleibt fein (Fensterlicht im Laden).
var sun_shadow_distance: float = 70.0
## Bei 2 Schattenstufen (Grafikstufe Niedrig): Grenze zwischen feiner und grober Stufe als
## Anteil der Schattenweite (0.3 = nach 6 m). So liegt das Fensterlicht meist in der feinen.
var sun_two_cascade_split: float = 0.3
## Himmelslicht draußen (seit Etappe 4g, Teil 4f): schattenloses Licht von oben, das nur
## Dinge draußen trifft (Häuser, Straße, Passanten) – macht die Schatten draußen heller, ohne
## dass Licht durch die Wände in die Bücherei fällt. 0 = aus.
var outdoor_fill_energy: float = 0.55
## Farbe des Himmelslichts (leicht bläulich wie der Himmel, der in die Schatten scheint).
var outdoor_fill_color: Color = Color(0.8, 0.86, 1.0)
## Render-Ebene für alles draußen (nur sie empfängt das Himmelslicht; 1 = alles andere).
const OUTDOOR_RENDER_LAYER := 2
## Render-Ebene für alles im Raum (seit Etappe 6j; nur sie empfängt das Tageslicht der Fenster).
const INDOOR_RENDER_LAYER := 3
## Tageslicht durch Fenster und Tür (seit Etappe 6j): weiches Licht ohne Schatten hinter jeder Scheibe. Stärke (mal
## Wurzel der Fensterfläche; 0 = aus, wie vorher), Farbe, Reichweite in Metern und Abstand hinter der Wand (negativ =
## draußen vor der Scheibe – seit dem zweiten Nachtest: drinnen gab es einen hellen Fleck ohne Lichtquelle).
var window_daylight_energy: float = 0.5
var window_daylight_color: Color = Color(1.0, 0.95, 0.86)
var window_daylight_range: float = 8.5
var window_daylight_inset: float = -0.45
## Höchstens so viele Bilder pro Sekunde, solange das Pausenmenü offen ist (spart Strom; nicht während seiner Bewegungen).
var paused_max_fps: int = 30
## Notizbuch-Pausenmenü (seit Testrunde 7b langsam und weich, Wunsch der Entwicklerin): Hereingleiten, Aufklappen des Deckels,
## eine halbe Seite umblättern (seit dem Nachtest von Etappe 8 immer nur EIN Blatt, auch bei Sprüngen über mehrere Seiten),
## Haftnotizen erscheinen nacheinander (Abstand pause_tab_stagger) und wandern beim Umblättern (pause_tab_move_time);
## Zuklappen = Faktor der Zeiten. Format der aufgeschlagenen Doppelseite: Breite zu Höhe (zwei Seiten etwa im Format A5).
var pause_slide_time: float = 1.0
var pause_cover_time: float = 0.85
var pause_turn_time: float = 0.42
var pause_book_ratio: float = 1.42
var pause_tab_pop_time: float = 0.34
var pause_tab_stagger: float = 0.07
var pause_tab_move_time: float = 0.5
var pause_close_factor: float = 0.75


# --- Menü und Fenster ---

## Spiel automatisch pausieren, wenn das Spielfenster in den Hintergrund rückt.
var pause_on_focus_loss: bool = true


# --- Theken-Tablet ---

## Öffnen einer App (seit Etappe 6b): so lange wächst das Symbol zum ganzen Bildschirm (Sekunden),
## so lange stehen Logo und Begrüßung da (Ladebildschirm), so lange blendet die App ein …
var tablet_app_zoom_time: float = 0.35
var tablet_app_loading_time: float = 1.0
var tablet_app_reveal_time: float = 0.25
## … und so lange schrumpft sie beim Schließen zurück zu ihrem Symbol.
var tablet_app_close_time: float = 0.3
## So lange rückt das Tablet zur Seite, wenn eine App einen Bereich daneben hat (Polaroids der App
## „Fassade“), Sekunden.
var tablet_side_time: float = 0.35

## App „Fassade“ (seit Etappe 6b): Vorschau-Polaroids neben dem Tablet. So viele Sekunden braucht die
## drehende Vorschau (Theke bzw. Wandstück mit Briefkasten) für eine Umdrehung …
var facade_turntable_period: float = 16.0
## … und so groß rechnet die Vorschau ihre Bilder (Pixel; das Polaroid zeigt sie verkleinert, das macht
## sie ruhig und scharf).
var facade_preview_size: Vector2i = Vector2i(720, 600)
## Polaroid des Glasanbaus (Reiter „Glasanbau“, Zettel 03b der Oase): so weit schwenkt er je Richtung hin und her (Grad; dahinter
## steht die Hauswand, darum keine ganze Drehung). Eine Schwenkbewegung hin und zurück dauert facade_turntable_period Sekunden.
var facade_conservatory_swing: float = 32.0
## Vorschau-Fenster mit TAA (wie das Spiel): so viele Bilder nach einer Änderung zeichnen, bis es scharf ist (Testrunde 7b)
var preview_taa_frames := 10
## Blick auf die Bücherei von gegenüber: Abstand von der schrägen Wand (m), Höhe der Kamera über dem
## Ladenboden, Höhe des Blickpunkts und Bildwinkel (Grad, senkrecht).
var facade_preview_distance: float = 11.0
var facade_preview_eye: float = 1.2
var facade_preview_target_height: float = 3.1
var facade_preview_fov: float = 46.0


# --- Theke ---

## Theke beim allerersten Start (id eines Datenblatts in data/counters/). Die Theke wechsle ich
## im Spiel über das Theken-Tablet in der App "Fassade".
var counter_default_style: String = "counter_classic"


# --- Rückgabekasten ---

## So viele Bücher passen in den Rückgabekasten. Ist er voll, nimmt er nichts mehr an.
var return_box_capacity: int = 50
## So weit vor der Wand sitzt der Einwurf auf der Montageplatte der Fassade (Meter; muss zu
## SLOT_OUT in tools/blender/build_storybook_facade.py passen).
var facade_slot_out: float = 0.07
## Einwurf-Variante zum Start (id aus data/return_slots/).
var return_box_default_slot: String = "slot_plain"


# --- Chibi-Figuren (Etappe 5c) ---
# Gesicht und Körper der Figuren (scripts/characters/chibi_character.gd).

## So lange (Sekunden, von–bis zufällig) bleiben die Augen zwischen zwei Blinzlern offen.
var chibi_blink_interval: Vector2 = Vector2(2.5, 6.0)
## So lange dauert ein Blinzeln (Sekunden).
var chibi_blink_time: float = 0.16
## So lange bleibt beim Sprechen eine Mundform stehen (Sekunden).
var chibi_talk_frame_time: float = 0.11
## Hautfarben zur Auswahl (hell bis dunkel).
var chibi_skin_colors: Array[Color] = [
	Color(0.98, 0.86, 0.76), Color(0.95, 0.80, 0.68), Color(0.86, 0.68, 0.54),
	Color(0.70, 0.50, 0.37), Color(0.52, 0.36, 0.26), Color(0.38, 0.25, 0.18),
]
## Augenfarben zur Auswahl.
var chibi_iris_colors: Array[Color] = [
	Color(0.42, 0.28, 0.20), Color(0.30, 0.45, 0.62), Color(0.36, 0.52, 0.36),
	Color(0.55, 0.42, 0.25), Color(0.40, 0.38, 0.48),
]
## Haarfarben zur Auswahl (Augenbrauen bekommen dieselbe Farbe, etwas dunkler).
var chibi_hair_colors: Array[Color] = [
	Color(0.20, 0.13, 0.09), Color(0.36, 0.23, 0.14), Color(0.58, 0.38, 0.20), Color(0.82, 0.66, 0.42),
	Color(0.62, 0.26, 0.14), Color(0.12, 0.10, 0.10), Color(0.70, 0.68, 0.66),
]
## Kleidung: ruhige, gemütliche Farben für Oberteile, Hosen/Röcke und Schuhe.
var chibi_top_colors: Array[Color] = [
	Color(0.86, 0.80, 0.62), Color(0.55, 0.64, 0.52), Color(0.70, 0.40, 0.30), Color(0.28, 0.34, 0.48),
	Color(0.90, 0.86, 0.78), Color(0.52, 0.34, 0.44), Color(0.78, 0.62, 0.34), Color(0.52, 0.60, 0.70),
	Color(0.80, 0.56, 0.52),
]
var chibi_bottom_colors: Array[Color] = [
	Color(0.24, 0.27, 0.36), Color(0.34, 0.30, 0.26), Color(0.44, 0.42, 0.38), Color(0.20, 0.20, 0.22),
	Color(0.52, 0.44, 0.34), Color(0.30, 0.38, 0.50), Color(0.62, 0.34, 0.28), Color(0.38, 0.46, 0.38),
]
## Muster im Stoff (seit Schritt 3 von .scratch/outfits): so oft (0–1) trägt ein Passant auf dem Ober- bzw. Unterteil ein
## Muster – eins der Vorlagen, die im Datenblatt des Stücks unter patterns stehen.
var passerby_pattern_share: float = 0.3
## Looks der Passanten (seit der Design-Runde „22 Verbesserungen“): stimmige Outfits aus den Datenblättern in data/looks/
## (OutfitLook: Cottagecore, Dark Academia, Café, Herbst-Strick, Sommer …) mit allen Stücken des Kleiderschranks.
## false = wie früher (nur die Grundstücke, Farben aus den Listen oben, Muster mit passerby_pattern_share).
var passerby_looks: bool = true
## Bei Regen ziehen Passanten von der Straße wetterfeste Schuhe (Stiefel, ClothingData.rain_proof) so viel öfter an;
## Sonnenhüte bleiben dann zu Hause. Stammgäste und Story-Figuren behalten ihr Outfit bei jedem Wetter.
var passerby_rain_boot_factor: float = 4.0
var chibi_shoe_colors: Array[Color] = [
	Color(0.16, 0.12, 0.10), Color(0.38, 0.25, 0.16), Color(0.86, 0.84, 0.80), Color(0.30, 0.22, 0.20),
]
## Sohle der Schuhe (bis zu dieser Höhe über dem Boden, m) in dieser Farbe.
var chibi_sole_color: Color = Color(0.86, 0.82, 0.74)
var chibi_sole_height: float = 0.012
## Unter Rock und Hose: aufgemalte Unterhose in deren Farbe, um so viel dunkler (0 = gleich, 1 = schwarz).
var chibi_skort_darken: float = 0.25
## Radfahrer: Kopf schaut so weit zur Seite (Grad) und so schnell hin und her (Bogenmaß je Sekunde).
var chibi_rider_glance: float = 12.0
var chibi_rider_glance_rate: float = 0.35
## Mimik der Passanten: Augen schauen hin und her (Wartezeit bis zum nächsten Blick, Sekunden; so weit
## zur Seite/nach oben, -1..1), ab und zu ein anderer Ausdruck (Wartezeit, Dauer in Sekunden).
var chibi_glance_wait: Vector2 = Vector2(0.7, 2.8)
var chibi_glance_range: Vector2 = Vector2(0.75, 0.3)
var chibi_mood_wait: Vector2 = Vector2(9.0, 24.0)
var chibi_mood_time: Vector2 = Vector2(2.0, 4.5)
## Aufmerksamkeit: Die Spielfigur schauen Passanten bis zu diesem Abstand an (Meter), andere Passanten
## nur aus der Nähe; nur, was etwa vor ihnen ist (Winkel zur Blickrichtung, Grad; andere Passanten nur
## enger vorn, damit Nebeneinandergehende sich nicht anstarren). Kopf dreht höchstens so weit, den Rest
## machen die Augen.
var chibi_look_player_radius: float = 6.0
var chibi_look_others_radius: float = 2.6
var chibi_look_angle: float = 100.0
var chibi_look_others_angle: float = 60.0
var chibi_look_max_yaw: float = 60.0
var chibi_look_max_pitch: float = 25.0
## Grüßen (Lächeln + dezentes Nicken), wenn jemand so nah kommt: Abstand (m), wie oft (0..1), wie lange
## dieselbe Person nicht wieder gegrüßt wird (s), Nicken (Grad, Sekunden), Lächeln (Sekunden).
var chibi_greet_radius: float = 3.5
var chibi_greet_chance_player: float = 0.8
var chibi_greet_chance_others: float = 0.4
var chibi_greet_cooldown: float = 30.0
## Zur Spielfigur schauen Passanten nur kurz (Sekunden), danach eine Weile nicht mehr (seit Etappe 6f) – wer
## plaudert, wendet sich so wieder dem Gegenüber zu
var chibi_player_glance_time: float = 3.0
var chibi_player_glance_rest: float = 25.0
var chibi_nod_angle: float = 9.0
var chibi_nod_time: float = 0.8
var chibi_greet_smile_time: float = 2.5
## Beim Grüßen winkt jemand mit dieser Wahrscheinlichkeit (sonst Lächeln und Nicken, seit Etappe 6c); die
## Spielfigur wird öfter mit Winken gegrüßt (seit Etappe 6h mit der Wink-Animation, im Gehen nur der Arm).
var chibi_wave_chance: float = 0.35
var chibi_wave_chance_player: float = 0.6
## Größe der Köpfe der Passanten (1 = wie gebaut; seit der Nachbesserung von 6h etwas kleiner, Wunsch der Entwicklerin)
var chibi_head_scale: float = 0.92
## Kleidung in mehreren Lagen (seit der Testrunde „Story“): Beim Zeichnen rückt jede innere Lage um so viel (m) weiter vom
## Betrachter weg – sticht die Bluse in einer Haltung ein paar Millimeter durch den Rockbund, sieht man trotzdem den Bund
## (ClothingData.layer, chibi_cloth.gdshader). 0 = aus. Wie tief es wo sticht: scenes/tools/clothes_clip_check.tscn.
var chibi_layer_gap: float = 0.008
## Haar-Physik (seit dem 11.12.2026, ChibiHairPhysics): lange Haare, Zöpfe und Pferdeschwänze schwingen an Feder-Knochen.
## false = alle Haare starr wie früher.
var chibi_hair_physics: bool = true
## Nur bis zu dieser Entfernung von der Kamera (m); weiter weg ruht das Haar in seiner gebauten Form (spart Rechenzeit).
var chibi_hair_physics_distance: float = 16.0
## Federn, die das Haar in seine Frisur-Form zurückziehen: so oft (je Sekunde) schwänge es am Ansatz bzw. an der Spitze einer
## Strähne hin und her – höher = straffer, schneller zurück in Form. Je Frisur mal ClothingData.hair_stiffness.
var chibi_hair_spring_hz: Vector2 = Vector2(3.0, 1.3)
## Dämpfung gegenüber dem Kopf (je Sekunde, wie Reibung im Haar): höher = weniger Nachschwingen, schneller in Ruhe.
var chibi_hair_damping: float = 6.0
## Biege-Steifigkeit am Ansatz bzw. an der Spitze (je Sekunde): wie schnell jedes Glied wieder so zum vorigen steht wie in der
## Frisur – höher = die Strähne biegt sich weniger, schwingt mehr als Ganzes und behält ihre Locken.
var chibi_hair_bend: Vector2 = Vector2(80.0, 40.0)
## Stärkster Knick eines Glieds gegenüber dem vorigen (Grad, verglichen mit der Frisur), auch bei schnellen Drehungen.
var chibi_hair_max_bend: float = 40.0
## So weit (Grad) steht ein Glied höchstens von seiner Richtung in der Frisur weg – lange Haare fliegen beim schnellen Umdrehen
## nicht waagerecht auseinander.
var chibi_hair_max_swing: float = 55.0
## Reibung zwischen Nachbarpunkten einer Strähne (je Sekunde): höher = die Strähne schwingt mehr als Ganzes, ohne Zickzack.
var chibi_hair_inner_damping: float = 20.0
## Luftwiderstand (je Sekunde): beim Gehen und Radfahren weht das Haar dadurch leicht nach hinten (im Auto nicht).
var chibi_hair_air: float = 1.0
## Schwerkraft, wenn die Figur den Kopf neigt oder sich bückt (Anteil; aufrecht bleibt die Frisur, wie sie gebaut ist).
var chibi_hair_gravity: float = 1.0
## Dreht sich die ganze Figur, nimmt sie ihr Haar zu diesem Anteil mit (0 = Haar ganz träge, 1 = dreht sich starr mit).
## Passanten wenden in Sekundenbruchteilen – ganz träge flöge langes Haar dabei auseinander.
var chibi_hair_turn_carry: float = 0.6
## Wind (draußen, bei Weather.wind = 1, also an windigen Tagen; dazu Böen): so schnell (m/s) und aus dieser Richtung (Welt).
var chibi_hair_wind: float = 3.0
var chibi_hair_wind_direction: Vector3 = Vector3(0.95, 0.0, 0.32)
## Grüßen der Spielfigur mit Winken: so lange stehen bleiben und zu ihr drehen (Sekunden), damit sich niemand beim
## Winken wegdreht (Nicken geht im Vorbeigehen)
var chibi_greet_stop_time: float = 2.4

## Kleine Pausen unterwegs (seit Etappe 6c): Wahrscheinlichkeit je Weg, kurz stehen zu bleiben und sich
## umzuschauen, zu strecken oder auf die Uhr zu schauen; Dauer der Pause (Sekunden; mit Animation mindestens
## so lange wie sie, siehe passerby_pause_clips).
var passerby_pause_chance: float = 0.45
var passerby_pause_time: Vector2 = Vector2(2.6, 4.0)
## Plaudern: Kommen sich zwei auf dem Gehweg entgegen, bleiben sie mit dieser Wahrscheinlichkeit stehen
## und plaudern (Sprechblasen mit Symbolen, Gemurmel). Abstand zum Anhalten, Dauer, Pause bis zum
## nächsten Plausch derselben Figur.
var passerby_chat_chance: float = 0.6
var passerby_chat_distance: float = 2.2
var passerby_chat_time: Vector2 = Vector2(7.0, 13.0)
var passerby_chat_cooldown: float = 60.0

## Animationen der Passanten (seit Etappe 6h, Teil 8; Animationen der Entwicklerin, siehe chibi_anim.CLIPS).
## Gangart je Figur (Gewichte; Frauen/Männer), Art zu stehen und zu sitzen; Anteil mit Einkaufstasche
## (gehen walk_bag, stehen idle_bag, Uhr watch_bag; setzen sich nicht, streicheln keine Katzen).
var passerby_walk_styles: Dictionary = {"female": {"walk": 0.3, "walk_female": 0.45, "stroll": 0.25},
	"male": {"walk": 0.35, "walk_male": 0.45, "stroll": 0.2}}
var passerby_idle_styles: Dictionary = {"idle": 0.4, "idle_happy": 0.2, "idle_shift": 0.2, "idle_foot": 0.2}
var passerby_sit_styles: Dictionary = {"sit_idle": 0.75, "sit_restless": 0.25}
var passerby_bag_share: float = 0.25
var passerby_bag_models: Array[String] = ["res://assets/models/characters/props/shopping_bag_paper.glb",
	"res://assets/models/characters/props/shopping_bag_tote.glb"]
## Tasche: Abstand nach außen von der Körpermitte (m, die Tasche wird vom Bein weggedrückt), Pendellänge (m),
## Dämpfung, größter Ausschlag (Grad)
var passerby_bag_clear: float = 0.2
var passerby_bag_pendulum: float = 0.17
var passerby_bag_damping: float = 5.5
var passerby_bag_max_swing: float = 11.0
## Tasche im Sitzen (seit Etappe 6j): so lange dauert das Abstellen bzw. Aufnehmen (s), dort steht sie (m, Raum der Figur:
## x < 0 = rechts, z > 0 = vorn; mal Größe der Figur).
var passerby_bag_set_down_time: float = 0.9
var passerby_bag_ground_spot: Vector2 = Vector2(-0.3, 0.3)
## Kurze Wege zu Türen und Schaufenstern (seit Etappe 6j): so weit (m) darf man zum Ausweichen neben der Linie gehen – schmal,
## weil daneben oft Töpfe, Kübel und Fahrräder stehen (wird es eng, drückt man sich aneinander vorbei).
var passerby_short_path_half_width: float = 0.18
## Tempo je Gangart: Wunschtempo × (Tempo der Animation / Tempo von "walk"), höchstens in diesen Grenzen
var passerby_style_speed_limits: Vector2 = Vector2(0.65, 1.15)
## Pausen unterwegs: welche Animation (Gewichte; "watch" = Blick auf die Uhr, mit Tasche watch_bag) und
## höchstens so lange (Sekunden, lange Animationen enden weich vorher)
var passerby_pause_clips: Dictionary = {"look_around": 1.0, "stretch_arms": 0.5, "stretch_neck": 0.6, "yawn": 0.5,
	"sigh": 0.4, "watch": 1.0}
var passerby_pause_clip_max: float = 7.0
## Plaudern: Abstand beim Reden (m zwischen den Figuren; nach dem Händeschütteln treten beide wieder so weit
## auseinander, mit diesem Tempo in m/s), Händeschütteln zur Begrüßung (Wahrscheinlichkeit), Erzähler zeigt oder
## gestikuliert, Zuhörer nickt oder wiegt den Kopf, zum Abschied winken
var passerby_chat_gap: float = 1.3
## Beim gemeinsamen Gehen (seit Nachbesserung 4 von 6h): so lange zum Gegenüber schauen bzw. auf den Weg (s von–bis)
var passerby_walk_look_time: Vector2 = Vector2(1.0, 2.6)
var passerby_walk_away_time: Vector2 = Vector2(2.0, 5.0)
## Im Sitzen lehnen sich Passanten so weit zurück (Grad, sehen dann entspannter aus), Dauer des Zurücklehnens (s)
var passerby_sit_lean: float = 18.0
## Runder Rücken im Sitzen (Grad, Brust und Schultern sinken nach vorn): gerade Beine (die Schultern bleiben über der Hüfte),
## an die Lehne gelehnt, Beine übereinander (dort auch weniger zurückgelehnt, passerby_sit_lean_crossed)
var passerby_sit_round: float = 8.0
var passerby_sit_round_lean: float = 6.0
var passerby_sit_round_crossed: float = 20.0
var passerby_sit_lean_crossed: float = 5.0
var passerby_sit_lean_time: float = 1.2
## Anlehnen an die Lehne (seit Nachbesserung 5 von 6h): so viele Passanten tun es, Neigung (Grad) am Holzstuhl bzw. an der Bank,
## so tief ist der Rücken hinter der Wirbelsäule (m; so weit rutschen sie nach hinten); Hand auf dem Oberschenkel: Höhe
## der Handwurzel über der Knochenlinie (m), im Rock um die Dicke des Stoffs mehr
var passerby_lean_back_share: float = 0.6
var passerby_sit_lean_chair: float = 20.0
var passerby_sit_lean_bench: float = 24.0
var passerby_sit_back_depth: float = 0.145
var passerby_sit_hand_lift: float = 0.085
var passerby_sit_skirt_lift: float = 0.012
var passerby_step_back_speed: float = 0.35
var passerby_handshake_chance: float = 0.4
## … nur wenn die Hände etwa gleich hoch sind (m Unterschied; klein und groß schütteln sich nicht die Hand)
var passerby_handshake_height_diff: float = 0.1
var passerby_chat_gesture_chance: float = 0.32
var passerby_chat_nod_chance: float = 0.45
var passerby_goodbye_wave_chance: float = 0.5
## Auf Bänken: Wahrscheinlichkeit, sich neben jemanden zu setzen, der schon sitzt, und dann zu plaudern
var passerby_join_seat_chance: float = 0.6
## Zu zweit spazieren und dabei plaudern (seit der Nachbesserung von 6h): Wahrscheinlichkeit je neuem Passanten
var passerby_pair_chance: float = 0.3
## Im Sitzen die Beine übereinanderschlagen (Wahrscheinlichkeit je Weile) und wie lange das Übereinanderschlagen dauert (s)
var passerby_cross_legs_chance: float = 0.45
var passerby_cross_legs_time: float = 1.1
var passerby_seat_chat_chance: float = 0.8
## Katzen streicheln: Wahrscheinlichkeit, wenn eine ruhende Katze nah am Weg ist (höchstens so weit vorn, m),
## Pause bis zum nächsten Mal (s), wie lange die Katze stillhält (s)
var passerby_pet_chance: float = 0.85
var passerby_pet_reach: float = 3.5
var passerby_pet_cooldown: float = 90.0
## Sprechblase: wie lange sie zu sehen ist, Größe (m), Höhe über dem Kopf
var chat_bubble_time: float = 1.8
var chat_bubble_size: float = 0.32
var chat_bubble_height: float = 0.32
## Laute der Passanten (seit Etappe 6e, PasserbyVoice): Grund-Wahrscheinlichkeit, je Figur höchstens alle …
## Sekunden, mindestens … Sekunden zwischen zwei Lauten überhaupt, Lautstärke (dB) und Hörweite (m)
var passerby_voice_chance: float = 0.8
## Schritte der Passanten: Schrittlänge (m), nur bis zu dieser Entfernung zur Spielfigur hörbar (m),
## Lautstärke (dB), Anteil der Frauen mit Absätzen
var passerby_stride: float = 0.62
var passerby_step_hear_distance: float = 9.0
var passerby_step_volume_db: float = -15.0
var passerby_heels_share: float = 0.35
## Fahrzeuge: freundlich hupen („mip mip“), wenn jemand auf der Fahrbahn steht (höchstens alle … Sekunden je
## Fahrzeug, erst nach … Sekunden Warten); Fahrräder klingeln, wenn jemand vor ihnen ist, und ab und zu einfach so
var car_horn_cooldown: float = 18.0
var car_horn_wait: float = 1.6
var car_horn_volume_db: float = -8.0
var bike_bell_cooldown: float = 9.0
var bike_bell_random_interval: Vector2 = Vector2(45.0, 110.0)
var bike_bell_volume_db: float = -9.0
var passerby_voice_cooldown: float = 14.0
var passerby_voice_gap: float = 4.0
var passerby_voice_volume_db: float = -6.0
var passerby_voice_distance: float = 12.0


# --- Tiere: Vögel und Katzen (Etappe 6g) ---
# Startwerte ruhig und gemütlich. Modelle: tools/blender/build_animals.py, Plätze an den Häusern:
# scenes/tools/bake_animal_spots.tscn → data/animals/spots.json. Mehr in docs/ASSET_GUIDE.md („Eigene Tiere“).

## Tiere ein/aus (Vögel und Katzen; zum Vergleich der Leistung)
var animals_enabled: bool = true
var bird_scene: String = "res://scenes/animals/bird.tscn"
var pigeon_scene: String = "res://scenes/animals/pigeon.tscn"
var cat_scene: String = "res://scenes/animals/cat.tscn"
## Erwachsene Katze (seit 6h, für Aussehen mit "adult": true)
var cat_adult_scene: String = "res://scenes/animals/cat_adult.tscn"
var birdhouse_scene: String = "res://assets/models/animals/birdhouse.glb"
## Vögel: höchstens so viele gleichzeitig, kleine Schwärme (Anzahl je Schwarm von–bis), so oft kommt ein
## neuer Schwarm (Sekunden von–bis), so lange bleiben sie sitzen, bevor sie weiterfliegen
var bird_count: int = 10
var bird_flock_size: Vector2i = Vector2i(1, 4)
var bird_spawn_interval: Vector2 = Vector2(7.0, 22.0)
var bird_stay_time: Vector2 = Vector2(18.0, 55.0)
## Wohin ein Schwarm fliegt (Anteile): Gehweg (picken), Vogelhäuschen, Laternenarme – sonst Dachrinnen,
## Firste, Gesimse und Fensterbänke
var bird_ground_share: float = 0.35
var bird_birdhouse_share: float = 0.22
var bird_lamp_share: float = 0.15
## Nach dem Sitzen: so oft fliegen sie zu einem anderen Platz in der Nähe statt weg
var bird_stay_nearby_share: float = 0.55
## So oft verteilt sich ein Schwarm beim Landen auf einzelne Plätze (sonst sitzen sie beieinander)
var bird_scatter_share: float = 0.3
## Durchflug: ab und zu zieht ein Schwarm über die Straße, ohne zu landen (Sekunden von–bis, Vögel von–bis)
var bird_flyover_interval: Vector2 = Vector2(7.0, 18.0)
var bird_flyover_size: Vector2i = Vector2i(3, 9)
## Himmel (seit Nachbesserung 4 von 6h): höchstens so viele Vögel gleichzeitig unterwegs, so oft nur ein oder zwei Vögel
## statt eines Schwarms, Anteil Tauben, Tempo (m/s von–bis), Höhe über dem Gehweg (m von–bis) hoch über den Dächern
## bzw. längs durch die Straße
var bird_sky_count: int = 22
var bird_sky_single_share: float = 0.3
var bird_sky_pigeon_share: float = 0.2
var bird_sky_speed: Vector2 = Vector2(5.5, 8.5)
var bird_sky_height: Vector2 = Vector2(14.0, 30.0)
var bird_street_height: Vector2 = Vector2(5.5, 15.0)
## Flugbahnen: steilster Anstieg bzw. Sinkflug (Grad) im normalen Flug und auf der Flucht
var bird_flight_pitch: float = 27.0
var bird_flee_pitch: float = 40.0
## Tauben: höchstens so viele, Schwarmgröße, so oft kommt ein Schwarm, Anteil am Boden (sonst auf Dächern)
var pigeon_count: int = 6
var pigeon_flock_size: Vector2i = Vector2i(2, 5)
var pigeon_spawn_interval: Vector2 = Vector2(25.0, 70.0)
var pigeon_ground_share: float = 0.65
## Plätze nur so weit von der Kamera (Meter) – dort, wo man sie auch sieht
var bird_near_distance: float = 26.0
## Gartenhof der Baumgasse (seit der Nachbesserung 3 von 6h): so oft landet ein neuer Schwarm Singvögel dort zum Picken
## (auch wenn die Spielfigur weiter weg ist; unter dem Blätterdach, nur durch die Gasse hinein und hinaus) – dort ist es
## ruhig (keine Fahrzeuge, selten Passanten), sie bleiben länger sitzen (× Sitzdauer) und ziehen danach eher im Hof um
var bird_court_share: float = 0.4
## Gartenhof: so oft landet ein kleiner Schwarm (bis 3 Vögel) auf dem Rand des Vogelbads statt im Gras (seit „Modelle schöner“)
var bird_bath_share: float = 0.35
## Selbst aufgestellte Vogeltränke/Vogelhäuschen vor der Bücherei (seit dem Auftrag „20 Verbesserungen“): so oft wählt ein
## Schwarm Singvögel einen Platz dort (wenn welche stehen). Bei starkem Regen so viel weniger Vögel (Anteil).
var bird_placed_share: float = 0.3
var rain_bird_drop: float = 0.65
var bird_court_stay_factor: float = 1.8
var bird_court_stay_share: float = 0.5
## Fluggeschwindigkeit (m/s), beim Auffliegen schneller
var bird_speed: float = 4.2
var bird_flee_speed: float = 6.0
## Auffliegen, wenn jemand näher kommt (Kugel um den Vogel, Meter bis Füße/Kopf): Spielfigur, Passant, Katze –
## Fahrzeuge. Auf Laternen und am Vogelhäuschen nur, wenn die Spielfigur dort springt.
var bird_flee_radius: float = 2.3
var bird_vehicle_flee_radius: float = 4.5
## Zwitschern am Vogel (räumlich): Abstand zwischen zwei Lauten je Vogel (s), Lautstärke, Reichweite (m)
var bird_chirp_interval: Vector2 = Vector2(7.0, 20.0)
var bird_chirp_volume_db: float = -7.0
var bird_chirp_distance: float = 22.0
## Flattern beim Auffliegen (Geräusch ambience/bird_flap aus den Aufnahmen der Entwicklerin – fehlt die Datei, bleibt
## das Auffliegen still; tools/prepare_sounds.py erkennt Dateien mit „flattern“/„flap“ im Namen)
var bird_flap_volume_db: float = -12.0
## Vogelarten: Farben (Gefieder, Flügel, Brust/Kehle, Kappe, Schnabel, Beine) und eigener Laut (fehlt die Datei,
## zwitschern sie mit „ambience/bird“) – neue Art = neue Zeile
var bird_species: Array[Dictionary] = [
	{"name": "Spatz", "plumage": Color(0.55, 0.42, 0.3), "wing": Color(0.42, 0.3, 0.2), "breast": Color(0.82, 0.76, 0.66),
		"cap": Color(0.5, 0.5, 0.52), "beak": Color(0.3, 0.26, 0.22), "legs": Color(0.62, 0.48, 0.42),
		"sound": "ambience/bird_sparrow"},
	{"name": "Rotkehlchen", "plumage": Color(0.5, 0.42, 0.32), "wing": Color(0.42, 0.34, 0.26), "breast": Color(0.92, 0.48, 0.22),
		"cap": Color(0.5, 0.42, 0.32), "beak": Color(0.22, 0.18, 0.15), "legs": Color(0.45, 0.36, 0.3),
		"sound": "ambience/bird_robin"},
	{"name": "Blaumeise", "plumage": Color(0.52, 0.64, 0.42), "wing": Color(0.32, 0.5, 0.75), "breast": Color(0.96, 0.85, 0.36),
		"cap": Color(0.3, 0.5, 0.8), "beak": Color(0.2, 0.2, 0.22), "legs": Color(0.4, 0.45, 0.55),
		"sound": "ambience/bird_tit"},
	{"name": "Buchfink", "plumage": Color(0.56, 0.44, 0.36), "wing": Color(0.3, 0.28, 0.28), "breast": Color(0.84, 0.56, 0.46),
		"cap": Color(0.45, 0.52, 0.62), "beak": Color(0.68, 0.66, 0.6), "legs": Color(0.6, 0.5, 0.45),
		"sound": "ambience/bird_finch"},
]
## Tauben: Farben (Gefieder, Flügel, Hals, Schimmer des Halses, Beine)
var pigeon_looks: Array[Dictionary] = [
	{"name": "Stadttaube", "plumage": Color(0.55, 0.58, 0.64), "wing": Color(0.5, 0.53, 0.6), "neck": Color(0.36, 0.5, 0.42),
		"shimmer": Color(0.5, 0.32, 0.55), "legs": Color(0.78, 0.36, 0.36)},
	{"name": "Helle Taube", "plumage": Color(0.78, 0.78, 0.8), "wing": Color(0.66, 0.66, 0.7), "neck": Color(0.5, 0.6, 0.55),
		"shimmer": Color(0.6, 0.45, 0.65), "legs": Color(0.8, 0.4, 0.4)},
	{"name": "Braune Taube", "plumage": Color(0.55, 0.45, 0.4), "wing": Color(0.62, 0.5, 0.42), "neck": Color(0.45, 0.42, 0.36),
		"shimmer": Color(0.55, 0.42, 0.5), "legs": Color(0.76, 0.38, 0.36)},
]
## Katzen: höchstens so viele gleichzeitig, so oft kommt eine vorbei (s von–bis; die erste nach …)
var cat_count: int = 3
## Anteil der Katzen, die aus der Gasse neben der Bücherei kommen statt über ein Straßenende (seit Etappe 6j).
var cat_alley_start_chance: float = 0.3
var cat_interval: Vector2 = Vector2(70.0, 170.0)
var cat_first_delay: Vector2 = Vector2(15.0, 45.0)
## Tempo (m/s): gehen, rennen (beim Fangenspielen und über die Straße)
var cat_walk_speed: float = 0.6
var cat_run_speed: float = 1.9
## Was eine Katze unterwegs tut (Chancen je Besuch): Sitzplatz (Bank, Stuhl), Fensterbank, durchs Schaufenster
## der Bücherei schauen, in die Bücherei kommen (nur bei offener Tür), mit einer zweiten Katze Fangen spielen,
## Spielzeug tragen
var cat_seat_chance: float = 0.5
var cat_sill_chance: float = 0.65
## Seit Etappe 6h (Wünsche der Entwicklerin): Anteil der Besuche mit einem Gang über eine Gartenmauer (hinaufspringen,
## oben entlang laufen, sitzen oder sonnen), mit kurzem Rennen auf dem Gehweg, mit Reiben an Laternen/Kübeln/Bänken;
## Anteil der Pausen, in denen sich die Katze auf dem Rücken wälzt
var cat_wall_chance: float = 0.9
var cat_wall_speed: float = 0.32
## Große Katzen auf der Treppe (Stufe für Stufe)
var cat_stair_speed: float = 0.55
var cat_rub_speed: float = 0.1
var cat_run_chance: float = 0.3
var cat_rub_chance: float = 0.65
## Gartenhof der Baumgasse (seit der Nachbesserung 3 von 6h): Anteil der Besuche mit einem Abstecher durch die Gasse in
## den Hof (umschauen, im Gras liegen, auf die Rundbank) – viel öfter, wenn dort gerade Vögel picken
var cat_garden_chance: float = 0.3
var cat_garden_birds_chance: float = 0.85
## An den Beinen von Passanten reiben (seit der Nachbesserung von 6h): Wahrscheinlichkeit je Begegnung, so nah (m),
## Pause bis zum nächsten Mal je Katze (s); Überqueren: nur warten, wenn ein Fahrzeug näher als das ist (m + Tempo)
var cat_leg_rub_chance: float = 0.5
var cat_leg_rub_distance: float = 3.0
var cat_leg_rub_cooldown: float = 40.0
var cat_road_wait_gap: float = 2.5
## Vögel: so viele Meter nach dem Abheben erreichen sie ihr Flugtempo; vor der Landung höchstens Abstand × brake
## (m/s), aber nie langsamer als landing_speed
var bird_takeoff_ease: float = 2.2
var bird_landing_brake: float = 0.9
var bird_landing_speed: float = 0.55
## Spielzeug (seit der Nachbesserung von 6h): Spielfigur hält es hier (vor der Kamera: rechts, unten, vorn), wirft mit
## diesem Tempo (m/s) und so viel nach oben; eine Katze, die es landen sieht (höchstens so weit, m), rennt mit dieser
## Wahrscheinlichkeit hin; beim Spielen schubsen Katzen es manchmal hoch und springen hinterher
var toy_hold_offset: Vector3 = Vector3(0.2, -0.2, -0.45)
var toy_throw_speed: float = 5.0
var toy_throw_lift: float = 0.35
var cat_chase_distance: float = 9.0
var cat_chase_chance: float = 0.9
var cat_toy_toss_chance: float = 0.4
## So viele Spielzeuge liegen zum Start auf dem Gehweg nahe der Bücherei
var toy_start_count: int = 2
## Fahrzeuge: so nah am Bordstein (m auf dem Gehweg) zählt eine Katze als „an der Straße“ – dann höchstens so schnell
## (m/s, plus etwas je Meter Abstand)
var vehicle_cat_near_distance: float = 1.4
var vehicle_cat_near_speed: float = 2.2
## Fahrräder halten vor jedem Hindernis an, statt außen herumzufahren (seit Nachbesserung 4): Verzögerung (m/s²; klein =
## schon einige Meter vorher langsamer), Abstand beim Halten (m)
var bike_brake: float = 1.1
var bike_stop_gap: float = 1.2
## Radfahrer: unter diesem Tempo (m/s) gilt das Rad als stehend (Fuß auf den Boden), Dauer des Übergangs (s)
var cyclist_stop_speed: float = 0.3
var cyclist_stop_time: float = 0.6
var cat_roll_chance: float = 0.18
## Treffen sich zwei Katzen näher als … m auf demselben Gehweg, beschnuppern sie sich (dann spielen sie Fangen, setzen
## sich zusammen oder gehen nach einem Miau weiter); dieselben beiden höchstens alle … Sekunden
var cat_meet_distance: float = 2.2
var cat_meet_cooldown: float = 50.0
var cat_window_chance: float = 0.5
var cat_enter_chance: float = 0.55
## Bei Regen (seit dem Wetter): Katzen kommen seltener (Abstand mal so viel) und wollen so viel öfter in die Bücherei.
var cat_rain_interval_factor: float = 2.2
var cat_rain_enter_factor: float = 3.0
var cat_play_chance: float = 0.5
var cat_toy_chance: float = 0.3
## Vögel am Boden: so oft lauert eine Katze ihnen auf (sie fängt nie einen), Tempo beim Anschleichen (m/s)
var cat_hunt_chance: float = 0.55
var cat_stalk_speed: float = 0.18
## So oft (je Minute) lässt eine Katze ihr Spielzeug an einer Hauswand liegen
var cat_toy_leave_chance: float = 0.35
## So lange (s) bleiben sie: auf einem Platz draußen, in der Bücherei auf dem Sessel
var cat_rest_time: Vector2 = Vector2(25.0, 70.0)
var cat_inside_time: Vector2 = Vector2(80.0, 220.0)
## Streicheln (E): so lange genießt sie es (s)
var cat_pet_time: float = 4.0
## Geräusche an der Katze: Schnurren (Schleife) und nur ein sanftes, kurzes Miau (die übrigen Katzen-Laute
## passen nicht: zu lang bzw. zu aufgeregt), höchstens alle … Sekunden je Katze
var cat_purr_volume_db: float = -9.0
## Schnurren in der Bücherei (seit der Nachbesserung von 6h): leiser, nur drinnen zu hören, Hörweite (m)
var cat_purr_inside_volume_db: float = -21.0
var cat_purr_inside_distance: float = 3.5
var cat_meow_sound: String = "ambience/cat_meow_1"
var cat_meow_volume_db: float = -15.0
var cat_meow_cooldown: float = 30.0
## Langes Miau (an der geschlossenen Tür: „lass mich rein“), Schnattern beim Belauern von Vögeln (seit Etappe 6h)
var cat_meow_long_sound: String = "ambience/cat_meow_2"
var cat_chatter_sound: String = "ambience/cat_chatter"
var cat_chatter_volume_db: float = -15.0
## Begrüßen: Kommt die Spielfigur näher als … m und schaut die Katze sie an, miaut sie manchmal (Anteil je Begegnung)
var cat_greet_distance: float = 2.6
var cat_greet_chance: float = 0.45
## Schnurren im Körbchen bzw. auf dem Sessel, wenn die Spielfigur näher als … m ist
var cat_purr_near_distance: float = 1.8
## Katzen: Aussehen (Fell, helles Fell, dunkler Rücken, Augen, Tigerstreifen 0–1, Größe) – neue Katze = neue Zeile.
## patches = wie viel helles Fell (kleiner = mehr: 0,3 Brust, Bauch, Pfoten und Schnauze; 0,8 nur Schnauze und Kinn)
var cat_looks: Array[Dictionary] = [
	{"name": "Mandarine", "fur": Color(0.86, 0.52, 0.25), "fur2": Color(0.97, 0.9, 0.78), "back": Color(0.78, 0.45, 0.2),
		"eye": Color(0.72, 0.46, 0.16), "tabby": 0.55, "tabby_color": Color(0.62, 0.45, 0.35), "patches": 0.62, "size": 1.0},
	{"name": "Nebel", "fur": Color(0.5, 0.53, 0.57), "fur2": Color(0.86, 0.86, 0.85), "back": Color(0.4, 0.42, 0.46),
		"eye": Color(0.85, 0.66, 0.2), "tabby": 0.35, "tabby_color": Color(0.62, 0.63, 0.66), "patches": 0.78, "size": 1.05},
	{"name": "Socke", "fur": Color(0.13, 0.12, 0.12), "fur2": Color(0.95, 0.93, 0.88), "back": Color(0.11, 0.1, 0.1),
		"eye": Color(0.45, 0.66, 0.3), "tabby": 0.0, "tabby_color": Color(1, 1, 1), "patches": 0.3, "size": 0.94},
	# Erwachsene Katzen (seit Etappe 6h, Modell cat_adult): längere Beine, längerer Körper – "adult": true; seit dem
	# Test der Entwicklerin auch deutlich größer gesetzt (size um 1,3: sonst wirkten sie wie schlanke Junge)
	{"name": "Brummel", "fur": Color(0.47, 0.44, 0.4), "fur2": Color(0.9, 0.88, 0.84), "back": Color(0.37, 0.34, 0.31),
		"eye": Color(0.8, 0.63, 0.2), "tabby": 0.55, "tabby_color": Color(0.55, 0.5, 0.46), "patches": 0.5, "size": 1.36,
		"adult": true},
	{"name": "Karamell", "fur": Color(0.92, 0.74, 0.52), "fur2": Color(0.98, 0.95, 0.9), "back": Color(0.85, 0.64, 0.42),
		"eye": Color(0.5, 0.68, 0.32), "tabby": 0.3, "tabby_color": Color(0.8, 0.66, 0.56), "patches": 0.55, "size": 1.27,
		"adult": true},
	{"name": "Schoko", "fur": Color(0.42, 0.3, 0.22), "fur2": Color(0.88, 0.82, 0.74), "back": Color(0.33, 0.23, 0.17),
		"eye": Color(0.86, 0.7, 0.26), "tabby": 0.5, "tabby_color": Color(0.6, 0.5, 0.45), "patches": 0.7, "size": 1.31,
		"adult": true},
]


# --- Testtasten (nur zum Ausprobieren) ---

## Schaltet alle Testtasten auf einmal ein oder aus (F9 = Bücher in den Rückgabekasten,
## F10 = Testgeld). Für die fertige Version auf false setzen.
var debug_keys_enabled: bool = true
## So viele Bücher legt die Testtaste F9 auf einmal in den Rückgabekasten.
var debug_return_box_books: int = 7
## So viel Geld gibt die Testtaste F10 bei jedem Drücken.
var debug_money_amount: int = 500


# --- Spätere Etappen ---
# Hier kommen nach und nach weitere Werte dazu, z. B.:
# Tageslänge (Etappe 5), Leihgebühren (Etappe 5),
# Freischaltintervalle (Etappe 10).


# --- Tagesablauf (seit Etappe 7) ---

## Tageslängen zur Auswahl (Minuten echter Zeit je Spieltag; Einstellung „Tageslänge“, gleiche Reihenfolge wie dort).
var clock_day_length_options: Array[int] = [16, 20, 24, 30, 40]
## Uhrzeit beim Start eines neuen Spiels (Stunde; Tag 1 ist ein Montag).
var clock_start_hour: float = 8.0
## Um diese Stunde erscheint der Notizzettel vom Vortag (und man wacht auf).
var clock_morning_hour: int = 6
## Tutorial: Bis der Zettel mit „Schlafen gehen“ dran ist, bleibt die Uhr um diese Stunde stehen (der erste Tag bleibt hell)
var tutorial_day_hold_hour: float = 15.0
## Nacht von … bis … (Stunden; Sterne, Mond, schlafen erlaubt).
var clock_night_start: float = 20.0
var clock_night_end: float = 4.0

## Licht und Himmel über den Tag (seit Etappe 7, DayCycle). false = festes Licht wie in Etappe 6j (light_*-Werte oben).
var day_cycle_enabled: bool = true
## Sonnenaufgang und -untergang (Stunden), höchster Sonnenstand (Grad) und Richtung morgens/abends (Grad wie sun_azimuth:
## 0 = hinter den Häusern gegenüber, positiv = rechts vom Laden aus). Am Nachmittag (gegen 16 Uhr) steht die Sonne etwa so wie
## in Etappe 6j (42° hoch, 36° rechts) – dann liegt die Bücherei-Seite in der Sonne.
var sky_sunrise: float = 6.0
var sky_sunset: float = 20.5
var sky_sun_max_elevation: float = 52.0
var sky_sun_azimuth_range: Vector2 = Vector2(-85.0, 95.0)
var sky_moon_max_elevation: float = 40.0
## Wolken: Bedeckung (0 = klar, 1 = zu; später das Wetter) und Wind (Verschiebung je Sekunde echter Zeit).
var sky_cloud_cover: float = 0.42
## Haufenwolken (seit der Design-Runde): 1 = bauschige Ballen mit Licht von der Sonnenseite, 0 = die alten flachen Wolken;
## heller Sonnenrand an dünnen Wolkenrändern in Sonnennähe (0 = keiner; abends golden durch die Sonnenfarbe).
var sky_cloud_puff: float = 1.0
var sky_cloud_rim: float = 1.6
## Haustüren (seit der Design-Runde, scripts/world/doorsteps.gd): Anteil der Türen mit Fußmatte bzw. mit Milchflaschen, wann der
## Milchmann kommt (Uhrzeit) und wann die Flaschen hereingeholt werden (von–bis, je Haus anders)
var doormat_share: float = 0.75
var milk_share: float = 0.4
var milk_delivery_hour: float = 5.0
var milk_take_in_hours: Vector2 = Vector2(7.5, 10.5)
## Wäscheleinen über den Gassen (seit der Design-Runde, scripts/world/washing_lines.gd): je Leine die beiden Wandpunkte (x, Höhe,
## z unter „Outside“) – neben einem Fenster im ersten Stock (von dort zieht man die Wäsche hinüber), gegenüber an der Wand oder
## am Fenster gegenüber. Die Kleider zeigen nach rechts, wenn man von a nach b schaut (zur Straße). Gut 40 cm Abstand zu
## Blumenkästen lassen (die Wäsche weht), die Halter nicht unter Fensterbänke und nicht in den Efeu setzen. Werden Häuser neu
## gebaut, die Fenster neu ausmessen (Glas-Ecken an den Gassenwänden).
var washing_lines: Array = [
	{"a": Vector3(3.3, 4.55, -15.95), "b": Vector3(5.1, 4.55, -16.0)},
	{"a": Vector3(3.3, 4.6, -18.45), "b": Vector3(5.1, 4.6, -18.6)},
	{"a": Vector3(-3.2, 4.7, -1.8), "b": Vector3(-6.0, 4.7, -1.2)},
]
## Kreidebilder auf den Gehwegen (seit der Design-Runde, scripts/world/chalk_drawings.gd). Bilder: assets/textures/chalk/<name>.png,
## gezeichnet von scenes/tools/make_chalk.tscn (überschreibt nie vorhandene Bilder – eigene Zeichnungen einfach dort ablegen und
## hier mit ihrer Größe eintragen). Name → Größe auf dem Boden (m, Breite × Länge; das Bild liegt mit der Länge entlang der Straße).
var chalk_drawings: Dictionary = {
	"hopscotch": Vector2(1.0, 3.1), "sun": Vector2(0.95, 0.95), "flowers": Vector2(1.25, 0.9), "house": Vector2(1.05, 1.15),
	"cat": Vector2(0.85, 0.95), "rainbow": Vector2(1.35, 0.75), "hearts": Vector2(1.0, 0.8), "snail": Vector2(0.8, 0.6),
}
## So viele Bilder liegen gleichzeitig auf den Gehwegen, mit mindestens so viel Abstand (m)
var chalk_count: int = 4
var chalk_min_distance: float = 6.0
## So viele Sekunden starker Regen waschen ein Bild ganz weg (leichter Regen braucht entsprechend länger)
var chalk_wash_seconds: float = 240.0
## Jeden Morgen werden Bilder neu gemalt, die zu mindestens so viel weggewaschen sind – dazu dieser Anteil der übrigen
## (neue Bilder erscheinen nur, wo man gerade nicht hinschaut)
var chalk_renew_wash: float = 0.5
var chalk_renew_share: float = 0.35
## Wie kräftig die Kreide auf dem Stein deckt (0–1)
var chalk_opacity: float = 0.85
## Vogelschwärme am Himmel (seit der Design-Runde, scripts/world/sky_flocks.gd): Wartezeit bis zum ersten Schwarm und zwischen zwei
## Schwärmen (echte Sekunden, von–bis), Uhrzeit (von–bis), Anteil Zugvögel (Gänse in V-Form) im Herbst bzw. im Sommer, Flughöhe (m).
var sky_flock_first_wait: Vector2 = Vector2(20.0, 60.0)
var sky_flock_interval: Vector2 = Vector2(80.0, 220.0)
var sky_flock_hours: Vector2 = Vector2(7.0, 19.5)
var sky_flock_geese_share_autumn: float = 0.7
var sky_flock_geese_share: float = 0.15
var sky_flock_height: Vector2 = Vector2(35.0, 70.0)
## Nachthimmel (seit der Design-Runde): Helligkeit der Milchstraße (0 = keine) und des Mondhofs bei dünnem Dunst (0 = keiner).
var sky_milky_way: float = 0.55
var sky_moon_halo: float = 0.6
var sky_cloud_wind: Vector2 = Vector2(0.012, 0.004)
## Wetter (seit dem Auftrag „20 Verbesserungen“ vom 09.12.2026, Autoload „Weather“): jeder Tag hat sein Wetter, gewürfelt aus
## dem Tag (gleicher Tag = gleiches Wetter, auch nach dem Laden). Wahrscheinlichkeiten je Jahreszeit: sonnig, heiter, wolkig,
## Schauer, Regentag (zusammen 1). Der erste Tag (Tutorial) ist immer heiter.
var weather_enabled: bool = true
var weather_seed: int = 1871
var weather_chances: Dictionary = {
	"summer": {"sunny": 0.36, "fair": 0.30, "cloudy": 0.14, "showers": 0.14, "rainy": 0.06},
	"autumn": {"sunny": 0.22, "fair": 0.26, "cloudy": 0.22, "showers": 0.18, "rainy": 0.12},
	# Winter (seit dem 22.12.2026, .scratch/winter): kein Regen, dafür leichter Schneefall (snow_showers) und Schneetage (snowy);
	# klare Tage sind Frosttage
	"winter": {"sunny": 0.24, "fair": 0.22, "cloudy": 0.22, "showers": 0.0, "rainy": 0.0, "snow_showers": 0.2, "snowy": 0.12},
}
## Wolkendecke je Wetter (0 = klar, 1 = zu) und bei Regen bzw. Schneefall (Schneewolken sind heller als Regenwolken).
var weather_cover: Dictionary = {"sunny": 0.16, "fair": 0.42, "cloudy": 0.80, "showers": 0.55, "rainy": 0.86, "snow_showers": 0.62,
	"snowy": 0.88}
var weather_cover_rain: float = 0.97
var weather_cover_snow: float = 0.92
## Leichter Schneefall (seit dem Winter): so oft am Tag, so lang (Spielminuten), zwischen diesen Stunden, so dicht (0–1).
var weather_snow_showers: Vector2i = Vector2i(1, 3)
var weather_snow_shower_minutes: Vector2 = Vector2(30.0, 100.0)
var weather_snow_shower_hours: Vector2 = Vector2(7.0, 21.0)
var weather_snow_shower_strength: Vector2 = Vector2(0.3, 0.6)
## Schneetag: lange Zeiten mit Schneefall (Beginn in Stunden von–bis, Dauer in Stunden von–bis), so dicht.
var weather_snowy_spans: Array[Vector4] = [Vector4(5.0, 9.0, 3.0, 6.0), Vector4(12.0, 16.0, 3.0, 6.0)]
var weather_snowy_strength: Vector2 = Vector2(0.6, 1.0)
## Schneefall setzt so weich ein und hört so weich auf (Spielminuten).
var weather_snow_ramp: float = 20.0
## Frost im Winter (0–1; der Schnee glitzert dann mehr): so stark je Wetter des Tages (fehlt eins: 0,3), dazu bei Morgennebel; in der Sonne
## taut er zwischen diesen Stunden (an trüben Tagen nur halb), ab dem Abend friert es wieder (Stunden: von – ganz).
var weather_frost: Dictionary = {"sunny": 1.0, "fair": 0.8, "cloudy": 0.4, "snow_showers": 0.3, "snowy": 0.2}
var weather_frost_fog: float = 0.6
var weather_frost_thaw_hours: Vector2 = Vector2(9.5, 13.0)
var weather_frost_return_hours: Vector2 = Vector2(16.5, 21.0)
## Schauer: so viele am Tag, so lang (Spielminuten), zwischen diesen Stunden, so stark (0–1).
var weather_showers: Vector2i = Vector2i(1, 3)
var weather_shower_minutes: Vector2 = Vector2(25.0, 70.0)
var weather_shower_hours: Vector2 = Vector2(8.0, 21.0)
var weather_shower_strength: Vector2 = Vector2(0.45, 0.9)
## Regentag: zwei lange Regenzeiten (Beginn in Stunden, Dauer in Stunden), Stärke.
var weather_rainy_spans: Array[Vector4] = [Vector4(6.0, 10.0, 2.5, 5.0), Vector4(13.0, 18.0, 2.0, 4.0)]
var weather_rainy_strength: Vector2 = Vector2(0.6, 1.0)
## Regen setzt so weich ein und hört so weich auf (Spielminuten).
var weather_rain_ramp: float = 12.0
## Nässe: so viele Spielminuten, bis bei starkem Regen alles nass ist, und bis es wieder trocken ist.
var weather_wet_minutes: float = 18.0
var weather_dry_minutes: float = 150.0
## Regenbogen (seit der Design-Runde): Anteil der Schauer mit Regenbogen danach; wie lange er nach dem Ende des Regens ganz zu
## sehen ist und wann er ganz verblasst ist (Spielminuten); wie schnell er kommt und geht (Spielminuten); Stärke im Himmel.
## Zu sehen nur, wenn die Sonne steht (höher als 42° liegt der Bogen ganz unter dem Horizont).
var weather_rainbow_chance: float = 0.6
var weather_rainbow_minutes: Vector2 = Vector2(40.0, 90.0)
var weather_rainbow_fade_minutes: float = 8.0
var sky_rainbow_strength: float = 0.65
## Wolken folgen dem Wetter so schnell (Spielminuten für ganz zu/ganz auf).
var weather_cover_minutes: float = 50.0
## Windige Tage und Morgennebel: Chance je Jahreszeit.
var weather_wind_chance: Dictionary = {"summer": 0.15, "autumn": 0.35, "winter": 0.25}
var weather_fog_chance: Dictionary = {"summer": 0.08, "autumn": 0.3, "winter": 0.3}
## Morgennebel: dicht bis zur ersten Stunde, weg bis zur zweiten.
var weather_fog_hours: Vector2 = Vector2(7.5, 10.0)
## Wirkung auf das Licht (bei voller Bedeckung): Sonne so viel schwächer, Umgebungslicht so viel stärker, Himmel so grau
## (0–1), Dunst so viel dichter; Regenwolken so dunkel (0–1).
var weather_sun_dim: float = 0.7
var weather_ambient_boost: float = 0.35
var weather_sky_grey: float = 0.55
var weather_sky_grey_color: Color = Color(0.62, 0.66, 0.72)
var weather_haze_boost: float = 2.2
var weather_rain_darkness: float = 0.75
## Schneefall (seit dem Winter): so dunkel werden die Wolken (0–1, Schneewolken sind hell), Dunst so viel dichter bei vollem
## Schneefall (man sieht nicht so weit).
var weather_snow_darkness: float = 0.3
var weather_snow_haze_boost: float = 4.0
## Morgennebel: Dunst so viel dichter.
var weather_fog_haze_boost: float = 9.0
## Wind: Wolken ziehen so viel schneller.
var weather_wind_cloud_speed: float = 3.0
## Regentropfen (Rain): so viele bei vollem Regen, in diesem Umkreis um die Kamera (m), so hoch darüber (m), so schnell (m/s);
## Schräge bei Wind (m/s zur Seite); Spritzer am Boden (Anzahl gleichzeitig). 0 Tropfen = kein sichtbarer Regen.
var rain_count: int = 5000
var rain_radius: float = 13.0
var rain_height: float = 9.0
var rain_speed: float = 8.5
var rain_wind_slant: float = 1.6
var rain_splash_count: int = 1400
## Regenschirme (seit dem Wetter): Anteil der Passanten, die bei Regen draußen einen aufspannen (die anderen eilen), Modell,
## Farben des Stoffs (je Passant eine; jeder vierte Schirm hat Streifen in der zweiten Farbe), linkes Handgelenk so weit vom
## Kopf-Knochen (Raum des Skeletts, m: +x links, +z vorn – vor der Brust, der Stiel steht vor dem Gesicht senkrecht), Lage des
## Griffs in der linken Faust (Hand-Achsen: +y Finger, +z Handrücken; der Stiel zeigt zum Daumen nach oben), Sekunden zum
## Auf- und Zuklappen.
var umbrella_share: float = 0.8
var umbrella_model: String = "res://assets/models/characters/props/umbrella.glb"
var umbrella_colors: Array[Color] = [Color(0.62, 0.2, 0.18), Color(0.22, 0.35, 0.52), Color(0.3, 0.45, 0.3),
	Color(0.85, 0.66, 0.25), Color(0.55, 0.32, 0.5), Color(0.18, 0.2, 0.24), Color(0.9, 0.84, 0.72), Color(0.75, 0.42, 0.3)]
var umbrella_wrist_offset: Vector3 = Vector3(0.27, -0.24, 0.22)
## Richtung des Schirmstocks (Raum der Figur: +X links, +Z vorn): fast senkrecht, etwas nach hinten; mit der Hand seitlich läuft er neben
## dem Gesicht vorbei und das Dach sitzt über dem Kopf
var umbrella_shaft: Vector3 = Vector3(-0.04, 1.0, -0.16)
var umbrella_hold: Dictionary = {"pos": Vector3(0.0, 0.05, -0.028), "basis": Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))}
var umbrella_open_time: float = 0.6
## Bei Regen gehen alle so viel schneller (Anteil), so viele Leute sind bei starkem Regen noch unterwegs (Anteil), und ab so viel
## Nässe bleiben Bänke draußen leer.
var rain_hurry: float = 0.22
var rain_street_activity: float = 0.55
var rain_wet_seats: float = 0.3
## Bei starkem Regen besuchen so viel mehr Passanten einen Laden oder das Pub (Anteil).
var rain_shop_boost: float = 0.6
## Bei Schneefall (seit dem Winter): so viel schneller unterwegs (Anteil), so viele Leute sind bei dichtem Schneefall noch
## unterwegs (Anteil), so viel mehr gehen in einen Laden (Anteil). Liegt Schnee (Winter), setzt sich niemand auf Bänke draußen.
var snow_hurry: float = 0.1
var snow_street_activity: float = 0.65
var snow_shop_boost: float = 0.5
## Schneeflocken (Snowfall): so viele bei dichtem Schneefall, in diesem Umkreis um die Kamera (m), so hoch darüber (m), so schnell
## (m/s), Größe von–bis (m); Schräge bei Wind (m/s zur Seite); wie stark sie trudeln (Stärke, Größe der Wirbel in m).
var snowfall_count: int = 14000
var snowfall_radius: float = 14.0
var snowfall_height: float = 8.0
var snowfall_speed: float = 1.0
var snowfall_size: Vector2 = Vector2(0.03, 0.06)
var snowfall_wind_slant: float = 0.9
var snowfall_swirl: Vector2 = Vector2(0.35, 2.5)
## Staubteilchen im Lichtstrahl der Ladenfenster an ganz trüben Tagen (Anteil; bei Sonne alle).
var dust_overcast_share: float = 0.3
## Regenrauschen (assets/audio/ambience/rain.ogg, sobald es eine Aufnahme gibt): Lautstärke bei vollem Regen (dB).
var rain_sound_volume_db: float = -8.0

## Laternen an (abends) und aus (morgens), Stunden.
var lanterns_on_hour: float = 19.75
var lanterns_off_hour: float = 6.5
## Licht der Laternen (seit Testrunde 7b): warme Lichtkegel ohne Schatten – Farbe, Stärke, Reichweite (m), ab dieser
## Entfernung zur Kamera blenden sie aus (spart Rechenzeit).
var lantern_light_color: Color = Color(1.0, 0.7, 0.4)
var lantern_light_energy: float = 1.4
var lantern_light_range: float = 6.0
var lantern_light_fade_distance: float = 32.0
## Laternen nacheinander (seit der Design-Runde): so viele Spielminuten braucht die Welle von einem Ende der Straße zum anderen,
## jede Laterne bis zu so viel früher/später (Spielminuten), und so lange (echte Sekunden) flackert eine beim Angehen (0 = nie).
var lantern_wave_minutes: float = 12.0
var lantern_wave_jitter_minutes: float = 1.5
var lantern_flicker_seconds: float = 1.2
## Warmes Licht aus den Schaufenstern abends (ShopGlow): Farbe, Stärke, Reichweite (m), Höhe und Abstand vor der Front (m)
## Wimpelketten quer über die Straße (Bunting, seit „Modelle schöner“): an diesen Stellen entlang der Straße (x, m; nur wo auf
## beiden Seiten eine Hauswand ist), so hoch über dem Gehweg (m), so viel Durchhang je 10 m (m)
var bunting_x: Array[float] = [-11.5, 7.5, 19.0]
var bunting_height: float = 5.0
var bunting_sag: float = 0.55
var shop_glow_color: Color = Color(1.0, 0.72, 0.46)
var shop_glow_energy: float = 1.5
var shop_glow_range: float = 4.2
var shop_glow_height: float = 1.3
var shop_glow_out: float = 0.75
## Schein vor der Ladenfront tagsüber (Anteil von shop_glow_energy). Licht im Laden (seit dem zweiten Nachtest der Überarbeitung):
## Stärke abends, Anteil tagsüber, Reichweite (m), Höhe über dem Ladenboden (m), so viele Sekunden dauert An/Aus.
var shop_glow_day_share: float = 0.2
var shop_light_energy: float = 1.1
var shop_light_day_share: float = 0.55
var shop_light_range: float = 4.5
var shop_light_height: float = 2.1
var shop_light_fade: float = 0.6
## Licht in den Fenstern nachts: so viel heller leuchten die bewohnten Fenster, Anteil der Häuser/Stockwerke mit Licht je
## Stunde (0 Uhr … 23 Uhr; tagsüber egal).
var night_glow_boost: float = 1.7
var window_lit_share_by_hour: Array[float] = [0.3, 0.18, 0.1, 0.08, 0.08, 0.15, 0.35, 0.5, 0.5, 0.5, 0.5, 0.5,
	0.5, 0.5, 0.5, 0.5, 0.55, 0.65, 0.75, 0.8, 0.8, 0.7, 0.55, 0.42]
## Sternschnuppen: eine Gelegenheit alle so viele Sekunden (echte Zeit), mit dieser Chance
var shooting_star_period: float = 23.0
var shooting_star_chance: float = 0.35
## Sterne: Farbe (warm) und Helligkeit (seit Testrunde 7b etwas dunkler)
var star_color: Color = Color(1.0, 0.86, 0.66)
var star_brightness: float = 0.6
## Stützpunkte des Lichts (Stunde → Farben/Stärken; dazwischen weich gemischt, über Mitternacht weiter). Mondlicht seit dem
## Feinschliff am Garten halb so hell und kühler (Wunsch der Entwicklerin: „der scheint fast so hell wie die Sonne“). window_light =
## Tageslicht durch die Fenster der Bücherei (Anteil von window_daylight_energy).
var day_light_keys: Array[Dictionary] = [
	{"hour": 0.0, "sun_color": Color(1.0, 0.6, 0.4), "sun_energy": 0.0, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.16,
		"ambient_color": Color(0.24, 0.24, 0.36), "ambient_energy": 0.5, "sky_top": Color(0.03, 0.05, 0.13),
		"sky_horizon": Color(0.1, 0.13, 0.25), "fill_color": Color(0.5, 0.6, 0.95), "fill_energy": 0.22, "exposure": 1.3,
		"cloud_lit": Color(0.3, 0.33, 0.46), "cloud_shade": Color(0.11, 0.13, 0.22), "stars": 0.85, "window_light": 0.0},
	{"hour": 4.8, "sun_color": Color(1.0, 0.6, 0.4), "sun_energy": 0.0, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.16,
		"ambient_color": Color(0.24, 0.24, 0.36), "ambient_energy": 0.5, "sky_top": Color(0.03, 0.05, 0.13),
		"sky_horizon": Color(0.12, 0.15, 0.27), "fill_color": Color(0.5, 0.6, 0.95), "fill_energy": 0.22, "exposure": 1.3,
		"cloud_lit": Color(0.3, 0.33, 0.46), "cloud_shade": Color(0.11, 0.13, 0.22), "stars": 0.35, "window_light": 0.0},
	{"hour": 6.0, "sun_color": Color(1.0, 0.62, 0.42), "sun_energy": 0.85, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.1,
		"ambient_color": Color(0.5, 0.44, 0.5), "ambient_energy": 0.55, "sky_top": Color(0.34, 0.44, 0.7),
		"sky_horizon": Color(1.0, 0.7, 0.55), "fill_color": Color(0.75, 0.75, 0.95), "fill_energy": 0.38, "exposure": 1.12,
		"cloud_lit": Color(1.0, 0.76, 0.66), "cloud_shade": Color(0.55, 0.5, 0.62), "stars": 0.0, "window_light": 0.45},
	{"hour": 8.0, "sun_color": Color(1.0, 0.87, 0.72), "sun_energy": 1.5, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.55, 0.56, 0.58), "ambient_energy": 0.66, "sky_top": Color(0.32, 0.54, 0.86),
		"sky_horizon": Color(0.86, 0.86, 0.85), "fill_color": Color(0.8, 0.86, 1.0), "fill_energy": 0.52, "exposure": 1.0,
		"cloud_lit": Color(1.0, 0.98, 0.95), "cloud_shade": Color(0.72, 0.76, 0.86), "stars": 0.0, "window_light": 0.9},
	{"hour": 13.0, "sun_color": Color(1.0, 0.93, 0.83), "sun_energy": 1.65, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.56, 0.56, 0.56), "ambient_energy": 0.7, "sky_top": Color(0.28, 0.52, 0.88),
		"sky_horizon": Color(0.86, 0.88, 0.9), "fill_color": Color(0.8, 0.86, 1.0), "fill_energy": 0.55, "exposure": 1.0,
		"cloud_lit": Color(1.0, 1.0, 0.98), "cloud_shade": Color(0.74, 0.78, 0.88), "stars": 0.0, "window_light": 1.0},
	{"hour": 16.5, "sun_color": Color(1.0, 0.82, 0.6), "sun_energy": 1.6, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.56, 0.54, 0.52), "ambient_energy": 0.7, "sky_top": Color(0.3, 0.52, 0.84),
		"sky_horizon": Color(0.96, 0.84, 0.68), "fill_color": Color(0.8, 0.86, 1.0), "fill_energy": 0.55, "exposure": 1.0,
		"cloud_lit": Color(1.0, 0.95, 0.88), "cloud_shade": Color(0.72, 0.72, 0.82), "stars": 0.0, "window_light": 1.0},
	{"hour": 19.0, "sun_color": Color(1.0, 0.62, 0.38), "sun_energy": 1.3, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.0,
		"ambient_color": Color(0.6, 0.48, 0.44), "ambient_energy": 0.6, "sky_top": Color(0.32, 0.42, 0.7),
		"sky_horizon": Color(1.0, 0.62, 0.42), "fill_color": Color(0.85, 0.75, 0.85), "fill_energy": 0.45, "exposure": 1.05,
		"cloud_lit": Color(1.0, 0.68, 0.5), "cloud_shade": Color(0.5, 0.42, 0.56), "stars": 0.0, "window_light": 0.75},
	{"hour": 20.5, "sun_color": Color(1.0, 0.5, 0.35), "sun_energy": 0.5, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.08,
		"ambient_color": Color(0.32, 0.3, 0.44), "ambient_energy": 0.52, "sky_top": Color(0.12, 0.16, 0.36),
		"sky_horizon": Color(0.66, 0.44, 0.44), "fill_color": Color(0.6, 0.62, 0.95), "fill_energy": 0.3, "exposure": 1.18,
		"cloud_lit": Color(0.78, 0.52, 0.52), "cloud_shade": Color(0.25, 0.24, 0.35), "stars": 0.0, "window_light": 0.2},
	{"hour": 21.7, "sun_color": Color(1.0, 0.6, 0.4), "sun_energy": 0.0, "moon_color": Color(0.74, 0.8, 0.95), "moon_energy": 0.16,
		"ambient_color": Color(0.24, 0.24, 0.36), "ambient_energy": 0.5, "sky_top": Color(0.03, 0.05, 0.13),
		"sky_horizon": Color(0.1, 0.13, 0.25), "fill_color": Color(0.5, 0.6, 0.95), "fill_energy": 0.22, "exposure": 1.3,
		"cloud_lit": Color(0.3, 0.33, 0.46), "cloud_shade": Color(0.11, 0.13, 0.22), "stars": 0.4, "window_light": 0.0},
]
## Belebtheit der Straße je Stunde (0 Uhr … 23 Uhr; 1 = so viel wie bisher, mal street_activity) – ab 22 Uhr bis 5 Uhr
## kommt niemand mehr (Wunsch seit Testrunde 7b; Anwohner bleiben zu Hause, Läden sind zu),
## morgens Anwohner zur Arbeit, nachmittags am meisten, abends ruhiger.
## Nachtruhe (seit Testrunde 7b): von … bis … Uhr bleiben Anwohner zu Hause; Läden (auch der Pub) haben von … bis … Uhr
## offen (danach gehen Verkäufer und Gäste, unbemerkt); gegossen und gefegt wird nur von … bis … Uhr; nachts kommen Katzen
## so viel seltener.
var night_quiet_hours: Vector2 = Vector2(22.0, 5.0)
var shop_hours: Vector2 = Vector2(7.0, 22.0)
var resident_chore_hours: Vector2 = Vector2(7.0, 20.0)
var cat_night_interval_factor: float = 2.5
## Katzen begegnen sich nie näher als so viele Meter vor der Treppe der Bücherei (seit Testrunde 7b).
var cat_meet_entrance_gap: float = 3.0
var street_activity_by_hour: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.08, 0.25, 0.5, 0.75, 0.8, 0.85, 0.95,
	1.0, 1.0, 1.0, 1.05, 1.1, 1.05, 0.95, 0.8, 0.6, 0.35, 0.0, 0.0]

## Schlafen am Bett (seit Etappe 7): erlaubt von … bis … Uhr (über Mitternacht), Abdunkeln in Sekunden.
var sleep_from_hour: float = 20.0
var sleep_until_hour: float = 4.0
var sleep_fade_time: float = 1.2

## Hinterzimmer (seit Etappe 7, BackRoom; seit dem Nachtest von Etappe 8 rechts neben dem Laden im hinteren Teil des
## Modegeschäfts): Innenmaße (Breite x ab der rechten Ladenwand, Tiefe z), Innenseite der Wand zum Modegeschäft (z; dessen
## Laden endet davor – passt zu NOTCH in build_storybook_shop.py), Holztür in der rechten Ladenwand (Mitte z, Breite, Höhe)
## und Dachfenster (Breite, Länge; im Teil hinter dem Modegeschäft).
var back_room_size: Vector2 = Vector2(3.4, 3.0)
var back_room_front_z: float = 1.72
var back_room_door_z: float = 3.5
var back_room_door_width: float = 0.95
var back_room_door_height: float = 2.15
var back_room_skylight: Vector2 = Vector2(1.0, 0.6)


## --- Bücherei-Besucher und Ausleihe (seit Etappe 7, Teil 4: Lending, LibraryVisits) ---
## Besucher kommen von … bis … Uhr, solange das Schild an der Tür auf „Geöffnet“ steht (die letzten werden noch fertig).
var library_open_from_hour: float = 7.0
var library_open_until_hour: float = 20.0
## Besucher am Tag: anfangs zufällig zwischen x und y, mit vollen Regalen und vielen Sitzplätzen bis visitors_per_day_full.
var visitors_per_day_start: Vector2i = Vector2i(8, 12)
var visitors_per_day_full: int = 25
## Höchstens so viele gleichzeitig (anfangs … mit vollen Regalen).
var visitors_at_once_start: int = 3
var visitors_at_once_full: int = 6
## Ab so vielen Büchern in den Regalen bzw. Sitzplätzen gilt die Bücherei als „voll“ (Anteil Bücher : Sitze = 70 : 30).
var visitors_books_for_full: int = 220
var visitors_seats_for_full: int = 6
## Ein geplanter Besuch verfällt, wenn so lange (Spielstunden) niemand passend vorbeikam.
var visitor_ticket_expiry_hours: float = 1.5
## Gebühren (Taler): Leseausweis einmalig, je ausgeliehenes Buch.
var library_card_fee: int = 15
var book_lend_fee: int = 3
## Neue Leser: Anteil der Besucher ohne Ausweis = 1 − Ausweise / library_regulars, aber mindestens library_new_share_min.
var library_regulars: int = 40
var library_new_share_min: float = 0.12
## Bücher je Besucher (von … bis) und Rückgabe nach so vielen Tagen (von … bis; Uhrzeit zufällig).
var visitor_books: Vector2i = Vector2i(1, 3)
var loan_days: Vector2i = Vector2i(1, 3)
## Gespräche (seit Etappe 8): Tippgeschwindigkeit (Zeichen je Sekunde), Lautstärke des Tastaturklackerns, wie oft ein zweiter
## Satz zum Plaudern bzw. eine Frage mit Antworten kommt, wie schnell die Kamera der Figur folgt
var talk_chars_per_second: float = 38.0
var talk_clack_db: float = -12.0
## Tippgeräusch (seit dem Nachtest von Etappe 8 aus der Aufnahme der Entwicklerin, ui/type_1 …): bei jedem n-ten Buchstaben
## ein Anschlag (größer = ruhiger)
var talk_clack_every: int = 3
var talk_second_line_chance: float = 0.45
var talk_question_chance: float = 0.35
## Gäste in der Bücherei erzählen so oft von Büchern und dem Laden (Abschnitt „drinnen“ in talk.txt), sonst Alltägliches
var talk_inside_share: float = 0.65
## So lange (Sekunden, echte Zeit) gilt ein erneutes Gespräch mit derselben Figur als „noch mal“ (Gruß aus „wieder“)
var talk_again_time: float = 240.0
var talk_focus_speed: float = 6.0
## Besucher (seit Etappe 8): so oft ist ein Passant auf dem Weg zur Bücherei ein Stammgast; Freundschaft (höchstens
## friendship_max) – ab friend_close_level erzählen sie Vertrauteres, ab friend_bring_level bringen sie ab und zu jemanden mit
var regular_chance: float = 0.3
var friendship_max: int = 10
var friend_close_level: int = 3
var friend_bring_level: int = 5
var friend_bring_chance: float = 0.4
## Arten des Besuchs für Unbekannte (Gewichte): zielstrebig, stoebert, liest, zurueck
var visit_style_weights: Dictionary = {"zielstrebig": 3.0, "stoebert": 3.0, "liest": 2.0, "zurueck": 1.0}
## So hoch greifen Besucher noch ins Regal (Fachboden über dem Boden, m); darunter bücken sie sich
var visitor_reach_height: float = 1.4
var visitor_bend_height: float = 0.45
## Wünsche der Gäste (seit Etappe 8): so oft hat ein Gast einen (immer ein Genre), so viel Trinkgeld gibt es fürs Erfüllen,
## so viele Freundschaftsherzen bei Stammgästen; Gedankenblase so hoch über den Augen
var wish_chance: float = 0.3
var wish_tip: int = 10
var wish_friendship: int = 2
var wish_bubble_height: float = 0.45
## Hauptmenü (TitleScreen): Kamera auf den großen Baum mit der Rundbank (eigene kleine Welt TitleBackdrop, Mitte der Bank =
## Ursprung; Auge, Ziel, Sichtfeld – das Ziel liegt links neben der Insel, so stehen Baum und Bank rechts im Bild, die Krone
## neigt sich nach links und ist oben angeschnitten – so gefällt es der Entwicklerin am besten), Zeit zum
## Hereingleiten des Notizzettels und zum Überblenden ins Spiel bei „Weiterspielen“ (Sekunden).
var title_camera_eye: Vector3 = Vector3(-1.0, 2.5, 12.5)
var title_camera_target: Vector3 = Vector3(-4.4, 3.9, 0.0)
var title_camera_fov: float = 48.0
var title_note_time: float = 0.9
var title_fly_time: float = 1.6
## Hauptmenü als aufgeschlagenes Buch (TitleBook, seit der Testrunde nach 8d): Kamera (Auge, Ziel – Mitte des Falzes = Ursprung –,
## Sichtfeld), wie weit das Buch zur Kamera gekippt ist (Grad; 90 = genau frontal, Wunsch der Entwicklerin), wie schief es liegt
## (Grad, links tiefer – Wunsch der Entwicklerin), wie stark es schwebt (m) und sich wiegt (Grad). Das lebendige Bild auf der rechten Seite: Kamera auf Baum und
## Bank (Welt TitleBackdrop, hochkant; von weit weg mit engem Sichtfeld, damit nichts verzerrt – wie eine Zeichnung) und
## Auflösung des Bilds (Pixel, Breite).
var title_book_eye: Vector3 = Vector3(0.0, 0.0, 2.3)
var title_book_target: Vector3 = Vector3(0.0, 0.0, 0.0)
var title_book_fov: float = 34.0
var title_book_tilt: float = 90.0
var title_book_roll: float = 7.0
var title_book_bob: float = 0.012
var title_book_sway: float = 0.5
var title_picture_eye: Vector3 = Vector3(0.6, 5.8, 27.0)
var title_picture_target: Vector3 = Vector3(0.0, 3.45, 0.0)
var title_picture_fov: float = 25.0
var title_picture_width: int = 900
## Menü-Zettel: Größe (Pixel bei 1600 x 900) – er wird als Ganzes so verkleinert, dass er höchstens diesen Anteil der linken
## Buchseite bedeckt (Breite, Höhe)
var title_note_size: Vector2 = Vector2(448.0, 660.0)
var title_note_on_page: Vector2 = Vector2(0.84, 0.86)
## … und so viel Grad mehr gedreht als die Seite (liegt ein wenig verrutscht)
var title_note_turn: float = -2.0
## Story-Anfang (StoryIntro, neues Spiel): Maklerin (Name, fester Zufallswert fürs Aussehen; immer eine Frau), ihr Gehtempo
## (m/s), ab welchem Abstand zur Spielfigur sie an einer Station zu reden beginnt (m), Start der Spielfigur draußen (Abstand
## vor der Treppe, m) und so lange wartet sie nach dem letzten Satz, bevor sie geht (s). Texte: data/story/intro.txt
var story_agent_name: String = "Frau Lindemann"
var story_agent_seed: int = 4711
var story_walk_speed: float = 1.1
var story_talk_distance: float = 3.2
var story_player_start_distance: float = 2.6
var story_goodbye_wait: float = 1.0
## Letzte Station drinnen vor der Ladentür (Rückgabekasten, Türschild, Schlüssel): wo die Maklerin steht und wohin die Spielfigur
## von selbst geht – x = an der Wand entlang ab der Türmitte (positiv zum Rückgabekasten), y = Abstand von der Wand (m)
var story_door_agent_spot: Vector2 = Vector2(-0.85, 1.35)
var story_door_player_spot: Vector2 = Vector2(0.7, 2.15)
## Der große Schlüssel (KeyMoment): so viel vom Bild ist er hoch, so weit pendelt er beim Hängen (Grad)
var key_moment_height: float = 0.70
var key_moment_swing: float = 7.0
## Besuche der Geschichte (Story, StoryVisits): so lange nach der letzten erfüllten Bedingung geht die Figur los (s), so lange
## wartet sie in der Bücherei auf die Spielfigur (s, danach geht sie und kommt nach story_visit_retry noch einmal), und ab diesem
## Abstand geht sie der Spielfigur im Laden nach (m). Texte und Bedingungen: data/story/chapters.txt
var story_visit_delay: float = 4.0
## Wie weit vor der Bücherei die Figuren ungesehen losgehen (m entlang der Straße, das nächste freie zuerst)
var story_start_distances: Array[float] = [20.0, 27.0, 35.0]
var story_visit_wait: float = 300.0
var story_visit_retry: float = 40.0
var story_visit_follow: float = 3.6
## Lichterfest (StoryFestival): so weit stehen die Gäste um die Mitte des Platzes im Garten (m), so viele Laternen leuchten
## wirklich (die anderen nur durch ihr Glas), bis zu dieser Stunde bleiben alle
var festival_radius: float = 2.3
var festival_lights: int = 5
var festival_until_hour: float = 23.5
## So viele Sekunden wartet Herr Quast höchstens auf Nachzügler, bevor er zu erzählen anfängt
var festival_patience: float = 90.0
var festival_lantern_scale: float = 0.8
## Erweiterungen (Expansions, App „Lindemann & Co.“): so viele Nächte arbeiten die Handwerker. Preise: data/expansions/*.tres
var expansion_build_nights: int = 1
## So oft schaut ExpansionSites nach, ob eine fertige Baustelle gerade niemand sieht (dann wird umgebaut, Sekunden)
var expansion_swap_check: float = 0.4
## Altes Gerümpel vor der Bücherei, solange der Platz vor der Tür gesperrt ist: Mitte entlang der Hauswand (x)
var terrace_junk_x: float = 1.2
## To-do-Zettel (Tutorial, nach der Übergabe): so lange bleibt ein fertiger Zettel hängen, bevor der nächste kommt (s)
var todo_next_delay: float = 2.5
## So viele Bedienungen lang zeigt die Theken-Ansicht die kleine Anleitung „So bedienst du“ (DeskSteps)
var desk_help_servings: int = 5
## Stempelkarte (seit Etappe 8): so viele Felder; ist sie voll, bekommt der Gast ein Lesezeichen und so viele Tage mehr Zeit
var stamp_card_size: int = 10
## Lautstärke des „Kaching“, wenn eine Bedienung an der Theke fertig ist (dB; seit dem Nachtest von Etappe 8 deutlich hörbar)
var checkout_kaching_db: float = -3.0
## Lesen im Sitzen: Lage des Buchs gegenüber der Brust (x seitlich, y hoch, z nach vorn; m bei normaler Figurgröße) und
## Neigung zum Gesicht (Grad, negativ = Oberkante zum Gesicht)
var passerby_read_offset: Vector3 = Vector3(0.0, -0.05, 0.28)
var passerby_read_tilt: float = -42.0
var stamp_bonus_extra_days: int = 3
## Bedienen an der Theke (Etappe 8): Bewegungen der Dinge auf der Theke (Ausweis, Buch über den Scanner, Tüte zum Gast), die
## Spielfigur rückt in so vielen Sekunden an ihren Platz, je Buch so lange, bis der Gast es aus dem Korb auf die Theke gehoben hat.
## Seit der Testrunde nach 8d schneller (Wunsch: „ich würde gern schneller bedienen“); so lange steckt der Ausweis im Leser.
var desk_card_time: float = 0.4
var desk_book_time: float = 0.36
var desk_push_time: float = 0.45
var desk_step_time: float = 0.4
var desk_unpack_time: float = 0.26
var desk_card_read_time: float = 0.45
## Der Gast stellt seinen Korb so weit seitlich neben sich vor der Theke ab (m, im Raum der Theke)
var counter_basket_side: float = 0.42
## Platz der Spielfigur beim Bedienen: x seitlich, z = Abstand zur Thekenmitte (Spielfigur auf -Z; y = Augenhöhe über der
## Platte, nur für das Prüfwerkzeug desk_probe mit fester Kamera und Sichtfeld links bis rechts in Grad).
var desk_camera_eye: Vector3 = Vector3(0.0, 0.6, -0.62)
var desk_camera_hfov: float = 92.0
## So weit (Bildpunkte bei 900 Bildhöhe) um ein Ding auf der Theke zählt der Punkt in der Bildmitte als „darauf“
var desk_pick_radius: float = 70.0
## Bücher an der Theke: so viele Bildpunkte rund um jedes Buch zählen noch als Treffer (bei 900 px Bildhöhe)
var desk_pick_margin: float = 28.0
## Am Regal stöbern: so viele Regale (von … bis), Sekunden je Regal.
var visitor_shelf_stops: Vector2i = Vector2i(1, 3)
var visitor_browse_time: Vector2 = Vector2(4.0, 9.0)
## Findet jemand sein Lieblings-Genre nicht, nimmt er mit dieser Chance trotzdem etwas anderes mit.
var visitor_other_genre_chance: float = 0.55
## Hinsetzen und lesen (wenn ein Sitzplatz frei ist): Chance, Dauer in Sekunden (echte Zeit).
var visitor_read_chance: float = 0.35
var visitor_read_time: Vector2 = Vector2(40.0, 90.0)
## Lesen im Garten (seit Zettel 04 der Oase): Chance, dass jemand, der lesen will, dafür durch die Gartentür des Glasanbaus hinaus
## auf eine Bank oder einen Stuhl im Garten geht (wenn dort einer frei und erreichbar ist).
var visitor_garden_chance: float = 0.5
## Wegnetz im Laden: Rastergröße (m) und Abstand zu Möbeln/Wänden (Radius einer Figur, m).
var visitor_grid_step: float = 0.15
var visitor_clearance: float = 0.26
## Theke: Glocke (Lautstärke dB), Handgelenk beim Hinhalten des Ausweises so hoch über der Platte, Spielfigur zählt bis so weit
## hinter der Theke.
var counter_bell_volume_db: float = -4.0
var counter_card_height: float = 0.08
var counter_staff_reach: float = 1.6
## Besucher gehen in der Bücherei mindestens/höchstens so schnell (m/s; seit Testrunde 7b – manche schlenderten sehr langsam).
var visitor_speed_range: Vector2 = Vector2(1.05, 1.35)
