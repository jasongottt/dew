extends ColorRect

# the walls of the buildings fade into the dark the farther down the gap they
# go, so it looks like a long way down. it works out how far down every spot
# is from what's painted on the gap layer. how it fades is in depth.tscn

var gap: TileMapLayer

func _ready():
	var cells = gap.get_used_rect()
	var tile = Vector2(gap.tile_set.tile_size) * gap.scale
	position = gap.position + Vector2(cells.position) * tile
	size = Vector2(cells.size) * tile
	# one pixel per tile: which row of the gap it is counting down from the
	# roof edge above, so 1 is the top row. 0 isn't gap at all
	var rows = Image.create(cells.size.x, cells.size.y, false, Image.FORMAT_RF)
	for x in cells.size.x:
		var row = 0
		for y in cells.size.y:
			row = row + 1 if gap.get_cell_source_id(cells.position + Vector2i(x, y)) != -1 else 0
			rows.set_pixel(x, y, Color(row, 0, 0))
	material.set_shader_parameter("rows", ImageTexture.create_from_image(rows))
	material.set_shader_parameter("tile", Vector2(gap.tile_set.tile_size))
	material.set_shader_parameter("pixel", gap.scale.y)
