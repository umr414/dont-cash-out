extends SceneTree
## Optional render review in a disposable viewport. No save or network access.
## Run using the project renderer and --script tests/finish_capture.gd.

const Results := preload("res://ui/results.gd")
const DEST := "res://builds/finale/"
var screen := SubViewport.new()
var ink := ColorRect.new()
var game := TableSession.new()
var book := Ledger.new()
var page: Results


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	root.add_child(game)
	root.add_child(screen)
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.size = Vector2i(396,765)
	game.id = 2
	game.winner = 1
	game.phase = TableSession.Phase.FINAL
	game.elapsed = 194
	for i in 4:
		game.rows.append({"id":i+1,"nick":["Mia","Ace","Sol","Bo"][i],"out":0,"bucks":[506,412,326,191][i]})
	game.reveals = {1:"Give the room a weather report.",2:"Sing to a spoon.",3:"Draw a star.",4:"Clap twice."}
	book.wobble = false
	page = Results.new()
	page.party = game
	page.ledger = book
	page.size = screen.size
	screen.add_child(page)
	ink.material = ShaderMaterial.new()
	ink.material.shader = preload("res://ui/halftone.gdshader")
	page.poster_changed.connect(func(active: bool): Ink.print_style(ink.material,active))
	ink.z_index = 10
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(ink)
	await process_frame
	page._scroll.kill()
	await _draw_page("stakes", false)
	await _draw_page("crash", true)
	await _draw_page("phone-stakes", false, Vector2i(360,800))
	await _draw_page("phone-crash", true, Vector2i(360,800))
	if "--quick" in OS.get_cmdline_user_args():
		quit()
		return
	page.frame = 1
	await _draw_page("ink-b", true)
	page.frame = 2
	await _draw_page("ink-c", true)
	await _draw_page("wide-dare",false,Vector2i(704,410))
	await _draw_page("wide-end",true,Vector2i(704,410))
	Ink.dark = true
	await _draw_page("slate-end",true,Vector2i(360,800))
	Ink.dark = false
	ink.visible = false
	await _draw_page("flat-end",true,Vector2i(360,800))
	await _draw_page("flat-dare",false,Vector2i(360,800))
	ink.visible = true
	game.reveals[1] = "Do it."
	await _draw_page("short",false,Vector2i(360,640))
	game.reveals[1] = "In your best newsreader voice, describe the weather on the moon and finish your forecast with a completely serious prediction about tomorrow's sandwich."
	game.rows[0].nick = "WWWWWWWWWW"
	page._recipients = "TENLETTERS + TENLETTERS + TENLETTERS"
	await _draw_page("long",false,Vector2i(315,566))
	await _draw_page("long-tall",false,Vector2i(360,940))
	await _draw_page("long-wide",false,Vector2i(620,360))
	quit()


func _draw_page(label: String, crash: bool, extent := Vector2i(396,765)) -> void:
	screen.size = extent
	ink.size = extent
	page.size = extent
	page.grid = GameLayout.new(page.size)
	page.beat = Results.Beat.CRASH if crash else Results.Beat.STAKES
	page._enter()
	page._scroll.kill()
	page._plate.position = Vector2.ZERO
	page._plate.modulate.a = 1
	page._words = [1.0,1.0,1.0]
	page.buttons.Next.visible = true
	page.buttons.Next.modulate.a = 1
	page.layout()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := screen.get_texture().get_image()
	if image == null or image.save_png(DEST+label+".png") != OK:
		push_error("Cannot render " + label)
		quit(1)
		return
	if not _has_ink(image):
		push_error("Missing artwork in " + label)
		quit(1)
		return
	print(label," ",extent)


func _has_ink(image: Image) -> bool:
	# An incompatible screen shader can compile yet return a single color.
	# Each of these screens must show both a red fill and black outlines.
	var red := false
	var black := false
	for y in range(0,image.get_height(),9):
		for x in range(0,image.get_width(),9):
			var pixel := image.get_pixel(x,y)
			red = red or (pixel.r > .62 and pixel.g < .36 and pixel.b < .36)
			black = black or (maxf(pixel.r,maxf(pixel.g,pixel.b)) < .06)
			if red and black:
				return true
	return false
