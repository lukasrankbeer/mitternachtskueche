extends TestCase


func test_right_button_jumps() -> void:
	Settings.erase("controller")
	check_eq(PlayerInput.button_for(&"jump"), JOY_BUTTON_B, "rechts springt")
	check_eq(PlayerInput.button_for(&"power"), JOY_BUTTON_A, "unten ist Kraft")


## Wer Kraft und Greifen früher getauscht hat, behält beides und das Springen unten.
func test_old_layout_stays_complete() -> void:
	Settings.erase("controller")
	Settings.store("controller", "power", JOY_BUTTON_X)
	Settings.store("controller", "grab", JOY_BUTTON_B)
	check_eq(PlayerInput.button_for(&"jump"), JOY_BUTTON_A)
	check_eq(PlayerInput.button_for(&"power"), JOY_BUTTON_X)
	check_eq(PlayerInput.button_for(&"grab"), JOY_BUTTON_B)
	PlayerInput.set_button(&"jump", JOY_BUTTON_LEFT_SHOULDER)
	check_eq(PlayerInput.button_for(&"power"), JOY_BUTTON_X, "Rest unverändert")
	Settings.erase("controller")


func test_crash_makes_it_gentler() -> void:
	Settings.erase("grafik")
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.NORMAL, "ohne Absturz bleibt alles")
	Gentle.loading()
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.CALM, "erster Absturz")
	check(not Mood.is_rich(), "schnelle Grafik")
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.CALM, "zählt nur einmal")
	Gentle.loading()
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.SIMPLE, "zweiter Absturz")
	Gentle.loading()
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.SIMPLE, "mehr geht nicht")
	Settings.erase("grafik")


func test_normal_end_is_no_crash() -> void:
	Settings.erase("grafik")
	Gentle.loading()
	Gentle.survived()
	Gentle.look_back()
	check_eq(Gentle.step(), Gentle.NORMAL)


func test_pretty_starts_over() -> void:
	Settings.store("grafik", "stufe", Gentle.SIMPLE)
	Mood.set_rich(true)
	check_eq(Gentle.step(), Gentle.NORMAL, "schön gewählt: wieder normal")
	Settings.erase("grafik")


func test_simple_changes_the_renderer() -> void:
	check_eq(JoyCons.arguments([], ["abschnitt=2"], Gentle.SIMPLE),
		PackedStringArray(["--rendering-method", "gl_compatibility", "--", "abschnitt=2"]))
	check_eq(JoyCons.arguments([], [], Gentle.CALM), PackedStringArray())


func test_weak_cards() -> void:
	for title: String in ["Intel(R) UHD Graphics 620", "Intel(R) Iris(R) Xe Graphics", "AMD Radeon(TM) Graphics", "AMD Radeon(TM) Vega 8 Graphics"]:
		check(Gentle.is_weak(title, RenderingDevice.DEVICE_TYPE_DISCRETE_GPU), title)
	for title: String in ["NVIDIA GeForce GTX 1060 6GB", "AMD Radeon RX 6600", "Intel(R) Arc(TM) A770 Graphics", ""]:
		check(not Gentle.is_weak(title, RenderingDevice.DEVICE_TYPE_DISCRETE_GPU), "stark: " + title)
	check(Gentle.is_weak("Irgendwas", RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU), "eingebaut")
