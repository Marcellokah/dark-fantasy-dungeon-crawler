extends GdUnitTestSuite

const NONE: SaveGame.Status = SaveGame.Status.NONE
const VALID: SaveGame.Status = SaveGame.Status.VALID
const CORRUPT: SaveGame.Status = SaveGame.Status.CORRUPT


func test_without_save_four_items_and_new_game_is_selected() -> void:
	assert_array(MenuModel.items(NONE)).is_equal([MenuModel.Item.NEW_GAME, MenuModel.Item.JOIN_FRIEND, MenuModel.Item.SETTINGS, MenuModel.Item.QUIT])
	assert_int(MenuModel.default_item(NONE)).is_equal(MenuModel.Item.NEW_GAME)


func test_with_save_five_items_and_continue_is_selected() -> void:
	assert_int(MenuModel.items(VALID).size()).is_equal(5)
	assert_int(MenuModel.default_item(VALID)).is_equal(MenuModel.Item.CONTINUE)


func test_corrupt_save_shows_continue_but_it_cannot_be_chosen() -> void:
	assert_array(MenuModel.items(CORRUPT)).contains([MenuModel.Item.CONTINUE])
	assert_bool(MenuModel.is_enabled(MenuModel.Item.CONTINUE, CORRUPT)).is_false()
	assert_int(MenuModel.default_item(CORRUPT)).is_equal(MenuModel.Item.NEW_GAME)


func test_stepping_down_skips_join_friend_and_wraps() -> void:
	var visited: Array[MenuModel.Item] = []
	var item: MenuModel.Item = MenuModel.Item.CONTINUE
	for i: int in 4:
		item = MenuModel.step(item, 1, VALID)
		visited.append(item)
	assert_array(visited).is_equal([MenuModel.Item.NEW_GAME, MenuModel.Item.SETTINGS, MenuModel.Item.QUIT, MenuModel.Item.CONTINUE])


func test_stepping_up_wraps_and_skips_a_corrupt_continue() -> void:
	assert_int(MenuModel.step(MenuModel.Item.NEW_GAME, -1, CORRUPT)).is_equal(MenuModel.Item.QUIT)
	assert_int(MenuModel.step(MenuModel.Item.SETTINGS, -1, VALID)).is_equal(MenuModel.Item.NEW_GAME)
