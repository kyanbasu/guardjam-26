extends Control
class_name MoraleBar

@onready var gain_bar: Line2D = $GainBar
@onready var morale_bar: Line2D = $MoraleBar

var start_morale : float = 0.5

var x_pos : float = morale_bar.get_point_position(0).x
var y_start : float = morale_bar.get_point_position(0).y
var y_end : float = morale_bar.get_point_position(1).y

var diff : float = abs(y_start - y_end)

var morale_y = morale_bar.points[1].y
var gain_y = gain_bar.points[1].y

var morale_y_plan
var gain_y_plan

func _ready() -> void:
	morale_y = diff * start_morale
	gain_y = morale_y


func change_morale(gain : float = 0.0):
	if gain < 0 :
		morale_y_plan += gain
		await get_tree().create_timer(1.0).timeout
		gain_y_plan += gain
	else:
		gain_y_plan += gain
		await get_tree().create_timer(1.0).timeout
		morale_y_plan += gain


var bar_speed : float = 10.0
func _process(delta: float) -> void:
	morale_y = lerp(morale_y, morale_y_plan, delta * bar_speed)
	gain_y = lerp(gain_y, gain_y_plan, delta * bar_speed)
