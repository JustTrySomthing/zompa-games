local shot=require('battle_projectiles')
local archer={teams={}}
-- Skin the approved battle portrait around the bow tips, grip, drawing
-- hand, elbow and shoulder. UVs always address the original painted joints.
local joints={
  {0,0},{324,0},{0,324},{324,324},{20,95},{40,130},{85,74},
  {143,82},{155,120},{104,129},{111,160},{78,175},{32,193},{14,211},
  {103,210},{105,267},{54,310},{161,310},{169,199},{209,185},{254,170},
  {279,161},{284,199},{267,247},{216,308},{211,20},{222,48},{256,78},
  {273,111},{274,136},{283,215},{250,275},{193,149},{181,245},{82,22},
}
local triangles={
  2,26,1,18,4,3,14,3,1,14,6,13,15,14,13,
  4,23,2,23,22,2,5,14,1,5,6,14,15,16,14,
  29,28,2,28,29,33,27,8,26,27,26,2,28,27,2,
  27,9,8,27,28,33,9,27,33,5,7,6,14,17,3,
  16,17,14,17,18,3,17,16,18,18,25,4,25,32,4,
  32,24,4,23,21,22,21,20,33,22,30,2,30,29,2,
  21,30,22,29,30,33,30,21,33,7,10,6,9,10,8,
  10,7,8,35,5,1,35,7,5,26,35,1,8,35,26,
  7,35,8,25,34,32,34,24,32,24,34,20,34,25,18,
  16,34,18,34,16,15,31,23,4,24,31,4,31,21,23,
  31,24,20,21,31,20,11,10,9,19,34,15,34,19,20,
  11,19,15,20,19,33,19,9,33,19,11,9,12,15,13,
  12,11,15,6,12,13,10,12,6,11,12,10,
}
-- Seconds relative to release, draw amount, hand follow-through, bow vibration.
local keys={{-.95,0,0,0},{-.62,.48,0,0},{-.19,.98,0,0},{-.09,1,0,0},
  {0,1,0,0},{.05,1,1,1},{.17,1,.90,-.25},{.43,.82,.43,0},
  {.78,.45,.05,0},{1.03,.35,0,0},{1.29,0,0,0}}

function archer.load(g,team)
  if not g.newMesh then return end
  local ok,img=pcall(g.newImage,('fighters/archer-draw-%d.png'):format(team))
  if not ok then return end
  local vertices={}
  for i,p in ipairs(joints) do vertices[i]={p[1],p[2],p[1]/324,p[2]/324,1,1,1,1} end
  local mesh=g.newMesh(vertices,'triangles','dynamic')
  mesh:setVertexMap(triangles)
  mesh:setTexture(img)
  archer.teams[team]={mesh=mesh,vertices=vertices}
end

local function weights(t)
  for i=2,#keys do
    local a,b=keys[i-1],keys[i]
    if t<=b[1] then
      local u=math.max(0,(t-a[1])/(b[1]-a[1]))
      u=u*u*(3-2*u)
      return a[2]+(b[2]-a[2])*u,a[3]+(b[3]-a[3])*u,a[4]+(b[4]-a[4])*u
    end
  end
  return 0,0,0
end

function archer.draw(g,team,age,x,base,w,h,dir,recoil,alpha)
  local art=archer.teams[team]
  if not art then return end
  local t=age and age+.34 or -1
  local draw,follow,bounce=weights(t)
  local open=1-draw
  local v=art.vertices
  for i,p in ipairs(joints) do v[i][1],v[i][2]=p[1],p[2] end
  local function move(ids,dx,dy)
    for _,i in ipairs(ids) do v[i][1],v[i][2]=v[i][1]+dx,v[i][2]+dy end
  end
  move({11},45*open-10*draw-16*follow,13*open-4*follow)
  move({12,13,14},17*open-8*draw-10*follow,18*open-5*follow)
  move({7,8,9,10},4*open-2*follow,2*open)
  move({19,20},-15*open,12*open)
  move({21,22,23,29,30,31},-18*open+3*bounce,23*open+3*bounce)
  move({24,28,32},-10*open+8*bounce,20*open+2*bounce)
  move({25,26,27},3*open+14*bounce,20*open)
  move({5,6,10,15,34},-3*draw-1.5*follow,-3*draw+3*follow)
  move({7,8,9},-2*draw,1.5*draw+2*follow)
  art.mesh:setVertices(v)
  local scale=math.min(w,h)/324
  local hurt=recoil or 0
  x=x-dir*w*.055*hurt
  local function world(px,py) return x+dir*(px-162)*scale,base+(py-324)*scale end
  g.setColor(1,1-.20*hurt,1-.21*hurt,alpha or 1)
  g.draw(art.mesh,x,base,0,dir*scale,scale,162,324)
  local nx,ny=v[11][1]+17,v[11][2]-5
  local sx,sy=nx,ny
  if t>=0 then
    local rest=(v[25][1]+v[26][1])*.5
    local ring=math.exp(-t*23)*math.cos(t*62)
    sx=rest+(nx-rest)*ring
    sy=v[22][2]-9+(ny-v[22][2]+9)*ring
  end
  local ax,ay=world(v[26][1],v[26][2])
  local bx,by=world(v[25][1],v[25][2])
  local midX,midY=world(sx,sy)
  g.setColor(.63,.52,.36,alpha or 1)
  g.setLineWidth(math.max(.75,1.4*scale))
  g.line(ax,ay,midX,midY,bx,by)
  local dx,dy=v[22][1]-nx,v[22][2]-9-ny
  if t>=0 then nx,ny,dx,dy=118,155,161,-3 end
  local length=192
  local norm=math.sqrt(dx*dx+dy*dy)
  local tipX,tipY=world(nx+dx/norm*length,ny+dy/norm*length)
  if t<0 then shot.arrow(g,tipX,tipY,dir*dx,dy,length*scale,alpha or 1) end
  return tipX,tipY,length*scale
end
return archer
