extends StateChartTestBase
## Tests for the tree of the in-game debugger.

const DebuggerScene: PackedScene = preload("res://addons/godot_state_charts/utilities/state_chart_debugger.tscn")


## Returns the texts of the tree items, indented by their depth.
func _lines(item: TreeItem, indent: String = "") -> Array[String]:
	var result: Array[String] = [indent + item.get_text(0)]
	for child in item.get_children():
		result.append_array(_lines(child, indent + " "))
	return result


func test_tree_is_only_rebuilt_when_its_structure_changes() -> void:
	var root := compound_state("root")
	var a := atomic_state("a", root)
	var b := compound_state("b", root)
	atomic_state("c", b)
	transition(a, b, "to_b")
	await finish_setup()
	set_expression_property("health", 3)

	var debugger: Control = DebuggerScene.instantiate()
	add_child_autofree(debugger)
	debugger.debug_node(_chart)
	await wait_process_frames(2)

	var tree: Tree = debugger.get_node("%Tree")
	var first_root := tree.get_root()
	assert_eq(_lines(first_root), ["default", " root", "  a", " < Expression properties >", "  health = 3"] as Array[String])

	# a changed value updates the existing items
	set_expression_property("health", 2)
	await wait_process_frames(2)
	assert_same(tree.get_root(), first_root)
	assert_eq(_lines(tree.get_root())[4], "  health = 2")

	# a state change rebuilds the tree
	send_event("to_b")
	await wait_process_frames(2)
	assert_eq(_lines(tree.get_root()), ["default", " root", "  b", "   c", " < Expression properties >", "  health = 2"] as Array[String])
