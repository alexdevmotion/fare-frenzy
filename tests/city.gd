extends SceneTree
const City = preload("res://scripts/city.gd")
const Light = preload("res://scripts/light.gd")
const Taxi = preload("res://scripts/taxi.gd")
func _initialize():
	call_deferred("_start")
func _start():
	var city := City.new()
	var light := Light.new()
	var taxi := Taxi.new()
	root.add_child(city)
	root.add_child(light)
	root.add_child(taxi)
	var t := Time.get_ticks_msec()
	city.build()
	print("City built in ", Time.get_ticks_msec()-t, "ms, ",city.get_child_count()," roots")
	var points := 0
	for child in city.get_children():
		if child is MeshInstance3D and child.mesh is ArrayMesh:
			points += child.mesh.surface_get_arrays(0)[0].size()
	print("Static vertices: ",points)
	taxi.reset(Vector2(-247.8,237),0)
	await physics_frame
	for i in 300:
		taxi.step(1.0/60,1,0,false,false)
	print("Car moved to ",taxi.position, " at ",taxi.speed," m/s")
	quit()
