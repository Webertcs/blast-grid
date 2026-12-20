extends RefCounted

const STEP = 1.55
const HALF = 7
const EDGE = HALF * STEP
const REGION = Rect2i(-HALF, -HALF, HALF * 2 + 1, HALF * 2 + 1)

# Preserve the original physical distance. It isn't a number of tiles.
static func reach(rank: int) -> float:
	return float(rank) + 0.45

static func refresh(grid: AStarGrid2D, tree: SceneTree) -> void:
	grid.fill_solid_region(grid.region, false)
	var dock = tree.get_first_node_in_group("cargo_layout")
	if dock:
		for cell in dock.blocks:
			grid.set_point_solid(cell)
	else:
		for x in range(-6, 7, 2):
			for z in range(-6, 7, 2):
				grid.set_point_solid(Vector2i(x, z))
	for crate in tree.get_nodes_in_group("destructible"):
		if crate.is_queued_for_deletion():
			continue
		var cell = Vector2i(roundi(crate.global_position.x / STEP), roundi(crate.global_position.z / STEP))
		if grid.region.has_point(cell):
			grid.set_point_solid(cell)
