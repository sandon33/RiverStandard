import tempfile
tempfile.tempdir = __import__("os").path.abspath(".godot")
import bpy as b, numpy as np, os, math
from mathutils import Vector,Quaternion
from math import sin,cos,pi
out=os.path.abspath('assets/models/character')
os.makedirs(out,exist_ok=True)
source=os.path.abspath('assets/models/units/quaternius_cc0')
bases=['farmer_male','villager_male_adventurer','worker_male','villager_female_medieval','worker_female']
cast=[
('M01_Edwin',0,'705039','d6bd92',.97,1.02),
('M02_Bram',2,'633e28','bba078',1.04,1.16),
('M03_Rowan',0,'435035','795439',1,.94),
('M04_Hugh',0,'413933','bda786',1.03,.94),
('M05_Alden',2,'793934','b98644',.98,1.06),
('F01_Martha',3,'6b4336','ddc99f',.94,1.11),
('F02_Elin',4,'3f5367','b79a77',.97,.94),
('F03_Rosa',3,'833d32','ece0c2',1,.98),
('F04_Nell',4,'525538','956953',.96,1.08),
('F05_Ada',3,'433934','cf994b',.99,.93)]
def tex(name,array):
 im=b.data.images.new(name,width=512,height=512,alpha=False)
 im.colorspace_settings.name='Non-Color' if name!='Linen' else 'sRGB'
 im.pixels.foreach_set(np.dstack([array,np.ones((512,512))]).astype('f').ravel())
 im.update();im.pack()
 return im
def dress(a,c):
 y,x=np.indices((512,512));r=np.random.default_rng(51)
 grain=r.normal(0,.024,x.shape)
 weave=.04*np.sin(x*pi/2)*np.cos(y*pi/2)+grain
 cloth=np.clip(.86+weave+.036*np.sin(x*pi/32)*np.sin(y*pi/64),0,1)
 maps=[None,tex('Weft',np.dstack([.5+weave,.5+np.roll(weave,1,0),np.ones_like(x)])),tex('Rough',np.stack([.8+weave]*3,2))]
 cache={}
 for m in list(b.data.materials):
  if m.name not in ('Green','LightGreen','LightBlue','Brown','Beige','Worker_Vest','Worker_Yellow','White','LightBrown','Red','Black','Brown_02','Brown2'):continue
  if m.name=='Black' and k!=3:continue
  code=a if m.name in ('Green','Brown','Worker_Vest','LightBlue','Red','Black','Brown_02') else c
  rgb=[(v/255)**2.2 for v in bytes.fromhex(code)]+[1]
  if m.name in ('Brown2','Brown_02'):rgb=[.12,.065,.032,1]
  if m.name=='White' and k==3:rgb=[.73,.58,.37,1]
  if m.name=='Black' and k==3:rgb=[(v/255)**2.2 for v in bytes.fromhex(a)]+[1]
  key=tuple(rgb)
  if key not in cache:cache[key]=tex('Linen',cloth[:,:,None]*np.array(rgb[:3])**(1/2.2))
  maps[0]=cache[key]
  t=m.node_tree;n=t.nodes;link=t.links.new
  p=next(i for i in n if i.type=='BSDF_PRINCIPLED')
  p.inputs['Metallic'].default_value=0
  for i,im in enumerate(maps):
   node=n.new('ShaderNodeTexImage');node.image=im;node.location=(-850,300-i*350)
   port=node.outputs[0]
   if i==1:
    norm=n.new('ShaderNodeNormalMap');norm.inputs[0].default_value=.6;norm.location=(-440,-90)
    link(port,norm.inputs['Color']);port=norm.outputs[0]
   link(port,p.inputs[['Base Color','Normal','Roughness'][i]])
def garment(rig,female):
 # Fluted cloth panels weighted to the pelvis and thighs.
 rows=[(1.11,.174,.15),(1.045,.21,.17),(.89,.234,.214),(.72,.258,.248)]
 if female: rows.extend([(.51,.304,.305),(.24,.358,.37),(.204,.368,.38)])
 vs=[];faces=[];n=48
 for j,(z,rx,ry) in enumerate(rows):
  for i in range(n):
   t=2*pi*i/n; fl=1+.041*cos(t*12)
   vs.append((rx*sin(t)*fl,-.05-ry*cos(t)*fl,z+.006*sin(6*t)))
   if j:
    idx=j*n+i;other=j*n+(i+1)%n
    faces.append((idx,other,other-n,idx-n))
 mesh=b.data.meshes.new('Pleats');mesh.from_pydata(vs,[],faces);mesh.update()
 ob=b.data.objects.new('Overskirt' if female else 'Tunic',mesh);b.context.collection.objects.link(ob)
 ob.parent=rig;ob.matrix_parent_inverse=rig.matrix_world.inverted()
 for mat in ['Green','LightGreen','Brown2']:
  m=b.data.materials.get(mat) or b.data.materials.new(mat)
  m.use_nodes=True;mesh.materials.append(m)
 uv=mesh.uv_layers.new()
 for face in mesh.polygons:
  i=face.index%n;j=face.index//n
  face.material_index=2 if j==0 else 1 if female and min(i,n-i-1)<7 else 0
  for l,(u,v) in zip(face.loop_indices,[(0,1),(1,1),(1,0),(0,0)]):uv.data[l].uv=((i+u)/n,(j+v)/len(rows))
 groups={key:ob.vertex_groups.new(name=key) for key in ['Hips','UpperLeg.L','UpperLeg.R']}
 for i,(x,y,z) in enumerate(vs):
  weight=min(.8,max(0,(1.02-z)*1.47))
  groups['Hips'].add([i],1-weight,'REPLACE')
  if weight:groups['UpperLeg.L' if x>0 else 'UpperLeg.R'].add([i],weight,'REPLACE')
 ob.modifiers.new('Skin','ARMATURE').object=rig
def equip(rig):
 b.context.view_layer.objects.active=rig
 rig.select_set(True)
 b.ops.object.mode_set(mode='EDIT')
 def _import_carry_prop(glb_name, target_width, tint=None, metallic=None):
  p=os.path.abspath(os.path.join('assets/models/props/carry_items',glb_name))
  before=set(b.data.objects)
  b.ops.import_scene.gltf(filepath=p)
  added=[o for o in b.data.objects if o not in before]
  meshes=[o for o in added if o.type=='MESH']
  if not meshes:
   for o in added: b.data.objects.remove(o,do_unlink=True)
   return None
  b.ops.object.select_all(action='DESELECT')
  for m in meshes: m.select_set(True)
  b.context.view_layer.objects.active=meshes[0]
  if len(meshes)>1:
   b.ops.object.join()
  obj=b.context.view_layer.objects.active
  for o in list(added):
   if o!=obj and o.name in b.data.objects:
    b.data.objects.remove(o,do_unlink=True)
  obj.parent=None
  b.ops.object.transform_apply(location=True,rotation=True,scale=True)
  # Normalize to exact carry width & center on origin
  pts=[obj.matrix_world@Vector(c) for c in obj.bound_box]
  mn=Vector((min(v.x for v in pts),min(v.y for v in pts),min(v.z for v in pts)))
  mx=Vector((max(v.x for v in pts),max(v.y for v in pts),max(v.z for v in pts)))
  sz=mx-mn; ctr=(mn+mx)*0.5
  scale=target_width/max(sz.x,sz.y,0.001)
  for v in obj.data.vertices:
   v.co=(v.co-ctr)*scale
  obj.data.update()
  obj.location=(0,0,0);obj.rotation_euler=(0,0,0);obj.scale=(1,1,1)
  if tint is not None:
   for mat in obj.data.materials:
    if mat and mat.use_nodes and 'Principled BSDF' in mat.node_tree.nodes:
     bsdf=mat.node_tree.nodes['Principled BSDF']
     bsdf.inputs['Base Color'].default_value=tint
     if metallic is not None:
      bsdf.inputs['Metallic'].default_value=metallic
      bsdf.inputs['Roughness'].default_value=0.30 if metallic>0.6 else 0.72
  return obj
 carry_keys=['Chop','Mine','Build','Farm','Fishing','CarryWood','CarryStone','CarryGold','CarryCopper','CarryIron','CarryFoodBox']
 for key in carry_keys:
  bone=rig.data.edit_bones.new(key+'Tool')
  bone.head=(0,0,0);bone.tail=(0,.001,0)
 b.ops.object.mode_set(mode='OBJECT')
 glb_specs={
  'CarryWood': ('Logs.glb', 0.68, None, None),
  'CarryStone': ('Mineral.glb', 0.44, (0.58,0.58,0.56,1), 0.08),
  'CarryGold': ('Gold_Ingots.glb', 0.44, (0.95,0.75,0.18,1), 0.90),
  'CarryCopper': ('Gold_Ingots.glb', 0.44, (0.78,0.39,0.20,1), 0.85),
  'CarryIron': ('Gold_Ingots.glb', 0.44, (0.34,0.37,0.42,1), 0.88),
  'CarryFoodBox': ('Crate.glb', 0.42, None, None),
 }
 for key in carry_keys:
  if key in glb_specs:
   glb_name,tw,tint,met=glb_specs[key]
   obj=_import_carry_prop(glb_name,tw,tint,met)
   if obj is not None:
    obj.name=key+' implement'
    obj.parent=rig;obj.parent_type='BONE';obj.parent_bone=key+'Tool';obj.location=(0,-.001,0);obj.scale=(.01,)*3
    continue
  verts=[];faces=[];ids=[]
  def beam(x,z,width,height,depth,mat,angle=0):
   start=len(verts)
   for i in range(8):
    u=(i%2-.5)*width;v=((i//2)%2-.5)*height
    verts.append((x+u*cos(angle)-v*sin(angle),z+u*sin(angle)+v*cos(angle),(i//4-.5)*depth))
   for quad in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]:
    faces.append(tuple(start+i for i in quad));ids.append(mat)
  if key=='CarryWood':
   for j in range(2):
    for i in range(4):
     beam(0,j*.117,.83-j*.09,.104,.116,0)
     for v in range(len(verts)-8,len(verts)):
      x,y,z=verts[v];ang=i*pi/4;dy=y-j*.117
      verts[v]=(x,j*.117+cos(ang)*dy-sin(ang)*z,sin(ang)*dy+cos(ang)*z)
  elif key=='CarryStone':
   beam(0,.04,.38,.19,.245,1,.05)
   beam(-.03,.146,.27,.08,.19,1,-.08)
  elif key=='CarryGold':
   # Shimmering gold ore bar & nuggets
   beam(0,.05,.36,.16,.24,3,.04)
   beam(-.08,.15,.18,.11,.16,3,-.12)
   beam(.09,.14,.16,.10,.15,3,.14)
  elif key=='CarryCopper':
   # Warm copper ore chunks with subtle patina accent
   beam(0,.045,.37,.17,.24,4,.06)
   beam(-.07,.145,.19,.10,.17,4,-.10)
   beam(.08,.135,.15,.09,.14,5,.15)
  elif key=='CarryFoodBox':
   # Wooden crate filled with apples/food mound
   beam(0,.08,.44,.22,.32,0,0)
   beam(-.10,.21,.12,.09,.12,6,.12)
   beam(.06,.21,.13,.10,.13,6,-.10)
   beam(0,.22,.11,.08,.12,7,.05)
  elif key=='Build':
   beam(0,.085,.036,.42,.035,0)
   beam(0,.268,.19,.075,.07,1)
  elif key=='Fishing':
   beam(0,.55,.018,1.45,.018,0)
   beam(0,1.25,.029,.04,.029,2)
   beam(0,.08,.08,.07,.048,1)
  elif key=='Farm':
   beam(0,.25,.035,1.24,.035,0)
   beam(0,.83,.18,.05,.13,1)
   beam(.1,.83,.04,.14,.14,2)
  else:
   beam(0,.195,.041,.79,.04,0)
   beam(0,.525,.12,.085,.073,1)
  if key=='Chop':
   beam(.095,.525,.125,.148,.045,1)
   beam(.16,.525,.025,.17,.026,2)
  elif key=='Mine':
   for side in [-1,1]:
    beam(side*.125,.504,.18,.054,.05,1,-side*.22)
    beam(side*.24,.46,.092,.028,.026,2,-side*.55)
  mesh=b.data.meshes.new(key);mesh.from_pydata(verts,[],faces);mesh.update()
  palette=[
   (.26,.105,.034,1), # 0 wood
   (.15,.17,.18,1),   # 1 stone/iron
   (.58,.6,.59,1),    # 2 steel blade
   (.92,.72,.16,1),   # 3 gold
   (.74,.38,.19,1),   # 4 copper
   (.22,.56,.42,1),   # 5 copper patina
   (.74,.16,.14,1),   # 6 red apple/food
   (.86,.66,.26,1),   # 7 bread/wheat
  ]
  for code,color in enumerate(palette):
   mat=b.data.materials.new(key+str(code));mat.diffuse_color=color;mat.metallic=.78 if code in (2,3,4) else (.65 if code==1 else 0);mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=color;mesh.materials.append(mat)
  for poly,i in zip(mesh.polygons,ids):poly.material_index=i
  obj=b.data.objects.new(key+' implement',mesh);b.context.collection.objects.link(obj)
  obj.parent=rig;obj.parent_type='BONE';obj.parent_bone=key+'Tool';obj.location=(0,-.001,0);obj.scale=(.01,)*3
def motion(rig):
 sc=b.context.scene;sc.render.fps=30
 rig.animation_data_create()
 def rot(name,X=0,Y=0,Z=0):
  p=rig.pose.bones[name];q=(rig.matrix_world@p.bone.matrix_local).to_quaternion()
  p.rotation_mode='QUATERNION'
  p.rotation_quaternion=q.inverted()@Quaternion((1,0,0),X)@Quaternion((0,0,1),Z)@Quaternion((0,1,0),Y)@q
  p.keyframe_insert('rotation_quaternion',frame=f)
 for name,length in [('Idle',90),('Walk',30),('Run',20),('Gather',66),('Chop',48),('Mine',54),('CarryWood',36),('CarryStone',40),('CarryGold',40),('CarryCopper',40),('CarryIron',40),('CarryFoodBox',36),('Build',33),('Farm',57),('Fishing',108),('Death',45)]:
  act=b.data.actions.new(name);rig.animation_data.action=act
  carry=name.startswith('Carry');moving=carry or name in ('Walk','Run');running=name=='Run';strike=name in ('Chop','Mine')
  for f in range(1,length+2):
   t=2*pi*(f-1)/length; wave=sin(t);reach=(1-cos(t))*.5
   hit=(1-cos(t))*.5
   if strike:
    u=(f-1)/length
    hit=.5-.5*cos(pi*min(1,u/.56)) if u<.56 else .5+.5*cos(pi*min(1,(u-.56)/.22))
   bend=.025*sin(t)
   if name=='Gather':bend=1.08*reach
   if strike:bend=.56-.68*hit
   if running:bend=.24
   if carry:bend=.14 if name=='CarryWood' else (.20 if name=='CarryFoodBox' else (.24 if name in ('CarryGold','CarryCopper','CarryIron') else .29))
   if name=='Farm':bend=.44+.52*reach
   if name=='Build':bend=.39+.28*reach
   cast_angle=sin(min(1,(f-1)/54)*pi)**4
   if name=='Fishing':bend=.12+.22*cast_angle
   fall=min(1,(f-1)/38)**2 if name=='Death' else 0
   rot('Hips',-1.52*fall,0,.22*fall)
   rot('Abdomen',bend*.64,0, (.22-hit*.48) if name=='Chop' else 0)
   rot('Chest',bend*.36,0,-wave*.11 if moving else 0)
   rot('Neck',-bend*.42)
   knee=.07+(.88*reach if name=='Gather' else .2*(1-hit) if strike else 0)
   for side,s in [('L',1),('R',-1)]:
    stride=s*wave*((.6 if running else .37) if k>=3 else (.85 if running else .51)) if moving else 0
    flex=knee+(max(0,-s*cos(t))*(1.12 if running else .64) if moving else 0)
    rot('UpperLeg.'+side,-stride-flex*.45)
    rot('LowerLeg.'+side,flex)
    rot('Foot.'+side,stride*.45-flex*.5)
    lift=-stride*.82
    if strike:lift=.36+1.91*hit
    if name=='Gather':lift=.1+.32*reach+s*.12*sin(t*2)
    if carry:lift=.61
    if name=='Build':lift=.41+1.19*(1-reach) if s<0 else .2
    if name=='Farm':lift=.37+.76*(1-reach)
    if name=='Fishing':lift=1.14+.81*wave-.62*cast_angle
    if name=='Death':lift=.5*sin(fall*pi)
    rot('UpperArm.'+side,-lift,s*(1.75 if strike or name in ('Farm','Fishing') else 1.48),-s*(.44 if strike else .08 if name=='Gather' else 0))
    rot('LowerArm.'+side,-(.19+(.45 if running else .42*hit if strike else .88 if carry else .42 if name=='Build' else 0)))
   p=rig.pose.bones['Hips']
   dz=-.12*knee*knee+(.028*cos(2*t) if moving else .005*wave)
   p.location=(rig.matrix_world@p.bone.matrix_local).to_3x3().inverted()@Vector((0,.42*fall,dz-.82*fall))
   p.keyframe_insert('location',frame=f)
   if strike or carry or name in ('Build','Farm','Fishing'):
    b.context.view_layer.update()
    grip=sum((rig.matrix_world@rig.pose.bones['Hand.'+side].head for side in 'LR'),Vector())*.5
   for key in ['Chop','Mine','Build','Farm','Fishing','CarryWood','CarryStone','CarryGold','CarryCopper','CarryIron','CarryFoodBox']:
    tool=rig.pose.bones[key+'Tool']
    if name==key:
     if name=='Build':grip=rig.matrix_world@rig.pose.bones['Hand.R'].head
     if carry:grip+=Vector((0,-.07,.04))
     tool.location=rig.matrix_world.inverted()@grip
     tool.rotation_quaternion=rig.matrix_world.to_quaternion().inverted()@Quaternion((0,0,1),.4 if key=='Chop' else 0)@Quaternion((1,0,0),{'Build':1.26+1.63*reach,'Farm':2.03+.83*reach,'Fishing':1.48+.86*cast_angle-.82*wave,'CarryWood':pi/2,'CarryStone':pi/2,'CarryGold':pi/2,'CarryCopper':pi/2,'CarryIron':pi/2,'CarryFoodBox':pi/2}.get(key,2.08-1.02*hit))
     tool.keyframe_insert('location',frame=f);tool.keyframe_insert('rotation_quaternion',frame=f)
    tool.scale=(1,)*3 if name==key else (.00001,)*3
    tool.keyframe_insert('scale',frame=f)
  act.use_fake_user=True
 rig.animation_data.action=b.data.actions['Idle'];sc.frame_set(1)
for name,k,a,c,h,w in cast:
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=os.path.join(source,bases[k]+'.glb'))
 rig=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
 for o in list(b.context.scene.objects):
  if o.type=='MESH' and not o.vertex_groups:b.data.objects.remove(o,do_unlink=True)
 rig.name='Villager'
 root=rig.parent or rig
 garment(rig,name.startswith('F'))
 root.scale.x*=w;root.scale.z*=h
 b.context.view_layer.update()
 for o in list(b.context.scene.objects):
  if o.name.endswith('_Feet'):
   boot=b.data.materials.new('Boot');boot.use_nodes=True;boot.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.092,.047,.029,1)
   for slot in o.material_slots:slot.material=boot
 dress(a,c);equip(rig);motion(rig)
 b.context.preferences.filepaths.save_version=0
 os.makedirs(out+'/sources',exist_ok=True)
 open(out+'/sources/.gdignore','w').close()
 b.ops.wm.save_as_mainfile(filepath=out+'/sources/'+name+'.blend',compress=True)
 b.ops.export_scene.gltf(filepath=out+'/'+name+'.glb',export_format='GLB',export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_range=False,export_rest_position_armature=True)
 print('FINISHED',name,flush=True)
