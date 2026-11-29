local attack=require('assassin_attack')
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
  for _,dir in ipairs({-1,1}) do
    for distance=1,2 do
      local event={from={r=4,c=3},to={r=4,c=3+distance}}
      assert((not not attack.isThrow(event))==(distance==2))
      for _,age in ipairs({-.40,-.20,-.10,0,.20,.90}) do
        local frame,shot,shotScale
        function g.draw(image,quad,...)
          if image.path=='fighters/assassin-dagger.png' then
            shot=true
            local _,_,sx,sy=...
            assert(sx==dir*sy)
            shotScale=sy
          else
            assert(image.path==('fighters/assassin-attack-%d.png'):format(team))
            frame=1+quad.x/360+3*quad.y/258
          end
        end
        assert(attack.draw(g,team,age,160,240,140,113,dir,160+dir*195,0,nil,event))
        assert((not not shot)==(distance==2 and age>=attack.launch(event) and age<=0))
        if shot then assert(shotScale==math.min(140/285,113/250)) end
        if age==0 then assert(frame==(distance==1 and 3 or 6)) end
      end
    end
  end
end
print('PASS: Assassin range selects the stab or full-size throw for both teams and directions')
