extends StateChartTestBase
## Tests for delayed transitions which are counted down by a tween, which is the case
## when nobody listens to the transition_pending signal.

var _a: AtomicState
var _b: AtomicState
var _to_b: Transition


func _build_chart(delay: String = "0.4") -> void:
	var root := compound_state("root")
	_a = atomic_state("a", root)
	_b = atomic_state("b", root)
	_to_b = transition(_a, _b, "to_b", delay)
	transition(_b, _a, "to_a")
	await finish_setup()


func after_each() -> void:
	get_tree().paused = false


func test_fires_after_the_delay_without_processing() -> void:
	await _build_chart()
	send_event("to_b")

	assert_false(_a.is_processing())
	await wait_seconds(0.2)
	assert_active(_a)
	assert_between(_a._pending_transition_remaining_delay, 0.1, 0.3)

	await wait_seconds(0.4)
	assert_active(_b)


func test_leaving_the_state_cancels_the_delay() -> void:
	var root := compound_state("root")
	_a = atomic_state("a", root)
	_b = atomic_state("b", root)
	var c := atomic_state("c", root)
	transition(_a, _b, "to_b", "0.4")
	transition(_a, c, "to_c")
	transition(c, _a, "to_a")
	await finish_setup()

	send_event("to_b")
	send_event("to_c")
	send_event("to_a")

	await wait_seconds(0.6)
	assert_active(_a)


func test_listener_is_called_every_frame() -> void:
	await _build_chart()
	watch_signals(_a)
	send_event("to_b")

	assert_true(_a.is_processing())
	await wait_seconds(0.6)
	assert_gt(get_signal_emit_count(_a, "transition_pending"), 5)
	assert_active(_b)


func test_late_listener_is_called_from_the_next_delay_on() -> void:
	await _build_chart()
	send_event("to_b")
	watch_signals(_a)
	await wait_seconds(0.6)
	assert_signal_not_emitted(_a, "transition_pending")
	assert_active(_b)

	send_event("to_a")
	send_event("to_b")
	await wait_seconds(0.2)
	assert_signal_emitted(_a, "transition_pending")


func test_pausing_the_tree_stops_the_delay() -> void:
	await _build_chart()
	send_event("to_b")
	get_tree().paused = true
	# GUT's own waiting is paused with the tree, a SceneTreeTimer is not
	await get_tree().create_timer(0.6).timeout
	assert_active(_a)

	get_tree().paused = false
	await wait_seconds(0.6)
	assert_active(_b)


func test_freezing_the_chart_stops_the_delay() -> void:
	await _build_chart()
	send_event("to_b")
	_chart.freeze()
	await wait_seconds(0.6)
	assert_active(_a)
	assert_between(_a._pending_transition_remaining_delay, 0.3, 0.4)

	_chart.thaw()
	await wait_seconds(0.6)
	assert_active(_b)


func test_restoring_a_save_keeps_the_remaining_time() -> void:
	await _build_chart("1.0")
	send_event("to_b")
	await wait_seconds(0.5)
	var saved := StateChartSerializer.serialize(_chart)
	var saved_a: SerializedStateChartState = saved.state.children[0]
	assert_between(saved_a.pending_transition_remaining_delay, 0.4, 0.6)

	# let the countdown advance, then go back to the saved point in time
	await wait_seconds(0.3)
	assert_eq(StateChartSerializer.deserialize(saved, _chart).size(), 0)
	assert_between(_a._pending_transition_remaining_delay, 0.4, 0.6)
	assert_false(_a.is_processing())

	await wait_seconds(0.3)
	assert_active(_a)
	await wait_seconds(0.5)
	assert_active(_b)


func test_taking_the_transition_immediately_cancels_the_delay() -> void:
	await _build_chart()
	send_event("to_b")
	_to_b.take()
	assert_active(_b)
	send_event("to_a")
	await wait_seconds(0.6)
	assert_active(_a)


func test_history_restores_the_remaining_time() -> void:
	var root := compound_state("root")
	var outer := compound_state("outer", root)
	var a := atomic_state("a", outer)
	var b := atomic_state("b", outer)
	var other := atomic_state("other", root)
	var history := history_state("history", outer, a, true)
	transition(a, b, "to_b", "1.0")
	transition(outer, other, "leave")
	transition(other, history, "back")
	await finish_setup()

	send_event("to_b")
	await wait_seconds(0.5)
	send_event("leave")
	await wait_seconds(0.8)
	assert_inactive(b)

	send_event("back")
	assert_active(a)
	assert_between(a._pending_transition_remaining_delay, 0.4, 0.6)
	await wait_seconds(0.8)
	assert_active(b)
