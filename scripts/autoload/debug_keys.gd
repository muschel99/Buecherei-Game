extends Node
## Testtasten zum Ausprobieren während der Entwicklung (Autoload "DebugKeys").
##
## F9  (Aktion "debug_fill_return_box"): ein paar Bücher in den Rückgabekasten legen,
##      solange es noch keine Besucher gibt.
## F10 (Aktion "debug_add_money"): Testgeld (GameConfig.debug_money_amount) dazubekommen.
## F11 (Aktion "debug_unlock_all"): alle Fassaden-Varianten freischalten (bis die Geschichte das tut).
## F2  (Aktion "debug_skip_hour", seit Etappe 7): eine Stunde vorspringen (nicht F7: das hält in Godot das laufende Spiel an).
## F4  (Aktion "debug_toggle_paint"): nächster Bildstil – Weich, Klar, Aquarell (zum Vergleichen; wie die Einstellung).
##      Nicht F8: das ist in Godot „laufendes Spiel beenden“ (F7 = Pause, F5/F6 = Starten).
## F12 (Aktion "debug_weather", seit dem Wetter): Wetter durchschalten – wie gewürfelt, sonnig, wolkig, Regen, Regenbogen
##      (seit der Design-Runde), Nebel und Wind.
##
## Alle Testtasten auf einmal abschalten: in GameConfig debug_keys_enabled = false setzen.


func _unhandled_input(event: InputEvent) -> void:
	if not GameConfig.debug_keys_enabled:
		return
	if event.is_action_pressed("debug_fill_return_box"):
		BookStock.fill_return_box_for_testing()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_add_money"):
		Wallet.earn(GameConfig.debug_money_amount, "Testgeld")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_unlock_all"):
		FacadeDesign.unlock_everything()
		Notice.post(self, "Alle Fassaden-Varianten frei (Test)")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_skip_hour"):
		GameClock.skip_hour()
		Notice.post(self, "%s %s (Test)" % [GameClock.weekday_name(true), GameClock.time_text()])
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_weather"):
		Notice.post(self, "Wetter: %s (Test)" % Weather.next_test_step())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_toggle_paint"):
		Notice.post(self, "Bildstil: %s" % ImageStyle.next())
		get_viewport().set_input_as_handled()
