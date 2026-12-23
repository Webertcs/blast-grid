extends Node3D

const Flux = preload("res://scripts/environment/reactor_flux.gd")
const RADIUS = 3
const PERIOD = 15.
const DURATION = 5.
const RECOVERY = 30.

var game
var base
var outlet
var lamp
var core
var offline_until = 0.
var next_pulse = PERIOD
var reveal_at = 0.
var next_arc = 0.
var charging = false

func setup(session, cell, light):
	game = session
	base = cell
	outlet = base + Vector3i.BACK
	lamp = light
	position = game.arena.world(base)
	core = MeshInstance3D.new()
	core.mesh = SphereMesh.new()
	core.position = Vector3(0,1.65,.78)
	core.material_override = game.arena.material("41eeff",2.)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)

func charge():
	if offline_until or charging:
		return
	charging = true
	game.audio.sound("charge",position,"boss_charge")

func reveal():
	for unit in game.enemies:
		if unit.chamber_source == self:
			unit.chamber_source = null
			unit.cloak(unit.hidden_until > game.gameplay_clock)
	reveal_at = 0.

func disable():
	if offline_until:
		return
	offline_until = game.gameplay_clock + RECOVERY
	charging = false
	reveal()
	core.hide()
	lamp.hide()
	var p = core.global_position
	Flux.impact(game,p,Vector3.UP,game.arena.reduced)
	Flux.smoke(game,p,game.arena.reduced)
	game.audio.sound("overload",position,"blast")

func tick(now):
	if offline_until:
		if now < offline_until:
			return
		offline_until = 0.
		core.show()
		lamp.show()
		next_pulse = now
		game.audio.sound("charge",position,"boss_charge")
	if reveal_at and now >= reveal_at:
		reveal()
	if now >= next_pulse:
		next_pulse = now + PERIOD
		reveal_at = now + DURATION
		for unit in game.enemies:
			if unit.kind == 4 or unit.at.y != base.y:
				continue
			if unit.position.distance_to(position) <= RADIUS * game.arena.S + .001:
				unit.chamber_source = self
				unit.cloak(true)
		game.audio.sound("hiss",position,"pickup")
	var active = charging or reveal_at > now
	var pulse = .5 + .5*sin(now * (9. if charging else 3.))
	var energy = (3. if active else 1.) + pulse
	core.scale = Vector3(.45,.8,.45) * (.75 + energy*.15)
	core.material_override.emission_energy_multiplier = energy
	lamp.light_energy = energy * 1.8
	if now >= next_arc and (active or not game.arena.reduced):
		next_arc = now + (1.2 if game.arena.reduced else .25 if active else .95)
		var offset = Vector3(.37*sin(now*8.),.65,0)
		Flux.bolt(game,core.global_position-offset,core.global_position+offset,game.arena.reduced,true)
