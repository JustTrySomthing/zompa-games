local chop = { teams = {}, launch = -3/36 }
local width, height = 500, 250
local hips = {200,190,210,169,106,136}
local waist = {207,207,208,215,212,212}
-- Frame numbers in the approved 36 fps preview. Contact occurs at frame 37.
local poses = {{0,1},{11,2},{16,3},{34,4},{37,5},{40,6},{52,5},{58,4},{65,2},{70,1}}
local travel = {{0,0,0},{11,0,-4},{18,-9,-6},{32,-12,-7},{38,35,3},
  {43,53,7},{48,52,10},{52,52,9},{68,8,2},{81,0,0}}

function chop.load(g, team)
  if not g.newQuad then return end
  local ok,image=pcall(g.newImage,('fighters/barbarian-chop-%d.png'):format(team))
  if not ok or not image then return end
  local w,h=image:getDimensions()
  if w~=3*width or h~=2*height then return end
  image:setFilter('linear','linear')
  local frames={}
  for i=0,5 do
    frames[i+1]=g.newQuad((i%3)*width,math.floor(i/3)*height,width,height,w,h)
  end
  chop.teams[team]={image=image,frames=frames}
end

function chop.draw(g,team,age,x,base,w,h,direction,target,recoil,alpha)
  local art=chop.teams[team]
  if not art then return false end
  local tick=age and math.max(0,math.min(81,age*36+37)) or 0
  local frame=1
  for _,pose in ipairs(poses) do
    if tick<pose[1] then break end
    frame=pose[2]
  end
  local dx,dy=0,0
  for i=2,#travel do
    local a,b=travel[i-1],travel[i]
    if tick<=b[1] then
      local t=(tick-a[1])/(b[1]-a[1])
      dx=a[2]+(b[2]-a[2])*t;dy=a[3]+(b[3]-a[3])*t
      break
    end
  end
  local scale=math.min(w/245,h/250)
  -- Bring the blade to the near edge of the defender on different screen ratios.
  local reach=target and math.max(0,direction*(target-x)-w*.17-337*scale) or 0
  local advance=dx>0 and reach*dx/(35-47/6) or dx*scale
  local hurt=recoil or 0
  g.setColor(1,1-hurt*.20,1-hurt*.21,alpha or 1)
  g.draw(art.image,art.frames[frame],x+direction*(advance-w*.055*hurt),base+dy*scale,
    -direction*.07*hurt,direction*scale,scale,hips[frame],waist[frame]+38)
  return true
end
return chop
