# Bot search and decisions

ArenaBot handles perception, locomotion and combat. When searching, it asks BotMind to rank destinations about every 0.68 seconds, scaled by the bot's pace. Inside 17 studs the bot finishes its approach unless combat interrupts or navigation fails. A failed destination cools down for eight seconds.

## Tuning

Edit src/server/BotFactors.luau. Each entry contributes weight times evaluate(candidate, mindset) in points. Set weight to zero, delete a row, or add one. A negative weight is a cost. Scores are additive. For example, to favor shorter trips when cautious, add this entry inside the returned table.

~~~luau
shortTrips = {
    weight = -8,
    evaluate = function(c, m)
        return m.caution * math.min(c.distance / 80, 1)
    end,
},
~~~

Keep evaluators pure. Compute new inputs once in BotMind.evaluate or BotMind.choose. Distance is in studs, forward is a signed dot product and commitment can exceed one. The field stores evidence scores, not normalized probabilities. The two-second forecast interpolates projected contact based on estimated travel time. Reports come from bots that have noticed a target. Teammates receive them after 0.32 seconds. Losses and coverage are shared immediately. Human teammate positions contribute to crowding. Human vision is not sampled.

BotCourt samples the current 184 by 128 court once per match. It caches sightlines and approximate distances on a sparse graph. Roblox PathfindingService still computes routes. For a different layout or higher platforms revisit the sample spacing, connectors and nine-stud surface limit. Rerun the connectivity test.

## Studio checks

Run tools/test-bot-mind.luau in Edit mode with the court in Workspace. It uses isolated module copies.

During solo play run tools/studio-bot-mind.luau in the Server context. Change selected at the top to inspect another bot. Blue marks recently checked areas, yellow marks unseen areas, red marks evidence of contact and green marks the route and goal. The label shows the winning score breakdown. The display shows the most recent search decision and hides during combat. Run again to toggle off.
