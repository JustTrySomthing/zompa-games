local attack=require('wizard_cast')
local g={}
function g.newImage(path)
  local f=assert(io.open(path,'rb'))
  local header=f:read(24)
  f:close()
  local function size(i)
    local a,b,c,d=header:byte(i,i+3)
    return ((a*256+b)*256+c)*256+d
  end
  return {path=path,getDimensions=function()return size(17),size(21) end,setFilter=function()end}
end
function g.newQuad(x,y,w,h)return {x=x,y=y,width=w,height=h} end
function g.setColor()end
local frame,hip,tilt,scale
function g.draw(image,quad,x,y,angle,sx,sy,ox,oy)
 hip,tilt,scale=x,angle,sy
 frame=1+quad.x/420+3*quad.y/quad.height
end
local swing=require('ogre_swing')
for team=1,2 do
 attack.load(g,team)
 swing.load(g,team)
 for _,dir in ipairs({1,-1}) do
  local function gem(age) return attack.draw(g,team,age,200,230,145,125,dir,0,1) end
  local before=gem(-.8)
  local windup=hip
  assert(math.abs(scale-1.02*math.min(145/265,125/255))<1e-6)
  local x,y=gem(-.34)
  assert(dir*(hip-windup)>0 and dir*tilt>0 and math.abs(dir*tilt-math.rad(8))<1e-6,'Wizard must extend the staff at release')
  assert(frame==5 and dir*(x-before)>10)
  local afterX,afterY=gem(.45)
  assert(afterX==x and afterY==y and frame~=5)
 end
end
local center
function g.draw(_,__,x) center=x end
for _,dir in ipairs({1,-1}) do
 for _,kind in ipairs({'soldier','barbarian','wizard','fortress','wall'}) do
  local target=200+dir*260
  assert(swing.draw(g,1,0,200,230,145,125,dir,target,kind))
  local tip=center+dir*176*swing.scale*math.min(145/196,125/144)
  assert(dir*(center-200)>0 and dir*(target-tip)>0 and dir*(target-tip)<55)
 end
end
print('PASS: moving gem, fixed release origin and Ogre guard contact in both directions')
