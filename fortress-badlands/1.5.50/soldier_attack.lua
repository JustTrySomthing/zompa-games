local attack = { teams = {{}, {}} }
local width, height, pivot = 408, 162, 207
-- Pose times in seconds relative to the point of contact.
local motions = {
  jab = {tip=377, launch=-.20,
    times={-.59,-.49,-.38,-.26,-.20,-.16,-.12,-.08,-.04,0,.12,.26,.40,.56,.70,1.08}},
  thrust = {tip=396, launch=-.29,
    times={-.82,-.70,-.52,-.36,-.29,-.23,-.17,-.11,-.05,0,.24,.40,.55,.74,.92,1.03}}
}

local function style(roll)
  if (roll or 1)%2==0 then return 'thrust' end
  return 'jab'
end

function attack.launch(roll)
  return motions[style(roll)].launch
end

function attack.load(g, team)
  if not g.newQuad then return end
  for name in pairs(motions) do
    local ok, atlas = pcall(g.newImage, ('fighters/soldier-%s-%d.png'):format(name, team))
    if ok and atlas then
      local w,h = atlas:getDimensions()
      if w==4*width and h==4*height then
        atlas:setFilter('linear','linear')
        local frames = {}
        for i=0,15 do
          frames[i+1]=g.newQuad(i%4*width,math.floor(i/4)*height,width,height,w,h)
        end
        attack.teams[team][name]={atlas=atlas,frames=frames}
      end
    end
  end
end

local reach = {0,0,0,0,0,.12,.35,.65,.90,1,1,.88,.57,.21,0,0}

function attack.draw(g,team,age,roll,x,base,w,h,direction,targetX)
  if not age then return false end
  local name=style(roll)
  local art=attack.teams[team][name]
  local motion=motions[name]
  local times=motion.times
  if not art or age<times[1] or age>times[#times] then return false end
  local frame=1
  while frame<#times and age>=(times[frame]+times[frame+1])*.5 do frame=frame+1 end
  local scale=math.min(w/170,h/152)
  local contact=direction*(targetX-x)-w*.16
  local advance=math.max(0,contact-(motion.tip-pivot)*scale)*reach[frame]
  g.setColor(1,1,1,1)
  g.draw(art.atlas,art.frames[frame],x+direction*advance,base,0,
    direction*scale,scale,pivot,height)
  return true
end

return attack
