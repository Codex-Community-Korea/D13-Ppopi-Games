extends RefCounted
# Values in each row follow KEYS. Keep model-specific gain in update().
const KEYS=["BrowLift","BrowKnit","EyesWide","LidTension","CheekRaise","LipPress","Frown","CornerL","CornerR"]
const PRESETS={
 "neutral":[.0,.0,.0,.018,.0,.0,.0,.0,.0],
 "soft":[.07,.0,.0,.065,.075,.03,.0,.045,.02],
 "worried":[.27,.34,.14,.17,.0,.41,.33,.0,.0],
 "smile":[.02,.0,.0,.13,.23,.0,.0,.14,.07],
 "afraid":[.51,.30,.81,.08,0.,.0,.42,.0,.0],
 "sad":[.34,.17,.0,.24,.0,.48,.64,.0,.0],
 "relieved":[.15,.0,.0,.18,.16,.0,.0,.13,.18],
 "strained":[.0,.67,.0,.39,.04,.63,.21,.0,.0]
}
var current={}
var edits={}
var intensity=1.0
var latest=""
var elapsed=0.
var aim=Vector2.ZERO

func configure(values:Dictionary, strength:float)->void:
 edits.clear()
 for key in KEYS:
  if values.has(key):edits[key]=clampf(float(values[key]),0.,1.)
 intensity=clampf(strength,0.,1.)

func reset_shapes(actor)->void:
 for key in KEYS:
  actor._shape(actor.head,key,0.)
  if key in ["BrowKnit","BrowLift"]:actor._shape(actor.brows,key,0.)
  if key in ["EyesWide","LidTension","CheekRaise"]:actor._shape(actor.lashes,key,0.)

func update(actor,delta:float,mood:String,mother:bool,blink:float,worry:float,warmth:float,air:float,strain:float,look:Vector2):
 if latest!=mood:
  latest=mood
  elapsed=0.
 elapsed+=delta
 var base=PRESETS.get(mood,PRESETS.neutral)
 var snap=delta<=0.
 var t=actor.clock
 var offset=Vector2.ZERO
 match mood:
  "afraid":
   worry=.37
   warmth=0.
   air=.65+.11*sin(t*4.6)
   offset=Vector2(.66 if mother else -.75,.29)
  "sad":
   worry=.68
   warmth=0.
   air=.018
   offset=Vector2(.21,-1.08)
   blink=maxf(blink,.16)
  "strained":
   worry=.29
   strain=.29
   air=.0
   warmth=.0
  "relieved":
   worry=.11
   warmth=.45 if mother else .34
   air=.08+.41*exp(-elapsed*2.6)
   blink=maxf(blink,.48*exp(-pow((elapsed-.18)/.15,2.)))
  "worried":offset=Vector2(.52 if mother else -.62,-.37 if mother else .42)
  "smile","soft":offset=Vector2(-.22 if mother else .29,-.21 if mother else .31)
 if mood=="auto":base=PRESETS.worried if worry>.35 else PRESETS.neutral
 var gain=(worry*.69 if mood=="auto" else 1.)*intensity
 var weight=1. if snap else 1.-exp(-delta*13.)
 aim=aim.lerp(look+offset,weight)
 # Stagger the brow, lids, and mouth. Expressions settle in 0.2–0.6 seconds.
 var targets=[worry*intensity,warmth*intensity,air,strain*intensity]
 for i in 4:
  var speed=[10.,5.8,7.,11.][i]
  current[i]=lerpf(current.get(i,0.),targets[i],1. if snap else 1.-exp(-delta*speed))
 actor.expression(blink,current[0],current[2],current[1],current[3],aim,true)
 for i in KEYS.size():
  var key=KEYS[i]
  var goal=base[i]*gain
  if mother:
   if i in [0,1,2]:goal*=.79
   if i in [7,8]:goal*=.64
   if i==5:goal*=.72
  elif i==2:goal*=1.12
  if edits.has(key):goal=edits[key]
  var speed=[10.,9.,15.,11.,6.,6.,5.,6.4,5.3][i]
  var amount=lerpf(current.get(key,0.),goal,1. if snap else 1.-exp(-speed*delta))
  current[key]=amount
  if i in [2,3]:amount*=1.-blink
  actor._shape(actor.head,key,amount)
  if i<2:actor._shape(actor.brows,key,amount)
  elif i<5:actor._shape(actor.lashes,key,amount)


