local cast=require('wizard_cast')
local fx=require('battle_projectiles')
local scene={duration=8,transition=7.67,fog={}}
local barbarianPoses={{.62,1},{.78,2},{1.12,3},{1.21,4},{1.33,5},{1.56,6},{1.78,5},{1.93,4},{2.08,2}}
local barbarianHips={200,190,210,169,106,136}
local barbarianWaist={245,245,246,253,250,250}
local wizardX={{0,75},{.68,92},{1.19,92},{1.32,78},{1.65,91},{2.3,85},{2.48,103},{2.8,106},{3.4,94}}
local barbarianX={{0,501},{.68,485},{1.08,493},{1.25,467},{1.47,463},{2.14,493},{2.86,493},{2.98,520},{3.38,504}}
local tempo,battleStart=1.2,4.25
local cues={{1.325,'swing'},{1.525,'blocked'},{3.025,'cast'},{3.58,'wizard'}}
local function ease(t)
  t=math.max(0,math.min(1,t))
  return t*t*(3-2*t)
end
local function position(keys,t)
  for i=2,#keys do
    local a,b=keys[i-1],keys[i]
    if t<b[1] then return a[2]+(b[2]-a[2])*ease((t-a[1])/(b[1]-a[1])) end
  end
  return keys[#keys][2]
end
local function pose(keys,t)
  for i=1,#keys do if t<keys[i][1] then return keys[i][2] end end
  return 1
end
function scene.sounds(before,after,crossed)
  for i=1,#cues do crossed(before,after,(battleStart+cues[i][1])/tempo,'intro-'..cues[i][2]) end
end
function scene.load(g)
  local ok,image
  for _,name in ipairs({'red','blue','stars','valley'}) do
    local ext=name=='valley' and '.jpg' or '.png'
    ok,image=pcall(g.newImage,'art/intro-'..name..ext)
    if ok then scene[name]=image end
  end
  ok,image=pcall(g.newImage,'art/intro-shade.png')
  if ok then scene.shade=image end
  for i=1,2 do
    ok,image=pcall(g.newImage,('art/intro-fog-%d.png'):format(i))
    if ok then scene.fog[i]=image end
  end
end
local function layer(g,image,x,y,s,alpha)
    if image then
      local iw,ih=image:getDimensions()
      g.setColor(1,1,1,alpha)
      g.draw(image,x,y,0,s,s,iw*.5,ih*.5)
    end
  end
local function curtain(g,image,w,h,a,drift)
  if not image then return end
  local iw,ih=image:getDimensions()
  g.setColor(1,1,1,a)
  g.draw(image,w*(-.035+.024*drift),h*(.683+.004*drift),0,w*1.07/iw,h*.325/ih)
end
function scene.draw(g,t,w,h,a,valley,keep,logo,wizard,barbarian,fonts,title,palette,shot)
  local timeline=t*tempo
  local fight=math.max(0,timeline-battleStart)
  local arrived=ease((timeline-3.1)/1.15)
  valley=scene.valley or valley
  local unit=math.min(w/600,h/1000)
  g.setColor(.055,.047,.071,a);g.rectangle('fill',0,0,w,h)
  if valley then
    local iw,ih=valley:getDimensions()
    layer(g,valley,w*.50,h*.501,math.max(w/iw,h/ih)*(1.012+.025*ease(timeline/battleStart)+.045*math.min(1,fight/4.8)),a)
  end
  local clock=fight*.80
  local wx=w*.5+(position(wizardX,clock)-300)*unit-(1-arrived)*w*.52
  local bx=w*.5+(position(barbarianX,clock)-300)*unit+(1-arrived)*w*.58
  local base=h*.729
  local phase=1.66+(fight-3.075)*.68
  local light=fx.castLight(phase)
  g.setColor(0,0,0,.38*light)
  g.rectangle('fill',0,0,w,h)
  local gx,gy
  -- The fog is translucent. End the fighter layer at the waist before compositing it.
  local clipFighters=arrived>0 and (wizard or barbarian) and g.intersectScissor
  if clipFighters then
    g.push('all')
    local x,y=g.transformPoint(0,0)
    local right,bottom=g.transformPoint(w,base)
    g.intersectScissor(x,y,right-x,math.floor(bottom)-y)
  end
  if wizard and arrived>0 then
    gx,gy=cast.draw(g,1,phase-2,wx,base,265*.94*unit,255*.94*unit,1,0,a,wizard)
    if phase>1.66 then gx=gx-wx+w*.5+(position(wizardX,2.46)-300)*unit end
  end
  g.setColor(1,1,1,a)
  if barbarian and arrived>0 then
    local i=pose(barbarianPoses,clock)
    g.draw(barbarian.image,barbarian.frames[i],bx,base,0,-unit,unit,barbarianHips[i],barbarianWaist[i])
  end
  if clipFighters then g.pop() end
  if gx and phase>.48 and phase<2.75 then
    shot('wizard',gx,w*.5+182*unit,gy,math.max(4,12*unit),phase,base-143*unit,nil,true)
  end
  if scene.shade then
    g.setColor(1,1,1,a);g.draw(scene.shade,0,h*.665,0,w,h*.335/128)
  end
  -- The two banks drift in opposite directions across the fighters' waistline.
  for i=1,2 do
    local fog=scene.fog[i]
    if fog then
      local iw,ih=fog:getDimensions()
      local drift=i==1 and -9*(timeline-battleStart) or 11*(timeline-battleStart)
      g.setColor(1,1,1,a)
      g.draw(fog,w*(-60+drift)/600,h*.627,0,w*1.2/iw,h*.230/ih)
    end
  end
  local drift=math.sin(timeline*.44)
  curtain(g,scene.red,w,h,a,drift)
  curtain(g,scene.blue,w,h,a,-drift)
  if scene.stars then
    local iw,ih=scene.stars:getDimensions()
    g.setColor(1,1,1,a*(.83+.12*math.sin(timeline*.83)))
    g.draw(scene.stars,0,h*770/1124,0,w/iw,h*(354/1124)/ih)
  end
  if logo then
    local iw,ih=logo:getDimensions()
    layer(g,logo,w*.5,h*.16,math.min(w*.92/iw,h*.23/ih)*(.96+.04*ease(timeline/1.05)),a)
  end
  local scale=.90
  local large,medium=fonts.large,fonts.medium
  local topH=(large.getHeight and large:getHeight() or large.size)*scale
  local bottomH=(medium.getHeight and medium:getHeight() or medium.size)*scale
  local gap=3*unit
  local topY=h*.90-(topH+gap+bottomH)*.5
  local width=(w*.94-8)*scale+8
  title('LEAD YOUR ARMY',w*.5,topY,width,palette.gold,scale,large,a*ease((timeline-.78)/.85),true)
  title('Destroy the Enemy Fortress',w*.5,topY+topH+gap,width,palette.text,scale,medium,a*ease((timeline-1.87)/.88))
end
return scene
