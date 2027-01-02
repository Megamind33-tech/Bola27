# How long do eight men take to be made, each part (headless)?
extends SceneTree
func _init() -> void: go()
func go() -> void:
	await process_frame; Men._read(); Men._faces(); Men._faces(true); var sum := {}
	for k in [0, 3, 6, 9, 12, 27, 31, 43]:
		for q in [["near", func(): Men.body(k, 0)], ["middle", func(): Men.body(k, 1)], ["far", func(): Men.body(k, 2)], ["shadow", func(): Men.outline(k)], ["four shadows", func(): Men.outline(k, false, -1, true)], ["hair", func(): Men.hair(k)], ["short hair", func(): Men.fur(k)]]:
			var t := Time.get_ticks_usec(); q[1].call(); sum[q[0]] = sum.get(q[0], 0.0) + (Time.get_ticks_usec() - t) / 8000.0
	var all := 0.0; var line := "LOAD ms a man:"; for q in sum: all += sum[q]; line += " %s %.1f" % [q, sum[q]]
	print(line + " | all %.1f" % all); quit()
