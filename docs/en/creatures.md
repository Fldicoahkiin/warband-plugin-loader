# creatures: creatures with their own skeletons

[Write a plugin](writing-plugins.md) · **creatures** · [machines](machines.md) · [prop_rigs](prop-rigs.md) · [中文](../creatures.md)

Makes creatures imported with oh-my-openbrf work in the game. Once it is installed you need no code: as soon as a troop of that race, or that mount, appears in a scene, it stands, walks, runs, takes hits and dies with its own actions. To make it attack, talk or play a paired animation with a person, call the functions below from your own plugin.

```lua
-- with requires = { creatures = ">=1.0" } in plugin.lua
local creatures = plugin.use("creatures")
```

`agent` is the engine's agent number. All names are the ones given at import, listed in `lua/creatures/<name>.lua` in the module.

## Queries

| Function | Returns |
|---|---|
| `list()` | The names of all creatures |
| `card(name)` | The contents of the card: `race`, `mount`, `bones`, `actions`, `uses` |
| `kind(agent)` | Which creature this agent is, `nil` for ordinary people and horses |
| `playing(agent, channel)` | The name of the action being played and its progress (0 to 1) |
| `bone(agent, bone)` | The position and rotation of a bone in the scene, as a `game.pos`. `bone` can be a name or a number. Use a number for ordinary people |
| `capsules(agent)` | All hit capsules, each with `id`, `from`, `to`, `radius` |

## Actions

`play(agent, action, channel)` plays an action. `channel` defaults to 0, which moves the whole body. On humanoid creatures, channel 1 moves only the upper body.

`face(agent, shape)` switches to one of the facial shapes in the model file. Leave out `shape` to restore the original face. A facial shape and an action can play at the same time.

`dress(agent, name)` gives the agent the actions of this creature. The plugin calls it at spawn. You only need it if you take over spawning yourself.

## Events

```lua
creatures.on("fox", "bite", function(agent, action)
	game.play_sound_at_position(sound, 1)
end)
```

The second argument is an event name written in the import settings, or one of these three ready-made events: `action_name:start`, `action_name:loop` (once per loop) and `action_name:end`.

## Attacks

```lua
creatures.strike(wolf, {
	action = "wolf_bite",
	bones = { "Head", "Jaw" },   -- the bones that do the hitting
	from = 0.2, to = 0.6,        -- the part of the action during which hits count
	damage = 35,
	radius = 0.1,                -- extra thickness in metres, 0 if left out
	hit = function(victim, bone, at) return 50 end,   -- optional. Return a number to change the damage, 0 for a touch only
})
```

One attack hits each target only once. Damage goes through the armour calculation, so a heavily armoured soldier may lose no hit points. By default only enemies are hit. With `any = true`, your own side is hit too. If `item` is an item number, the kill message shows that weapon. `channel` sets the channel to use. Humanoid creatures default to 1, so they can attack while walking. Other creatures default to 0.

| Function | What it does |
|---|---|
| `touch(agent, bones, options)` | Who these bones are touching right now. Returns the agent, the number of their bone and the position, or `nil` if nothing is touched. `options` has `radius`, `any` and `skip` (a set of agents to ignore) |
| `set_hit(agent, bone, on)` | Turns hits on a bone off or on. It affects every hit test of this plugin and prop_rigs, not the engine's own weapons |
| `reach(spans, options)` | Who any set of capsules is touching. Build `spans` with `span(pos, bone)`. Use it for things that have no agent, such as traps and falling rocks |

The engine's own swords and arrows need no code to hit these creatures. They use the hit capsules built at import.

## Paired animations

```lua
creatures.pair(attacker, victim, {
	actions = { "ogre_grab", "ogre_grabbed" },
	offset = { 0, 1.2, 0 },   -- where the second one is relative to the first: right, forward, up, in metres
	turn = 180,               -- how far the second one is turned in degrees, 180 is face to face
	seconds = 2.5,
	done = function() end,
})
```

While it plays, both are held in place and are not affected by movement or collisions. The actions can belong to imported creatures or be action names from the original game, for example when the victim of an execution is an ordinary soldier.

## Automatic action replacement

The engine quits with an error if a custom skeleton plays an action from the original game. So as soon as a creature spawns, the plugin replaces all the original actions with the creature's own. The `uses` entry of the card decides which one replaces which: `stand`, `walk`, `run`, `jump`, `attack`, `hit`, `death`. Entries not set at import are guessed from the English words in the action names. If there is no matching action at all, the closest one is used.

If you turn off "Use own actions as soon as one spawns" in the plugin menu, your plugin has to call `dress` at the moment of spawning. One frame later the game quits.
