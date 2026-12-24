# Workers, wildlife and enemy strategy

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Local decisions

~~~mermaid
stateDiagram-v2
 Idle --> Reserve
 Reserve --> Travel: slot available
 Travel --> Work: reached
 Work --> Return: full
 Return --> Deposit: adjacent
 Deposit --> Reserve
 Travel --> Idle: no route
 Return --> Idle: no depot
~~~

When idle with cargo, try delivery before gathering. On a lost target, release its slot. A threat within 6 m moves an unguarded worker to the nearest reachable friendly hall. Resume after 5 s clear. Limit repeated danger alerts to one per group per 10 s.

Deer graze for 4–10 s, turn toward nearby movement and flee 8 m from units within 5 m. Pick dry destinations. Ignore cosmetic animals for navigation. A later boar warns for one second and pursues no farther than 12 m from home.

## Enemy governor

Every two seconds read permitted observations. Rank actions in this order and execute the first affordable valid one. Log rejected actions with reason codes.

1. If enemies threaten the hall, recall nearby guards and pull exposed workers.
2. If capacity minus living and reserved population is at most two, reserve house funds.
3. Replace idle or dead gatherers. Initially allocate three to food, two to wood and one to construction. After the yard, aim for 50 percent food and 40 percent wood with remaining workers building or scouting.
4. Build a yard and train guards and bows at a 2 to 1 ratio. Keep two defenders home. Scout both crossings using observed terrain.
5. With six available fighters and a known target, attack the least defended known route. Withdraw below half starting squad HP. If memory is older than 30 s, scout again.
6. After a failed raid rebuild workers first. If timber is exhausted near home, scout a depot site and escort the builder.

Easy plans every 4 s, standard every 2 s and hard every second. Give equal resources and vision. Cap simultaneous planning work by spreading players over different ticks. Log time to first deposit, training stalls, failed paths and attack composition. A five-minute idle army with a known reachable target warrants review.
