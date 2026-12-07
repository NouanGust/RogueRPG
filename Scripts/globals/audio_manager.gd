extends Node

@onready var menu_music_player: AudioStreamPlayer = $MenuMusicPlayer

@export_group("UI")
@export var ui_click_sfx: AudioStream
@export var ui_hover_sfx: AudioStream
@export var ui_cancel_sfx: AudioStream
@export var ui_choose: AudioStream
@export var single_dice_rool: AudioStream
@export var multi_dice_rool: AudioStream


var _web_audio_unlocked: bool = not OS.has_feature("web")
var _pending_menu_music: bool = false


func _input(event: InputEvent) -> void:
	if _web_audio_unlocked:
		return
	var is_gesture := (
		(event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		or (event is InputEventKey and (event as InputEventKey).pressed)
	)
	if is_gesture:
		_web_audio_unlocked = true
		if _pending_menu_music:
			_pending_menu_music = false
			if not menu_music_player.playing:
				menu_music_player.play()


func play_menu_music() -> void:
	if not _web_audio_unlocked:
		_pending_menu_music = true
		return
	if not menu_music_player.playing:
		menu_music_player.play()
		

func stop_music() -> void:
	_pending_menu_music = false
	if menu_music_player.playing:
		menu_music_player.stop()

func play_ui_click() -> void:
	play_sfx(ui_click_sfx, false)
	
func play_ui_cancel() -> void:
	play_sfx(ui_cancel_sfx, false)
	
func play_ui_hover() -> void:
	play_sfx(ui_hover_sfx, false)
	
func play_ui_choose() -> void:
	play_sfx(ui_choose, false)
	
func play_single_dice() -> void:
	play_sfx(single_dice_rool, true)
	
func play_multi_dice() -> void:
	play_sfx(multi_dice_rool, true)
	


func play_buff_sfx(stream: AudioStream) -> void:
	play_sfx(stream, false, 1.18)

func play_debuff_sfx(stream: AudioStream) -> void:
	play_sfx(stream, false, 0.82)

func play_sfx(stream: AudioStream, randomize_pitch: bool = true, pitch_scale: float = 1.0) -> void:
	if stream == null: return
	
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	
	if randomize_pitch:
		player.pitch_scale = pitch_scale * randf_range(0.9, 1.1)
	else:
		player.pitch_scale = pitch_scale
		
	add_child(player)
	player.play()
	
	player.finished.connect(player.queue_free)
