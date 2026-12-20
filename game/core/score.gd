extends Node

var music
var air
var cheering
var last_tune=""
var last_air=""

func stop_all():
	for node in get_children():
		if node is AudioStreamPlayer:
			node.stop()
			node.stream=null

func fade_out(source):
	if is_instance_valid(source):
		var t=create_tween()
		t.tween_property(source,"volume_db",-60.0,1.4)
		t.tween_callback(source.queue_free)

func start(path,db):
	if not ResourceLoader.exists(path):return null
	var stream=load(path)
	if stream is AudioStreamOggVorbis:stream.loop=true
	if stream is AudioStreamWAV:
		stream=stream.duplicate()
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	var src=AudioStreamPlayer.new()
	add_child(src)
	src.stream=stream
	src.volume_db=-55
	src.play()
	create_tween().tween_property(src,"volume_db",float(db),1.7)
	return src

func fx(id,db=-5,pitch=1.0):
	var path="res://audio/"+id+".wav"
	if not ResourceLoader.exists(path):return
	var src=AudioStreamPlayer.new()
	add_child(src)
	src.stream=load(path)
	src.volume_db=db
	src.pitch_scale=pitch
	src.finished.connect(src.queue_free)
	src.play()

func quiet_music():
	fade_out(music)
	last_tune=""

func silence():
	quiet_music()
	fade_out(air)
	fade_out(cheering)
	last_air=""

func cheer():
	cheering=start("res://audio/crowd.wav",-3)
	fx("applause")

func change(place,day):
	var a={"shore":"ocean","trail":"wind","market":"night","cabin":"fire","square":"city","crater":"wind","grave":"wind","station":"city","train":"rail","flat":"city","school":"wind"}.get(place,"")
	var m="promise"
	if day>=5 or place=="market":m="road"
	if place=="square" or place=="flat":m="march"
	if place=="crater" or (day==4 and place=="cabin") or place=="school":m=""
	if last_air!=a:
		fade_out(air)
		air=start("res://air/"+a+".ogg",-8 if place!="flat" else -21)
		last_air=a
	elif is_instance_valid(air):air.volume_db=-21 if place=="flat" else -8
	if m!=last_tune:
		quiet_music()
		music=start("res://audio/"+m+".ogg",-12 if place=="flat" else -6)
		last_tune=m
	elif is_instance_valid(music):music.volume_db=-15 if place=="flat" else -6
	if place!="square":fade_out(cheering)
