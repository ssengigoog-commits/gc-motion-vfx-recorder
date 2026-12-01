import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile,mkdtemp,writeFile,rm} from 'node:fs/promises';
import {spawnSync} from 'node:child_process';
import {tmpdir} from 'node:os';
import path from 'node:path';
const root=process.env.GC_TEST_SOURCE_ROOT||new URL('..',import.meta.url);
const read=async n=>readFile(root instanceof URL?new URL(n,root):path.join(root,n),'utf8');
async function run(body){
 const source=await read('src/03c-appearance.luau');
 const runtime=source.slice(0,source.indexOf('Core.Appearance=Appearance'));
 const dir=await mkdtemp(path.join(tmpdir(),'gc-appearance-'));
 try{
  const file=path.join(dir,'test.luau');await writeFile(file,prefix+runtime+body);
  const r=spawnSync(process.env.LUAU_BIN||'luau',[file],{encoding:'utf8',timeout:10000});
  assert.ifError(r.error);assert.equal(r.status,0,r.stderr);
 }finally{await rm(dir,{recursive:true,force:true})}
}
const prefix=`local Color3={new=function(r,g,b)return {R=r,G=g,B=b}end}
local Vector3={new=function(...)return {...}end}local Vector2=Vector3 local UDim2=Vector3
local CFrame={identity={}}local Enum={HighlightDepthMode={AlwaysOnTop='AlwaysOnTop',Occluded='Occluded'},Font={Gotham='Gotham'}}
local methods={};function methods:IsA(c)return self.ClassName==c end
function methods:FindFirstChild(n)return self._children[n]end
function methods:Destroy()self.destroyed=true;self.Parent=nil end
local mt={__index=function(t,k)return methods[k]or t._props[k]or t._children[k]end,
__newindex=function(t,k,v)if k=='Parent'then local old=t._props.Parent;if old then old._children[t.Name]=nil end;if v then v._children[t.Name]=t end end;t._props[k]=v end}
local Instance={new=function(class)return setmetatable({ClassName=class,_props={},_children={}},mt)end}
local model=Instance.new('Model');local torso=Instance.new('Part');torso.Name='Torso';torso.Parent=model
local ghost={model=model,parts={Torso=torso}}local actors={self=ghost}
local parent=Instance.new('Folder')
`;
test('F3 captures actual transparency, local visibility, color and world damage text without idle scans',async()=>{
 const source=await read('src/03c-appearance.luau');
 for(const token of ['LocalTransparencyModifier','effectiveTransparency','GAME_ACTOR_APPEARANCE','GAME_HIT_INDICATOR',"'Color'",'indicatorText','BillboardGui','appearanceFinish','truncatedAppearance'])assert.ok(source.includes(token),token);
 assert.ok(!source.includes('workspace:GetDescendants()'));
 const ui=await read('src/07-interface.luau');assert.ok(ui.includes('Core.selfAppearanceStatus(t)'));assert.ok(source.includes('INVISIBLE'));assert.ok(source.includes('PARTLY VISIBLE'));
 const exp=await read('src/06-studio-export.luau');assert.ok(exp.includes('Core.APPEARANCE_REPLAY_SOURCE'));assert.ok(exp.includes('Appearance.Apply(appearance,data,age,actors,origin,folder)'));
});
test('appearance replay steps invisibility, red hit color, return and rewind at recorded timestamps',async()=>run(`
local d={game={visibility={
 {t=0,actorId='self',partId=1,part='Torso',effectiveTransparency=0,color={1,1,1}},
 {t=.1,actorId='self',partId=1,part='Torso',effectiveTransparency=1,color={1,0,0}},
 {t=.3,actorId='self',partId=1,part='Torso',effectiveTransparency=0,color={1,1,1}}}}}
local s={};Appearance.Apply(s,d,.05,actors,{},parent);assert(torso.Transparency==0)
Appearance.Apply(s,d,.2,actors,{},parent);assert(torso.Transparency==1 and torso.Color.G==0)
Appearance.Apply(s,d,.4,actors,{},parent);assert(torso.Transparency==0 and torso.Color.G==1)
Appearance.Apply(s,d,0,actors,{},parent);assert(torso.Transparency==0 and s.vi==2)
`));
test('Highlight initial, color/enable change and removal target only the supplied ghost',async()=>run(`
local d={game={highlights={
 {id='h',t=0,actorId='self',enabled=true,fillColor={1,0,0},fillTransparency=.4,depthMode='AlwaysOnTop'},
 {id='h',t=.2,actorId='self',enabled=false,fillColor={0,1,0},fillTransparency=.8,depthMode='Occluded'},
 {id='h',t=.3,op='remove'}}}}
local s={};Appearance.Apply(s,d,.1,actors,{},parent);assert(s.highlights.h.Adornee==model and s.highlights.h.Enabled)
Appearance.Apply(s,d,.21,actors,{},parent);assert(not s.highlights.h.Enabled and s.highlights.h.FillColor.G==1 and s.highlights.h.DepthMode=='Occluded')
Appearance.Apply(s,d,.31,actors,{},parent);assert(s.highlights.h==nil)
`));
test('world damage number text, color, offset and lifecycle replay independently of ScreenGui',async()=>run(`
local d={game={indicators={{id='d',t=0,actorId='self',targetName='Torso',text='-12',enabled=true,size={0,100,0,40},offset={0,3,0},color={1,0,0},strokeColor={0,0,0},font='Gotham'},
 {id='d',t=.2,op='remove'}}}}
local s={};Appearance.Apply(s,d,.1,actors,{},parent);local g=s.indicators.d
assert(g.ClassName=='BillboardGui'and g.Adornee==torso and g.HitText.Text=='-12'and g.HitText.TextColor3.R==1 and g.StudsOffset[2]==3)
Appearance.Apply(s,d,.3,actors,{},parent);assert(s.indicators.d==nil)
`));
