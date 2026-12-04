class_name Progreso
extends RefCounted
# progreso.gd — guarda en disco si el tutorial ya se completó.
# Va en res://scripts/progreso.gd (no se agrega a ninguna escena ni a Autoload).

const RUTA := "user://progreso.cfg"


static func tutorial_completado() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) != OK:
		return false
	return cfg.get_value("tutorial", "completado", false)


static func marcar_tutorial_completado() -> void:
	var cfg := ConfigFile.new()
	cfg.load(RUTA)   # si no existe, no pasa nada
	cfg.set_value("tutorial", "completado", true)
	cfg.save(RUTA)
