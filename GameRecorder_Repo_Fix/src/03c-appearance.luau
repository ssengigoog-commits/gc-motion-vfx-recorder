-- Timed appearance replay; receives ghost instances only, never live characters.
local Appearance={}
local function rgb(v)return v and Color3.new(v[1],v[2],v[3])end
local function cf(v)return v and CFrame.new(table.unpack(v))or CFrame.identity end
function Appearance.Clear(s)
 for _,bucket in ipairs({s.highlights or {},s.indicators or {},s.proxies or {}})do
  for _,obj in pairs(bucket)do obj:Destroy()end
 end
 s.highlights={};s.indicators={};s.proxies={};s.parts={};s.vi=1;s.hi=1;s.di=1;s.last=-1
end
local function targetFor(e,actors,s,origin,parent,key)
 local ghost=e.actorId and actors[e.actorId]
 if ghost then
  local target=e.targetName and ghost.parts[e.targetName]or ghost.model
  if e.targetLocalCFrame and target and target:IsA('BasePart')then
   local attachment=s.proxies[key]
   if not attachment then attachment=Instance.new('Attachment');attachment.Parent=target;s.proxies[key]=attachment end
   attachment.CFrame=cf(e.targetLocalCFrame);return attachment
  end
  return target
 end
 if e.actorId then return nil end
 if not e.targetCFrame then return nil end
 local proxy=s.proxies[key]
 if not proxy then
  proxy=Instance.new('Part');proxy.Name='RecordedEffectTarget';proxy.Anchored=true
  proxy.Transparency=1;proxy.CanCollide=false;proxy.CanTouch=false;proxy.CanQuery=false
  proxy.Parent=parent;s.proxies[key]=proxy
 end
 proxy.CFrame=origin*cf(e.targetCFrame)
 proxy.Size=e.targetSize and Vector3.new(table.unpack(e.targetSize))or Vector3.new(.1,.1,.1)
 return proxy
end
function Appearance.Apply(s,data,age,actors,origin,parent)
 if s.last==nil or age<s.last then Appearance.Clear(s)end
 s.last=age
 local g=data.game or {}
 local visibility=g.visibility or {}
 while s.vi<=#visibility and visibility[s.vi].t<=age do
  local e=visibility[s.vi];s.parts[e.actorId]=s.parts[e.actorId]or {}
  s.parts[e.actorId][e.partId]=e;s.vi+=1
 end
 for id,entries in pairs(s.parts)do
  local ghost=actors[id]
  if ghost then
   for _,e in pairs(entries)do
    local p=ghost.parts[e.part]
    if p and e.part~='HumanoidRootPart'then
     p.Transparency=e.op=='remove'and 1 or e.effectiveTransparency
     if e.color then p.Color=rgb(e.color)end
    end
   end
  end
 end
 local highlights=g.highlights or {}
 while s.hi<=#highlights and highlights[s.hi].t<=age do
  local e=highlights[s.hi];local obj=s.highlights[e.id]
  if e.op=='remove'then
   if obj then obj:Destroy();s.highlights[e.id]=nil end
   local proxy=s.proxies['h'..e.id];if proxy then proxy:Destroy();s.proxies['h'..e.id]=nil end
  else
   if not obj then obj=Instance.new('Highlight');obj.Name=e.name or 'RecordedHighlight';obj.Parent=parent;s.highlights[e.id]=obj end
   local target=targetFor(e,actors,s,origin,parent,'h'..e.id)
   obj.Adornee=target;obj.Enabled=e.enabled==true and target~=nil
   if e.fillColor then obj.FillColor=rgb(e.fillColor)end
   if e.outlineColor then obj.OutlineColor=rgb(e.outlineColor)end
   obj.FillTransparency=e.fillTransparency or 0;obj.OutlineTransparency=e.outlineTransparency or 0
   pcall(function()obj.DepthMode=Enum.HighlightDepthMode[e.depthMode]end)
  end
  s.hi+=1
 end
 local indicators=g.indicators or {}
 while s.di<=#indicators and indicators[s.di].t<=age do
  local e=indicators[s.di];local gui=s.indicators[e.id]
  if e.op=='remove'then
   if gui then gui:Destroy();s.indicators[e.id]=nil end
   local proxy=s.proxies['d'..e.id];if proxy then proxy:Destroy();s.proxies['d'..e.id]=nil end
  else
   if not gui then
    gui=Instance.new('BillboardGui');gui.Name='RecordedHitIndicator'
    local label=Instance.new('TextLabel');label.Name='HitText';label.BackgroundTransparency=1;label.Parent=gui
    gui.Parent=parent;s.indicators[e.id]=gui
   end
   local target=targetFor(e,actors,s,origin,parent,'d'..e.id)
   if target and target:IsA('Model')then target=target:FindFirstChild('Head')or target.PrimaryPart end
   gui.Adornee=target;gui.Enabled=e.enabled==true and target~=nil;gui.AlwaysOnTop=e.alwaysOnTop==true
   gui.Size=UDim2.new(table.unpack(e.size));gui.StudsOffset=Vector3.new(table.unpack(e.offset))
   gui.StudsOffsetWorldSpace=Vector3.new(table.unpack(e.worldOffset or {0,0,0}))
   gui.LightInfluence=e.lightInfluence or 0;gui.MaxDistance=e.maxDistance or 1000
   local l=gui.HitText;l.Size=UDim2.new(table.unpack(e.textSize2d or {1,0,1,0}))
   l.Position=UDim2.new(table.unpack(e.textPosition or {0,0,0,0}));l.AnchorPoint=Vector2.new(table.unpack(e.anchorPoint or {0,0}))
   l.Text=e.text;l.TextColor3=rgb(e.color);l.TextTransparency=e.transparency or 0
   l.TextStrokeColor3=rgb(e.strokeColor);l.TextStrokeTransparency=e.strokeTransparency or 1
   l.TextSize=e.textSize or 20;l.TextScaled=e.scaled==true;l.RichText=e.richText==true;l.Rotation=e.rotation or 0
   pcall(function()l.Font=Enum.Font[e.font]end)
   if e.textXAlignment then pcall(function()l.TextXAlignment=Enum.TextXAlignment[e.textXAlignment]end)end
   if e.textYAlignment then pcall(function()l.TextYAlignment=Enum.TextYAlignment[e.textYAlignment]end)end
  end
  s.di+=1
 end
end
function Appearance.Ghost(meta,metrics,channels,parent)
 local m=Instance.new('Model');m.Name=meta.label or meta.name or meta.username or 'RecordedActor';m.Parent=parent
 local g={model=m,parts={}}
 for _,c in ipairs(channels or {})do
  if not g.parts[c.child]then
   local p=Instance.new('Part');p.Name=c.child;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   local size=metrics and metrics[c.child]and metrics[c.child].size
   p.Size=size and Vector3.new(table.unpack(size))or Vector3.new(1,2,1);p.Color=Color3.fromRGB(180,195,210)
   p.Parent=m;g.parts[c.child]=p
  end
 end
 return g
end
function Appearance.Pose(ghost,frames,age,origin)
 if not frames or #frames==0 then return end
 local lo,hi=1,#frames
 while lo<hi do local mid=math.ceil((lo+hi)/2)if frames[mid].t<=age then lo=mid else hi=mid-1 end end
 local a,b=frames[lo],frames[math.min(lo+1,#frames)]
 local x=b.t>a.t and math.clamp((age-a.t)/(b.t-a.t),0,1)or 0
 local root=origin*cf(a.root):Lerp(cf(b.root),x)
 for name,p in pairs(ghost.parts)do
  local pa=a.parts and a.parts[name];local pb=b.parts and b.parts[name]
  if pa then p.CFrame=root*cf(pa):Lerp(cf(pb or pa),x)end
 end
end

Core.Appearance=Appearance
Core.APPEARANCE_REPLAY_SOURCE=[====[
-- Timed appearance replay; receives ghost instances only, never live characters.
local Appearance={}
local function rgb(v)return v and Color3.new(v[1],v[2],v[3])end
local function cf(v)return v and CFrame.new(table.unpack(v))or CFrame.identity end
function Appearance.Clear(s)
 for _,bucket in ipairs({s.highlights or {},s.indicators or {},s.proxies or {}})do
  for _,obj in pairs(bucket)do obj:Destroy()end
 end
 s.highlights={};s.indicators={};s.proxies={};s.parts={};s.vi=1;s.hi=1;s.di=1;s.last=-1
end
local function targetFor(e,actors,s,origin,parent,key)
 local ghost=e.actorId and actors[e.actorId]
 if ghost then
  local target=e.targetName and ghost.parts[e.targetName]or ghost.model
  if e.targetLocalCFrame and target and target:IsA('BasePart')then
   local attachment=s.proxies[key]
   if not attachment then attachment=Instance.new('Attachment');attachment.Parent=target;s.proxies[key]=attachment end
   attachment.CFrame=cf(e.targetLocalCFrame);return attachment
  end
  return target
 end
 if e.actorId then return nil end
 if not e.targetCFrame then return nil end
 local proxy=s.proxies[key]
 if not proxy then
  proxy=Instance.new('Part');proxy.Name='RecordedEffectTarget';proxy.Anchored=true
  proxy.Transparency=1;proxy.CanCollide=false;proxy.CanTouch=false;proxy.CanQuery=false
  proxy.Parent=parent;s.proxies[key]=proxy
 end
 proxy.CFrame=origin*cf(e.targetCFrame)
 proxy.Size=e.targetSize and Vector3.new(table.unpack(e.targetSize))or Vector3.new(.1,.1,.1)
 return proxy
end
function Appearance.Apply(s,data,age,actors,origin,parent)
 if s.last==nil or age<s.last then Appearance.Clear(s)end
 s.last=age
 local g=data.game or {}
 local visibility=g.visibility or {}
 while s.vi<=#visibility and visibility[s.vi].t<=age do
  local e=visibility[s.vi];s.parts[e.actorId]=s.parts[e.actorId]or {}
  s.parts[e.actorId][e.partId]=e;s.vi+=1
 end
 for id,entries in pairs(s.parts)do
  local ghost=actors[id]
  if ghost then
   for _,e in pairs(entries)do
    local p=ghost.parts[e.part]
    if p and e.part~='HumanoidRootPart'then
     p.Transparency=e.op=='remove'and 1 or e.effectiveTransparency
     if e.color then p.Color=rgb(e.color)end
    end
   end
  end
 end
 local highlights=g.highlights or {}
 while s.hi<=#highlights and highlights[s.hi].t<=age do
  local e=highlights[s.hi];local obj=s.highlights[e.id]
  if e.op=='remove'then
   if obj then obj:Destroy();s.highlights[e.id]=nil end
   local proxy=s.proxies['h'..e.id];if proxy then proxy:Destroy();s.proxies['h'..e.id]=nil end
  else
   if not obj then obj=Instance.new('Highlight');obj.Name=e.name or 'RecordedHighlight';obj.Parent=parent;s.highlights[e.id]=obj end
   local target=targetFor(e,actors,s,origin,parent,'h'..e.id)
   obj.Adornee=target;obj.Enabled=e.enabled==true and target~=nil
   if e.fillColor then obj.FillColor=rgb(e.fillColor)end
   if e.outlineColor then obj.OutlineColor=rgb(e.outlineColor)end
   obj.FillTransparency=e.fillTransparency or 0;obj.OutlineTransparency=e.outlineTransparency or 0
   pcall(function()obj.DepthMode=Enum.HighlightDepthMode[e.depthMode]end)
  end
  s.hi+=1
 end
 local indicators=g.indicators or {}
 while s.di<=#indicators and indicators[s.di].t<=age do
  local e=indicators[s.di];local gui=s.indicators[e.id]
  if e.op=='remove'then
   if gui then gui:Destroy();s.indicators[e.id]=nil end
   local proxy=s.proxies['d'..e.id];if proxy then proxy:Destroy();s.proxies['d'..e.id]=nil end
  else
   if not gui then
    gui=Instance.new('BillboardGui');gui.Name='RecordedHitIndicator'
    local label=Instance.new('TextLabel');label.Name='HitText';label.BackgroundTransparency=1;label.Parent=gui
    gui.Parent=parent;s.indicators[e.id]=gui
   end
   local target=targetFor(e,actors,s,origin,parent,'d'..e.id)
   if target and target:IsA('Model')then target=target:FindFirstChild('Head')or target.PrimaryPart end
   gui.Adornee=target;gui.Enabled=e.enabled==true and target~=nil;gui.AlwaysOnTop=e.alwaysOnTop==true
   gui.Size=UDim2.new(table.unpack(e.size));gui.StudsOffset=Vector3.new(table.unpack(e.offset))
   gui.StudsOffsetWorldSpace=Vector3.new(table.unpack(e.worldOffset or {0,0,0}))
   gui.LightInfluence=e.lightInfluence or 0;gui.MaxDistance=e.maxDistance or 1000
   local l=gui.HitText;l.Size=UDim2.new(table.unpack(e.textSize2d or {1,0,1,0}))
   l.Position=UDim2.new(table.unpack(e.textPosition or {0,0,0,0}));l.AnchorPoint=Vector2.new(table.unpack(e.anchorPoint or {0,0}))
   l.Text=e.text;l.TextColor3=rgb(e.color);l.TextTransparency=e.transparency or 0
   l.TextStrokeColor3=rgb(e.strokeColor);l.TextStrokeTransparency=e.strokeTransparency or 1
   l.TextSize=e.textSize or 20;l.TextScaled=e.scaled==true;l.RichText=e.richText==true;l.Rotation=e.rotation or 0
   pcall(function()l.Font=Enum.Font[e.font]end)
   if e.textXAlignment then pcall(function()l.TextXAlignment=Enum.TextXAlignment[e.textXAlignment]end)end
   if e.textYAlignment then pcall(function()l.TextYAlignment=Enum.TextYAlignment[e.textYAlignment]end)end
  end
  s.di+=1
 end
end
function Appearance.Ghost(meta,metrics,channels,parent)
 local m=Instance.new('Model');m.Name=meta.label or meta.name or meta.username or 'RecordedActor';m.Parent=parent
 local g={model=m,parts={}}
 for _,c in ipairs(channels or {})do
  if not g.parts[c.child]then
   local p=Instance.new('Part');p.Name=c.child;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   local size=metrics and metrics[c.child]and metrics[c.child].size
   p.Size=size and Vector3.new(table.unpack(size))or Vector3.new(1,2,1);p.Color=Color3.fromRGB(180,195,210)
   p.Parent=m;g.parts[c.child]=p
  end
 end
 return g
end
function Appearance.Pose(ghost,frames,age,origin)
 if not frames or #frames==0 then return end
 local lo,hi=1,#frames
 while lo<hi do local mid=math.ceil((lo+hi)/2)if frames[mid].t<=age then lo=mid else hi=mid-1 end end
 local a,b=frames[lo],frames[math.min(lo+1,#frames)]
 local x=b.t>a.t and math.clamp((age-a.t)/(b.t-a.t),0,1)or 0
 local root=origin*cf(a.root):Lerp(cf(b.root),x)
 for name,p in pairs(ghost.parts)do
  local pa=a.parts and a.parts[name];local pb=b.parts and b.parts[name]
  if pa then p.CFrame=root*cf(pa):Lerp(cf(pb or pa),x)end
 end
end

]====]
-- F3 actor appearance and floating combat text. No idle indexing or frame scans.
local APPEARANCE_LIMITS={parts=128,watches=4096,visibility=24000,indicators=160,indicatorEvents=6000}
local function appearanceWatch(t,conn)
 t.appearanceConns=t.appearanceConns or {}
 if #t.appearanceConns>=APPEARANCE_LIMITS.watches then conn:Disconnect();t.game.truncatedAppearance=true;return end
 t.appearanceConns[#t.appearanceConns+1]=conn
end
function Core.appearanceActor(t,entry)
 if entry.appearanceReady then return end;entry.appearanceReady=true
 t.game.visibility=t.game.visibility or {};t.appearanceActors=t.appearanceActors or {}
 local a=entry.identity;local state={parts={},count=0,visible=true,label=a.label}
 t.appearanceActors[a.id]=state
 local function emit(part,op)
  if #t.game.visibility>=APPEARANCE_LIMITS.visibility then t.game.truncatedAppearance=true;return end
  local info=state.parts[part];if not info then return end
  local tr=part.Transparency;local ltm=part.LocalTransparencyModifier
  local effective=1-(1-tr)*(1-ltm)
  info.visible=op~='remove'and part.Name~='HumanoidRootPart'and effective<.99
  local anyVisible=false;local bodyCount=0;local bodyVisible=0
  for _,p in pairs(state.parts)do
   if p.visible then anyVisible=true end
   if p.body then bodyCount+=1;if p.visible then bodyVisible+=1 end end
  end
  local visible=bodyCount>0 and bodyVisible>0 or bodyCount==0 and anyVisible
  state.visible=visible
  state.status=not visible and 'INVISIBLE'or bodyCount>0 and bodyVisible<bodyCount and 'PARTLY VISIBLE'or 'VISIBLE'
  local e={t=r(math.max(0,os.clock()-t.start)),actorId=a.id,actor=a.label,role=a.role,
   op=op,partId=info.id,part=part.Name,path=shortPath(part),transparency=r(tr),localTransparency=r(ltm),
   effectiveTransparency=r(effective),visible=visible,anyVisible=anyVisible,visibilityState=state.status,color=Core.rgb(part.Color)}
  t.game.visibility[#t.game.visibility+1]=e
  addGameEvent(t,'GAME_ACTOR_APPEARANCE',e,e.t)
 end
 local function add(part)
  if not part:IsA('BasePart')or state.parts[part]then return end
  if state.count>=APPEARANCE_LIMITS.parts then t.game.truncatedAppearance=true;return end
  state.count+=1;state.parts[part]={id=state.count,body=part.Parent==a.model and part.Name~='HumanoidRootPart'};emit(part,'initial')
  for _,prop in ipairs({'Transparency','LocalTransparencyModifier','Color'})do
   appearanceWatch(t,part:GetPropertyChangedSignal(prop):Connect(function()emit(part,'changed')end))
  end
 end
 for _,part in ipairs(a.model:GetDescendants())do add(part)end
 appearanceWatch(t,a.model.DescendantAdded:Connect(add))
 appearanceWatch(t,a.model.DescendantRemoving:Connect(function(part)if state.parts[part]then emit(part,'remove');state.parts[part].visible=false end end))
end
function Core.selfVisibility(t)
 for _,entry in ipairs(t.inspectActors or {})do
  if entry.identity.role=='self'then local a=t.appearanceActors and t.appearanceActors[entry.identity.id];if a then return a.visible end end
 end
 return nil
end
function Core.selfAppearanceStatus(t)
 for _,entry in ipairs(t.inspectActors or {})do
  if entry.identity.role=='self'then local a=t.appearanceActors and t.appearanceActors[entry.identity.id];if a then return a.status end end
 end
 return 'visibility unknown'
end
local function indicatorGui(obj)
 if obj:IsA('BillboardGui')then return obj end
 return obj:FindFirstAncestorWhichIsA('BillboardGui')
end
local function indicatorText(text,name)
 local plain=text:gsub('<[^>]->',''):lower()
 if #plain>80 then return false end
 local word=plain:gsub('%s+',''):gsub('[!%?]','')
 return plain:match('^%s*[+-]?%d+[%d%.,]*%s*[km]?%s*$')~=nil
  or plain:match('^%s*[%d%.,]+%s*damage%s*$')~=nil
  or ({blocked=true,block=true,critical=true,crit=true,parry=true,parried=true,immune=true,miss=true,dodge=true,dodged=true,guardbreak=true})[word]==true
  or (name:lower():find('damage',1,true)~=nil and plain~='')
end
local function targetPosition(t,gui)
 local target=gui.Adornee or gui.Parent
 local part=target
 if part and part:IsA('Attachment')then return target,part.Parent:IsA('BasePart')and part.Parent or nil,part.WorldCFrame end
 if part and part:IsA('Model')then part=part.PrimaryPart or part:FindFirstChildWhichIsA('BasePart',true)end
 if part and part:IsA('BasePart')then return target,part,part.CFrame end
 return nil
end
local function indicatorPayload(t,label,gui,id)
 local target,part,frame=targetPosition(t,gui);if not frame or not target:IsDescendantOf(workspace)then return nil end
 if (frame.Position-t.rigObj.root.Position).Magnitude>CFG.GAME_RADIUS then return nil end
 local actorId
 for _,entry in ipairs(t.inspectActors or {})do
  if target==entry.identity.model or target:IsDescendantOf(entry.identity.model)then actorId=entry.identity.id;break end
 end
 local visible=gui.Enabled and label.Visible
 local ancestor=label.Parent
 while ancestor and ancestor~=gui do if ancestor:IsA('GuiObject')and not ancestor.Visible then visible=false end;ancestor=ancestor.Parent end
 return {id=id,text=label.Text,actorId=actorId,targetName=actorId and part and part.Name or nil,
  targetCFrame=Core.cft(t.origin:ToObjectSpace(frame)),targetLocalCFrame=part and target~=part and Core.cft(part.CFrame:ToObjectSpace(frame))or nil,
  size={gui.Size.X.Scale,gui.Size.X.Offset,gui.Size.Y.Scale,gui.Size.Y.Offset},
  offset=Core.vec3(gui.StudsOffset),worldOffset=Core.vec3(gui.StudsOffsetWorldSpace),enabled=visible,
  alwaysOnTop=gui.AlwaysOnTop,lightInfluence=gui.LightInfluence,maxDistance=math.min(gui.MaxDistance,100000),
  color=Core.rgb(label.TextColor3),strokeColor=Core.rgb(label.TextStrokeColor3),transparency=r(label.TextTransparency),
  strokeTransparency=r(label.TextStrokeTransparency),textSize=label.TextSize,scaled=label.TextScaled,richText=label.RichText,
  rotation=label.Rotation,font=label.Font.Name,textXAlignment=label.TextXAlignment.Name,textYAlignment=label.TextYAlignment.Name,
  textSize2d={label.Size.X.Scale,label.Size.X.Offset,label.Size.Y.Scale,label.Size.Y.Offset},
  textPosition={label.Position.X.Scale,label.Position.X.Offset,label.Position.Y.Scale,label.Position.Y.Offset},
  anchorPoint={label.AnchorPoint.X,label.AnchorPoint.Y}}
end
function Core.indicatorObserve(t,obj,action)
 if not t.game then return end
 t.game.indicators=t.game.indicators or {};t.indicatorTracked=t.indicatorTracked or {};t.indicatorCount=t.indicatorCount or 0
 if obj:IsA('BillboardGui')then for _,label in ipairs(obj:GetDescendants())do if label:IsA('TextLabel')then Core.indicatorObserve(t,label,action)end end;return end
 if not obj:IsA('TextLabel')then return end
 local gui=indicatorGui(obj);local state=t.indicatorTracked[obj]
 if not gui then return end
 local ancestor=gui
 while ancestor and ancestor~=workspace do local name=ancestor.Name:lower();if name:find('chat',1,true)or name:find('bubble',1,true)then return end;ancestor=ancestor.Parent end
 local function emit(op)
  if #t.game.indicators>=APPEARANCE_LIMITS.indicatorEvents then t.game.truncatedAppearance=true;return end
  local payload=indicatorPayload(t,obj,gui,state.id)
  local eligible=payload and indicatorText(obj.Text,gui.Name..obj.Name)
  if op=='remove'or not eligible then
   if not state.active then return end
   payload=state.last or {id=state.id};payload=table.clone(payload);payload.op='remove';state.active=false
  else payload.op=state.active and 'changed'or 'initial';state.active=true end
  local signature=HttpService:JSONEncode(payload)
  if signature==state.signature then return end;state.signature=signature
  payload.t=r(math.max(0,os.clock()-t.start));state.last=payload
  t.game.indicators[#t.game.indicators+1]=payload;addGameEvent(t,'GAME_HIT_INDICATOR',payload,payload.t)
 end
 if action=='remove'then if state then emit('remove')end;return end
 if state then return end
 if t.indicatorCount>=APPEARANCE_LIMITS.indicators then t.game.truncatedAppearance=true;return end
 -- Only nearby world-space BillboardGuis, never ScreenGui or arbitrary chat text.
 local _,_,initialFrame=targetPosition(t,gui)
 if initialFrame and (initialFrame.Position-t.rigObj.root.Position).Magnitude>CFG.GAME_RADIUS then return end
 if not initialFrame and not gui:IsDescendantOf(workspace)and not gui:IsDescendantOf(playerGui)then return end
 t.indicatorCount+=1;state={id='indicator-'..t.indicatorCount};t.indicatorTracked[obj]=state
 state.refresh=emit;emit('initial')
 appearanceWatch(t,obj.Changed:Connect(function()emit('changed')end))
 appearanceWatch(t,gui.Changed:Connect(function()emit('changed')end))
end
function Core.appearanceSample(t)
 for obj,state in pairs(t.indicatorTracked or {})do if obj.Parent then state.refresh('changed')end end
 -- Follow non-actor Highlight targets without a whole-world scan.
 for obj,state in pairs(t.gameHighlightTracked or {})do
  if obj.Parent then
   local relevant=highlightInRange(t,obj)
   if state.active and not relevant then Core.gameHighlightObserve(t,obj,'remove')
   elseif not state.active and relevant then Core.gameHighlightObserve(t,obj,'initial')
   elseif state.active and not highlightOwner(t,obj)then
    local payload=highlightData(t,obj,state.id);local sig=HttpService:JSONEncode(payload)
    if sig~=state.sampleSignature then state.sampleSignature=sig;recordHighlight(t,obj,state,'changed','target_transform')end
   end
  end
 end
end
function Core.appearanceFinish(t)
 for _,conn in ipairs(t.appearanceConns or {})do conn:Disconnect()end
 t.appearanceConns=nil;t.appearanceActors=nil;t.indicatorTracked=nil
end
function Core.previewAppearance(pb)
 if not pb.data.game then return end
 local actors={};for id,ghost in pairs(pb.actorGhosts or {})do if not ghost.nameTag or ghost.nameTag.Enabled then actors[id]=ghost end end
 for _,meta in ipairs(pb.data.inspector and pb.data.inspector.actors or {})do if meta.role=='self'and pb.ghost then actors[meta.id]=pb.ghost end end
 pb.appearanceState=pb.appearanceState or {}
 Core.Appearance.Apply(pb.appearanceState,pb.data,pb.elapsed,actors,pb.origin,pb.folder)
end
