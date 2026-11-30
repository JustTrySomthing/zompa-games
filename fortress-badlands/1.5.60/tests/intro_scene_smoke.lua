local scene=require('intro_scene')
local image={getDimensions=function()return 600,1000 end}
local fighter={image={},frames={1,2,3,4,5,6}}
local loads,draws,shots,cues=0,0,0,{}
local function ignore()end
local g={setColor=ignore,rectangle=ignore,line=ignore,setLineWidth=ignore}
g.newImage=function()loads=loads+1;return image end
local pushed,clip,viewH
g.transformPoint=function(x,y)return x+15,y end
g.push=function(mode)assert(mode=='all' and not pushed);pushed=true end
g.intersectScissor=function(x,y,w,h)
  assert(pushed and x==15 and y==0 and h==math.floor(viewH*.729));clip=true
end
g.pop=function()assert(pushed and clip);pushed,clip=nil,nil end
g.draw=function(sprite,frame,...)
  assert((sprite==fighter.image)==(clip==true))
  if clip then assert(frame>=1 and frame<=6 and frame==math.floor(frame)) end
  draws=draws+1
end
scene.load(g)
local lastTitle,topY
local fonts={large={size=27},medium={size=21}}
for _,viewport in ipairs({{360,640,30},{412,790,60},{240,360,24}}) do
  local w,h,hz=viewport[1],viewport[2],viewport[3]
  viewH=h
  local sawCharge,sawFlight,sawImpact=false,false,false
  cues={};shots=0
  for tick=1,math.ceil(scene.duration*hz) do
    local t=tick/hz
    scene.sounds(t-1/hz,t,function(before,after,beat,name)
      if before<beat and beat<=after then cues[#cues+1]=name end
    end)
    draws=0
    local function title(label,cx,y,_,__,scale,font)
      assert(cx==w*.5 and scale==.90)
      if label=='LEAD YOUR ARMY' then topY=y
      else
        local bottom=y+font.size*scale
        assert(math.abs((topY+bottom)*.5-h*.90)<.001)
        assert(y>topY+fonts.large.size*scale)
      end
      lastTitle=label
    end
    scene.draw(g,t,w,h,1,image,image,image,fighter,fighter,fonts,title,{},
      function(kind,gx,tx,gy,size,phase,ty,_,emberCast)
        assert(kind=='wizard' and emberCast and gx<tx and gy<ty and size>0)
        if phase<1.66 then sawCharge=true
        elseif phase<2 then sawFlight=true
        else sawImpact=true end
        shots=shots+1
      end)
    assert(not pushed and not clip)
    assert(draws==(t*1.2>3.1 and 10 or 8) and loads==7,'scene must reuse its textures across frames')
    assert(lastTitle=='Destroy the Enemy Fortress')
  end
  assert(sawCharge and sawFlight and sawImpact,'intro must render all three spell phases')
  assert(table.concat(cues,',')=='intro-swing,intro-blocked,intro-cast,intro-wizard' and shots>0)
end
print('PASS: intro reuses textures, synchronizes combat cues and shows the objective at three playback rates')
