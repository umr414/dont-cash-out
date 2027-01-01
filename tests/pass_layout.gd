extends SceneTree
## Check the complete printable area including the short landscape phone.
const SETUP := preload("res://ui/pass_setup.gd")
const HANDOFF := preload("res://ui/handoff.gd")
const SHOP := preload("res://ui/shop.gd")
const PLAY := preload("res://ui/play.gd")
const FINAL := preload("res://ui/pass_final.gd")
const RULES := preload("res://ui/match_options.gd")
const BOARD := preload("res://ui/table_sheet.gd")

var solo := Ledger.new()
var table := PassTable.new()
var cases := 0
var failed := 0
var views := 0
var screen: Vector2
var scale := 100


func _initialize() -> void:
	_run.call_deferred()


func _check(test: bool, reason: String) -> void:
	cases += 1
	if not test:
		if failed < 14:
			push_error("%s @ %s%%   %s" % [screen,scale,reason])
		failed += 1


func _page(type: GDScript, wallet: Ledger = null) -> Page:
	var page: Page = type.new()
	page.ledger = wallet if wallet else solo
	page.party = table
	page.size = GameLayout.PHONE
	root.add_child(page)
	return page


func _measure(page: Page, bounds: Rect2, extra: Array = []) -> void:
	page.size = bounds.size
	page.layout()
	var used: Array[Rect2] = []
	for node: Control in page.buttons.values()+extra:
		if not node.is_visible_in_tree():
			continue
		var area := node.get_rect()
		_check(bounds.grow(.02).encloses(area), "Outside page: "+node.name)
		for earlier in used:
			_check(not earlier.grow(-.02).intersects(area),"Touches "+node.name+" "+str(earlier)+" "+str(area))
		used.append(area)


func _views(call: Callable) -> void:
	var resolutions := [Vector2(320,568),Vector2(360,640),Vector2(360,800),Vector2(412,915),
			Vector2(375,812),Vector2(390,844),Vector2(480,960),Vector2(430,932),Vector2(240,340),
			Vector2(768,1024),Vector2(720,721),Vector2(720,720),Vector2(960,1900),Vector2(450,1150)]
	for dims in resolutions:
		for rotated in [false,true]:
			screen = Vector2(dims.y,dims.x) if rotated else dims
			for zoom in [80,90,100,110,115]:
				scale = zoom
				views += 1
				var fit := GameLayout.fit(screen,scale)
				call.call(Rect2(0,0,fit.x,fit.y))


func _run() -> void:
	root.add_child(table)
	table.prepare()
	var setup: SETUP = _page(SETUP)
	var options := RULES.new()
	options.party = table
	options.ledger = solo
	root.add_child(options)
	for n in [2,3,4]:
		table.count = n
		_views(func(bounds: Rect2):
			_measure(setup,bounds,setup.fields)
			for field: LineEdit in setup.fields:
				if field.visible:
					_check(field.size.y >= 36,"Name input too small")
			_check(setup._title.end.y < setup._counter.position.y,"Player count touches title")
			_check(setup._counter.end.y < setup.buttons.Rules.position.y,"Settings overlap selector")
			options.fit(Rect2(Vector2.ZERO,screen))
			_check(not options._delay.visible and options._goal.max_value == 500,"Wrong options"))
	setup.free()
	options.free()
	table.names = PackedStringArray(["WWWWWWWWWW","Rey","Noor","Mo"])
	_check(table.begin() == "","Start table")
	var handoff: HANDOFF = _page(HANDOFF)
	_views(func(bounds: Rect2):
		_measure(handoff,bounds)
		var paper := Transform2D(-.115,handoff._center)*Rect2(-handoff._strip*.5,handoff._strip)
		_check(bounds.grow(-7).encloses(paper),"Paper crosses border")
		_check(not paper.intersects(handoff._title),"Name covers heading")
		_check(not paper.intersects(handoff.buttons.Ready.get_rect()),"Name touches ready"))
	handoff.free()
	table.acknowledge()
	var shop: SHOP = _page(SHOP,table.hand)
	_views(func(bounds: Rect2):
		_measure(shop,bounds,[shop.wallet])
		_check(not shop.buttons.Five.visible,"Five-ticket option")
		_check(not shop._owner.intersects(shop.wallet.get_rect()),"Shop heading overlaps balance")
		_check(shop._owner.position.y > shop._title_rect.end.y-1,"Shop title touches owner"))
	table.request_order("buy1")
	_check(shop.buttons.One.disabled,"Extra sale")
	shop.free()
	var play: PLAY = _page(PLAY,table.hand)
	var sheet := BOARD.new()
	sheet.party = table
	sheet.ledger = solo
	sheet.kind = "standings"
	root.add_child(sheet)
	_views(func(bounds: Rect2):
		_measure(play,bounds,[play.opponent])
		var art := play.print_layer
		_check(not art.opponent_rect.intersects(art.ticket_rect),"Ribbon touches scratch card")
		_check(play.opponent.selected == table.id,"Showing a rival")
		sheet.fit(Rect2(Vector2.ZERO,screen))
		_check(not sheet._accept.get_rect().intersects(sheet._board.get_rect()),"Board touches button"))
	table.hand.deck = [4]
	table.hand.scratch()
	play._setup(PLAY.View.ROLL)
	_views(func(bounds: Rect2):
		_measure(play,bounds,[play.opponent,play.tray])
		var art := play.print_layer
		_check(not art.tray_rect.intersects(art.score_rect),"Score overlaps die")
		_check(not art.opponent_rect.intersects(art.target_rect),"Target touches blue ticket")
		if not play.grid.wide:
			_check(art.tray_rect.size.y <= art.tray_rect.size.x+.1,"Die may clip"))
	table.hand.earned = 98
	table.hand.pending = 4
	table.hand.land()
	play._setup(PLAY.View.RESULT)
	_check(not play.buttons.Shop.visible and play.buttons.Next.title == "SEE RESULTS","Incorrect winner actions")
	play.free()
	sheet.free()
	table.advance()
	var results: FINAL = _page(FINAL)
	_views(func(bounds: Rect2):
		_measure(results,bounds,[results._board])
		_check(not results._hero.intersects(results._board.get_rect()),"Board covers winner"))
	results.free()
	table.leave()
	print("Pass & Play layouts: %d views, %d checks, %d failures" % [views,cases,failed])
	quit(int(failed>0))
