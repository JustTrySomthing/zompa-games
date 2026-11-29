local swing = { teams = {} }
local columns, rows = 6, 4
local cellWidth, cellHeight = 312, 172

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

function swing.draw(g, team, age, x, floor, width, height, direction)
  local poses = swing.teams[team]
  if not poses or not age then return false end
  -- The preview runs at 30 fps. Every second frame is sampled, with impact at pose 14.
  local frame = math.floor(age * 15 + 13.5) + 1
  if frame < 1 or frame > #poses.frames then return false end
  local scale = math.min(width / 196, height / 144)
  g.setColor(1, 1, 1, 1)
  g.draw(poses.atlas, poses.frames[frame], x, floor, 0, scale * direction, scale, 99, cellHeight)
  return true
end

return swing
