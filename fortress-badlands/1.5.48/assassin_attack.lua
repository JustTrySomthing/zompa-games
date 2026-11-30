local rules = require('rules')
local attack = {teams={}}
local stab = {contact=33, launch=29,
  poses={{0,1},{12,2},{29,3},{44,2},{53,1}},
  travel={{0,0},{12,0},{25,-14},{28,-8},{32,67},{36,76},{41,71},{48,5},{59,0}}}
local throw = {contact=43, launch=32,
  poses={{0,1},{11,4},{27,5},{32,6},{62,1}},
  travel={{0,0},{11,0},{22,-10},{30,-7},{35,16},{50,15},{66,0}}}

function attack.isThrow(event)
  return event and event.from and event.to and rules.distance(event.from,event.to)>=2
end

function attack.launch(event)
  local motion=attack.isThrow(event) and throw or stab
  return (motion.launch-motion.contact)/36
end

function attack.load(g,team)
  if not g.newQuad then return end
  local ok,image=pcall(g.newImage,('fighters/assassin-attack-%d.png'):format(team))
  if not ok or not image then return end
  local w,h=image:getDimensions()
  if w~=1080 or h~=516 then return end
  if not attack.dagger then
    local loaded,dagger=pcall(g.newImage,'fighters/assassin-dagger.png')
    if not loaded or not dagger then return end
    attack.dagger=dagger
    dagger:setFilter('linear','linear')
  end
  image:setFilter('linear','linear')
  local frames={}
  for i=0,5 do frames[i+1]=g.newQuad(i%3*360,math.floor(i/3)*258,360,258,w,h) end
  attack.teams[team]={image=image,frames=frames}
end

local function offset(keys,tick)
  for i=2,#keys do
    local a,b=keys[i-1],keys[i]
    if tick<=b[1] then return a[2]+(b[2]-a[2])*(tick-a[1])/(b[1]-a[1]) end
  end
  return 0
end

function attack.draw(g,team,age,x,base,w,h,direction,target,recoil,alpha,event)
  local art=attack.teams[team]
  if not art then return false end
  local motion=attack.isThrow(event) and throw or stab
  local tick=age and math.max(0,age*36+motion.contact) or 0
  local frame=1
  for _,pose in ipairs(motion.poses) do
    if tick<pose[1] then break end
    frame=pose[2]
  end
  local scale=math.min(w/285,h/250)
  local advance=offset(motion.travel,tick)
  if target and motion==stab and advance>0 then
    local gap=direction*(target-x)-w*.10
    advance=advance*math.max(0,gap/scale-246)/offset(stab.travel,stab.contact)
  end
  local hurt=recoil or 0
  local hip=x+direction*(advance*scale-w*.055*hurt)
  g.setColor(1,1-hurt*.20,1-hurt*.21,alpha or 1)
  g.draw(art.image,art.frames[frame],hip,base,-direction*hurt*.07,direction*scale,scale,96,250)
  if target and motion==throw and tick>=throw.launch and tick<=throw.contact then
    local progress=(tick-throw.launch)/(throw.contact-throw.launch)
    local releaseX=x+direction*(offset(throw.travel,throw.launch)+248)*scale
    local contactX=target-direction*48*scale
    local shotX=releaseX+(contactX-releaseX)*progress
    local shotY=base-scale*(130+10*progress+7*math.sin(math.pi*progress))
    g.draw(attack.dagger,shotX,shotY,direction*2*math.pi*progress,direction*scale,scale,12+43*progress,17)
  end
  return true
end
return attack
