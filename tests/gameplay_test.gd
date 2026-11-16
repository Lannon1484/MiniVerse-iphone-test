extends SceneTree
# Non-destructive gameplay probes. Never calls Difficulty.complete().
const Difficulty = preload("res://scripts/difficulty.gd")
const GAME_SCRIPTS := {
 "fast":"fast_fingers.gd", "merge":"number_merge.gd", "stack":"perfect_stack.gd",
 "memory":"memory_match.gd", "whack":"whack_a_mole.gd", "sort":"color_sort.gd",
 "snake":"neon_snake.gd", "dots":"connect_dots.gd", "hopper":"sky_hopper.gd",
 "rhythm":"rhythm_rush.gd", "dodge":"neon_dodge.gd", "slide":"tile_slide.gd",
 "fruit":"fruit_catch.gd", "bubble":"bubble_burst.gd", "runner":"rune_runner.gd",
 "gems":"gem_blocks.gd", "forge":"forge_master.gd",
 "pulse":"games/pulse_pop.gd", "clock":"games/stop_the_clock.gd", "lights":"games/lantern_lights.gd", "pipes":"games/pipe_flow.gd", "slicer":"games/crystal_slicer.gd", "echo":"games/echo_tiles.gd", "flood":"games/paint_flood.gd", "glide":"games/ice_glide.gd", "mender":"games/meteor_mender.gd", "lift":"games/lantern_lift.gd", "sorter":"games/gate_sorter.gd", "flash":"games/flash_count.gd", "swap":"games/crystal_swap.gd", "mirror":"games/mirror_maze.gd", "runes":"games/rune_squares.gd", "trail":"games/number_trail.gd", "blocks":"games/block_fit.gd", "orbit":"games/orbit_shot.gd", "cove":"games/cannon_cove.gd", "golf":"games/meadow_golf.gd", "bricks":"games/bounce_bricks.gd", "sprites":"games/sling_sprites.gd", "rally":"games/ricochet_rally.gd", "guard":"games/star_guard.gd", "maze":"games/treasure_maze.gd", "herd":"games/herd_home.gd", "lane":"games/lane_defender.gd", "bumper":"games/bumper_bounce.gd", "claw":"games/claw_grab.gd", "pyramid":"games/pair_pyramid.gd", "blend":"games/color_blend.gd", "bridges":"games/number_bridges.gd", "dice":"games/dice_quest.gd"
}
var observed: Array = []
func _initialize() -> void:
 call_deferred("_run")
func _record(a = null, b = null, c = null) -> void:
 observed.append([a,b,c])
func _fail(reason: String) -> void:
 push_error("QA_FAIL " + reason)
 quit(2)
func _run() -> void:
 var id := ""
 var level := 3
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--game="): id = arg.trim_prefix("--game=")
  if arg.begins_with("--level="): level = int(arg.trim_prefix("--level="))
 if not GAME_SCRIPTS.has(id) or level < 1 or level > 20:
  _fail("invalid arguments")
  return
 print("QA_BEGIN game=%s level=%d" % [id,level])
 Difficulty.set_retry_level(id,level)
 var s: Script = load("res://scripts/" + GAME_SCRIPTS[id])
 if s == null or not s.can_instantiate():
  _fail("script load " + id)
  return
 var game = s.new()
 if not game is Control:
  _fail("not a Control " + id)
  return
 var holder := Control.new()
 holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.add_child(holder)
 holder.add_child(game)
 game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 if not game.has_method("start_game") or not game.has_signal("finished"):
  _fail("missing game contract " + id)
  return
 game.connect("finished", Callable(self,"_record"))
 game.start_game()
 for i in range(24): await process_frame
 if not is_instance_valid(game) or game.get_child_count() == 0 or Difficulty.level(id) != level:
  _fail("initialization " + id)
  return
 var action := "initialization and finished-signal contract only"
 if id == "fast":
  var before: int = int(game.get("score"))
  game.call("_hit")
  if int(game.get("score")) <= before:
   _fail("fast hit did not score")
   return
  game.set("time_left",0.001)
  await process_frame
  await process_frame
  if observed.is_empty() or str(observed[0][0]) != "fast":
   _fail("fast finish signal missing")
   return
  action = "hit scoring + timer completion signal"
 elif id == "merge":
  # Sliding Number Merge: some swipe direction must be legal on a fresh board and must count as a move.
  var slid := false
  for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
   if bool(game.call("_slide", dir)):
    slid = true
    break
  if not slid:
   _fail("merge board has no legal slide")
   return
  if int(game.get("moves")) != 1:
   _fail("merge move was not counted")
   return
  action = "legal slide + move counted + new tile"
 elif id == "stack":
  var old_height: int = int(game.get("score"))
  game.call("_drop")
  if int(game.get("score")) != old_height + 1 or (game.get("tower") as Array).size() < 2:
   _fail("stack first placement did not grow tower")
   return
  action = "first block placement + tower height"
 elif id == "memory":
  var cards: Array = game.get("cards")
  var matched_pairs := 0
  # The preview locks input intentionally. Bypass only its timer for this isolated logic probe.
  game.set("lock_board", false)
  for a in range(cards.size()):
   if bool((game.get("matched") as Array)[a]): continue
   for b in range(a + 1, cards.size()):
    if str(cards[a]) == str(cards[b]):
     game.call("_pick", a)
     game.call("_pick", b)
     matched_pairs += 1
     break
  if matched_pairs != cards.size() / 2 or bool(game.get("running")) or observed.is_empty() or str(observed[0][0]) != "memory":
   _fail("memory matching pairs did not complete")
   return
  action = "match every pair + score + completion signal"
 elif id == "sort":
  var tubes: Array = game.get("tubes")
  var source := -1
  var target := -1
  for a in range(tubes.size()):
   if (tubes[a] as Array).is_empty(): continue
   for b in range(tubes.size()):
    if a == b or (tubes[b] as Array).size() >= 4: continue
    if (tubes[b] as Array).is_empty() or (tubes[b] as Array).back() == (tubes[a] as Array).back():
     source = a
     target = b
     break
   if source >= 0: break
  if source < 0:
   _fail("sort no legal pour")
   return
  var before_moves: int = int(game.get("moves"))
  var before_source: int = (tubes[source] as Array).size()
  game.call("_pick", source)
  game.call("_pick", target)
  if int(game.get("moves")) != before_moves + 1 or (tubes[source] as Array).size() >= before_source:
   _fail("sort legal pour failed")
   return
  # Let the 0.52-second animation settle before testing undo.
  await create_timer(0.65).timeout
  if bool(game.get("animating")):
   _fail("sort pour animation stuck")
   return
  game.call("_undo")
  if int(game.get("moves")) != before_moves:
   _fail("sort undo did not restore move count")
   return
  action = "legal pour + animation completion + undo"
 elif id == "bubble":
  var board: Array = game.get("board")
  var column := -1
  for x in range(7):
   if int(board[8][x]) < 0:
    column = x
    break
  if column < 0:
   _fail("bubble no available lane")
   return
  var before_shots: int = int(game.get("shots_left"))
  game.call("_shoot", column)
  if int(game.get("shots_left")) != before_shots - 1:
   _fail("bubble shot did not consume shot")
   return
  action = "valid bubble shot + shot counter"
 elif id == "whack":
  game.call("_spawn")
  var slot: int = int(game.get("active_slot"))
  if slot < 0 or slot >= 9:
   _fail("whack target spawn failed")
   return
  # Force a mole rather than a randomly generated decoy for a deterministic hit.
  var decoy_flags: Array = game.get("slot_decoy")
  decoy_flags[slot] = false
  game.set("active_decoy", false)
  var old_hits: int = int(game.get("hits"))
  var old_score: int = int(game.get("score"))
  game.call("_tap", slot)
  if int(game.get("hits")) != old_hits + 1 or int(game.get("score")) <= old_score or int(game.get("active_slot")) != -1:
   _fail("whack target hit failed")
   return
  game.set("seconds_left", 0.001)
  await process_frame
  await process_frame
  if observed.is_empty() or str(observed[0][0]) != "whack":
   _fail("whack timer completion signal missing")
   return
  action = "spawn target + hit scoring + round completion"
 elif id == "snake":
  # Put food one cell ahead, avoiding dependence on random placement.
  var snake_body: Array = game.get("snake")
  var head: Vector2i = snake_body[0]
  var heading: Vector2i = game.get("direction")
  game.set("food", head + heading)
  var old_eaten: int = int(game.get("eaten"))
  var old_score: int = int(game.get("score"))
  game.call("_step")
  if int(game.get("eaten")) != old_eaten + 1 or int(game.get("score")) <= old_score:
   _fail("snake food collection failed")
   return
  game.call("_steer", Vector2i.UP)
  game.call("_step")
  if game.get("direction") != Vector2i.UP or not bool(game.get("playing")):
   _fail("snake queued turn failed")
   return
  action = "food collection + score + directional turn"
 elif id == "dots":
  # Verify the drag contract using an endpoint and an adjacent legal cell.
  var endpoints: Array = game.get("current_endpoints")
  var first: Array = endpoints[0]
  var start := Vector2i(int(first[0]), int(first[1]))
  var finish := Vector2i(int(first[2]), int(first[3]))
  game.call("_touch_cell", start, true)
  if int(game.get("active_color")) != 0 or int(game.get("moves")) != 1:
   _fail("dots endpoint selection failed")
   return
  var chosen := Vector2i(-1, -1)
  for direction in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
   var next: Vector2i = start + direction
   if next.x < 0 or next.y < 0 or next.x >= 5 or next.y >= 5: continue
   var blocked := false
   for i in range(endpoints.size()):
    if i == 0: continue
    var pair: Array = endpoints[i]
    if next == Vector2i(int(pair[0]),int(pair[1])) or next == Vector2i(int(pair[2]),int(pair[3])):
     blocked = true
   if not blocked:
    chosen = next
    break
  if chosen.x < 0:
   _fail("dots no legal adjacent cell")
   return
  game.call("_touch_cell", chosen, false)
  var paths: Array = game.get("paths")
  if (paths[0] as Array).size() != 2 or (paths[0] as Array).back() != chosen:
   _fail("dots legal drag did not extend path")
   return
  game.call("_end_drag")
  if int(game.get("active_color")) != -1:
   _fail("dots drag release failed")
   return
  action = "endpoint selection + legal path extension + drag release"
 elif id == "hopper":
  var old_x: float = (game.get("player") as Vector2).x
  game.call("_set_button", 1, true)
  game.call("_physics_process", 0.05)
  game.call("_set_button", 1, false)
  if (game.get("player") as Vector2).x <= old_x:
   _fail("hopper right steering failed")
   return
  game.call("_game_over")
  if bool(game.get("running")) or not bool(game.get("finished_once")) or not observed.is_empty():
   _fail("hopper fall must not auto-finish")
   return
  game.call("_finish_run")
  if observed.is_empty() or str(observed[0][0]) != "hopper":
   _fail("hopper explicit finish signal missing")
   return
  action = "steering + fall stays in game + explicit finish"
 elif id == "rhythm":
  var notes: Array = game.get("notes")
  if notes.is_empty():
   _fail("rhythm notes missing")
   return
  var first_note: Dictionary = notes[0]
  var lane: int = int(first_note["lane"])
  var hit_time: float = float(first_note["time"])
  game.set("elapsed", hit_time)
  var old_score: int = int(game.get("score"))
  game.call("_hit", lane)
  if int(game.get("hits")) != 1 or int(game.get("score")) <= old_score or int(notes[0]["state"]) != 1:
   _fail("rhythm timed hit failed")
   return
  # Miss a later note using the actual timer update.
  var second_time: float = float(notes[1]["time"])
  game.set("elapsed", second_time + float(game.get("hit_window")) + 0.01)
  game.call("_process", 0.001)
  if int(game.get("misses")) < 1 or int(notes[1]["state"]) != 2:
   _fail("rhythm missed note not counted")
   return
  action = "timed note hit + score + missed note"
 elif id == "dodge":
  var arena: Control = game.get("arena")
  game.call("_move_to", arena.size.x * 0.25)
  if absf(float(game.get("player_x")) - 0.25) > 0.02:
   _fail("dodge player movement failed")
   return
  game.call("_spawn_hazard")
  var hazards: Array = game.get("hazards")
  if hazards.is_empty():
   _fail("dodge hazard spawn failed")
   return
  # Deterministic collision near the player's lane.
  game.set("spawn_clock", 999.0)
  hazards.clear()
  hazards.append({"x":float(game.get("player_x")),"y":0.86})
  game.call("_process", 0.001)
  if bool(game.get("running")) or observed.is_empty() or str(observed[0][0]) != "dodge":
   _fail("dodge collision completion failed")
   return
  action = "player movement + hazard spawn + collision finish"
 elif id == "fruit":
  var arena: Control = game.get("arena")
  game.call("_move_basket", arena.size.x * 0.35)
  if absf(float(game.get("player_x")) - 0.35) > 0.02:
   _fail("fruit basket movement failed")
   return
  game.call("_spawn_object")
  var objects: Array = game.get("objects")
  if objects.is_empty():
   _fail("fruit object spawn failed")
   return
  game.set("spawn_timer", 999.0)
  objects.clear()
  objects.append({"x":float(game.get("player_x")),"y":0.87,"bomb":false,"color":0})
  game.call("_process", 0.001)
  if int(game.get("fruit_caught")) != 1 or int(game.get("score")) < 10 or not objects.is_empty():
   _fail("fruit catch scoring failed")
   return
  objects.append({"x":float(game.get("player_x")),"y":0.87,"bomb":true,"color":0})
  game.call("_process", 0.001)
  if int(game.get("bombs_hit")) != 1 or bool(game.get("running")) or observed.is_empty() or str(observed[0][0]) != "fruit":
   _fail("fruit bomb finish failed")
   return
  action = "basket movement + fruit scoring + bomb finish"
 elif id == "runner":
  game.call("_change_lane", -1)
  if int(game.get("player_lane")) != 0:
   _fail("runner lane change failed")
   return
  game.call("_spawn_object")
  var objects: Array = game.get("objects")
  if objects.is_empty():
   _fail("runner object spawn failed")
   return
  game.set("spawn_timer", 999.0)
  objects.clear()
  objects.append({"lane":0,"y":0.85,"type":"rune","hit":false})
  game.call("_process", 0.001)
  if int(game.get("score")) < 12 or not objects.is_empty():
   _fail("runner rune collection failed")
   return
  objects.append({"lane":0,"y":0.85,"type":"hazard","hit":false})
  game.call("_process", 0.001)
  if bool(game.get("running")) or observed.is_empty() or str(observed[0][0]) != "runner":
   _fail("runner obstacle collision finish failed")
   return
  action = "lane movement + rune collection + obstacle finish"
 elif id == "slide":
  var board: Array = game.get("board")
  var empty: int = board.find(0)
  var neighbors: Array = game.call("_neighbors",empty)
  if neighbors.is_empty():
   _fail("slide missing legal moves")
   return
  var old_moves: int = int(game.get("moves"))
  game.call("_tap",int(neighbors[0]))
  if int(game.get("moves")) != old_moves+1 or (game.get("board") as Array).find(0) != int(neighbors[0]):
   _fail("slide legal move failed")
   return
  action = "legal slide + move counter + empty cell update"
 elif id == "gems":
  var offers: Array = game.get("offers")
  if offers.is_empty():
   _fail("gems missing offers")
   return
  var found := false
  for i in range(offers.size()):
   if int(offers[i]) < 0: continue
   for y in range(8):
    for x in range(8):
     if bool(game.call("_fits",int(offers[i]),x,y)):
      var old_score: int = int(game.get("score"))
      game.call("_select",i)
      game.call("_place",x,y)
      if int(game.get("score")) <= old_score:
       _fail("gems placement did not score")
       return
      found = true
      break
    if found: break
   if found: break
  if not found:
   _fail("gems no legal placement")
   return
  action = "legal shape placement + score increase"
 for i in range(8): await process_frame
 if not is_instance_valid(game):
  _fail("game disappeared after action")
  return
 # Release all scene-owned animations and audio before the scene is destroyed.
 # This is isolated test teardown; production minigame scripts are untouched.
 if id == "rhythm":
  for tween in get_processed_tweens():
   if tween.is_valid():
    tween.kill()
  var players: Array = game.get("note_players")
  for player in players:
   if is_instance_valid(player):
    player.stop()
    player.stream = null
  players.clear()
 holder.queue_free()
 # Wait until queued frees are processed and audio callbacks have had time to settle.
 for i in range(12): await process_frame
 if is_instance_valid(holder):
  _fail("holder was not freed")
  return
 # The coroutine's locals are still alive until it returns; clear references explicitly.
 game = null
 holder = null
 s = null
 print("QA_PASS game=%s level=%d action=%s" % [id,level,action])
 Difficulty.clear_retry_level(id)
 quit(0)
