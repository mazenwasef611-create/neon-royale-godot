extends Node
class_name AmbientRotator
## يدير دوران المعالم الهولوغرامية في المدينة بأمان على جميع منصات التصدير بما فيها Android.

var targets: Array[Node3D] = []


func _process(delta: float) -> void:
	for t in targets:
		if is_instance_valid(t):
			t.rotation.y += delta * 0.65
