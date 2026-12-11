extends CanvasLayer
## Anzeige über dem Spielbild: Punkt in der Bildmitte, Tastensymbole darunter und Kontostand.
##
## Bekommt von der Spielfigur über das Signal "interaction_target_changed"
## mitgeteilt, welches interaktive Objekt gerade anvisiert wird. Statt Sätzen erscheinen
## darunter nur kleine Tastensymbole mit höchstens einem Wort (KeyHints), z. B. [E] Öffnen.
## Halte-Aktionen (E halten, Q halten, Linksklick halten) zeigen einen Ring um ihr Symbol.
## Trage ich Bücher, stehen die Tragehinweise (Ablegen, Einräumen, Drehen, Blättern, Lager)
## klein unten neben dem Bücherstapel (CarryIndicator) – nicht mitten im Bild.

const FADE_TIME := 0.15
const CROSSHAIR_IDLE_ALPHA := 0.45
const CROSSHAIR_ACTIVE_SCALE := 1.6

## Platzhalter-Symbole für den Gestaltungsmodus (im Inspektor austauschbar).
@export var paint_roller_icon: Texture2D
@export var carpet_icon: Texture2D
@export var ceiling_icon: Texture2D

@onready var _crosshair: Panel = $Crosshair
@onready var _cursor_icon: TextureRect = $CursorIcon
## Filter im Gestaltungsmodus offen (Mauszeiger frei, kein Punkt in der Mitte)
var _filter_open := false
@onready var _money_label: Label = %MoneyLabel
@onready var _money_change_label: Label = %MoneyChangeLabel

var _target: Interactable = null
var _hold_ring: HoldRing
var _key_hints: KeyHints
var _seated := false
var _carry_indicator: CarryIndicator
var _world_placer: LooseBooks
var _tween: Tween
var _money_tween: Tween
var _clock_label: Label
var _weather_icon: TipSymbol
## Ganz ausgeblendet (z. B. auf dem Hauptmenü, TitleScreen)
var suppressed := false
var _todo_layer: CanvasLayer


func _ready() -> void:
	_crosshair.modulate.a = CROSSHAIR_IDLE_ALPHA
	_money_change_label.modulate.a = 0.0
	_money_label.text = Wallet.format(Wallet.money)
	Wallet.money_changed.connect(_on_money_changed)
	_add_clock()
	# Notizzettel am Morgen (seit Etappe 7)
	add_child(MorningNote.new())
	# To-do-Zettel am rechten Rand (seit dem Story-Anfang, Tutorial) – auf einer eigenen Ebene über dem Theken-Tablet
	# (Ebene 4), damit man die Aufgaben auch beim Bestellen lesen kann
	_todo_layer = CanvasLayer.new()
	_todo_layer.name = "TodoLayer"
	_todo_layer.layer = 5
	add_child(_todo_layer)
	_todo_layer.add_child(TodoNote.new())
	# Ring um die Bildmitte beim Gedrückthalten von E
	_hold_ring = HoldRing.new()
	_hold_ring.set_anchors_preset(Control.PRESET_CENTER)
	_hold_ring.size = Vector2(40, 40)
	_hold_ring.position -= _hold_ring.size / 2.0
	add_child(_hold_ring)
	# Tastensymbole unter der Bildmitte
	_key_hints = KeyHints.new()
	_key_hints.anchor_left = 0.0
	_key_hints.anchor_right = 1.0
	_key_hints.anchor_top = 0.5
	_key_hints.anchor_bottom = 0.5
	_key_hints.offset_top = 16.0
	_key_hints.offset_bottom = 56.0
	add_child(_key_hints)


## Uhr neben dem Geld (seit Etappe 7): Wochentag und Uhrzeit, z. B. „Mo 9:40“ (in Schritten von 10 Spielminuten).
func _add_clock() -> void:
	var box := _money_label.get_parent()
	var dot := Label.new()
	dot.text = "·"
	dot.add_theme_color_override("font_color", Color(1, 0.96, 0.88, 0.55))
	dot.add_theme_font_size_override("font_size", 17)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(dot)
	_clock_label = Label.new()
	_clock_label.name = "ClockLabel"
	_clock_label.add_theme_color_override("font_color", Color(1, 0.96, 0.88, 0.96))
	_clock_label.add_theme_color_override("font_shadow_color", Color(0.16, 0.09, 0.04, 0.6))
	_clock_label.add_theme_constant_override("shadow_offset_x", 1)
	_clock_label.add_theme_constant_override("shadow_offset_y", 1)
	_clock_label.add_theme_font_size_override("font_size", 17)
	_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_clock_label)
	# Wetter-Symbol neben der Uhr (seit dem Wetter): Sonne, Wolke, Regen, Nebel, nachts der Mond
	_weather_icon = TipSymbol.create(Weather.symbol(), Color(1, 0.96, 0.88, 0.92), 22.0)
	_weather_icon.name = "WeatherIcon"
	_weather_icon.visible = GameConfig.weather_enabled
	box.add_child(_weather_icon)
	GameClock.minute_passed.connect(_on_minute)
	Weather.changed.connect(_on_weather_changed)
	_update_clock()


func _on_minute(_m: int) -> void:
	_update_clock()


func _on_weather_changed(_kind: String) -> void:
	_update_clock()


func _update_clock() -> void:
	var m := int(GameClock.minute_of_day()) / 10 * 10
	var text := "%s %s" % [GameClock.weekday_name(true), GameClock.time_text(m)]
	if _clock_label.text != text:
		_clock_label.text = text
	if _weather_icon and _weather_icon.kind != Weather.symbol():
		_weather_icon.kind = Weather.symbol()
		_weather_icon.tooltip_text = String(Weather.NAMES.get(Weather.kind, ""))
		_weather_icon.queue_redraw()


func _process(_delta: float) -> void:
	# Im Pausenmenü ausblenden (dieser Knoten läuft auch bei Pause weiter), ebenso auf dem Hauptmenü (suppressed)
	visible = not get_tree().paused and not suppressed
	_todo_layer.visible = visible  # eigene Ebene: blendet sich nicht von selbst mit aus
	# Laufend aktualisieren, da sich die Wörter ändern können (z. B. Licht an -> aus)
	_key_hints.show_hints(_current_hints())
	var carry := _get_carry_indicator()
	if carry:
		carry.show_hints(_carry_hints())


## Welche Tastensymbole gerade passen (mit je einem kurzen Wort).
func _current_hints() -> Array:
	if _seated:
		return [{"input": "interact", "word": "Aufstehen"}]
	# Spielzeug in der Hand: E wirft es (hat Vorrang vor allem anderen auf E)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and is_instance_valid(player.held_toy):
		return [{"input": "interact", "word": "Werfen"}]
	# Beim Bedienen an der Theke (CounterDesk): was ein Linksklick auf das Ding in der Bildmitte tut
	var desk := get_tree().get_first_node_in_group(CounterDesk.GROUP)
	if desk:
		return desk.current_hints()
	if not is_instance_valid(_target):
		return []
	var hints := []
	if not _target.take_text.is_empty():
		hints.append({"input": "take", "word": _target.take_text})
	if not _target.menu_text.is_empty():
		hints.append({"input": "menu", "word": _target.menu_text})
	if _target.supports_hold and not _target.hold_prompt_text.is_empty():
		hints.append({"input": "interact_hold", "word": _target.hold_prompt_text})
	if not _target.prompt_text.is_empty():
		hints.append({"input": "interact", "word": _target.prompt_text})
	return hints


## Tragehinweise unten neben dem Bücherstapel (nur, wenn ich Bücher trage). Drehen nur, wo
## das Mausrad wirkt (frei ablegen), Blättern nur bei mehreren Büchern und wenn E nicht
## gerade etwas anderes tut.
func _carry_hints() -> Array:
	if BookStock.carried.is_empty() or _seated:
		return []
	var place_word := "Ablegen"
	if is_instance_valid(_target) and _target.handles_placing and not _target.place_text.is_empty():
		place_word = _target.place_text  # z. B. „Geben“ bei einem Gast, der auf ein Buch wartet
	var hints := [{"input": "place", "word": place_word}]
	if is_instance_valid(_target) and _target.supports_place_all:
		hints.append({"input": "place_all", "word": "Einräumen"})
	var placer := _get_world_placer()
	if placer and placer.can_turn():
		hints.append({"input": "rotate", "word": "Drehen"})
	if BookStock.carried.size() > 1 and not (is_instance_valid(_target) and _target.reacts_to_interact()):
		hints.append({"input": "cycle", "word": "Blättern"})
	hints.append({"input": "store_hold", "word": "Lager"})
	return hints


func _get_world_placer() -> LooseBooks:
	if not is_instance_valid(_world_placer):
		_world_placer = get_tree().get_first_node_in_group(Player.WORLD_PLACER_GROUP) as LooseBooks
	return _world_placer


func _get_carry_indicator() -> CarryIndicator:
	if not is_instance_valid(_carry_indicator):
		_carry_indicator = get_tree().get_first_node_in_group(CarryIndicator.GROUP) as CarryIndicator
	return _carry_indicator


## Kontostand aktualisieren; Einnahmen und Ausgaben erscheinen kurz darunter (+80 / −320). Seit der großen Überarbeitung
## zählt die Zahl weich hoch bzw. herunter, bei Einnahmen hüpft die Anzeige kurz und Münzen klimpern (außer an der Theke –
## dort klingt schon das Kaching).
func _on_money_changed(money: int, change: int) -> void:
	if change == 0:
		_money_label.text = Wallet.format(money)
		return
	# das Schildchen schwingt kurz (seit der Design-Runde)
	var sign_panel := _money_label.get_parent().get_parent() as HudSign
	if sign_panel:
		sign_panel.bump(clampf(absf(change) / 50.0, 0.5, 1.0))
	_count_money(money - change, money)
	if change > 0:
		_bounce_money()
		if Wallet.last_reason != "Ausleihe":
			Audio.play("ui/coins", GameConfig.coins_volume_db, Audio.vary(0.05))
	_money_change_label.text = ("+" if change > 0 else "−") + Wallet.format(absi(change))
	if _money_tween:
		_money_tween.kill()
	_money_change_label.modulate.a = 1.0
	_money_tween = create_tween()
	_money_tween.tween_interval(1.6)
	_money_tween.tween_property(_money_change_label, "modulate:a", 0.0, 0.8)


var _count_tween: Tween
var _bounce_tween: Tween
var _shown_money := -1


## Kontostand zählt in GameConfig.money_count_time Sekunden zum neuen Wert.
func _count_money(from: int, to: int) -> void:
	if _count_tween:
		_count_tween.kill()
	if _shown_money >= 0:
		from = _shown_money
	_count_tween = create_tween()
	_count_tween.tween_method(func(v: float) -> void:
		_shown_money = roundi(v)
		_money_label.text = Wallet.format(_shown_money), float(from), float(to), GameConfig.money_count_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_count_tween.tween_callback(func() -> void: _shown_money = -1)


## Die Geld-Anzeige hüpft kurz (wächst federnd und kommt zurück).
func _bounce_money() -> void:
	var panel := _money_label.get_parent().get_parent() as Control
	if panel == null:
		return
	panel.pivot_offset = panel.size / 2.0
	if _bounce_tween:
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(panel, "scale", Vector2.ONE * 1.12, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Fortschritt beim Gedrückthalten von E bzw. Q (-1 = Ring ausblenden). Der Ring liegt um
## das passende Tastensymbol – sind die Hinweise aus, um die Bildmitte.
func _on_player_hold_progress_changed(progress: float, action: StringName = &"interact") -> void:
	var on_icon := false
	if action == &"interact":
		on_icon = _key_hints.set_hold_progress("interact_hold", progress)
	else:
		# Q halten und Linksklick halten: Ring um das Symbol in den Tragehinweisen
		var carry := _get_carry_indicator()
		var input := "store_hold" if action == &"store_books" else "place_all"
		on_icon = carry != null and carry.set_hold_progress(input, progress)
	_hold_ring.progress = -1.0 if on_icon else progress


## Im Sitzen dezent zeigen, wie man wieder aufsteht.
func _on_player_seated_changed(seated: bool) -> void:
	_seated = seated


func _on_player_interaction_target_changed(target: Interactable) -> void:
	_target = target
	var is_active := target != null

	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var crosshair_scale := Vector2.ONE * (CROSSHAIR_ACTIVE_SCALE if is_active else 1.0)
	_tween.tween_property(_crosshair, "scale", crosshair_scale, FADE_TIME)
	_tween.tween_property(_crosshair, "modulate:a", 1.0 if is_active else CROSSHAIR_IDLE_ALPHA, FADE_TIME)


## Bei offenem Filter im Gestaltungsmodus ist der Mauszeiger sichtbar – dann wird der Punkt in
## der Bildmitte nicht gebraucht.
func _on_build_mode_filter_open_changed(open: bool) -> void:
	_filter_open = open
	_crosshair.visible = not open and not _cursor_icon.visible
	_cursor_icon.modulate.a = 0.0 if open else 1.0


## Beim Gestalten: Farbroller (Wand), Teppich (Boden) oder Deckenroller statt des Punkts.
func _on_build_mode_cursor_icon_changed(icon: String) -> void:
	match icon:
		"roller":
			_cursor_icon.texture = paint_roller_icon
		"carpet":
			_cursor_icon.texture = carpet_icon
		"ceiling":
			_cursor_icon.texture = ceiling_icon
		_:
			_cursor_icon.texture = null
	_cursor_icon.visible = _cursor_icon.texture != null
	_crosshair.visible = not _cursor_icon.visible and not _filter_open
