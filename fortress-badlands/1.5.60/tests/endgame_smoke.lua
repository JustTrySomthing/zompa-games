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
for i=1,12 do
  local event=shuttle(s)
  assert((s.finish=='repetition')==(i==12))
  if i==8 then
    assert(event.repetitionWarning and not s.winner)
    local restored=assert(r.restore(r.serialize(s)))
    assert(restored.last.repetitionWarning)
    s=restored
  end
end
assert(s.winner==0 and r.replay(42,s.history,1).finish=='repetition')
-- An older match could have legally passed through this position many times.
local old=assert(r.restore('v22|42|1|0|0|0|0|'..table.concat(s.history,',')))
assert(old.winner==nil)
for i=1,12 do
  local event=shuttle(old)
  if i==4 then old=assert(r.restore(r.serialize(old))) end
  assert((old.winner==0)==(i==12))
  if i==8 then assert(event.repetitionWarning) end
end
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
-- The outside ledge on the Narrows strands a forward-moving Blue Soldier.
local narrows=r.forBoard('narrows')
s=narrows.new(42,1)
for _,u in ipairs(s.units) do u.hp=0 end
scout=s.units[#s.units]
scout.class,scout.hp,scout.r,scout.c='soldier',16,4,0
assert(narrows.apply(s,{type='pass'}) and not s.winner)
assert(narrows.apply(s,{type='pass'}) and s.winner==0 and s.finish=='stalemate')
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
print('PASS: fourth occurrence draws, third warns, migration, reconnect, maneuvering, forced passes and siege priority')
