local r=require('rules')
local function shuttle(s)
  local row=s.turn==1 and 8 or 2
  local edge=s.turn==1 and 7 or 3
  local piece=(r.occupied(s,row,0) or r.occupied(s,edge,0)).ref
  local ok,event=r.apply(s,{type='move',id=piece.id,r=piece.r==row and edge or row,c=0})
  assert(ok,event)
  return event
end
local s=r.new(42,1)
for i=1,96 do
  assert(not shuttle(s).repetitionWarning and not s.winner)
  if i==8 then s=assert(r.restore(r.serialize(s))) end
end
assert(not assert(r.replay(42,s.history,1)).winner)
local old=assert(r.restore('v22|42|1|0|0|0|0|'..table.concat(s.history,',')))
assert(not old.winner)
shuttle(old)
assert(not assert(r.restore(r.serialize(old))).winner)
local function isolated()
  local game=r.new(3,1)
  for _,u in ipairs(game.units) do u.hp=0 end
  return game
end
-- Red has only a keep. Blue maneuvers beyond range and changes hex each turn.
s=isolated()
local scout=s.units[16]
scout.r,scout.c,scout.hp=0,0,20
for _,pos in ipairs({{1,0},{2,0},{3,0},{4,0},{5,0}}) do
  assert(r.apply(s,{type='pass'}) and not s.winner)
  assert(r.apply(s,{type='move',id=scout.id,r=pos[1],c=pos[2]}))
  assert(not s.winner and not s.last.repetitionWarning)
end
-- The previous Narrows formation starts Blue close enough to walk onto the ledge.
for _,resurrection in ipairs({false,true}) do
  local narrows=r.forBoard('narrows-previous')
  local game=narrows.new(42,2,{resurrection=resurrection})
  local soldier=narrows.occupied(game,3,5).ref
  assert(soldier.owner==2 and soldier.class=='soldier')
  for _,u in ipairs(game.units) do if u~=soldier then u.hp=0 end end
  assert(narrows.apply(game,{type='move',id=soldier.id,r=4,c=6}))
  assert(narrows.apply(game,{type='pass'}) and not game.winner)
  assert(narrows.apply(game,{type='pass'}) and game.finish=='stalemate')
end
s=isolated()
s.last={type='pass'}
assert(r.apply(s,{type='pass'}) and s.finish=='siege')
for _,board in ipairs(require('boards')) do
  local engine=r.forBoard(board.id)
  local game=engine.new(10,1)
  for _,fort in ipairs(game.forts) do
    fort.armed=true
    for row=0,engine.ROWS-1 do for col=0,engine.rowWidths[row+1]-1 do
      if engine.playable(row,col) then
        local target={r=row,c=col}
        local dist=engine.distance(fort,target)
        assert(engine.inAttackRange(fort,target)==(dist>0 and dist<=3))
      end
    end end
  end
end
print('PASS: unrestricted repeated positions, migration, reconnect, maneuvering, forced passes and siege priority')
