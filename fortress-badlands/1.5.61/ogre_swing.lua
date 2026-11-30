local swing = { teams = {}, scale = 1.08 }
local columns, rows = 6, 4
local cellWidth, cellHeight = 312, 196

-- The battle images carry a vertical opacity ramp from the portrait export.
-- Undo it only on the battle draw. Sample just above the nearly transparent
-- last rows, where the export has already lost the tunic's colour precision.
local edgeSource=[[
extern vec2 sheet;
vec4 effect(vec4 tint,Image image,vec2 uv,vec2 pixel) {
  float localY=fract(uv.y*sheet.y);
  float sampleY=min(localY,0.976);
  uv.y+=(sampleY-localY)/sheet.y;
  vec4 texel=Texel(image,uv);
  float fade=clamp((1.0-sampleY)*sheet.x,0.06,1.0);
  texel.a=min(1.0,texel.a/fade);
  return texel*tint;
}
]]
function swing.beginEdge(g,animated)
  if not g.newShader then return end
  if swing.edge==nil then
    local ok,shader=pcall(g.newShader,edgeSource)
    swing.edge=ok and shader or false
  end
  if swing.edge then
    local previous=g.getShader()
    swing.edge:send('sheet',animated and {6.35,4} or {5.46,1})
    g.setShader(swing.edge)
    return previous,true
  end
end

function swing.load(g, team)
  if not g.newQuad then return end
  local ok, atlas = pcall(g.newImage, ('fighters/ogre-swing-%d.png'):format(team))
  if not ok or not atlas then return end
  local width, height = atlas:getDimensions()
  if width ~= columns * cellWidth or height ~= rows * cellHeight then return end
  atlas:setFilter('linear', 'linear')
  local frames = {}
  for row = 0, rows - 1 do
    for column = 0, columns - 1 do
      frames[#frames + 1] = g.newQuad(column * cellWidth, row * cellHeight,
        cellWidth, cellHeight, width, height)
    end
  end
  swing.teams[team] = { atlas = atlas, frames = frames }
end

-- Leading guard positions at club height, as fractions of the defender drawing width.
local guard={soldier=.30,archer=.31,wizard=.23,assassin=.28,barbarian=.25,ogre=.29,fortress=.35,wall=.17}
local function ease(t)
  t=math.max(0,math.min(1,t))
  return t*t*(3-2*t)
end

function swing.draw(g, team, age, x, floor, width, height, direction,targetX,targetKind)
  local poses = swing.teams[team]
  if not poses or not age then return false end
  -- The preview runs at 30 fps. Every second frame is sampled, with impact at pose 14.
  local frame = math.floor(age * 15 + 13.5) + 1
  if frame < 1 or frame > #poses.frames then return false end
  local scale = swing.scale * math.min(width / 196, height / 144)
  if targetX then
    local gap=direction*(targetX-x)-width*(guard[targetKind] or .25)
    local reach=math.max(0,gap-(275-99)*scale)
    local phase=ease((age+.36)/.36)*(1-ease((age-.10)/.52))
    x=x+direction*reach*phase
  end
  g.setColor(1, 1, 1, 1)
  local previous,active=swing.beginEdge(g,true)
  g.draw(poses.atlas, poses.frames[frame], x, floor, 0, scale * direction, scale, 99, cellHeight)
  if active then g.setShader(previous) end
  return true
end

return swing
