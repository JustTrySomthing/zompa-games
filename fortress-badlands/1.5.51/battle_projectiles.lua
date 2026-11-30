local projectiles = {releasedArchers={}}

function projectiles.load(g)
  if not love.image or not love.image.newImageData then return end
  for team=1,2 do
    local file=('fighters/archer-%d.png'):format(team)
    local ok,source=pcall(love.image.newImageData,file)
    if ok then
      local release=source:clone()
      -- Reuse the painted archer and clear just the nocked arrow after release.
      -- Match the art at either end of the shaft, preserving the hands and bow.
      for x=133,319 do
        local y0=team==1 and 151.5 or 151
        local shaft=y0-(x-140)*.050
        for y=135,163 do
          local erase=(x<164 and math.abs(y-shaft)<6.9)
            or (x>=164 and x<270 and math.abs(y-shaft)<2.9)
            or (x>=291 and y<=152 and y>=137 and x>=291+math.max(0,y-149))
          if erase then
            if x>=172 then release:setPixel(x,y,0,0,0,0)
            else
              local sample=y+(y<=shaft and -8 or 9)
              release:setPixel(x,y,source:getPixel(x,sample))
            end
          end
        end
      end
      local loaded,image=pcall(g.newImage,release)
      if loaded then projectiles.releasedArchers[team]=image end
    end
  end
end

function projectiles.charge(g,x,y,size,amount)
  if amount<=0 then return end
  for step=8,1,-1 do
    local f=step/8
    g.setColor(1,.54,.23,amount*(1-f*.55)*.15)
    g.circle('fill',x,y,size*(.18+.70*f))
  end
  g.setColor(1,.90,.65,amount*.83)
  g.circle('fill',x,y,size*(.12+.13*amount))
end

local function ease(value)
  local t=math.max(0,math.min(1,value))
  return t*t*(3-2*t)
end

function projectiles.castLight(phase)
  return ease((phase-.48)/.90)*(1-ease((phase-1.60)/.11))
end

function projectiles.embers(g,x,y,size,phase,dir)
  local charge=projectiles.castLight(phase)
  if charge<=0 then return end
  for i=1,32 do
    local f=(i*.618+phase*(.52+i%7*.06))%1
    local theta=i*2.40+4*f+1.3*phase
    local r=(1-f)^1.25*(2.3+i%7*.35)*size
    local px=x+dir*math.cos(theta)*r
    local py=y+math.sin(theta)*r*.77+(1-f)*size*.8
    g.setColor(1,.57,.19,charge*math.sin(math.pi*f))
    g.circle('fill',px,py,math.max(.6,size*(.035+i%3*.013)))
  end
  -- A single luminous bead leads a fading arc so its orbit reads on a phone.
  local radius=size*(.95+.83*charge)
  local theta=(phase-.48)*8.5
  for i=19,0,-1 do
    local a=theta-i*.18
    local q=1-i/20
    local px=x+dir*radius*math.cos(a)
    local py=y+radius*.65*math.sin(a)
    local r=size*(.055+.19*q*q)
    g.setColor(1,.31,.045,charge*q*.28)
    g.circle('fill',px,py,r*2.5)
    g.setColor(1,.55+.29*q,.15+.34*q,charge*q)
    g.circle('fill',px,py,math.max(.65,r))
  end
  local px=x+dir*radius*math.cos(theta)
  local py=y+radius*.65*math.sin(theta)
  g.setColor(1,.98,.76,charge)
  g.circle('fill',px,py,size*.17)
  projectiles.charge(g,x,y,size,charge)
end

function projectiles.emberImpact(g,x,y,size,age,dir)
  if age<0 or age>=.65 then return end
  local fade=1-age/.65
  if age<.26 then
    local q=1-age/.26
    local radius=size*(.32+4.7*(1-q))
    g.setLineWidth(math.max(1,size*.10*q))
    g.setColor(1,.71,.32,q*.9)
    for i=1,26 do
      local a=i*math.pi/13
      local b=(i-1)*math.pi/13
      g.line(x+radius*.60*math.cos(b),y+radius*math.sin(b),
        x+radius*.60*math.cos(a),y+radius*math.sin(a))
    end
    g.setColor(1,.52,.14,q*.55)
    g.circle('fill',x,y,size*(.2+1.5*q))
  end
  for i=1,32 do
    local theta=i*2.40
    local speed=size*(2+i%7*1.12)
    local vx,vy=dir*math.cos(theta)*speed,math.sin(theta)*speed
    local px,py=x+vx*age,y+vy*age+size*4*age*age
    g.setColor(1,.49+i%4*.1,.17,fade)
    g.setLineWidth(math.max(.7,size*.045))
    g.line(px-vx*.035,py-(vy+size*8*age)*.035,px,py)
  end
end

function projectiles.emberShot(g,flight,progress,size,phase)
  -- Sample the flight path so the tail grows out of the staff on either side.
  for i=24,0,-1 do
    local u=math.max(0,progress-i*.015)
    local x,y=flight(u)
    local q=1-i/26
    local r=size*(.16+1.15*q)
    y=y+math.sin(i*.7+phase*40)*size*.22*(1-q)
    g.setColor(1,.22,.025,.10+.12*q)
    g.circle('fill',x,y,r*1.55)
    g.setColor(.94,.24+.17*q,.035,.32+.53*q)
    g.circle('fill',x,y,r)
    g.setColor(1,.53+.19*q,.12,.35+.58*q)
    g.circle('fill',x,y,r*.66)
  end
  local x,y=flight(progress)
  g.setColor(1,.96,.73,1)
  g.circle('fill',x,y,size*.54)
end

-- The shaft, pale fletching and faceted, swept head follow the nocked arrow.
function projectiles.arrow(g,x,y,dx,dy,length,alpha)
  local d=math.sqrt(dx*dx+dy*dy)
  local ux,uy=dx/math.max(1,d),dy/math.max(1,d)
  local nx,ny=-uy,ux
  local function at(along,across)
    return x+(ux*along+nx*across)*length,y+(uy*along+ny*across)*length
  end
  local function poly(...)
    local vertices={}
    local p={...}
    for i=1,#p,2 do vertices[i],vertices[i+1]=at(p[i],p[i+1]) end
    g.polygon('fill',vertices)
  end
  local tx,ty=at(-1,.0)
  local hx,hy=at(-.085,0)
  g.setColor(.36,.192,.091,alpha);g.setLineWidth(math.max(1.4,length*.022))
  g.line(tx,ty,hx,hy)
  tx,ty=at(-.99,-.006)
  hx,hy=at(-.085,-.006)
  g.setColor(.80,.54,.29,alpha);g.setLineWidth(math.max(.6,length*.008))
  g.line(tx,ty,hx,hy)
  g.setColor(.68,.64,.55,alpha)
  poly(-.98,-.007,-.99,-.035,-.87,-.030,-.81,-.006,-.88,.006)
  g.setColor(.46,.42,.35,alpha)
  poly(-.99,.008,-.98,.031,-.88,.029,-.81,.006)
  g.setColor(.46,.45,.43,alpha)
  poly(0,0,-.135,-.037,-.113,0,-.135,.039)
  g.setColor(.86,.84,.77,alpha)
  poly(0,0,-.135,-.037,-.108,-.006)
  g.setColor(.62,.60,.56,alpha)
  poly(0,0,-.108,-.006,-.135,.039)
end

return projectiles
