extends CanvasLayer

var bottom_bar: HBoxContainer
var about_overlay: CenterContainer
var teacher_hub_overlay: CenterContainer
var quiz_overlay: CenterContainer

var question_input: LineEdit
var option_inputs: Array[LineEdit] = []
var correct_select: OptionButton
var question_count_lbl: Label

var quiz_question_lbl: Label
var quiz_option_btns: Array[Button] = []
var current_q_index: int = 0
var quiz_score: int = 0
var is_multiplayer_quiz: bool = false

func _ready() -> void:
	layer = 20
	_build_clean_corner_buttons()
	_build_about_popup()
	_build_teacher_hub()
	_build_quiz_window()

func _process(_delta: float) -> void:
	var main_node := get_parent()
	if main_node != null and "state" in main_node:
		var in_menu: bool = (main_node.state == "MENU")
		bottom_bar.visible = in_menu
		if not in_menu:
			about_overlay.visible = false
			teacher_hub_overlay.visible = false

func _create_centered_modal(min_size: Vector2) -> Array:
	var wrapper := CenterContainer.new()
	wrapper.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrapper.visible = false
	add_child(wrapper)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	wrapper.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	return [wrapper, vbox]

func _build_clean_corner_buttons() -> void:
	bottom_bar = HBoxContainer.new()
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom_bar.offset_left = -320
	bottom_bar.offset_top = -52
	bottom_bar.offset_right = -24
	bottom_bar.offset_bottom = -14
	bottom_bar.alignment = BoxContainer.ALIGNMENT_END
	bottom_bar.add_theme_constant_override("separation", 10)
	add_child(bottom_bar)

	if GameManager.is_teacher_device():
		var teacher_btn := Button.new()
		teacher_btn.text = "[Ders & Test]"
		teacher_btn.pressed.connect(func(): teacher_hub_overlay.visible = true)
		bottom_bar.add_child(teacher_btn)

	var about_btn := Button.new()
	about_btn.text = "[Hakkında]"
	about_btn.pressed.connect(func(): about_overlay.visible = true)
	bottom_bar.add_child(about_btn)

func _build_about_popup() -> void:
	var modal := _create_centered_modal(Vector2(440, 220))
	about_overlay = modal[0]
	var vbox: VBoxContainer = modal[1]

	var info := GameManager.APP_INFO
	var title := Label.new()
	title.text = "%s v%s" % [info["name"], info["version"]]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var devs := Label.new()
	devs.text = "Geliştiriciler: %s" % info["developers"]
	devs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(devs)

	var thanks := Label.new()
	thanks.text = "Özel Teşekkür: %s" % info["special_thanks"]
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(thanks)

	var close_btn := Button.new()
	close_btn.text = "Kapat"
	close_btn.pressed.connect(func(): about_overlay.visible = false)
	vbox.add_child(close_btn)

func _build_teacher_hub() -> void:
	var modal := _create_centered_modal(Vector2(560, 380))
	teacher_hub_overlay = modal[0]
	var vbox: VBoxContainer = modal[1]

	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)

	var header := Label.new()
	header.text = "🎓 Eğitmen & Test Stüdyosu"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(header)

	var top_close_btn := Button.new()
	top_close_btn.text = " [X] Kapat "
	top_close_btn.pressed.connect(func(): teacher_hub_overlay.visible = false)
	top_row.add_child(top_close_btn)

	var pdf_btn := Button.new()
	pdf_btn.text = "📚 PDF Ders Kitaplığımı Aç"
	pdf_btn.pressed.connect(_open_embedded_pdf_shelf)
	vbox.add_child(pdf_btn)

	vbox.add_child(HSeparator.new())

	question_input = LineEdit.new()
	question_input.placeholder_text = "Soruyu buraya yazın..."
	vbox.add_child(question_input)

	var labels := ["A Şıkkı", "B Şıkkı", "C Şıkkı", "D Şıkkı"]
	for i in range(4):
		var opt := LineEdit.new()
		opt.placeholder_text = labels[i]
		vbox.add_child(opt)
		option_inputs.append(opt)

	var row := HBoxContainer.new()
	vbox.add_child(row)

	var lbl := Label.new()
	lbl.text = "Doğru Cevap: "
	row.add_child(lbl)

	correct_select = OptionButton.new()
	for l in ["A", "B", "C", "D"]:
		correct_select.add_item(l)
	row.add_child(correct_select)

	var add_q_btn := Button.new()
	add_q_btn.text = "+ Soruyu Ekle"
	add_q_btn.pressed.connect(_add_custom_question)
	row.add_child(add_q_btn)

	question_count_lbl = Label.new()
	question_count_lbl.text = "Hazırlanan Soru Sayısı: 0"
	question_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(question_count_lbl)

	var start_row := HBoxContainer.new()
	start_row.alignment = BoxContainer.ALIGNMENT_CENTER
	start_row.add_theme_constant_override("separation", 10)
	vbox.add_child(start_row)

	var single_btn := Button.new()
	single_btn.text = "🖥️ Bu Cihazda Çöz"
	single_btn.pressed.connect(func(): _start_quiz(false))
	start_row.add_child(single_btn)

	var multi_btn := Button.new()
	multi_btn.text = "📱 Telefonları Bağla"
	multi_btn.pressed.connect(func(): _start_quiz(true))
	start_row.add_child(multi_btn)

func _add_custom_question() -> void:
	if question_input.text.strip_edges().is_empty():
		return
	var siklar: Array[String] = []
	for opt in option_inputs:
		siklar.append(opt.text.strip_edges())
		opt.text = ""
	GameManager.active_quiz.append({
		"soru": question_input.text.strip_edges(),
		"siklar": siklar,
		"dogru": correct_select.selected
	})
	question_input.text = ""
	question_count_lbl.text = "Hazırlanan Soru Sayısı: %d" % GameManager.active_quiz.size()

func _open_embedded_pdf_shelf() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.openGemArenaPdfShelf && window.openGemArenaPdfShelf();")
	else:
		OS.shell_open("https://gemarena-portal.web.app/kitaplik?embed=1")

func _build_quiz_window() -> void:
	var modal := _create_centered_modal(Vector2(640, 320))
	quiz_overlay = modal[0]
	var vbox: VBoxContainer = modal[1]

	quiz_question_lbl = Label.new()
	quiz_question_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quiz_question_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(quiz_question_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	for i in range(4):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(290, 56)
		btn.pressed.connect(func(): _answer_quiz(i))
		grid.add_child(btn)
		quiz_option_btns.append(btn)

	var exit_btn := Button.new()
	exit_btn.text = "Testi Kapat"
	exit_btn.pressed.connect(func(): quiz_overlay.visible = false)
	vbox.add_child(exit_btn)

func _start_quiz(multiplayer_mode: bool) -> void:
	if GameManager.active_quiz.is_empty():
		question_count_lbl.text = "Önce en az 1 soru eklemelisiniz!"
		return
	teacher_hub_overlay.visible = false
	is_multiplayer_quiz = multiplayer_mode
	current_q_index = 0
	quiz_score = 0
	if is_multiplayer_quiz:
		GameManager.is_host = true
		GameManager.generate_room_code()
	quiz_overlay.visible = true
	_show_current_question()

func _show_current_question() -> void:
	if current_q_index >= GameManager.active_quiz.size():
		quiz_question_lbl.text = "Test Tamamlandı! Puan: %d / %d" % [quiz_score, GameManager.active_quiz.size() * 100]
		for b in quiz_option_btns:
			b.visible = false
		return

	var q: Dictionary = GameManager.active_quiz[current_q_index]
	var header := "[Oda Kodu: %s - Telefonlar Bağlanabilir]\n\n" % GameManager.room_code if is_multiplayer_quiz else ""
	quiz_question_lbl.text = header + q["soru"]

	var prefixes := ["A) ", "B) ", "C) ", "D) "]
	for i in range(4):
		quiz_option_btns[i].visible = true
		quiz_option_btns[i].text = prefixes[i] + q["siklar"][i]

func _answer_quiz(selected_idx: int) -> void:
	var q: Dictionary = GameManager.active_quiz[current_q_index]
	if selected_idx == q["dogru"]:
		quiz_score += 100
	current_q_index += 1
	_show_current_question()
