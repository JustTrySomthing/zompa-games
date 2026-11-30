local rules=require('rules')
local variants=require('variants')
local cpu=require('cpu')

local function arrivalFixture(flag,owner)
  local state=rules.new(123,owner,{resurrection=flag})
  for _,unit in ipairs(state.units) do unit.hp=0 end
  local unit=state.units[owner==1 and 12 or 27]
  assert(unit.class=='soldier')
  unit.r,unit.c,unit.hp=owner==1 and 1 or rules.ROWS-2,0,4
  local move={type='move',id=unit.id,r=owner==1 and 0 or rules.ROWS-1,c=0}
  return state,unit,move
end

for owner=1,2 do
 for choice,warrior in ipairs(rules.resurrectionClasses) do
  local state,unit,move=arrivalFixture(true,owner)
  move.resurrection=choice
  local token=rules.encode(move)
  local decoded=assert(rules.decode(token))
  assert(decoded.resurrection==choice)
  local okay,result=rules.apply(state,decoded)
  assert(okay and state.moves==1 and state.turn==3-owner and state.history[1]==token)
  assert(unit.class==warrior and unit.hp==rules.classes[warrior].hp)
  assert(unit.r==move.r and unit.c==move.c and state.units[unit.id]==unit)
  assert(result.resurrection.class==warrior and result.resurrection.soldierHp==4)
 end
end
local field,troop,move=arrivalFixture(false,1)
move.resurrection=3
assert(not rules.apply(field,move) and field.moves==0 and troop.class=='soldier')
assert(not rules.decode('M12_0_0_6') and not rules.decode('A12_0_0_3'))
field,troop,move=arrivalFixture(true,1)
assert(not rules.apply(field,move) and field.moves==0 and troop.r==1)
local legacyOptions=assert(variants.decode('0_3_0_16_3_0_Q'))
assert(legacyOptions.resurrection and legacyOptions.legacyOptionalResurrection)
assert(variants.encode(legacyOptions)=='0_3_0_16_3_0_Q')
field.options=legacyOptions
assert(rules.apply(field,move),'older matches can replay an arrival without a choice')
assert(troop.class=='soldier' and troop.hp==4)
assert(not rules.resurrectionMove(field,troop,move.r,1),'a slide on the same row does not offer another choice')
field,troop,move=arrivalFixture(true,2)
local selected=assert(cpu(field,function() return 0 end))
assert(selected.resurrection and selected.r==move.r)
assert(rules.apply(field,selected) and troop.class~='soldier')

local guardBoard=rules.forBoard('corners')
for owner=1,2 do
  for goal=3,4 do
    local state=guardBoard.new(123,owner,{resurrection=true,wall=true})
    local row=owner==1 and 3 or 7
    local soldier
    for _,u in ipairs(state.units) do
      if u.owner==owner and u.class=='soldier' then soldier=u end
      u.hp=0
    end
    soldier.r,soldier.c,soldier.hp=owner==1 and 4 or 6,goal==3 and 2 or 4,16
    local action=assert(cpu(state,function() return 0 end))
    assert(action.id==soldier.id and action.r==row and action.c==goal and action.resurrection)
    assert(guardBoard.apply(state,action) and soldier.class~='soldier')
  end
end
local corners=rules.forBoard('corners-legacy')
local mid=corners.new(123,1,{resurrection=true})
for _,unit in ipairs(mid.units) do unit.hp=0 end
local castaway=mid.units[1]
castaway.class,castaway.r,castaway.c,castaway.hp='soldier',6,4,16
assert(corners.resurrectionSite(mid,1,5,3) and corners.resurrectionSite(mid,1,5,5))
assert(not corners.resurrectionSite(mid,1,0,0) and not corners.resurrectionSite(mid,1,5,2))
assert(corners.apply(mid,{type='move',id=1,r=5,c=5,resurrection=3}))
assert(castaway.class=='wizard')

local legacy=assert(variants.decode('B13_0_3_1_16_3_0_G4_1'))
assert(not legacy.resurrection and variants.encode(legacy)=='B13_0_3_1_16_3_0_G4_1')
for _,board in ipairs(require('boards')) do
 local engine=rules.forBoard(board.id)
 for seed=1,20 do
  for count=1,6 do
   local built=engine.new(seed,1,{resurrection=true,crates=true,crateCount=count,destroyCrates=true,wall=seed%2==0})
   local decoded=assert(variants.decode(variants.encode(built.options)))
   assert(decoded.resurrection==board.hasSoldiers and not decoded.legacyOptionalResurrection
     and decoded.crates and decoded.crateCount==count)
   local checked=0
   for _,crate in pairs(built.crates) do
    if board.hasSoldiers then
     assert(not engine.resurrectionSite(built,1,crate.r,crate.c))
     assert(not engine.resurrectionSite(built,2,crate.r,crate.c))
    end
    checked=checked+1
   end
   assert(checked==count)
   assert(rules.restore(engine.serialize(built)).options.resurrection==board.hasSoldiers)
  end
 end
end
print('PASS: resurrection choices, both kingdoms, CPU, Fortress flank fallback, legacy settings, and 720 crate layouts')
