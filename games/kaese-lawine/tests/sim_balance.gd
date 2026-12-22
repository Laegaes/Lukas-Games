# godot --headless --path . --script res://tests/sim_balance.gd
# Rechnet durch, wie lange ein Spieler bis zur Million braucht (ohne Grafik, in Sekunden).
extends SceneTree
func _initialize() -> void:
	Profile.write = false
	for presses in [2.5, 5.0]:
		Farm.reset()
		Farm.sold = 0.0
		Farm.gold = 0
		var t := 0.0
		var eco := Economy.new()
		var step := 0
		var out := ""
		var buys := 0
		var last_buy := 0.0
		var gap := 0.0
		while Farm.sold < Farm.GOAL and t < 3600.0 * 60.0:
			var work := 0.0                       # erst melken und rühren, bis die Ladung voll ist, höchstens 45 s
			while work < 45.0 and Farm.stock < Farm.load_max():
				work += 1.0
				for i in int(presses * 2.0):
					if Farm.milk >= Farm.MILK * Farm.batch(): Farm.cook()
					elif i % 2 == 0: Farm.squeeze()
				Farm.tick(1.0)
			var n := Farm.take_load()
			var ride := 600.0 / eco.top_speed() + 9.0
			for i in int(ride): Farm.tick(1.0)
			Farm.sell(n, eco.sale(n, 0.7, 1) * 1.6 + 60.0 * eco.smash(3.0, 10, n))
			t += work + ride
			while true:
				var best := ""
				for id: String in Farm.LIST:
					if Farm.can_buy(id) and (best == "" or Farm.cost(id) < Farm.cost(best)): best = id
				if best == "": break
				Farm.buy(best)
				buys += 1
				gap = maxf(gap, t - last_buy)
				last_buy = t
			while step < Farm.STEPS.size() and Farm.sold >= Farm.STEPS[step][1]:
				out += "  %s %s min" % [Economy.fmt(Farm.STEPS[step][1]), roundi(t / 60.0)]
				step += 1
		print("%.1f Griffe/s: %.1f h bis zur Million, %d Käufe, längste Pause ohne Kauf %d s\n%s" % [presses, t / 3600.0, buys, int(gap), out])
	quit()
