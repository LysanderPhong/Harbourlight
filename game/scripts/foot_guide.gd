extends RefCounted
# Time-sliced A* over the same directed pavement edges as the street crowd.
# Leave the road atlas untouched, including cross-harbour transfers.
var path=PackedVector2Array()
var anchor=Vector2.INF
var goal=Vector2.INF
var finish=-1
var queue=[]
var parent={}
var costs={}
var closed={}
var distance=.0
var cue=""
var cursor=0

func clear():
 path.clear()
 queue.clear()
 parent.clear()
 costs.clear()
 closed.clear()
 goal=Vector2.INF
 cue=""
 cursor=0

func push(id:int,rank:float):
 var i=queue.size()
 queue.append(null)
 while i>0:
  var j=(i-1)>>1
  if queue[j].x<=rank:break
  queue[i]=queue[j]
  i=j
 queue[i]=Vector2(rank,id)

func pop()->int:
 var id=int(queue[0].y)
 var tail=queue.pop_back()
 if queue.is_empty():return id
 var i=0
 while 2*i+1<queue.size():
  var c=2*i+1
  if c+1<queue.size() and queue[c+1].x<queue[c].x:c+=1
  if tail.x<=queue[c].x:break
  queue[i]=queue[c]
  i=c
 queue[i]=tail
 return id

func update(net,p:Vector2,dest:Vector2,walking:bool):
 if not walking or dest==Vector2.INF or p.distance_squared_to(dest)>1000000.:
  if goal!=Vector2.INF:clear()
  return
 # A displaced indoor endpoint can be farther away than the off-path
 # radius. Replan only after the player moves away from that anchor.
 var moved=p.distance_squared_to(anchor)>100.
 var lost=not path.is_empty() and p.distance_squared_to(path[cursor])>169.
 if dest!=goal or (path.is_empty() and moved) or (lost and (cursor>0 or moved)):
  clear()
  goal=dest
  anchor=p
  var first=net.nearest(p,9.,-1,true)
  finish=net.nearest(dest,10.,-1,true)
  if first<0 or finish<0 or first==finish:return
  parent[first]=-1
  costs[first]=.0
  push(first,.0)
 if not queue.is_empty():
  var until=Time.get_ticks_usec()+490
  while not queue.is_empty() and Time.get_ticks_usec()<until:
   var n=pop()
   if n==finish:
    while n>=0:
     path.append(net.point[n])
     n=parent[n]
    path.reverse()
    queue.clear()
    break
   if closed.has(n):continue
   closed[n]=true
   if closed.size()>5000:
    queue.clear()
    break
   for j in range(net.offsets[n],net.offsets[n+1]):
    var k=net.neighbors[j]
    if closed.has(k) or net.blocked.has(k) or net.blocked_link.has(j):continue
    var d=costs[n]+net.point[n].distance_to(net.point[k])
    if d>=costs.get(k,INF):continue
    costs[k]=d
    parent[k]=n
    push(k,d+net.point[k].distance_to(net.point[finish]))
  if queue.is_empty():
   parent.clear()
   closed.clear()
   costs.clear()
 if path.is_empty():return
 while cursor>0 and p.distance_to(path[cursor-1])<p.distance_to(path[cursor]):cursor-=1
 while cursor+1<path.size() and p.distance_to(path[cursor+1])<p.distance_to(path[cursor]):cursor+=1
 distance=p.distance_to(path[cursor])
 cue="沿路直行"
 for j in range(cursor+1,path.size()):
  distance+=path[j-1].distance_to(path[j])
  if j+1>=path.size() or cue!="沿路直行" or distance>125.:continue
  var turn=(path[j]-path[j-1]).angle_to(path[j+1]-path[j])
  if absf(turn)>.57:cue=("%d m "%ceili(distance))+("右转" if turn>.0 else "左转")
 distance+=path[-1].distance_to(dest)
 if distance<12.:cue="目的地附近"
 elif cursor==0 and p.distance_to(path[0])>4.:cue="前往步道"
