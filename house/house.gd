extends Node3D

const DOOR_SCENE := preload("res://house/interactive_door.tscn")
const HALF_SIZE := 48.0
const FLOOR_HEIGHT := 3.4
const WALL_HEIGHT := FLOOR_HEIGHT
const WALL_CENTER_Y := WALL_HEIGHT * 0.5
const SECOND_FLOOR_Y := FLOOR_HEIGHT
const SECOND_WALL_CENTER_Y := FLOOR_HEIGHT + WALL_CENTER_Y
const FLOOR_SURFACE_OFFSET := 0.15
const FURNITURE_SCALE := 1.2
const DOOR_HEIGHT := 2.15
const WINDOW_HEIGHT := 1.4
const WINDOW_CENTER_Y := 1.55
const WINDOW_LOWER_WALL_HEIGHT := WINDOW_CENTER_Y - WINDOW_HEIGHT * 0.5
const WINDOW_UPPER_WALL_HEIGHT := WALL_HEIGHT - (WINDOW_CENTER_Y + WINDOW_HEIGHT * 0.5)
const WINDOW_UPPER_WALL_CENTER_Y := WALL_HEIGHT - WINDOW_UPPER_WALL_HEIGHT * 0.5
const CEILING_LIGHT_Y := FLOOR_HEIGHT - 0.75
const GRASS_CHUNK_SIZE := 128.0
const SIZE_SOFA := Vector3(2.2, 0.9, 0.95)
const SIZE_ARM_CHAIR := Vector3(0.75, 0.95, 0.75)
const SIZE_DINING_CHAIR := Vector3(0.5, 0.9, 0.5)
const SIZE_DESK := Vector3(1.4, 0.75, 0.65)
const SIZE_BED := Vector3(1.4, 0.75, 2.1)
const SIZE_NIGHTSTAND := Vector3(0.5, 0.6, 0.45)
const SIZE_WARDROBE := Vector3(0.6, 2.1, 1.6)
const SIZE_BOOKCASE_SIDE := Vector3(0.35, 2.0, 1.2)
const SIZE_BOOKCASE_FRONT := Vector3(1.2, 2.0, 0.35)
const WALL_THICKNESS := 0.55
const STEP_COUNT := 28
const BEDROOM_Z_CENTERS := [-36.0, -12.0, 12.0, 36.0]
const MODEL_ROOT := "res://assets/models/polyhaven/"
const MODEL_SOFA := MODEL_ROOT + "sofa_02/sofa_02_1k.gltf"
const MODEL_COFFEE_TABLE := MODEL_ROOT + "modern_coffee_table_01/modern_coffee_table_01_1k.gltf"
const MODEL_DINING_TABLE := MODEL_ROOT + "dining_table/dining_table_1k.gltf"
const MODEL_DINING_CHAIR := MODEL_ROOT + "dining_chair_02/dining_chair_02_1k.gltf"
const MODEL_OFFICE_DESK := MODEL_ROOT + "metal_office_desk/metal_office_desk_1k.gltf"
const MODEL_ARM_CHAIR := MODEL_ROOT + "modern_arm_chair_01/modern_arm_chair_01_1k.gltf"
const MODEL_CABINET := MODEL_ROOT + "modern_wooden_cabinet/modern_wooden_cabinet_1k.gltf"
const MODEL_SIDE_TABLE := MODEL_ROOT + "side_table_01/side_table_01_1k.gltf"
const MODEL_BED := MODEL_ROOT + "vintage_day_bed/vintage_day_bed_1k.gltf"
const MODEL_BOOKSHELF := MODEL_ROOT + "wooden_bookshelf_worn/wooden_bookshelf_worn_1k.gltf"
const MODEL_STOOL := MODEL_ROOT + "bar_chair_round_01/bar_chair_round_01_1k.gltf"
const MODEL_VASE := MODEL_ROOT + "ceramic_vase_01/ceramic_vase_01_1k.gltf"
const MODEL_CANDLEHOLDERS := "res://brass_candleholders_4k.blend/brass_candleholders_4k.blend"
const MODEL_PICTURE_FRAME := "res://fancy_picture_frame_01_4k.blend/fancy_picture_frame_01_4k.blend"
const MODEL_SECURITY_CAMERA := "res://security_camera_01_8k.blend/security_camera_01_8k.blend"

var wall_material: StandardMaterial3D
var trim_material: StandardMaterial3D
var floor_material: StandardMaterial3D
var grass_material: StandardMaterial3D
var stair_material: StandardMaterial3D
var glass_material: StandardMaterial3D
var fabric_material: StandardMaterial3D
var wood_material: StandardMaterial3D
var dark_wood_material: StandardMaterial3D
var metal_material: StandardMaterial3D
var plant_material: StandardMaterial3D
var bedding_material: StandardMaterial3D
var stone_material: StandardMaterial3D
var leather_material: StandardMaterial3D
var ceramic_material: StandardMaterial3D
var accent_material: StandardMaterial3D
var grass_chunks: Array[Node3D] = []
var grass_center_cell := Vector2i(999999, 999999)
var light_fixture_material: StandardMaterial3D
var light_bulb_material: StandardMaterial3D


func _ready() -> void:
	_remove_legacy_building()
	_create_materials()
	var shell := _group("BuildingShell")
	var lobby := _group("FirstFloorLobby")
	var ground_rooms := _group("FirstFloorRooms")
	var bedrooms := _group("SecondFloorBedrooms")
	var stairs := _group("Stairs")
	var roof := _group("RoofTerrace")
	_build_grass(shell)
	_build_floors(shell)
	_build_outer_walls(shell)
	_build_windows(shell)
	_build_second_floor_rooms(bedrooms)
	_build_lobby(lobby)
	_build_ground_floor_wall_decor(lobby)
	_build_ground_floor_rooms(ground_rooms)
	_build_bedroom_furniture(bedrooms)
	_build_stairs(stairs)
	_build_roof(roof)
	_build_doors(shell, bedrooms, ground_rooms)
	_build_lighting()
	_update_infinite_grass(Vector3.ZERO)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		_update_infinite_grass(player.global_position)


func _remove_legacy_building() -> void:
	var legacy_names := [
		"SecondFloor", "SecondFloorCollision", "ThirdFloor", "ThirdFloorCollision",
		"SecondFloorRailNorth", "SecondFloorRailSouth", "SecondFloorRailWest", "SecondFloorRailEast",
		"ThirdFloorRailNorth", "ThirdFloorRailSouth", "ThirdFloorRailWest", "ThirdFloorRailEast",
		"StairsToSecondRamp", "StairsToThirdRamp",
		"CSGBox3D", "CSGBox3D2", "CSGBox3D3", "CSGBox3D4"
	]
	for floor_name in ["Second", "Third"]:
		for index in range(1, 9):
			legacy_names.append("StairsTo%sStep%02d" % [floor_name, index])
	var scene_root := get_parent()
	for legacy_name in legacy_names:
		var legacy_node := scene_root.get_node_or_null(legacy_name)
		if legacy_node:
			legacy_node.queue_free()


func _create_materials() -> void:
	wall_material = _material(Color(0.76, 0.72, 0.64), 0.88)
	trim_material = _material(Color(0.16, 0.18, 0.2), 0.62)
	floor_material = _material(Color(0.36, 0.19, 0.08), 0.78)
	grass_material = _material(Color(0.075, 0.22, 0.065), 1.0)
	stair_material = _material(Color(0.42, 0.24, 0.11), 0.76)
	fabric_material = _material(Color(0.18, 0.34, 0.44), 0.92)
	wood_material = _material(Color(0.48, 0.27, 0.12), 0.8)
	dark_wood_material = _material(Color(0.2, 0.095, 0.035), 0.82)
	metal_material = _material(Color(0.12, 0.13, 0.15), 0.38)
	metal_material.metallic = 0.55
	plant_material = _material(Color(0.12, 0.42, 0.16), 0.9)
	bedding_material = _material(Color(0.86, 0.84, 0.76), 0.96)
	stone_material = _material(Color(0.34, 0.36, 0.38), 0.58)
	leather_material = _material(Color(0.12, 0.075, 0.045), 0.48)
	ceramic_material = _material(Color(0.9, 0.91, 0.88), 0.34)
	accent_material = _material(Color(0.46, 0.12, 0.08), 0.7)
	light_fixture_material = _material(Color(0.16, 0.17, 0.18), 0.3)
	light_fixture_material.metallic = 0.65
	light_bulb_material = _material(Color(1.0, 0.9, 0.7), 0.18)
	light_bulb_material.emission_enabled = true
	light_bulb_material.emission = Color(1.0, 1.0, 0.0, 1.0)
	light_bulb_material.emission_energy_multiplier = 2.5
	glass_material = _material(Color(0.35, 0.7, 0.88, 0.32), 0.12)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.metallic = 0.08


func _build_grass(parent: Node3D) -> void:
	# Nine reusable physical chunks form an effectively infinite lawn. Chunks are
	# repositioned around the player instead of continuously creating new meshes.
	for z_offset in range(-1, 2):
		for x_offset in range(-1, 2):
			var chunk := _add_box(
				parent,
				"GrassChunk_%d_%d" % [x_offset, z_offset],
				Vector3(x_offset * GRASS_CHUNK_SIZE, -0.14, z_offset * GRASS_CHUNK_SIZE),
				Vector3(GRASS_CHUNK_SIZE, 0.2, GRASS_CHUNK_SIZE),
				grass_material,
				true
			)
			grass_chunks.append(chunk)


func _update_infinite_grass(target_position: Vector3) -> void:
	var target_cell := Vector2i(
		floori(target_position.x / GRASS_CHUNK_SIZE),
		floori(target_position.z / GRASS_CHUNK_SIZE)
	)
	if target_cell == grass_center_cell or grass_chunks.size() != 9:
		return
	grass_center_cell = target_cell
	var index := 0
	for z_offset in range(-1, 2):
		for x_offset in range(-1, 2):
			grass_chunks[index].position = Vector3(
				(target_cell.x + x_offset) * GRASS_CHUNK_SIZE,
				-0.14,
				(target_cell.y + z_offset) * GRASS_CHUNK_SIZE
			)
			index += 1


func _build_floors(parent: Node3D) -> void:
	# The ground floor must be a physical surface. When collision is disabled here,
	# every actor spawned inside the mansion falls straight through the visible floor.
	_add_box(parent, "FirstFloorFinish", Vector3(0, 0.06, 0), Vector3(95.4, 0.12, 95.4), floor_material, true)
	_add_box(parent, "EntrancePorch", Vector3(0, 0.0, 51.5), Vector3(10, 0.25, 7.5), stair_material)
	_add_split_floor(parent, "SecondFloor", FLOOR_HEIGHT, 12.0, 40.0)
	_add_split_floor(parent, "RoofFloor", FLOOR_HEIGHT * 2.0, -40.0, -12.0)


func _add_split_floor(parent: Node3D, prefix: String, y: float, hole_min_z: float, hole_max_z: float) -> void:
	var side_width := HALF_SIZE - 2.2
	_add_box(parent, prefix + "West", Vector3(-(HALF_SIZE + 2.2) * 0.5, y, 0), Vector3(side_width, 0.3, 96), floor_material)
	_add_box(parent, prefix + "East", Vector3((HALF_SIZE + 2.2) * 0.5, y, 0), Vector3(side_width, 0.3, 96), floor_material)
	var north_length := hole_min_z + HALF_SIZE
	var south_length := HALF_SIZE - hole_max_z
	_add_box(parent, prefix + "CenterNorth", Vector3(0, y, -HALF_SIZE + north_length * 0.5), Vector3(4.4, 0.3, north_length), floor_material)
	_add_box(parent, prefix + "CenterSouth", Vector3(0, y, hole_max_z + south_length * 0.5), Vector3(4.4, 0.3, south_length), floor_material)


func _build_outer_walls(parent: Node3D) -> void:
	# First-floor south facade: a real central doorway and two real window openings.
	for data in [[-37.5, 21.0], [-9.6, 14.8], [9.6, 14.8], [37.5, 21.0]]:
		_add_box(parent, "LobbyFrontWall", Vector3(data[0], WALL_CENTER_Y, 47.7), Vector3(data[1], WALL_HEIGHT, WALL_THICKNESS), wall_material)
	_add_box(parent, "FrontDoorHeader", Vector3(0, DOOR_HEIGHT + (WALL_HEIGHT - DOOR_HEIGHT) * 0.5, 47.7), Vector3(4.4, WALL_HEIGHT - DOOR_HEIGHT, WALL_THICKNESS), wall_material)
	for x in [-22.0, 22.0]:
		_add_box(parent, "LobbyWindowLower", Vector3(x, WINDOW_LOWER_WALL_HEIGHT * 0.5, 47.7), Vector3(10.0, WINDOW_LOWER_WALL_HEIGHT, WALL_THICKNESS), wall_material)
		_add_box(parent, "LobbyWindowUpper", Vector3(x, WINDOW_UPPER_WALL_CENTER_Y, 47.7), Vector3(10.0, WINDOW_UPPER_WALL_HEIGHT, WALL_THICKNESS), wall_material)
	_add_box(parent, "LobbyNorthWall", Vector3(0, WALL_CENTER_Y, -47.7), Vector3(96, WALL_HEIGHT, WALL_THICKNESS), wall_material)
	_add_box(parent, "LobbyWestWall", Vector3(-47.7, WALL_CENTER_Y, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, 96), wall_material)
	_add_box(parent, "LobbyEastWall", Vector3(47.7, WALL_CENTER_Y, 0), Vector3(WALL_THICKNESS, WALL_HEIGHT, 96), wall_material)

	# Second-floor north/south walls are solid; every bedroom gets its own side window.
	_add_box(parent, "SecondNorthWall", Vector3(0, SECOND_WALL_CENTER_Y, -47.7), Vector3(96, WALL_HEIGHT, WALL_THICKNESS), wall_material)
	_add_box(parent, "SecondSouthWall", Vector3(0, SECOND_WALL_CENTER_Y, 47.7), Vector3(96, WALL_HEIGHT, WALL_THICKNESS), wall_material)
	for x in [-47.7, 47.7]:
		for data in [[-44.0, 8.0], [-24.0, 16.0], [0.0, 16.0], [24.0, 16.0], [44.0, 8.0]]:
			_add_box(parent, "SecondSideWall", Vector3(x, SECOND_WALL_CENTER_Y, data[0]), Vector3(WALL_THICKNESS, WALL_HEIGHT, data[1]), wall_material)
		for z in BEDROOM_Z_CENTERS:
			_add_box(parent, "BedroomWindowLower", Vector3(x, SECOND_FLOOR_Y + WINDOW_LOWER_WALL_HEIGHT * 0.5, z), Vector3(WALL_THICKNESS, WINDOW_LOWER_WALL_HEIGHT, 8), wall_material)
			_add_box(parent, "BedroomWindowUpper", Vector3(x, SECOND_FLOOR_Y + WINDOW_UPPER_WALL_CENTER_Y, z), Vector3(WALL_THICKNESS, WINDOW_UPPER_WALL_HEIGHT, 8), wall_material)


func _build_windows(parent: Node3D) -> void:
	for x in [-22.0, 22.0]:
		_add_window(parent, "LobbyWindow", Vector3(x, WINDOW_CENTER_Y, 47.7), Vector3(9.7, WINDOW_HEIGHT, 0.16), false)
	for x in [-47.7, 47.7]:
		for z in BEDROOM_Z_CENTERS:
			_add_window(parent, "BedroomWindow", Vector3(x, SECOND_FLOOR_Y + WINDOW_CENTER_Y, z), Vector3(0.16, WINDOW_HEIGHT, 7.7), true)


func _add_window(parent: Node3D, label: String, position: Vector3, size: Vector3, side_window: bool) -> void:
	_add_box(parent, label + "Glass", position, size, glass_material)
	if side_window:
		for dz in [-size.z * 0.5, size.z * 0.5]:
			_add_box(parent, label + "Frame", position + Vector3(0, 0, dz), Vector3(0.34, size.y + 0.3, 0.28), trim_material, false)
		_add_box(parent, label + "FrameTop", position + Vector3(0, size.y * 0.5, 0), Vector3(0.34, 0.28, size.z), trim_material, false)
		_add_box(parent, label + "FrameBottom", position - Vector3(0, size.y * 0.5, 0), Vector3(0.34, 0.28, size.z), trim_material, false)
		_add_box(parent, label + "FrameMiddle", position, Vector3(0.34, size.y, 0.2), trim_material, false)
	else:
		for dx in [-size.x * 0.5, size.x * 0.5]:
			_add_box(parent, label + "Frame", position + Vector3(dx, 0, 0), Vector3(0.28, size.y + 0.3, 0.34), trim_material, false)
		_add_box(parent, label + "FrameTop", position + Vector3(0, size.y * 0.5, 0), Vector3(size.x, 0.28, 0.34), trim_material, false)
		_add_box(parent, label + "FrameBottom", position - Vector3(0, size.y * 0.5, 0), Vector3(size.x, 0.28, 0.34), trim_material, false)
		_add_box(parent, label + "FrameMiddle", position, Vector3(0.2, size.y, 0.34), trim_material, false)


func _build_second_floor_rooms(parent: Node3D) -> void:
	# Five solid wall runs leave four door openings along each side of the corridor.
	for x in [-4.0, 4.0]:
		for data in [[-42.75, 10.5], [-24.0, 21.0], [0.0, 21.0], [24.0, 21.0], [42.75, 10.5]]:
			_add_box(parent, "CorridorWall", Vector3(x, SECOND_WALL_CENTER_Y, data[0]), Vector3(WALL_THICKNESS, WALL_HEIGHT, data[1]), wall_material)
		for z in BEDROOM_Z_CENTERS:
			_add_box(parent, "BedroomDoorHeader", Vector3(x, SECOND_FLOOR_Y + DOOR_HEIGHT + (WALL_HEIGHT - DOOR_HEIGHT) * 0.5, z), Vector3(WALL_THICKNESS, WALL_HEIGHT - DOOR_HEIGHT, 3.0), wall_material)
	# Three cross walls divide each side into four rooms, for eight bedrooms total.
	for z in [-24.0, 0.0, 24.0]:
		_add_box(parent, "BedroomDividerWest", Vector3(-26, SECOND_WALL_CENTER_Y, z), Vector3(44, WALL_HEIGHT, WALL_THICKNESS), wall_material)
		_add_box(parent, "BedroomDividerEast", Vector3(26, SECOND_WALL_CENTER_Y, z), Vector3(44, WALL_HEIGHT, WALL_THICKNESS), wall_material)


func _build_lobby(parent: Node3D) -> void:
	# Keep both sofas close enough to the coffee table to form one seating group.
	_add_sofa(parent, Vector3(-7.0, 0, 12), 0.0)
	_add_sofa(parent, Vector3(7.0, 0, 12), PI)
	_add_real_model(parent, "CoffeeTable", MODEL_COFFEE_TABLE, Vector3(0, FLOOR_SURFACE_OFFSET, 12), Vector3(1.2, 0.45, 0.7))
	_add_real_model(parent, "ReceptionDesk", MODEL_OFFICE_DESK, Vector3(0, FLOOR_SURFACE_OFFSET, -30), Vector3(2.0, 0.78, 0.75), PI)
	_add_real_model(parent, "Sideboard", MODEL_CABINET, Vector3(-38, FLOOR_SURFACE_OFFSET, -18), Vector3(0.5, 0.85, 1.8), PI * 0.5)
	_add_plant(parent, Vector3(-38, 0, 38))
	_add_plant(parent, Vector3(38, 0, 38))
	_add_plant(parent, Vector3(-40, 0, -38))
	# A low-pile rug and small decor pieces make the central seating area read as a real lobby.
	_add_box(parent, "LobbyRug", Vector3(0, 0.08, 12), Vector3(6.0, 0.02, 4.0), accent_material, false)
	_add_real_model(parent, "CoffeeTableVase", MODEL_VASE, Vector3(0, 0.6, 12), Vector3(0.22, 0.32, 0.22), 0.0, false)


func _build_ground_floor_wall_decor(parent: Node3D) -> void:
	var decor := _subgroup(parent, "GroundFloorWallDecor")

	# North wall: a centered framed artwork, facing into the lobby.
	_add_real_model(decor, "NorthWallPictureFrame", MODEL_PICTURE_FRAME, Vector3(0, 1.0, -47.32), Vector3(1.8, 1.1, 0.12), 0.0, false)

	# East wall: security camera mounted high and aimed diagonally across the lobby.
	_add_real_model(decor, "EastWallSecurityCamera", MODEL_SECURITY_CAMERA, Vector3(47.30, 2.5, 8.0), Vector3(0.35, 0.25, 0.35), -PI * 0.5, false)

	# West wall: the candleholders sit on a shallow wall shelf rather than floating.
	_add_box(decor, "CandleholderWallShelf", Vector3(-47.18, 1.35, -8.0), Vector3(0.3, 0.08, 1.2), dark_wood_material, false)
	_add_real_model(decor, "WestWallCandleholders", MODEL_CANDLEHOLDERS, Vector3(-46.98, 1.39, -8.0), Vector3(0.25, 0.65, 0.9), PI * 0.5, false)


func _build_ground_floor_rooms(parent: Node3D) -> void:
	# Two side wings split the previously empty first floor into four usable rooms.
	for x in [-22.0, 22.0]:
		for data in [[-37.0, 21.0], [-8.5, 10.0], [8.5, 10.0], [37.0, 21.0]]:
			_add_box(parent, "RoomCorridorWall", Vector3(x, WALL_CENTER_Y, data[0]), Vector3(WALL_THICKNESS, WALL_HEIGHT, data[1]), wall_material)
		for z in [-14.0, 14.0]:
			_add_box(parent, "RoomDoorHeader", Vector3(x, DOOR_HEIGHT + (WALL_HEIGHT - DOOR_HEIGHT) * 0.5, z), Vector3(WALL_THICKNESS, WALL_HEIGHT - DOOR_HEIGHT, 4.0), wall_material)
	_add_box(parent, "WestRoomDivider", Vector3(-35.0, WALL_CENTER_Y, 0), Vector3(25.5, WALL_HEIGHT, WALL_THICKNESS), wall_material)
	_add_box(parent, "EastRoomDivider", Vector3(35.0, WALL_CENTER_Y, 0), Vector3(25.5, WALL_HEIGHT, WALL_THICKNESS), wall_material)

	_build_kitchen(parent)
	_build_dining_room(parent)
	_build_home_office(parent)
	_build_family_room(parent)


func _build_kitchen(parent: Node3D) -> void:
	var room := _subgroup(parent, "Kitchen")
	# Continuous base cabinets, stone worktops, appliances and a central island.
	_add_box(room, "BackCabinets", Vector3(-34.5, 0.45, -44.7), Vector3(5.5, 0.9, 0.6), dark_wood_material)
	_add_box(room, "BackWorktop", Vector3(-34.5, 0.93, -44.7), Vector3(5.65, 0.06, 0.65), stone_material)
	for x in [-36.5, -35.5, -34.5, -33.5, -32.5]:
		_add_box(room, "CabinetDoor", Vector3(x, 0.45, -44.38), Vector3(0.85, 0.72, 0.04), wood_material, false)
		_add_box(room, "CabinetHandle", Vector3(x, 0.48, -44.34), Vector3(0.22, 0.025, 0.025), metal_material, false)
	_add_box(room, "Fridge", Vector3(-44.5, 0.95, -35.0), Vector3(0.8, 1.9, 0.75), metal_material)
	_add_box(room, "FridgeSplit", Vector3(-44.08, 0.85, -35.0), Vector3(0.03, 0.04, 0.65), trim_material, false)
	_add_box(room, "Oven", Vector3(-25.0, 0.45, -40.5), Vector3(0.6, 0.9, 0.65), trim_material)
	_add_box(room, "OvenGlass", Vector3(-24.69, 0.45, -40.5), Vector3(0.025, 0.48, 0.5), glass_material, false)
	_add_box(room, "IslandBase", Vector3(-34.5, 0.45, -29.5), Vector3(2.4, 0.9, 0.9), wood_material)
	_add_box(room, "IslandTop", Vector3(-34.5, 0.93, -29.5), Vector3(2.55, 0.06, 1.0), stone_material)
	for x in [-35.2, -33.8]:
		_add_stool(room, Vector3(x, 0.0, -25.8))
	_add_cylinder(room, "Sink", Vector3(-34.5, 0.98, -44.7), 0.22, 0.03, metal_material, false)
	_add_box(room, "Faucet", Vector3(-34.5, 1.15, -44.9), Vector3(0.04, 0.35, 0.04), metal_material, false)


func _build_dining_room(parent: Node3D) -> void:
	var room := _subgroup(parent, "DiningRoom")
	_add_box(room, "DiningRug", Vector3(-34.5, 0.08, 25.0), Vector3(4.5, 0.02, 3.5), fabric_material, false)
	_add_real_model(room, "DiningTable", MODEL_DINING_TABLE, Vector3(-34.5, FLOOR_SURFACE_OFFSET, 25.0), Vector3(2.2, 0.76, 1.0))
	for x in [-35.25, -34.5, -33.75]:
		_add_chair(room, Vector3(x, 0.0, 24.15), 0.0)
		_add_chair(room, Vector3(x, 0.0, 25.85), PI)
	_add_real_model(room, "Buffet", MODEL_CABINET, Vector3(-45.0, FLOOR_SURFACE_OFFSET, 13.0), Vector3(0.45, 0.85, 1.8), PI * 0.5)
	_add_cylinder(room, "DiningPendant", Vector3(-34.5, 2.7, 25.0), 0.32, 0.18, metal_material, false)


func _build_home_office(parent: Node3D) -> void:
	var room := _subgroup(parent, "HomeOffice")
	_add_box(room, "OfficeRug", Vector3(34.0, 0.08, -27.0), Vector3(4.0, 0.02, 3.0), fabric_material, false)
	_add_real_model(room, "OfficeDesk", MODEL_OFFICE_DESK, Vector3(35.0, FLOOR_SURFACE_OFFSET, -39.0), Vector3(1.6, 0.75, 0.7), PI)
	_add_box(room, "Monitor", Vector3(35.0, 1.25, -39.45), Vector3(0.62, 0.38, 0.05), trim_material, false)
	_add_box(room, "MonitorStand", Vector3(35.0, 1.02, -39.4), Vector3(0.08, 0.28, 0.08), metal_material, false)
	_add_real_model(room, "OfficeChair", MODEL_ARM_CHAIR, Vector3(35.0, FLOOR_SURFACE_OFFSET, -37.8), SIZE_ARM_CHAIR, PI)
	for z in [-42.0, -39.5, -37.0, -34.5]:
		_add_bookcase(room, Vector3(45.5, 0.0, z), true)
	_add_sofa(room, Vector3(34.0, 0.0, -18.5), PI)


func _build_family_room(parent: Node3D) -> void:
	var room := _subgroup(parent, "FamilyRoom")
	_add_box(room, "FamilyRug", Vector3(34.5, 0.08, 25.0), Vector3(5.0, 0.02, 4.0), accent_material, false)
	_add_sofa(room, Vector3(34.5, 0.0, 31.0), 0.0)
	_add_real_model(room, "MediaConsole", MODEL_CABINET, Vector3(34.5, FLOOR_SURFACE_OFFSET, 45.3), Vector3(1.8, 0.55, 0.45), 0.0)
	_add_box(room, "Television", Vector3(34.5, 1.35, 46.25), Vector3(1.55, 0.9, 0.06), trim_material, false)
	_add_box(room, "TVScreen", Vector3(34.5, 1.35, 46.21), Vector3(1.48, 0.83, 0.015), glass_material, false)
	_add_real_model(room, "LoungeChair", MODEL_ARM_CHAIR, Vector3(34.5, FLOOR_SURFACE_OFFSET, 24.0), SIZE_ARM_CHAIR, PI)
	_add_plant(room, Vector3(44.0, 0.0, 40.0))


func _add_sofa(parent: Node3D, position: Vector3, yaw: float) -> void:
	_add_real_model(parent, "Sofa", MODEL_SOFA, position + Vector3(0, FLOOR_SURFACE_OFFSET, 0), SIZE_SOFA, yaw)


func _build_bedroom_furniture(parent: Node3D) -> void:
	for x_sign in [-1.0, 1.0]:
		for room_index in range(BEDROOM_Z_CENTERS.size()):
			var z_center: float = BEDROOM_Z_CENTERS[room_index]
			var z_sign := -1.0 if z_center < 0.0 else 1.0
			var room_name := "Bedroom_%s_%02d" % ["West" if x_sign < 0 else "East", room_index + 1]
			var room := Node3D.new()
			room.name = room_name
			parent.add_child(room)
			var bed_center := Vector3(x_sign * 27, SECOND_FLOOR_Y + FLOOR_SURFACE_OFFSET, z_center + z_sign * 2.5)
			_add_real_model(room, "Bed", MODEL_BED, bed_center, SIZE_BED, 0.0 if z_sign > 0 else PI)
			var nightstand_position := Vector3(bed_center.x + x_sign * 1.2, SECOND_FLOOR_Y + FLOOR_SURFACE_OFFSET, bed_center.z + z_sign * 0.55)
			_add_real_model(room, "Nightstand", MODEL_SIDE_TABLE, nightstand_position, SIZE_NIGHTSTAND)
			_add_cylinder(room, "BedsideLampBase", nightstand_position + Vector3(0, 0.68, 0), 0.1, 0.08, metal_material, false)
			_add_cylinder(room, "BedsideLampShade", nightstand_position + Vector3(0, 0.9, 0), 0.16, 0.3, bedding_material, false)
			_add_real_model(room, "Wardrobe", MODEL_CABINET, Vector3(x_sign * 42, SECOND_FLOOR_Y + FLOOR_SURFACE_OFFSET, z_center - z_sign * 7.5), SIZE_WARDROBE, PI * 0.5)
			_add_real_model(room, "Desk", MODEL_OFFICE_DESK, Vector3(x_sign * 17, SECOND_FLOOR_Y + FLOOR_SURFACE_OFFSET, z_center - z_sign * 5.5), SIZE_DESK, PI if z_sign > 0 else 0.0)
			_add_real_model(room, "DeskChair", MODEL_DINING_CHAIR, Vector3(x_sign * 17, SECOND_FLOOR_Y + FLOOR_SURFACE_OFFSET, z_center - z_sign * 4.5), SIZE_DINING_CHAIR, PI if z_sign > 0 else 0.0)
			_add_box(room, "BedroomRug", Vector3(x_sign * 27, SECOND_FLOOR_Y + 0.17, z_center - z_sign * 5.5), Vector3(2.4, 0.02, 1.5), accent_material, false)


func _build_stairs(parent: Node3D) -> void:
	_build_stair_flight(parent, "LobbyToSecond", Vector3(0, 0, 38), Vector3(0, FLOOR_HEIGHT, 13), 0.0)
	_build_stair_flight(parent, "SecondToRoof", Vector3(0, FLOOR_HEIGHT, -38), Vector3(0, FLOOR_HEIGHT * 2.0, -13), FLOOR_HEIGHT)
	_add_box(parent, "SecondLanding", Vector3(0, FLOOR_HEIGHT, 11.5), Vector3(4.4, 0.18, 3.2), stair_material)
	_add_box(parent, "RoofLanding", Vector3(0, FLOOR_HEIGHT * 2.0, -11.5), Vector3(4.4, 0.18, 3.2), stair_material)


func _build_stair_flight(parent: Node3D, label: String, start: Vector3, end: Vector3, base_y: float) -> void:
	var flight := Node3D.new()
	flight.name = label
	parent.add_child(flight)
	for index in range(STEP_COUNT):
		var t := (float(index) + 0.5) / float(STEP_COUNT)
		var step_position := start.lerp(end, t)
		step_position.y = base_y + (float(index) + 1.0) * (FLOOR_HEIGHT / STEP_COUNT) - 0.06
		_add_box(flight, "Step%02d" % (index + 1), step_position, Vector3(4.0, 0.12, 1.05), stair_material, false)

	# This collision is intentionally invisible. It replaces the old visible slab that cut through the steps.
	var delta := end - start
	var ramp := StaticBody3D.new()
	ramp.name = "InvisibleSmoothRamp"
	ramp.position = (start + end) * 0.5 + Vector3(0, 0.08, 0)
	ramp.rotation.x = atan2(-delta.y, delta.z)
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.8, 0.24, Vector2(delta.z, delta.y).length())
	var collision := CollisionShape3D.new()
	collision.name = "RampCollision"
	collision.shape = shape
	ramp.add_child(collision)
	flight.add_child(ramp)


func _build_roof(parent: Node3D) -> void:
	var rail_y := FLOOR_HEIGHT * 2.0 + 0.55
	_add_box(parent, "NorthParapet", Vector3(0, rail_y, -47.5), Vector3(96, 1.1, 0.35), trim_material)
	_add_box(parent, "SouthParapet", Vector3(0, rail_y, 47.5), Vector3(96, 1.1, 0.35), trim_material)
	_add_box(parent, "WestParapet", Vector3(-47.5, rail_y, 0), Vector3(0.35, 1.1, 96), trim_material)
	_add_box(parent, "EastParapet", Vector3(47.5, rail_y, 0), Vector3(0.35, 1.1, 96), trim_material)
	_add_box(parent, "StairOpeningWestRail", Vector3(-2.45, rail_y, -26), Vector3(0.18, 1.1, 28), metal_material)
	_add_box(parent, "StairOpeningEastRail", Vector3(2.45, rail_y, -26), Vector3(0.18, 1.1, 28), metal_material)
	_add_box(parent, "StairOpeningNorthRail", Vector3(0, rail_y, -40), Vector3(5.2, 1.1, 0.18), metal_material)


func _build_doors(shell: Node3D, bedrooms: Node3D, ground_rooms: Node3D) -> void:
	_add_box(shell, "MainDoorFrameLeft", Vector3(-1.2, DOOR_HEIGHT * 0.5, 47.35), Vector3(0.16, DOOR_HEIGHT, 0.2), trim_material, false)
	_add_box(shell, "MainDoorFrameRight", Vector3(1.2, DOOR_HEIGHT * 0.5, 47.35), Vector3(0.16, DOOR_HEIGHT, 0.2), trim_material, false)
	_add_box(shell, "MainDoorFrameTop", Vector3(0, DOOR_HEIGHT, 47.35), Vector3(2.55, 0.16, 0.2), trim_material, false)
	var entrance := DOOR_SCENE.instantiate() as InteractiveDoor
	entrance.name = "MainEntranceDoor"
	entrance.door_width = 2.2
	entrance.door_height = DOOR_HEIGHT
	entrance.interaction_name = "Main Door"
	entrance.position = Vector3(-1.1, DOOR_HEIGHT * 0.5, 47.65)
	entrance.open_angle_degrees = 95.0
	shell.add_child(entrance)

	for x in [-4.0, 4.0]:
		for room_index in range(BEDROOM_Z_CENTERS.size()):
			var z: float = BEDROOM_Z_CENTERS[room_index]
			var door := DOOR_SCENE.instantiate() as InteractiveDoor
			door.name = "BedroomDoor_%s_%02d" % ["West" if x < 0 else "East", room_index + 1]
			door.door_width = 1.0
			door.door_height = DOOR_HEIGHT
			door.interaction_name = "Bedroom Door"
			door.position = Vector3(x, SECOND_FLOOR_Y + DOOR_HEIGHT * 0.5, z + (0.5 if x < 0 else -0.5))
			door.rotation.y = PI * 0.5 if x < 0 else -PI * 0.5
			door.open_angle_degrees = -95.0 if x < 0 else 95.0
			bedrooms.add_child(door)

	for x in [-22.0, 22.0]:
		for z in [-14.0, 14.0]:
			_add_box(ground_rooms, "InteriorDoorFrameA", Vector3(x, DOOR_HEIGHT * 0.5, z - 0.6), Vector3(0.18, DOOR_HEIGHT, 0.16), trim_material, false)
			_add_box(ground_rooms, "InteriorDoorFrameB", Vector3(x, DOOR_HEIGHT * 0.5, z + 0.6), Vector3(0.18, DOOR_HEIGHT, 0.16), trim_material, false)
			_add_box(ground_rooms, "InteriorDoorFrameTop", Vector3(x, DOOR_HEIGHT, z), Vector3(0.18, 0.16, 1.36), trim_material, false)
			var room_door := DOOR_SCENE.instantiate() as InteractiveDoor
			room_door.name = "GroundRoomDoor_%s_%s" % ["West" if x < 0 else "East", "North" if z < 0 else "South"]
			room_door.door_width = 1.0
			room_door.door_height = DOOR_HEIGHT
			room_door.interaction_name = "Room Door"
			room_door.position = Vector3(x, DOOR_HEIGHT * 0.5, z - 0.5)
			room_door.rotation.y = PI * 0.5
			room_door.open_angle_degrees = 95.0 if x < 0 else -95.0
			ground_rooms.add_child(room_door)


func _build_lighting() -> void:
	# Indoor fixture anchors follow the shared floor height so future villa-scale
	# adjustments keep both floors aligned with their ceilings.
	var first_floor_lights := _group("FirstFloorIndoorLights")
	var second_floor_lights := _group("SecondFloorIndoorLights")
	_add_light(first_floor_lights, "FirstFloorEntranceLight", Vector3(0, CEILING_LIGHT_Y, 45.0), 2.0, 12.0)
	_add_light(first_floor_lights, "LobbyLight", Vector3(0, CEILING_LIGHT_Y, 5), 2.4, 20.0)
	_add_light(first_floor_lights, "LobbyRearLight", Vector3(0, CEILING_LIGHT_Y, -28), 2.0, 18.0)
	for x in [-34.0, 34.0]:
		for z in [-27.0, 27.0]:
			_add_light(first_floor_lights, "FirstFloorRoomLight", Vector3(x, CEILING_LIGHT_Y, z), 1.8, 15.0)
	for z in [-44.0, 0.0, 24.0, 44.0]:
		_add_light(second_floor_lights, "SecondFloorCorridorLight", Vector3(0, SECOND_FLOOR_Y + CEILING_LIGHT_Y, z), 1.7, 12.0)
	for x in [-24.0, 24.0]:
		for z in BEDROOM_Z_CENTERS:
			_add_light(second_floor_lights, "SecondFloorBedroomLight", Vector3(x, SECOND_FLOOR_Y + CEILING_LIGHT_Y, z), 1.6, 13.0)


func _add_light(parent: Node3D, label: String, position: Vector3, energy: float, range_value: float) -> void:
	var fixture := Node3D.new()
	fixture.name = label
	fixture.position = position
	parent.add_child(fixture, true)

	_add_cylinder(fixture, "CeilingPlate", Vector3(0, 0.70, 0), 0.42, 0.12, light_fixture_material, false)
	_add_cylinder(fixture, "DropStem", Vector3(0, 0.46, 0), 0.07, 0.42, light_fixture_material, false)
	_add_cylinder(fixture, "LightRim", Vector3(0, 0.12, 0), 0.62, 0.16, light_fixture_material, false)
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.45
	bulb_mesh.height = 0.56
	bulb_mesh.radial_segments = 24
	bulb_mesh.rings = 12
	var bulb := MeshInstance3D.new()
	bulb.name = "GlowingBulb"
	bulb.position = Vector3(0, -0.06, 0)
	bulb.mesh = bulb_mesh
	bulb.material_override = light_bulb_material
	fixture.add_child(bulb)

	var light := OmniLight3D.new()
	light.name = "WarmLight"
	light.light_color = Color(1.0, 0.88, 0.68)
	light.light_energy = energy
	light.omni_range = range_value
	light.shadow_enabled = true
	fixture.add_child(light)


func _add_plant(parent: Node3D, position: Vector3) -> void:
	_add_box(parent, "PlantPot", position + Vector3(0, 0.22, 0), Vector3(0.45, 0.44, 0.45), dark_wood_material)
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.85
	var leaves := MeshInstance3D.new()
	leaves.name = "PlantLeaves"
	leaves.mesh = mesh
	leaves.material_override = plant_material
	leaves.position = position + Vector3(0, 0.85, 0)
	parent.add_child(leaves, true)


func _add_chair(parent: Node3D, position: Vector3, yaw: float) -> void:
	_add_real_model(parent, "DiningChair", MODEL_DINING_CHAIR, position + Vector3(0, FLOOR_SURFACE_OFFSET, 0), SIZE_DINING_CHAIR, yaw)


func _add_stool(parent: Node3D, position: Vector3) -> void:
	_add_real_model(parent, "CounterStool", MODEL_STOOL, position + Vector3(0, FLOOR_SURFACE_OFFSET, 0), Vector3(0.45, 0.75, 0.45))


func _add_bookcase(parent: Node3D, position: Vector3, side_wall := false) -> void:
	var size := SIZE_BOOKCASE_SIDE if side_wall else SIZE_BOOKCASE_FRONT
	_add_real_model(parent, "Bookcase", MODEL_BOOKSHELF, position + Vector3(0, FLOOR_SURFACE_OFFSET, 0), size, PI * 0.5 if side_wall else 0.0)


func _add_real_model(parent: Node3D, label: String, scene_path: String, floor_position: Vector3, target_size: Vector3, yaw := 0.0, collision_enabled := true) -> Node3D:
	var holder := Node3D.new()
	holder.name = label
	holder.position = floor_position
	holder.rotation.y = yaw
	parent.add_child(holder, true)
	# Headless/editor machines without Blender cannot import source .blend files.
	# Keep the mansion playable and leave an empty replacement socket in that case.
	if scene_path.ends_with(".blend") and not FileAccess.file_exists(scene_path + ".import"):
		return holder

	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("Unable to load furniture model: " + scene_path)
		return holder
	var visual := packed.instantiate() as Node3D
	visual.name = "Model"
	holder.add_child(visual)

	# Collision-enabled imported models are furniture. Scale their visuals and collisions together.
	var fitted_size := target_size * (FURNITURE_SCALE if collision_enabled else 1.0)
	var bounds := _model_bounds(visual)
	if bounds.size.x > 0.0001 and bounds.size.y > 0.0001 and bounds.size.z > 0.0001:
		var fit_scale: float = min(fitted_size.x / bounds.size.x, fitted_size.y / bounds.size.y, fitted_size.z / bounds.size.z)
		visual.scale = Vector3.ONE * fit_scale
		var center := bounds.position + bounds.size * 0.5
		visual.position = Vector3(-center.x * fit_scale, -bounds.position.y * fit_scale, -center.z * fit_scale)

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "ModelCollision"
		holder.add_child(body)
		var shape := BoxShape3D.new()
		shape.size = Vector3(fitted_size.x * 0.86, fitted_size.y * 0.9, fitted_size.z * 0.86)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = fitted_size.y * 0.45
		body.add_child(collision)
	return holder


func _model_bounds(root: Node3D) -> AABB:
	var bounds := AABB()
	var has_bounds := false
	for candidate in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := candidate as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var relative_transform := root.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = relative_transform * mesh_instance.get_aabb()
		bounds = bounds.merge(mesh_bounds) if has_bounds else mesh_bounds
		has_bounds = true
	return bounds


func _subgroup(parent: Node3D, label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	parent.add_child(node, true)
	return node


func _group(label: String) -> Node3D:
	var node := Node3D.new()
	node.name = label
	add_child(node)
	return node


func _add_cylinder(parent: Node3D, label: String, position: Vector3, radius: float, height: float, material: Material, collision_enabled := true) -> Node3D:
	var holder: Node3D = StaticBody3D.new() if collision_enabled else Node3D.new()
	holder.name = label
	holder.position = position
	parent.add_child(holder, true)
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.top_radius = radius
	cylinder_mesh.bottom_radius = radius
	cylinder_mesh.height = height
	cylinder_mesh.radial_segments = 24
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	mesh_instance.mesh = cylinder_mesh
	mesh_instance.material_override = material
	holder.add_child(mesh_instance)
	if collision_enabled:
		var cylinder_shape := CylinderShape3D.new()
		cylinder_shape.radius = radius
		cylinder_shape.height = height
		var collision := CollisionShape3D.new()
		collision.name = "Collision"
		collision.shape = cylinder_shape
		holder.add_child(collision)
	return holder


func _add_box(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material, collision_enabled := true) -> Node3D:
	var holder: Node3D
	if collision_enabled:
		holder = StaticBody3D.new()
	else:
		holder = Node3D.new()
	holder.name = label
	holder.position = position
	parent.add_child(holder, true)

	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	holder.add_child(mesh_instance)

	if collision_enabled:
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		var collision := CollisionShape3D.new()
		collision.name = "Collision"
		collision.shape = box_shape
		holder.add_child(collision)
	return holder


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
