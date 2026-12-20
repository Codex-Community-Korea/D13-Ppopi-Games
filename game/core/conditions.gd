extends RefCounted
# Small consequences carried through the household and journey. No roll can change a death.
var r
var f: Dictionary:
	get:return r.flags

func dawn(d):
	if d<2 or d>7 or f.get("morning",0)>=d:return
	f.morning=d
	var was_warm=f.get("fire",false)
	f.fire=false
	f.cold=d<=5 and not (was_warm or f.get("insulated",false) or f.get("cloth","")=="window")
	f.hunger=clampi(f.get("hunger",0)+1,0,3)
	f.tired=(d==2 and f.get("cloth","")=="window") or f.cold or d==5
	f.dehydrated=d>=6 and "물" not in r.items
	f.rested=false

func multiplier():
	if r.day>=8:return 1.0
	var value=1.0
	if f.get("tired",false):value-=0.07
	if f.get("hunger",0)>=2:value-=0.06
	if f.get("hurt",false):value-=0.06
	if f.get("dehydrated",false):value-=0.04
	if f.get("cold",false):value-=0.035
	if "장작 묶음" in r.items and not f.get("left",false):value*=0.76
	if r.place=="market" and f.get("trip",0) in [2,4]:value*=0.73
	return maxf(value,0.58)

func eat():
	f.hunger=0
	f.tired=false
func warm():
	f.cold=false
	f.fire=true

func describe():
	if r.day==1:return "뒤꿈치가 조금 까졌다."
	if r.day>=8:return "차표 한쪽에 작은 구멍이 뚫렸다." if r.flags.get("ticket",false) else ""
	var lines=PackedStringArray()
	if f.get("hurt",false):lines.append("손목에 붕대를 감아야겠다.")
	if f.get("cold",false):lines.append("손끝이 시리다.")
	if f.get("hunger",0)>=2:lines.append("뭘 좀 먹어야겠다.")
	if f.get("dehydrated",false):lines.append("목이 마르다.")
	if f.get("tired",false):lines.append("다리가 무겁다.")
	if lines.is_empty():return "조금 더 걸어도 될 것 같다."
	return " ".join(lines)

func use_options():
	var options=[]
	if r.day>=8 or (r.day==5 and f.get("left",false)):return options
	for key in ["붕대","물","감자","식량"]:
		if key in r.items:options.append(key)
	return options

func consume(key):
	if not r.take(key):return
	match key:
		"물":
			f.dehydrated=false
			f.tired=false
		"붕대":f.hurt=false
		_:eat()
