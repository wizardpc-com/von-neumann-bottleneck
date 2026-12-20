extends SceneTree
var failures: Array[String] = []
func _init() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	preload("res://src/lab/lab_features.gd").classic = true # verifies the classic Home/tutorial surfaces
	preload("res://src/lab/lab_features.gd").core_journey = true
	var localization: Node = root.get_node("Localization")
	var mode: Node = root.get_node("WindowMode")
	var remote: Node = root.get_node("RemoteFeedback"); remote.set_process(false)
	var save: Dictionary = root.get_node("GlobalSave")._save_snapshot()
	var settings := ConfigFile.new(); settings.set_value("other","keep",17); settings.save("user://presentation.cfg")
	check(localization.set_preferred_locale("en"),"Can persist English.")
	mode.set_sound(false,0.25); mode.set_reduced_motion(true); mode.set_frame_limit(120)
	mode.set_ambience(true,0.2,true)
	settings.load("user://presentation.cfg")
	check(settings.get_value("interface","locale")=="en" and settings.get_value("audio","volume")==0.25 and settings.get_value("other","keep")==17,"Presentation preferences coexist without erasing unknown settings.")
	check(settings.get_value("ambience","enabled") and settings.get_value("ambience","volume")==0.2 and settings.get_value("ambience","reduced_dynamics"),"Ambience preferences persist independently.")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")),"Effects mute does not mute independently enabled ambience.")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")),"Mute applies to actual effect audio bus.")
	var prompt: GDScript = load("res://src/playtest/sharing_first_choice.gd")
	ProjectSettings.set_setting("application/feedback_privacy_url","")
	check(not prompt.needs_choice(),"Offline build never shows sharing prompt.")
	remote.endpoint="http://127.0.0.1:9876/v1"
	check(prompt.needs_choice(),"Configured endpoint shows an explicit first choice.")
	var launcher := Button.new()
	root.add_child(launcher)
	launcher.grab_focus()
	var offline_link_prompt: CanvasLayer = prompt.new(); root.add_child(offline_link_prompt); await process_frame
	check(offline_link_prompt.find_child("PrivacyNoticeLink",true,false)==null,"An unconfigured privacy URL does not show a link.")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	escape.echo = true
	offline_link_prompt._input(escape)
	check(offline_link_prompt.overlay.visible and prompt.needs_choice(), "Held Escape cannot persist a first-choice refusal")
	escape.echo = false
	var playtest: Node = root.get_node("PlaytestData")
	playtest.set_feedback_visible(true, &"sharing-test")
	offline_link_prompt._input(escape)
	check(offline_link_prompt.overlay.visible and prompt.needs_choice(), "Feedback owns Escape above the sharing prompt")
	playtest.set_feedback_visible(false, &"sharing-test")
	offline_link_prompt._input(escape)
	check(not offline_link_prompt.overlay.visible and not prompt.needs_choice() and not remote.enabled and launcher.has_focus(), "Fresh Escape declines and restores the launcher")
	offline_link_prompt.queue_free(); await process_frame
	launcher.free()
	remote.endpoint="http://127.0.0.1:9878/v1"
	var Moments: GDScript = load("res://src/playtest/playtest_moments.gd")
	var unlinked_moments: Node = Moments.new(); root.add_child(unlinked_moments); await process_frame
	check(unlinked_moments.find_child("PrivacyNoticeLink",true,false)==null,"Feedback settings also hide an unconfigured privacy link.")
	unlinked_moments.queue_free(); await process_frame
	ProjectSettings.set_setting("application/feedback_privacy_url","https://privacy.example.test/privacy.html")
	var linked_prompt: CanvasLayer = prompt.new(); root.add_child(linked_prompt); await process_frame
	var first_link: LinkButton = linked_prompt.find_child("PrivacyNoticeLink",true,false)
	var inventory: Button = linked_prompt.find_child("SharingInventory",true,false)
	var local_choice: Button = linked_prompt.find_child("SharingLocalOnly",true,false)
	var basic_choice: Button = linked_prompt.find_child("SharingBasic",true,false)
	check(first_link!=null and first_link.get_signal_connection_list("pressed").size()==1,"Configured HTTPS notice has an explicit clickable first-choice link.")
	if first_link!=null:
		check(inventory==null and first_link.get_node(first_link.focus_next)==local_choice and local_choice.get_node(local_choice.focus_next)==basic_choice and basic_choice.get_node(basic_choice.focus_next)==first_link,"The visible details link and two choices form a keyboard loop.")
		check(first_link.get_node(first_link.focus_previous)==basic_choice and local_choice.get_node(local_choice.focus_previous)==first_link,"The first-choice keyboard loop also works backwards.")
		check(local_choice.size==basic_choice.size and local_choice.get_parent()==basic_choice.get_parent() and local_choice.has_focus(),"Decline and Accept have equal dimensions, with initial focus on Decline.")
	var linked_moments: Node = Moments.new(); root.add_child(linked_moments); await process_frame
	var feedback_link: LinkButton = linked_moments.find_child("PrivacyNoticeLink",true,false)
	check(feedback_link!=null and feedback_link.get_signal_connection_list("pressed").size()==1,"Feedback settings offer the same explicit HTTPS notice link.")
	for locale: String in ["zh_CN","en"]:
		localization.set_locale(locale)
		if first_link!=null: check(first_link.text==localization.text(&"settings.sharing_details"),"First-choice notice link follows "+locale)
		check(local_choice.text==("拒绝服务" if locale=="zh_CN" else "Decline service") and basic_choice.text==("接受服务" if locale=="zh_CN" else "Accept service"),"Both decision labels follow "+locale)
		if feedback_link!=null: check(feedback_link.text==localization.text(&"sharing.view_privacy_notice"),"Feedback notice link follows "+locale)
	local_choice.pressed.emit()
	check(not linked_prompt.overlay.visible and not prompt.needs_choice() and not remote.enabled and remote.queue.is_empty(),"Decline closes the prompt, persists refusal and leaves play available without uploads.")
	linked_moments.queue_free(); linked_prompt.queue_free(); await process_frame
	ProjectSettings.set_setting("application/feedback_privacy_url","")
	var old_choice := ConfigFile.new(); old_choice.set_value("choice","endpoint",remote.endpoint); old_choice.set_value("choice","notice","2026-09-11"); old_choice.save("user://sharing_prompt.cfg")
	check(prompt.needs_choice(),"A previously declined older notice must be presented again for the configured endpoint.")
	check(prompt.remember_choice("local") and not prompt.needs_choice() and not remote.enabled,"Decline persists and never enables uploads.")
	remote.endpoint="http://127.0.0.1:9877/v1"
	check(prompt.needs_choice(),"Endpoint change requires a new first choice.")
	check(prompt.remember_choice("basic") and remote.enabled and remote.queue.is_empty() and remote.eligible_visits.is_empty() and not remote.scores_enabled,"Basic consent has no backfill or score permission.")
	mode.reset_presentation()
	check(remote.enabled and remote.sharing_mode=="basic" and mode.frame_limit==60 and mode.sound_enabled and is_equal_approx(mode.sound_volume,0.7),"Defaults reset does not alter privacy.")
	check(not mode.ambience_enabled and is_equal_approx(mode.ambience_volume,0.3) and not mode.ambience_reduced_dynamics,"Reset restores optional ambience defaults.")
	var after: Dictionary = root.get_node("GlobalSave")._save_snapshot()
	# Snapshot generation time is not player progress.
	save.erase("saved_at_utc"); after.erase("saved_at_utc")
	check(after==save,"Settings and consent do not alter progression.")
	var diagnostics: GDScript = load("res://src/ui/support_diagnostics.gd")
	var path: String = diagnostics.export_local()
	var report: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(report.has("build_id") and not report.has("client_id") and not report.has("endpoint") and not report.has("path"),"Diagnostic export is bounded and excludes identities and device paths.")
	var first_contents: String = FileAccess.get_file_as_string(path)
	var second_path: String = diagnostics.export_local()
	check(not second_path.is_empty() and second_path!=path and FileAccess.get_file_as_string(path)==first_contents,"Repeated diagnostic exports preserve earlier reports.")
	remote.set_sharing_mode("local"); remote.endpoint=""
	for locale: String in ["zh_CN","en"]:
		localization.set_locale(locale)
		var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate(); root.add_child(hub)
		hub.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT); hub.size=Vector2(1280,720); hub._open_options_menu()
		for frame: int in range(5): await process_frame
		var quick_language: OptionButton = hub.find_child("HubLanguageChoice",true,false)
		check(quick_language.selected == (0 if locale == "zh_CN" else 1),"Homepage language reflects the saved/current locale.")
		var header: Control = hub.find_child("HeaderActions",true,false)
		check(Rect2(Vector2.ZERO,hub.size).encloses(header.get_global_rect()),"Homepage controls fit the minimum window in "+locale)
		check(not header.get_global_rect().intersects(hub.find_child("TaskTreeEntry",true,false).get_global_rect()),"Language controls leave the task-tree entry unobstructed.")
		var panel: Control = hub.find_child("ChapterOptionsPanel",true,false)
		check(hub.size==Vector2(1280,720) and Rect2(Vector2.ZERO,hub.size).encloses(panel.get_global_rect()),"Settings panel fits minimum viewport in "+locale)
		check(panel.get_global_rect().encloses(hub.options_resume_button.get_global_rect()),"Close stays visible below scrolling content.")
		var tabs: TabContainer = hub.find_child("SettingsCategories",true,false)
		check(tabs != null and tabs.get_tab_count() == 3,"Settings groups controls in three illustrated pages.")
		if tabs == null: hub.queue_free(); continue
		for index: int in 3:
			tabs.current_tab = index
			for frame: int in range(4): await process_frame
			check(tabs.get_tab_icon(index) != null,"Settings category has a graphic icon.")
			for node: Node in hub.options_overlay.find_children("*","Control",true,false):
				var control := node as Control
				if control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree(): continue
				var next: Node = control.get_node_or_null(control.focus_next)
				if next is Control: check(next.is_visible_in_tree(),"Settings focus stays on the visible category.")
		check(hub.options_resume_button.is_visible_in_tree() and panel.get_global_rect().encloses(hub.options_resume_button.get_global_rect()),"Return stays visible while changing settings categories.")
		var reset: Button = hub.find_child("ResetPresentation",true,false); reset.grab_focus()
		var reset_dialog: ConfirmationDialog = hub.find_child("ResetPresentationConfirm",true,false)
		check(reset_dialog.ok_button_text==localization.text(&"common.confirm") and reset_dialog.cancel_button_text==localization.text(&"common.cancel"),"Reset confirmation buttons follow the selected language.")
		for frame: int in range(4): await process_frame
		var scroll: ScrollContainer = hub.find_child("SettingsScroll2",true,false)
		check(scroll.get_global_rect().encloses(reset.get_global_rect()),"Keyboard focus reveals the reset action within its support page.")
		var export_button: Button = hub.find_child("ExportDiagnostics",true,false)
		export_button.pressed.emit()
		var folder_button: Button = hub.options_open_export_folder_button
		check(folder_button.visible and reset.get_node(reset.focus_previous)==folder_button,"Newly revealed export folder action joins the keyboard focus order.")
		folder_button.hide()
		check(reset.get_node(reset.focus_previous)!=folder_button,"Hidden export folder action leaves the keyboard focus order.")
		var moments: Node = root.get_node("PlaytestMoments"); moments.opinion.text="keep my draft"; moments.ratings[0].select(3)
		localization.set_locale("en" if locale=="zh_CN" else "zh_CN")
		check(moments.opinion.text=="keep my draft" and moments.ratings[0].selected==3,"Live feedback translation preserves draft and ratings.")
		var delete_dialog: ConfirmationDialog = moments.find_child("DeleteUploadsConfirm",true,false)
		check(delete_dialog.get_ok_button().text==localization.text(&"common.confirm") and delete_dialog.get_cancel_button().text==localization.text(&"common.cancel"),"Persistent deletion confirmation buttons refresh after a language change.")
		hub.queue_free(); await process_frame
	if failures.is_empty(): print("PASS: language/audio persistence, safe reset, first choice, diagnostic privacy and bounded bilingual settings")
	else:
		for message: String in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)
