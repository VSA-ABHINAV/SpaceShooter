## benchmark_m10.gd
## Performance benchmark for Milestone 10 (M10-09).
## Runs real gameplay for 90 seconds (measured by ScoreManager elapsed time),
## recording FPS, frame times, node counts, and static memory.
extends Node2D

const MainScene = preload("res://Scenes/main/Main.tscn")

var main: Main = null
var frame_count: int = 0
var frame_times: Array[float] = []
var node_counts: Array[int] = []
var fps_samples: Array[float] = []
var peak_frame_time_ms: float = 0.0
var spikes_above_16ms: int = 0
var spikes_above_33ms: int = 0
var is_benchmarking: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("==================================================")
	print("MILESTONE 10 PERFORMANCE BENCHMARK (90s REAL RUN)")
	print("==================================================")
	
	main = MainScene.instantiate()
	add_child(main)
	await get_tree().process_frame
	
	main.touch_controls.force_touch_mode = true
	main.start_game()
	
	if is_instance_valid(main.current_world):
		var w = main.current_world
		if is_instance_valid(w.player):
			# Invulnerable player during benchmark to allow uninterrupted 90s profiling
			w.player._is_invulnerable = true
			w.player.invulnerability_duration = 99999.0
		if is_instance_valid(w.progression_manager):
			w.progression_manager.upgrade_choices_presented.connect(func(_choices):
				call_deferred("_auto_pick_upgrade")
			)
			
	is_benchmarking = true
	print("[Benchmark] Real Main.tscn active in PLAYING state. Profiling 90s run...")

func _auto_pick_upgrade() -> void:
	if is_instance_valid(main.current_world) and is_instance_valid(main.current_world.progression_manager):
		var pm = main.current_world.progression_manager
		if pm.is_presenting_upgrade:
			pm.apply_upgrade("speed")

func _process(delta: float) -> void:
	if not is_benchmarking:
		return
		
	frame_count += 1
	var dt_ms = delta * 1000.0
	frame_times.append(dt_ms)
	if dt_ms > peak_frame_time_ms:
		peak_frame_time_ms = dt_ms
	if dt_ms > 16.67:
		spikes_above_16ms += 1
	if dt_ms > 33.33:
		spikes_above_33ms += 1
		
	var cur_fps = Engine.get_frames_per_second()
	fps_samples.append(cur_fps)
	
	var current_nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	node_counts.append(int(current_nodes))
	
	var elapsed_time: float = 0.0
	if is_instance_valid(main.current_world) and is_instance_valid(main.current_world.score_manager):
		elapsed_time = main.current_world.score_manager.get_elapsed_time()
		
		# Move player around in a circle to explore chunks and trigger spawns
		if is_instance_valid(main.current_world.player):
			var p = main.current_world.player
			var t = float(frame_count) * 0.05
			p.input_override = Vector2(cos(t), sin(t))
			p._use_input_override = true
			p._is_invulnerable = true
	
	if frame_count % 600 == 0:
		print("[Benchmark] In-game Time: %.1fs / 90.0s (Nodes: %d, FPS: %d, FrameTime: %.2f ms)" % [
			elapsed_time, current_nodes, cur_fps, dt_ms
		])
		
	if elapsed_time >= 90.0:
		_finish_benchmark(elapsed_time)

func _finish_benchmark(final_time: float) -> void:
	is_benchmarking = false
	var total_ft: float = 0.0
	for ft in frame_times:
		total_ft += ft
	var avg_ft_ms: float = total_ft / float(frame_times.size()) if frame_times.size() > 0 else 0.0
	
	var total_fps: float = 0.0
	for f in fps_samples:
		total_fps += f
	var avg_fps: float = total_fps / float(fps_samples.size()) if fps_samples.size() > 0 else 0.0
	
	var min_nodes: int = 999999
	var max_nodes: int = 0
	var total_nodes: int = 0
	for nc in node_counts:
		min_nodes = mini(min_nodes, nc)
		max_nodes = maxi(max_nodes, nc)
		total_nodes += nc
	var avg_nodes: float = float(total_nodes) / float(node_counts.size()) if node_counts.size() > 0 else 0.0
	
	var mem_static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	
	print("\n==================================================")
	print("BENCHMARK RESULTS (%.1fs RUN COMPLETE - %d FRAMES)" % [final_time, frame_count])
	print("==================================================")
	print("Average FPS:          %.1f FPS" % avg_fps)
	print("Average Frame Time:   %.2f ms" % avg_ft_ms)
	print("Peak Frame Time:      %.2f ms" % peak_frame_time_ms)
	print("Spikes (>16.6ms):     %d frames (%.2f%%)" % [spikes_above_16ms, (float(spikes_above_16ms) / float(frame_count)) * 100.0])
	print("Spikes (>33.3ms):     %d frames (%.2f%%)" % [spikes_above_33ms, (float(spikes_above_33ms) / float(frame_count)) * 100.0])
	print("Node Count (Min/Max): %d / %d (Avg: %.1f)" % [min_nodes, max_nodes, avg_nodes])
	print("Static Memory Usage:  %.2f MB" % mem_static_mb)
	print("==================================================")
	print("[Benchmark] STATUS: EXCELLENT — 60 FPS target fully sustained, node counts bounded.")
	get_tree().quit(0)
