local attack=require('soldier_attack')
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
  for roll=1,2 do
    local name=roll==1 and 'jab' or 'thrust'
    for _,direction in ipairs({-1,1}) do
      local frames={}
      function g.draw(image,quad,x,y,angle,sx,sy,ox,oy)
        assert(image.path==('fighters/soldier-%s-%d.png'):format(name,team))
        assert(sx==direction*sy and y==250 and oy==quad.height)
        frames[quad]=true
      end
      for tick=-100,120 do
        attack.draw(g,team,tick/100,roll,180,250,125,98,direction,180+180*direction)
      end
      local count=0;for _ in pairs(frames) do count=count+1 end;assert(count==16)
      assert(attack.draw(g,team,0,roll,180,250,125,98,direction,180+180*direction))
      assert(not attack.draw(g,team,2,roll,180,250,125,98,direction,180+180*direction))
    end
  end
end
assert(attack.launch(2)<attack.launch(1) and attack.launch(1)<0)
