extends Node

const MENU_MUSIC_STREAM: AudioStream = preload("res://Assets/Music/MenuTheme.mp3")
const FALLBACK_BATTLE_MUSIC_STREAM: AudioStream = preload("res://Assets/Music/battleTheme.wav")
const BATTLE_MUSIC_PATH := "res://Assets/Music/Teste_musica_batalha.wav"

@onready var menu_music_player: AudioStreamPlayer = $MenuMusicPlayer

@export_group("UI")
@export var ui_click_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/013_Confirm_03.wav")
@export var ui_hover_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/001_Hover_01.wav")
@export var ui_cancel_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/029_Decline_09.wav")
@export var ui_choose: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/013_Confirm_03.wav")
@export var ui_denied_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/033_Denied_03.wav")
@export var use_item_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/051_use_item_01.wav")
@export var equip_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/070_Equip_10.wav")
@export var unequip_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/071_Unequip_01.wav")
@export var buy_sell_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/079_Buy_sell_01.wav")
@export var pause_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/092_Pause_04.wav")
@export var unpause_sfx: AudioStream = preload("res://Assets/Music/SFX/10_ui_sfx_free_samples/098_Unpause_04.wav")
@export var single_dice_rool: AudioStream
@export var multi_dice_rool: AudioStream


var _web_audio_unlocked: bool = not OS.has_feature("web")
var _pending_menu_music: bool = false
var _pending_battle_music: bool = false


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
		if _pending_battle_music:
			_pending_battle_music = false
			play_battle_music()
		elif _pending_menu_music:
			_pending_menu_music = false
			play_menu_music()


func play_menu_music() -> void:
	_pending_battle_music = false
	if not _web_audio_unlocked:
		_pending_menu_music = true
		return
	if menu_music_player.stream != MENU_MUSIC_STREAM:
		menu_music_player.stop()
		menu_music_player.stream = MENU_MUSIC_STREAM
	if not menu_music_player.playing:
		menu_music_player.play()


func play_battle_music() -> void:
	_pending_menu_music = false
	if not _web_audio_unlocked:
		_pending_battle_music = true
		return
	var battle_stream: AudioStream = null
	if ResourceLoader.exists(BATTLE_MUSIC_PATH):
		battle_stream = load(BATTLE_MUSIC_PATH) as AudioStream
	if battle_stream == null:
		battle_stream = FALLBACK_BATTLE_MUSIC_STREAM
	if menu_music_player.stream != battle_stream:
		menu_music_player.stop()
		menu_music_player.stream = battle_stream
	if not menu_music_player.playing:
		menu_music_player.play()
		

func stop_music() -> void:
	_pending_menu_music = false
	_pending_battle_music = false
	if menu_music_player.playing:
		menu_music_player.stop()

func play_ui_click() -> void:
	play_sfx(ui_click_sfx, true, 1.0, 0.08)
	
func play_ui_cancel() -> void:
	play_sfx(ui_cancel_sfx, true, 1.0, 0.05)
	
func play_ui_hover() -> void:
	play_sfx(ui_hover_sfx, true, 1.0, 0.05)
	
func play_ui_choose() -> void:
	play_sfx(ui_choose, true, 1.04, 0.07)

func play_ui_denied() -> void:
	play_sfx(ui_denied_sfx, false)

func play_use_item() -> void:
	play_sfx(use_item_sfx, false)

func play_equip() -> void:
	play_sfx(equip_sfx, false)

func play_unequip() -> void:
	play_sfx(unequip_sfx, false)

func play_buy_sell() -> void:
	play_sfx(buy_sell_sfx, false)

func play_pause() -> void:
	play_sfx(pause_sfx, false)

func play_unpause() -> void:
	play_sfx(unpause_sfx, false)
	
func play_single_dice() -> void:
	play_sfx(single_dice_rool, true)
	
func play_multi_dice() -> void:
	play_sfx(multi_dice_rool, true)
	


func play_buff_sfx(stream: AudioStream) -> void:
	play_sfx(stream, false, 1.18)

func play_debuff_sfx(stream: AudioStream) -> void:
	play_sfx(stream, false, 0.82)

func play_sfx(stream: AudioStream, randomize_pitch: bool = true, pitch_scale: float = 1.0, pitch_variation: float = 0.1) -> void:
	if stream == null: return
	
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	
	if randomize_pitch:
		player.pitch_scale = pitch_scale * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	else:
		player.pitch_scale = pitch_scale
		
	add_child(player)
	player.play()
	
	player.finished.connect(player.queue_free)
