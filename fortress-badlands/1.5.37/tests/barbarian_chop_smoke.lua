local attack=require('barbarian_attack')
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
for team=1,2 do
  attack.load(g,team)
  for _,direction in ipairs({-1,1}) do
    local frame
    function g.draw(image,quad,x,y,angle,sx,sy)
      assert(image.path==('fighters/barbarian-chop-%d.png'):format(team))
      assert(sx==sy*direction)
      frame=1+quad.x/500+3*quad.y/250
    end
    for _,sample in ipairs({{0,1},{13,2},{23,3},{35,4},{37,5},{42,6},{75,1}}) do
      assert(attack.draw(g,team,(sample[1]-37)/36,120,250,125,98,direction,120+165*direction,0))
      assert(frame==sample[2],'wrong chop pose at preview frame '..sample[1])
    end
    assert(attack.draw(g,team,nil,120,250,125,98,direction,nil,.4,.5) and frame==1)
  end
end
print('PASS: both Barbarian colors mirror correctly, strike at contact and recover to guard')
