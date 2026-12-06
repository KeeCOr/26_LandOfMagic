extends GutTest

func before_each() -> void:
	GameState.reset_exploration()

func has_api() -> bool:
	var ready := GameState.has_method("confirm_testimony") and GameState.has_method("resolve_case")
	assert_true(ready, "case state API is implemented")
	return ready

func collect_key() -> void:
	GameState.discover_clue("torn_letter", "찢긴 편지", 5, "서재")
	GameState.enter_exploration_room("서재")
	GameState.discover_clue("brass_key", "황동 열쇠", -3, "지하실")

func collect_record() -> void:
	GameState.enter_exploration_room("지하실")
	GameState.discover_clue("sealed_record", "봉인된 기록", 8, "사건 정리")

func test_testimony_requires_key_and_parlor() -> void:
	if not has_api(): return
	assert_false(GameState.call("confirm_testimony"))
	assert_eq(GameState.relationship, 50)
	collect_key()
	assert_false(GameState.call("confirm_testimony"), "study is not the testimony location")
	GameState.enter_exploration_room("응접실")
	assert_true(GameState.call("can_confirm_testimony"))

func test_testimony_is_once_and_not_a_fourth_clue() -> void:
	if not has_api(): return
	collect_key()
	GameState.enter_exploration_room("응접실")
	assert_true(GameState.call("confirm_testimony"))
	assert_eq(GameState.relationship, 55)
	assert_false(GameState.call("confirm_testimony"))
	assert_eq(GameState.relationship, 55)
	assert_eq(GameState.discovered_clues.size(), 2)

func test_direct_route_resolves_without_testimony() -> void:
	if not has_api(): return
	assert_false(GameState.call("resolve_case"))
	collect_key()
	collect_record()
	assert_true(GameState.call("can_resolve_case"))
	assert_true(GameState.call("resolve_case"))
	var ending: Dictionary = GameState.call("get_case_conclusion")
	assert_eq(ending.route, "records_only")
	assert_eq(GameState.relationship, 60)
	assert_eq(GameState.discovered_clues.size(), 3)
	assert_gt(ending.unanswered.length(), 0)
	assert_false(GameState.call("resolve_case"), "completion is idempotent")

func test_testimony_changes_conclusion_and_preserves_core_evidence() -> void:
	if not has_api(): return
	collect_key()
	GameState.enter_exploration_room("응접실")
	GameState.call("confirm_testimony")
	collect_record()
	GameState.call("resolve_case")
	var ending: Dictionary = GameState.call("get_case_conclusion")
	assert_eq(ending.route, "corroborated")
	assert_eq(GameState.relationship, 63)
	assert_eq(GameState.discovered_clues.size(), 3)
	assert_true("관리인" in ending.inference)
	assert_gt(ending.unanswered.length(), 0, "testimony is not proof of criminal guilt")

func test_record_locks_late_testimony_and_reset_clears_case() -> void:
	if not has_api(): return
	collect_key()
	collect_record()
	GameState.enter_exploration_room("응접실")
	assert_false(GameState.call("confirm_testimony"))
	assert_eq(GameState.relationship, 60)
	GameState.call("resolve_case")
	assert_false(GameState.call("confirm_testimony"))
	GameState.reset_exploration()
	assert_false(GameState.get("testimony_confirmed"))
	assert_false(GameState.get("case_resolved"))
	assert_true(GameState.discovered_clues.is_empty())
	assert_eq(GameState.relationship, 50)
	assert_eq(GameState.current_room, "응접실")
	assert_true(GameState.call("get_case_conclusion").is_empty())
