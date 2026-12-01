extends Node

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	SaveManager.save_directory = "res://.test-output/diag_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(SaveManager.save_directory)
	SaveManager.create_new_profile("Diag")
	GameState.start_new_run()
	GameState.set_selected_class(preload("res://Scripts/resources/Mage.tres"))
	GameState.set_rolled_attributes({"strength": 3, "intelligence": 8, "faith": 4, "agility": 4})
	GameState.add_item(preload("res://Scripts/resources/Items/potion_small.tres"))

	var battle = preload("res://Scenes/3D/battle_scene_3d.tscn").instantiate()
	get_tree().root.add_child(battle)
	get_tree().current_scene = battle

	await get_tree().create_timer(2.0).timeout
	var ui = battle.ui
	print("DIAG phase=", battle.phase, " current_attacks=", ui.current_attacks.size())
	print("DIAG actions_row visible=", ui.actions_row.visible, " rect=", ui.actions_row.get_global_rect())
	print("DIAG moves_container visible=", ui.moves_container.visible, " rect=", ui.moves_container.get_global_rect())

	ui.attack_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame

	print("DIAG AFTER ATTACK:")
	print("  actions_row visible=", ui.actions_row.visible)
	print("  moves_container visible=", ui.moves_container.visible, " rect=", ui.moves_container.get_global_rect(), " parent=", ui.moves_container.get_parent().name)
	for i in range(ui.move_buttons.size()):
		var b = ui.move_buttons[i]
		print("  btn ", i, " visible=", b.visible, " text=", b.text, " rect=", b.get_global_rect())

	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	img.save_png("res://.test-output/diag_attack.png")
	print("DIAG SAVED diag_attack.png")

	ui._close_moves_menu()
	ui.item_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	print("DIAG AFTER ITEM:")
	print("  inventory_panel visible=", ui.inventory_panel.visible, " rect=", ui.inventory_panel.get_global_rect(), " children=", ui.inventory_panel.item_grid.get_child_count())

	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img2 = get_viewport().get_texture().get_image()
	img2.save_png("res://.test-output/diag_item.png")
	print("DIAG SAVED diag_item.png")

	get_tree().quit(0)
