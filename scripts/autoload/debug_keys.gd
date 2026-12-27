extends Node
## Testtasten zum Ausprobieren während der Entwicklung (Autoload "DebugKeys").
##
## F9  (Aktion "debug_fill_return_box"): ein paar Bücher in den Rückgabekasten legen,
##      solange es noch keine Besucher gibt.
## F10 (Aktion "debug_add_money"): Testgeld (GameConfig.debug_money_amount) dazubekommen.
## F11 (Aktion "debug_unlock_all"): ALLES freischalten – alle Erweiterungen (Platz vor der Tür, Garten, Glasanbau, Häuschen),
##      alle Genres, alle Fassaden-Varianten und alle Seiten im Buch der Torgasse. Wird gespeichert; die Geschichte geht trotzdem weiter.
## F1  (Aktion "debug_next_visit", seit der Story): Der nächste Besuch der Geschichte kommt sofort – ohne auf Bücher, Tage und
##      Bauarbeiten zu warten (Story, StoryVisits).
## F2  (Aktion "debug_skip_hour", seit Etappe 7): eine Stunde vorspringen (nicht F7: das hält in Godot das laufende Spiel an).
## F4  (Aktion "debug_toggle_paint"): nächster Bildstil – Weich, Klar, Aquarell (zum Vergleichen; wie die Einstellung).
##      Nicht F8: das ist in Godot „laufendes Spiel beenden“ (F7 = Pause, F5/F6 = Starten).
## F12 (Aktion "debug_weather", seit dem Wetter): Wetter durchschalten – wie gewürfelt, sonnig, wolkig, Regen, Regenbogen
##      (seit der Design-Runde), Nebel und Wind; im Winter statt Regen und Regenbogen am Ende Schneefall.
##
## Alle Testtasten auf einmal abschalten: in GameConfig debug_keys_enabled = false setzen.


## Alles zum Anschauen öffnen (auch für Prüfwerkzeuge).
func unlock_everything() -> void:
	Expansions.unlock_all()
	for genre in Catalog.get_all_genres():
		BookStock.unlock_genre(genre.get_id())
	FacadeDesign.unlock_everything()
	Story.unlock_all_pages()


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
		unlock_everything()
		Notice.post(self, "Alles freigeschaltet (Test)")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_next_visit"):
		var who := Story.force_visit()
		Notice.post(self, "%s kommt vorbei (Test)" % who if not who.is_empty() else "Gerade kein Besuch übrig (Test)")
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
