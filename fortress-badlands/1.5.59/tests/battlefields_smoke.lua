local rules=require('rules')
local boards=require('boards')
local variants=require('variants')
local cpu=require('cpu')
local function count(t)
  local n=0
  for _ in pairs(t) do n=n+1 end
  return n
end

local expected={classic={56,15,3,6},skirmish={37,6,2,7},narrows={68,7,3,2},corners={56,12,4,4},bridges={72,9,4,4},wide={78,15,5,8}}
for _,def in ipairs(boards) do
  local engine=rules.forBoard(def.id)
  local countExpected,troops,default,segments=table.unpack(expected[def.id])
  local hexes=0
  for r=0,engine.ROWS-1 do
    for c=0,engine.COLS-1 do if engine.playable(r,c) then hexes=hexes+1 end end
  end
  assert(hexes==countExpected and variants.defaults(def.id).crateCount==default)
  local opening=rules.new(51,1,{board=def.id})
  assert(#opening.units==2*troops and opening.boardId==def.id)
  for side=1,2 do
    opening.turn=side
    local actions=engine.actions(opening)
    assert(#actions>0)
    for _,act in ipairs(actions) do
      if def.id~='corners' then assert(act.type=='move','No opening-position attack on '..def.id) end
    end
  end
  if def.id=='skirmish' then
    for _,u in ipairs(opening.units) do
      if u.class=='soldier' then assert(u.r==(u.owner==1 and 5 or 1) and u.c==2) end
    end
  elseif def.id=='bridges' then
    for side=1,2 do
      local ogres=0
      for _,u in ipairs(opening.units) do if u.owner==side and u.class=='ogre' then ogres=ogres+1 end end
      assert(ogres==2)
    end
    local expectedLanes={
      [4]={1,2,6,7},[5]={0,1,6,7},[6]={0,1,7,8},[7]={0,1,6,7},[8]={1,2,6,7},
    }
    for row,columns in pairs(expectedLanes) do
      local lane={}
      for _,column in ipairs(columns) do lane[column]=true end
      for column=0,engine.COLS-1 do
        assert(not not engine.playable(row,column)==not not lane[column])
      end
    end
    for side=1,2 do
      local row=side==1 and 9 or 3
      for _,column in ipairs({1,6}) do
        local soldier=engine.occupied(opening,row,column).ref
        assert(soldier.class=='soldier' and soldier.owner==side)
      end
      for _,column in ipairs({2,5}) do assert(not engine.occupied(opening,row,column)) end
    end
    local wizard
    for _,u in ipairs(opening.units) do if u.class=='wizard' and u.owner==1 then wizard=u end end
    opening.turn=1
    wizard.r,wizard.c=7,1
    assert(not engine.moves(opening,wizard.id)[engine.key(6,4)],'a wizard cannot land in the gap')
    assert(engine.moves(opening,wizard.id)[engine.key(5,1)],'the inside lane connects both sides of the middle row')
    assert(not engine.decode('M'..wizard.id..'_6_4'))
  end
  local outer,upper,lower=false,false,false
  for seed=1,30 do
    for _,wall in ipairs({false,true}) do
      for amount=1,6 do
        local board=rules.new(seed,1,{board=def.id,wall=wall,crates=true,crateCount=amount})
        assert(count(board.crates)==amount and count(board.walls)==(wall and segments or 0))
        for _,section in pairs(board.walls) do assert(engine.playable(section.r,section.c)) end
        for key,crate in pairs(board.crates) do
          assert(engine.playable(crate.r,crate.c) and not engine.occupied(board,crate.r,crate.c))
          assert(not board.walls[key])
          local offset=crate.r-def.middle
          if def.scatteredCrates then
            outer=outer or math.abs(offset)>1
            upper=upper or offset < -1
            lower=lower or offset > 1
          else assert(math.abs(offset)<=1) end
          for k,other in pairs(board.crates) do assert(key==k or engine.distance(crate,other)>1) end
        end
        local restored=assert(rules.restore(engine.serialize(board)))
        assert(restored.boardId==def.id and restored.options.crateCount==amount)
        for key,contents in pairs(restored.crateContents) do assert(board.crateContents[key]==contents) end
      end
    end
  end
  if def.scatteredCrates then assert(outer and upper and lower,'Crates must reach both ends of '..def.name) end
  local completed=0
  for match=1,8 do
    math.randomseed(match*3257)
    local seed=match*991
    local terrain=math.floor((match-1)/2)
    local board=rules.new(seed,1+(match-1)%2,{board=def.id,wall=terrain%2==1,
      crates=terrain>=2,destroyCrates=terrain==3,overWall=terrain==1,
      resurrection=def.id=='corners' and match%2==0})
    for turn=1,360 do
      if board.winner~=nil then break end
      local action=assert(cpu(board,math.random))
      local ok,event=engine.apply(board,action)
      assert(ok,event)
    end
    if board.winner~=nil then completed=completed+1
    else
      local living={}
      for _,piece in ipairs(board.units) do
        if piece.hp>0 then living[#living+1]=('%d:%s@%d,%d=%d'):format(piece.owner,piece.class,piece.r,piece.c,piece.hp) end
      end
      print(('%s match %d stalled, fortress Health %d/%d. Troops: %s. Last actions: %s'):format(def.name,match,
        board.forts[1].hp,board.forts[2].hp,table.concat(living,' '),table.concat(board.history,' ',math.max(1,#board.history-15))))
    end
    local restored=assert(rules.restore(engine.serialize(board)))
    assert(restored.rng==board.rng and restored.winner==board.winner and restored.moves==board.moves)
  end
  assert(completed==8,def.name..' must finish all CPU matches')
  print(('PASS: %s, 360 crate placements and %d/8 CPU matches completed before the test cutoff'):format(def.name,completed))
end


local narrows=rules.forBoard('narrows-legacy')
local crossed=narrows.new(76,1,{wall=true})
local wizard={r=6,c=0,class='wizard',owner=1}
local target={r=4,c=0,class='wizard',owner=2}
assert(narrows.canAttack(crossed,wizard,target),'a ray outside the wall edge must remain open')
wizard.c,target.c=2,2
assert(not narrows.canAttack(crossed,wizard,target),'a ray across the actual pass must still hit the wall')
crossed.options.overWall=true
assert(narrows.canAttack(crossed,wizard,target))
crossed.options.overWall=false
wizard.c,target.c=1,1
assert(not narrows.canAttack(crossed,wizard,target),'a ray along the outer edge still touches the wall')
wizard.c,target.c=0,0
crossed.replayingNarrows150=true
assert(not narrows.canAttack(crossed,wizard,target),'legacy saves can validate old forced passes')
print('PASS: Narrows walls block rays that intersect a real section, with legacy replay support')


local pass=narrows.new(76,1)
local caster,assassin
for _,u in ipairs(pass.units) do
  if u.owner==1 and u.class=='wizard' then caster=u end
  if u.owner==1 and u.class=='assassin' then assassin=u end
end
caster.r,caster.c=6,0
assert(not narrows.moves(pass,caster.id)[narrows.key(4,0)],'teleport cannot bypass the pass')
caster.c=1
assert(narrows.moves(pass,caster.id)[narrows.key(4,2)],'teleport can cross via a playable middle hex')
caster.c=0
assassin.r,assassin.c=6,1
assert(not narrows.canAttack(pass,assassin,{r=4,c=0,owner=2}),'melee cannot cross the gap')
pass.replayingNarrows150=true
assert(narrows.moves(pass,caster.id)[narrows.key(4,0)],'past local moves can replay using the older rule')
-- Actual 1.5.0 save, including a teleport that is now disallowed during live play.
local old='OPTIONS:B3_0_3_0_16_3_0|v22|76|1|0|0|0|0|M4_7_0,M10_0_0,M4_6_0,M10_0_1,M4_4_0'
local restored=assert(rules.restore(old))
assert(restored.moves==5 and restored.units[4].r==4 and restored.units[4].c==0)
assert(narrows.serialize(restored)==old and restored.replayingNarrows150==nil)
print('PASS: the Narrows requires a playable path for teleport and melee, and restores actual 1.5.0 history')


local bridges=rules.forBoard('bridges')
local closed=bridges.new(76,1,{wall=true,wallHealth=1,wallShield=0})
local row=bridges.board.middle
for _,c in ipairs({0,1,7,8}) do assert(closed.walls[bridges.key(row,c)]) end
local soldier
for _,u in ipairs(closed.units) do
  if u.owner==1 and u.class=='soldier' then soldier=u;break end
end
soldier.r,soldier.c=7,1
local crossing=bridges.key(row,1)
assert(not bridges.moves(closed,soldier.id)[crossing])
assert(bridges.attacks(closed,soldier.id)[crossing].kind=='wall')
assert(bridges.apply(closed,{type='attack',id=soldier.id,r=row,c=1}))
closed.turn=1
assert(closed.walls[crossing].hp==0 and bridges.moves(closed,soldier.id)[crossing])

local legacy='OPTIONS:B4_0_3_1_16_3_0_M4_0|v22|76|1|0|0|0|0|'
local restored=assert(rules.restore(legacy))
assert(restored.boardId=='bridges-legacy' and count(restored.walls)==2 and bridges.serialize(restored)==legacy)
local oldFull=legacy:gsub('B4_','B6_',1)
local previous=assert(rules.restore(oldFull))
assert(previous.boardId=='bridges-legacy' and count(previous.walls)==4 and bridges.serialize(previous)==oldFull)
local oldPlain='OPTIONS:B4_0_3_0_16_3_0|v22|76|1|0|0|0|0|'
assert(bridges.serialize(assert(rules.restore(oldPlain)))==oldPlain)
local oldMove='OPTIONS:B4_0_3_0_16_3_0|v22|76|2|0|0|0|0|M17_4_2'
local oldMatch=assert(rules.restore(oldMove))
local oldSoldier=oldMatch.units[17]
assert(oldSoldier.class=='soldier' and oldSoldier.r==4 and oldSoldier.c==2)
assert(bridges.serialize(oldMatch)==oldMove)
local current=bridges.new(76,1,{wall=true,crates=true})
local saved=bridges.serialize(current)
assert(saved:match('^OPTIONS:B13_'))
assert(count(assert(rules.restore(saved)).walls)==4)
print('PASS: both Twin Bridges lanes require a breach, with older partial-wall saves preserved')

local narrowed=rules.forBoard('narrows')
local corners=rules.forBoard('corners')
local passCells={[3]=true,[4]=true}
for c=0,7 do assert(not not narrowed.playable(5,c)==not not passCells[c]) end
for _,r in ipairs({4,6}) do
  for _,c in ipairs({1,7}) do assert(narrowed.playable(r,c)) end
end
local newNarrows=narrowed.new(1,1)
for side=1,2 do
  local soldier=narrowed.occupied(newNarrows,side==1 and 8 or 2,3).ref
  local barbarian=narrowed.occupied(newNarrows,side==1 and 7 or 3,side==1 and 2 or 5).ref
  assert(soldier.owner==side and soldier.class=='soldier')
  assert(barbarian.owner==side and barbarian.class=='barbarian')
end
local oldNarrows='OPTIONS:B7_0_3_0_16_3_0|v22|76|1|0|0|0|0|'
local original=assert(rules.restore(oldNarrows))
local originalRules=rules.forBoard(original.boardId)
assert(original.boardId=='narrows-previous' and #original.units==12)
assert(originalRules.occupied(original,7,2).ref.class=='soldier')
assert(originalRules.occupied(original,3,5).ref.class=='soldier')
assert(originalRules.serialize(original)==oldNarrows)
local sealed=narrowed.new(1,1,{wall=true})
for _,c in ipairs({3,4}) do assert(sealed.walls[narrowed.key(5,c)]) end
assert(variants.encode(sealed.options):match('^B12_'))
assert(variants.decode('B3_0_3_0_16_3_0').board=='narrows-legacy')

local newField=corners.new(1,1,{wall=true,resurrection=true})
local redRanks={[7]='...SS...',[8]='...F...',[9]='WOR..ROW',[10]='AB...BA'}
local types={S='soldier',F='fortress',W='wizard',O='ogre',R='archer',A='assassin',B='barbarian'}
for side=1,2 do
  for row,line in pairs(redRanks) do
    local r=side==1 and row or 10-row
    for col=1,#line do
      local kind=types[line:sub(col,col)]
      if kind then
        local u=assert(corners.occupied(newField,r,col-1)).ref
        assert(u.class==kind and u.owner==side)
      end
    end
  end
  for r=0,10 do for c=0,7 do
    local goal=r==(side==1 and 3 or 7) and (c==3 or c==4)
    assert(corners.resurrectionSite(newField,side,r,c)==goal)
  end end
end
assert(newField.options.resurrection and variants.encode(newField.options):match('^B15_'))
for _,c in ipairs({0,3,4,7}) do assert(newField.walls[corners.key(5,c)]) end
-- Keep the old firing arcs, starting armies and wall for existing saves.
local corners=rules.forBoard('corners-fork')
local field=corners.new(1,1,{wall=true,resurrection=true})
local redPositions={
  {0,5,'barbarian'},{0,6,'assassin'},
  {4,5,'wizard'},{4,6,'archer'},
  {5,5,'ogre'},{5,7,'fortress'},
  {6,5,'wizard'},{6,6,'archer'},
  {10,5,'barbarian'},{10,6,'assassin'},
}
assert(not corners.board.hasSoldiers and not field.options.resurrection)
assert(variants.encode(field.options):match('^B14_'))
for _,spot in ipairs(redPositions) do
  for owner=1,2 do
    local r,c,class=table.unpack(spot)
    if owner==2 then c=corners.rowWidths[r+1]-1-c end
    local piece=assert(corners.occupied(field,r,c)).ref
    assert(piece.owner==owner and piece.class==class)
  end
end
local west={r=5,c=2,class='archer',owner=2}
local east={r=5,c=5,class='ogre',owner=1}
assert(not corners.canAttack(field,west,east))
field.options.overWall=true
assert(corners.canAttack(field,west,east))
field.options.overWall=false
field.walls[corners.key(5,3)].hp=0
assert(not corners.canAttack(field,west,east))
field.walls[corners.key(5,4)].hp=0
assert(corners.canAttack(field,west,east))

for owner=1,2 do
  local defense=corners.new(85,owner)
  local fort=defense.forts[owner]
  local target
  for _,unit in ipairs(defense.units) do
    unit.hp=0
    if unit.owner~=owner then target=unit end
  end
  target.r,target.c,target.hp=5,owner==1 and 5 or 2,1
  assert(not corners.canAttack(defense,fort,target))
  fort.armed=true
  assert(corners.canAttack(defense,fort,target))
  local behind={r=5,c=owner==1 and 8 or -1}
  assert(not corners.inAttackRange(fort,behind))
  local action=assert(cpu(defense,function() return 0 end))
  assert(action.type=='attack' and action.id==fort.id and action.r==target.r and action.c==target.c)
end
print('PASS: mirrored Four Corners formation, wall cover, and both CPU Fortress arcs')

local previousCorners=rules.forBoard('corners-previous')
local opening=previousCorners.new(1,1)
for side=1,2 do
  local col=side+2
  assert(opening.forts[side].r==5 and opening.forts[side].c==col)
  local outside=side==1 and 0 or 7
  local ogre=previousCorners.occupied(opening,5,outside).ref
  assert(ogre.class=='ogre' and ogre.owner==side)
  assert(not previousCorners.occupied(opening,3,col))
  assert(not previousCorners.occupied(opening,7,col))
  assert(previousCorners.count(opening,side)==7)
  for _,unit in ipairs(opening.units) do assert(unit.class~='soldier') end
end
for _,cell in ipairs({{2,1},{2,6},{8,0},{8,5}}) do
  assert(not previousCorners.occupied(opening,cell[1],cell[2]))
end
local ring=previousCorners.new(1,1,{wall=true,wallHealth=1,wallShield=0})
for _,fort in ipairs(ring.forts) do
  for _,near in ipairs(previousCorners.neighbors(fort.r,fort.c)) do
    local occupant=previousCorners.occupied(ring,near.r,near.c)
    assert(occupant and (occupant.kind=='wall' or occupant.kind=='fort'))
  end
end
local archer={r=5,c=0,class='archer',owner=2}
local wizard={r=3,c=3,class='wizard',owner=1}
assert(not previousCorners.canAttack(ring,archer,ring.forts[1]),'lateral ring section stops a shot')
assert(not previousCorners.canAttack(ring,wizard,ring.forts[2]),'upper ring section stops a spell')
ring.options.overWall=true
assert(previousCorners.canAttack(ring,archer,ring.forts[1]))
assert(previousCorners.canAttack(ring,wizard,ring.forts[2]))
ring.options.overWall=false
ring.walls[previousCorners.key(5,2)].hp=0
assert(previousCorners.canAttack(ring,archer,ring.forts[1]))
assert(not previousCorners.canAttack(ring,wizard,ring.forts[2]))
assert(variants.encode(ring.options):match('^B11_'))
assert(not variants.decode('B16_0_3_0_16_3_0'))
local previousSave='OPTIONS:B11_0_3_1_16_3_0_G4_1|v22|443|1|0|0|0|0|'
local previousMatch=assert(rules.restore(previousSave))
assert(previousMatch.boardId=='corners-previous' and previousCorners.serialize(previousMatch)==previousSave)
print('PASS: previous Four Corners formation, wall ring, and saved matches')

-- A Four Corners save from 1.5.3 uses the earlier center-focused placement.
local earlier='OPTIONS:B8_0_3_1_16_3_0_M4_1|v22|443|1|0|0|0|0|'
local saved=assert(rules.restore(earlier))
assert(corners.serialize(saved)==earlier and saved.boardId=='corners-legacy')
local earlierEngine=rules.forBoard(saved.boardId)
for side=1,2 do
  local col=side+2
  local ogre=earlierEngine.occupied(saved,3,col).ref
  local soldier=earlierEngine.occupied(saved,7,col).ref
  assert(ogre.class=='ogre' and ogre.owner==side)
  assert(soldier.class=='soldier' and soldier.owner==side)
end
local oldMove='OPTIONS:B8_0_3_0_16_3_0|v22|443|1|0|0|0|0|M6_6_2'
local oldMatch=assert(rules.restore(oldMove))
assert(oldMatch.units[6].class=='soldier' and oldMatch.units[6].r==6)
assert(earlierEngine.serialize(oldMatch)==oldMove)
for _,crate in pairs(saved.crates) do assert(math.abs(crate.r-5)<=1) end
local scattered=corners.new(443,1,{wall=true,crates=true,destroyCrates=true})
assert(corners.serialize(scattered):find('_G4_1|',1,true))
assert(not variants.decode('0_3_0_16_3_0_G4_1'))
print('PASS: old save placement and wire marker preserved alongside whole-board crate distribution')

for _,config in ipairs({{'skirmish',2,9,3},{'wide',5,10,6}}) do
  local id,oldCode,newCode,oldCount=table.unpack(config)
  local engine=rules.forBoard(id)
  local game=engine.new(87,1,{wall=true,crates=true})
  assert(engine.serialize(game):match('^OPTIONS:B'..newCode..'_'))
  for c=0,engine.rowWidths[engine.board.middle+1]-1 do
    assert(game.walls[engine.key(engine.board.middle,c)])
  end
  local options=assert(variants.decode(('B%d_0_3_1_16_3_0'):format(oldCode)))
  local legacy=engine.new(87,1,options)
  assert(count(legacy.walls)==oldCount and engine.serialize(legacy):match('^OPTIONS:B'..oldCode..'_'))
end
print('PASS: full center walls on both battlefields and original saved wall layouts')
