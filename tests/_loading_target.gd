extends Node3D
## Lekki poziom do testu ekranu wczytywania: budowa ok. 0,3 s, węzły dodawane po drodze (jak rozsiew).
## Aktywne czekanie zamiast OS.delay_usec, bo uśpienie na Windows ma skok ok. 15 ms.


func _ready() -> void:
	for i in 300:
		add_child(Node3D.new())
		var until := Time.get_ticks_usec() + 1000
		while Time.get_ticks_usec() < until:
			pass
