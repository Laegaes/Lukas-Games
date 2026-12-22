class_name Kapitel
extends RefCounted
## Der rote Faden: In Unterkäsingen gibt es nur noch Graf Goudas Gummikäse. Mit jeder Lieferung wacht das Dorf im Tal ein Stück auf.
## Kapitel und Dorfstufe sind dasselbe: beide hängen nur an den verkauften Käsen (Farm.sold).

const AB := [0.0, 25.0, 200.0, 1500.0, 20000.0, 200000.0, 1.0e6]       # ab so vielen Käsen beginnt Kapitel i

static func stand(sold := Farm.sold) -> int:
	var n := 0
	for i in AB.size():
		if sold >= AB[i]: n = i
	return n
## Fortschritt im laufenden Kapitel, 0..1
static func teil() -> float:
	var n := stand()
	return 1.0 if n == AB.size() - 1 else clampf((Farm.sold - AB[n]) / (AB[n + 1] - AB[n]), 0.0, 1.0)
