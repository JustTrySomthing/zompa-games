local cast={teams={}}
-- Each pivot is at the waist. Gem offsets use the same coordinates as the sprite.
local gemX={80,60,55,108,204,118}
local gemY={-199,-209,-225,-210,-217,-200}
-- Seconds from the start of the ember cast, aligned to the shared projectile beat.
local poses={{0,1},{.40,2},{.71,3},{1.21,4},{1.32,5},{1.74,6},{2.17,1}}
local motion={{0,0,0},{.25,0,0},{.64,-3,-6},{.94,-9,-10},{1.14,-11,-12},
  {1.23,-6,-6},{1.36,15,8},{1.53,17,10},{1.72,12,7},{2.12,4,2},{2.6,0,0}}
local releaseTick=1.36

function cast.load(g,team)
  if not g.newQuad then return end
  local ok,image=pcall(g.newImage,('fighters/wizard-cast-%d.png'):format(team))
  if not ok or not image then return end
  local w,h=image:getDimensions()
  if w~=1260 or h~=1080 then return end
  image:setFilter('linear','linear')
  local frames={}
  for i=0,5 do frames[i+1]=g.newQuad(i%3*420,math.floor(i/3)*540,420,540,w,h) end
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

function cast.draw(g,team,age,x,base,w,h,dir,recoil,alpha,art)
  art=art or cast.teams[team]
  if not art then return end
  local tick=age and math.max(0,releaseTick+(age+.34)) or 0
  local scale=1.02*math.min(w/265,h/255)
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
