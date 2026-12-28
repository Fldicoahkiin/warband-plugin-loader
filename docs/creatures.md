# creatures: creatures with their own skeletons

[Write a plugin](writing-plugins.md) · **creatures** · [machines](machines.md) · [prop_rigs](prop-rigs.md) · [中文](zh-CN/creatures.md)

Makes creatures imported with OpenBRF Studio work in the game. Once it is installed you need no code: as soon as a troop of that race, or that mount, appears in a scene, it stands, walks, runs, attacks, takes hits and dies with its own actions, directed by the AI of the engine. For bites and claws, or a paired animation with a person, call the functions below from your own plugin.

```lua
-- with requires = { creatures = ">=1.0" } in plugin.lua
local creatures = plugin.use("creatures")
```

`agent` is the engine's agent number. All names are the ones given at import, listed in `lua/creatures/<name>.lua` in the module.

## Put one on the battlefield

To call a single one:

```lua
game.set_spawn_position(61)
local fox = creatures.spawn("fox", troop)   -- borrows the hit points, stats and equipment of this troop
```

To make a troop this creature for good, change its race once before the battle. It then appears with its party:

```lua
game.troop_set_type(troop, creatures.card("ogre").race)
```

When equipment changes, the engine rebuilds the body from the current race of the troop. `spawn` gives the troop its old race back, so do not change the equipment of a creature it made, or the body turns into stretched faces. Give creatures that change equipment a troop of their own, as shown above.

- A troop of creatures cannot spawn on a horse, the engine would quit with an error. The plugin takes the horse away. Horses of the player and of companions go to the player's inventory. Once they are on the field, `agent_set_horse` can put them on one, and they keep their standing action.
- Body armour, boots and gloves are made for the human skeleton and get twisted on any other, so the plugin takes them off at spawn. Weapons, shields and helmets work as usual. To keep the armour on, turn off "Take off human armour, boots and gloves" in the menu.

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

- Actions that play once, such as attacks, return to standing or walking by themselves.
- Stand, walk, run and other looping actions go on until you play something else or call `rest`. During looping actions other than stand, walk and run, the creature stays where it is.

`rest(agent)` stops the action you asked for. The engine chooses again, depending on whether the creature stands or moves.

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

Humanoids that use weapons or fists need no code. The AI of the engine and the attack button of the player use the attack action directly, and the damage, range and speed of the weapon follow the original rules. A creature without an attack action does not attack.

For bites, claws and tails, the engine does not know which bone to look at, so describe it once:

```lua
creatures.fight("wolf", {
	action = "wolf_bite", bones = { "Head", "Jaw" },
	from = 0.2, to = 0.6, damage = 35,
	reach = 2,       -- how close an enemy has to be, in metres
	every = 1.5,     -- seconds between two attacks
})
```

From then on these bones decide who is hit, both when the engine strikes for it and when the player presses the attack button, and the damage the engine itself deals with fists and melee weapons no longer counts. Bows, thrown weapons and charging mounts work as before. The creature also strikes by itself when an enemy comes within `reach`, unless a player controls it. You can pass a list, and one is picked at random each time. With `weapon = true`, the weapon in the hand counts too. Its own damage is used unless you give `damage`.

To decide yourself when to attack, use `strike`:

```lua
creatures.strike(wolf, {
	action = "wolf_bite",
	bones = { "Head", "Jaw" },   -- the bones that do the hitting
	from = 0.2, to = 0.6,        -- the part of the action during which hits count
	damage = 35,
	weapon = false,              -- true: the weapon in the hand counts too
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
