local cast={teams={}}
-- Each pivot is at the waist. Gem offsets use the same coordinates as the sprite.
local gemX={80,60,55,108,204,118}
local gemY={-199,-209,-225,-210,-217,-200}
local poses={{0,1},{13,2},{22,3},{34,4},{39,5},{53,6},{67,1}}
local motion={{0,0,0},{9,0,0},{18,-2,-1},{25,-7,-2.5},{32,-10,-4},
  {37,0,-.3},{41,11,3},{48,15,4},{60,7,2},{73,0,0}}
local releaseTick=40

function cast.load(g,team)
  if not g.newQuad then return end
  local ok,image=pcall(g.newImage,('fighters/wizard-cast-%d.png'):format(team))
  if not ok or not image then return end
  local w,h=image:getDimensions()
  if w~=1260 or h~=600 then return end
  image:setFilter('linear','linear')
  local frames={}
  for i=0,5 do frames[i+1]=g.newQuad(i%3*420,math.floor(i/3)*300,420,300,w,h) end
  cast.teams[team]={image=image,frames=frames}
end

local function pose(tick)
  local frame=1
  for _,key in ipairs(poses) do
    if tick<key[1] then break end
    frame=key[2]
  end
  for i=2,#motion do
    local a,b=motion[i-1],motion[i]
    if tick<=b[1] then
      local t=(tick-a[1])/(b[1]-a[1])
      return frame,a[2]+(b[2]-a[2])*t,math.rad(a[3]+(b[3]-a[3])*t)
    end
  end
  return frame,0,0
end

function cast.draw(g,team,age,x,base,w,h,dir,recoil,alpha)
  local art=cast.teams[team]
  if not art then return end
  local tick=age and math.max(0,releaseTick+(age+.34)*32) or 0
  local scale=math.min(w/265,h/255)
  local frame,dx,angle=pose(tick)
  local hurt=recoil or 0
  g.setColor(1,1-hurt*.20,1-hurt*.21,alpha or 1)
  g.draw(art.image,art.frames[frame],x+dir*(dx*scale-w*.055*hurt),base,
    dir*(angle-.07*hurt),dir*scale,scale,105,284)
  -- Charge follows the moving gem. The released projectile keeps its original launch point.
  if tick>releaseTick then frame,dx,angle=pose(releaseTick) end
  local c,s=math.cos(angle),math.sin(angle)
  return x+dir*scale*(dx+c*gemX[frame]-s*gemY[frame]),base+scale*(s*gemX[frame]+c*gemY[frame])
end
return cast
