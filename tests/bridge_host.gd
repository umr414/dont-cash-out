extends SceneTree
## Manual cross-runtime smoke test. Serve only loopback, for up to five minutes.
## Open the printed URL in a real browser and enter a name and a dare.

var host := TableSession.new()


func _initialize() -> void:
	launch.call_deferred()


func launch() -> void:
	root.add_child(host)
	var message := host.host("Ace", "127.0.0.1")
	if message or not host.web_available:
		push_error("Run tools/web.ps1 before the guest test. " + message)
		quit(1)
		return
	host.configure(50,true,false)
	host.propose("Give the room a weather report.")
	var helpers: Array[TableSession] = []
	var four := "--four" in OS.get_cmdline_user_args()
	if four:
		for name in ["Sol", "Bo"]:
			var other := TableSession.new()
			helpers.append(other)
			root.add_child(other)
			other.join(name,host.code,true)
			while other.phase == TableSession.Phase.CONNECTING:
				await process_frame
			other.propose("Draw a duck with your eyes closed." if name == "Sol" else "Sing to a spoon.")
	print(RoomCode.web_url("127.0.0.1",host.code))
	var end := Time.get_ticks_msec()+300000
	while (not host.ready_to_start() or host.rows.size() < helpers.size()+2) and Time.get_ticks_msec()<end:
		await create_timer(.2).timeout
	if not host.ready_to_start():
		quit(1)
		return
	seed(2525)
	host.start()
	print("Started with %s seats." % host.rows.size())
	var hand := host.hand
	while host.phase == TableSession.Phase.PLAYING and Time.get_ticks_msec() < end:
		await create_timer(.38).timeout
		if host.phase != TableSession.Phase.PLAYING:
			break
		if hand.finished():
			continue
		if not hand.playing() and (hand.tickets == 0 or hand.can_win_trade()):
			host.request_order("trade" if hand.points else "buy1")
		elif not hand.card:
			hand.scratch()
		elif not hand.playing():
			hand.dismiss_result()
		elif hand.pending:
			hand.land()
		elif hand.card.total > 0 and hand.card.gap() <= 5 and not hand.bank_locked():
			hand.cash_out()
		else:
			hand.roll()
	var won := host.phase == TableSession.Phase.FINAL
	print("Final table: ",host.rows, " winner ",host.winner)
	await create_timer(3).timeout
	won = won and host.reveals.size() == host.rows.size()
	print("Reveals confirmed: ", host.reveals.size())
	host.leave()
	quit(int(not won))
