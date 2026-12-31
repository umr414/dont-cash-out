extends SceneTree
## Check the layout with the real page controls in a temporary scene tree.
## Resizing existing pages also catches stale button and foil rectangles.

const Home := preload("res://ui/home.gd")
const Shop := preload("res://ui/shop.gd")
const Stats := preload("res://ui/inventory.gd")
const Play := preload("res://ui/play.gd")
const Settings := preload("res://ui/settings.gd")
const Help := preload("res://ui/guide.gd")

var cases := 0
var failures := 0
var views := 0
var device: Vector2
var zoom: int


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	cases += 1
	if not ok:
		if failures < 12:
			push_error("%s %d%% %s" % [device, zoom, detail])
		failures += 1


func _page(script: GDScript, wallet: Ledger) -> Page:
	var p: Page = script.new()
	p.ledger = wallet
	p.size = GameLayout.PHONE
	root.add_child(p)
	return p


func _buttons(page: Page, bounds: Rect2) -> void:
	var used: Array[Rect2] = []
	for b in page.buttons.values():
		if not b.is_visible_in_tree():
			continue
		var box: Rect2 = b.get_rect()
		_check(bounds.encloses(box), "Offscreen " + b.name)
		for earlier in used:
			_check(not earlier.grow(-.01).intersects(box), "Button overlap " + b.name)
		used.append(box)


func _run() -> void:
	var funded := Ledger.new()
	funded.bucks = 995
	funded.peak = 995
	funded.earned = 3500
	funded.points = 108
	var active := Ledger.new()
	active.card = Ticket.new(25)
	var home: Home = _page(Home, funded)
	var shop: Shop = _page(Shop, funded)
	var stats: Stats = _page(Stats, funded)
	var play: Play = _page(Play, active)
	var scratch: Play = _page(Play, funded)
	var dialogs: Array[DialogSheet] = [Settings.new(), Help.new()]
	for dialog in dialogs:
		dialog.ledger = funded
		root.add_child(dialog)
	await process_frame
	for window: Vector2 in [
		Vector2(240,320), Vector2(280,653), Vector2(320,568), Vector2(360,640),
		Vector2(360,800), Vector2(430,932), Vector2(440,1240), Vector2(768,1024),
		Vector2(600,602), Vector2(600,600), Vector2(620,600), Vector2(640,570),
		Vector2(568,320), Vector2(744,320), Vector2(812,375), Vector2(1024,768),
		Vector2(1366,768), Vector2(1920,1080), Vector2(3440,1440), Vector2(3840,1080)
	]:
		device = window
		for level in [80, 90, 100, 110, 115]:
			zoom = level
			views += 1
			var fit := GameLayout.fit(window, level)
			var paper := Vector2(fit.x, fit.y)
			var outside := window - paper * fit.z
			_check(outside.x >= -.001 and outside.y >= -.001, "Board outside safe area")
			var bounds := Rect2(Vector2.ZERO, paper)
			for page in [home, shop, stats, play, scratch]:
				page.size = paper
				_buttons(page, bounds)
			var printout := play.print_layer
			var foil := Rect2(scratch.patch.position, scratch.patch.size * scratch.patch.scale)
			_check(bounds.encloses(foil), "Ticket cropped")
			_check(foil.is_equal_approx(scratch.print_layer.ticket_rect), "Foil hit region out of sync")
			_check(printout.tray_rect.is_equal_approx(play.tray.get_rect()), "Die touch region out of sync")
			_check(bounds.encloses(printout.tray_rect), "Tray cropped")
			_check(not printout.tray_rect.intersects(printout.score_rect), "Die covers score")
			_check(not printout.tray_rect.intersects(printout.distance_rect), "Die covers hint")
			_check(printout._hint.end.y < printout.actions.position.y, "Hint covers Roll")
			_check(stats._list.position.y >= stats._milestone.end.y or stats.grid.wide, "Stats cover goal")
			_check(not stats._milestone.intersects(stats.buttons.Shop.get_rect()), "Shop covers goal")
			_check(not shop._price.intersects(shop.buttons.One.get_rect()), "Buy covers price")
			_check(home._logo.end.y <= home._art.position.y, "Cover meets logo")
			_check(not home._prompt.intersects(home.buttons.Play.get_rect()), "Play covers challenge")
			var safe := Rect2(Vector2(8,15),window - Vector2(27,38))
			for dialog in dialogs:
				dialog.fit(safe)
				var rendered := Rect2(dialog.content.position,dialog.content.size * dialog.content.scale)
				_check(safe.encloses(rendered), "Dialog cropped")
				for control in dialog.content.get_children():
					if control.visible:
						_check(Rect2(Vector2.ZERO,dialog.content.size).encloses(control.get_rect()), "Control clipped in dialog")
	print("%d layouts, %d geometry checks, %d failures" % [views,cases,failures])
	quit(int(failures != 0))
