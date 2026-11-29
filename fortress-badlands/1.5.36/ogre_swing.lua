local swing = { teams = {} }
local columns, rows = 6, 4
local cellWidth, cellHeight = 312, 196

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
  local scale = math.min(width / 196, height / 144)
  if targetX then
    local gap=direction*(targetX-x)-width*(guard[targetKind] or .25)
    local reach=math.max(0,gap-(275-99)*scale)
    local phase=ease((age+.36)/.36)*(1-ease((age-.10)/.52))
    x=x+direction*reach*phase
  end
  g.setColor(1, 1, 1, 1)
  g.draw(poses.atlas, poses.frames[frame], x, floor, 0, scale * direction, scale, 99, cellHeight)
  return true
end

return swing
