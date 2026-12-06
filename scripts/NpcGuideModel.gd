extends RefCounted
var stage := 0
func record(event: String, accepted: bool = true) -> bool:
	var expected: Array[String] = ["placed", "launched", "moved"]
	if not accepted or stage >= expected.size() or event != expected[stage]:
		return false
	stage += 1
	return true
