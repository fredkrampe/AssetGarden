extends SceneTree
## Builds a house (world/house_placeholder.gd) in each style at every wall height from 2 to 10 m, with and without
## a shop front, with its style's own roof and with thatch (hipped), and checks that nothing on the walls comes out
## of place (house_placeholder.gd layout_problems(): a window up under the eaves or the roof, or down onto the
## plinth; anything poking up over the walls' top) and that the floors fill the wall. Prints each problem; exits 1 if there are any. Run by
## tests/test_houses.py:
##   godot --headless --path godot --script res://tests/house_windows.gd

const HOUSE := preload("res://world/house_placeholder.gd")


func _process(_delta: float) -> bool:  # on the first frame: the root is in the tree by then, so the houses build
	var problems := 0
	var houses := 0
	for i in range(0, 161):
		var h := 2.0 + i * 0.05
		var levels: Array[Vector2] = HOUSE.storeys(h)
		if absf(levels[0].x) > 0.001 or absf(levels[levels.size() - 1].y - h) > 0.001:
			print("FAIL walls %.2f m: the floors %s do not fill the wall" % [h, levels])
			problems += 1
		for k in 20:
			var shop := k % 2 == 1
			var thatch := (k / 2) % 2 == 1
			var style: int = k / 4
			var house := Node3D.new()
			house.set_script(HOUSE)
			house.name = "Test"
			root.add_child(house)
			house.shop_front = shop
			house.style = style
			house.roofing = HOUSE.Roofing.THATCH if thatch else HOUSE.Roofing.AUTO
			house.chimney = true
			house.size = Vector3(8, h, 7)
			houses += 1
			for p in house.layout_problems():
				print("FAIL walls %.2f m, %s%s%s: %s" % [h, ["plaster", "timber", "stone", "brick", "flint"][style],
						" thatch" if thatch else "", " shop" if shop else "", p])
				problems += 1
			if h >= HOUSE.GROUND_MIN_M and house.panes.is_empty():
				print("FAIL walls %.2f m: no windows" % h)
				problems += 1
			house.free()
	print("house windows: %d houses, %d problems" % [houses, problems])
	quit(1 if problems > 0 else 0)
	return true
