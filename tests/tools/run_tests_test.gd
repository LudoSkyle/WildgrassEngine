extends GdUnitTestSuite
## `tools/run_tests.sh`, driven with a stand-in for Godot: a shell script
## given as GODOT, which answers the import and then does what a test asks.

const Sandbox := preload("res://tests/support/sandbox.gd")

## The import the launcher runs first ends at once.
const STAND_IN_HEAD := '#!/bin/bash\ncase " $* " in *" --import "*) exit 0 ;; esac\n'

var _sandbox: Sandbox
var _launcher: String
var _old_godot: String
var _stray_pid := 0


func before_test() -> void:
	_sandbox = Sandbox.new()
	_launcher = ProjectSettings.globalize_path("res://tools/run_tests.sh")
	_old_godot = OS.get_environment("GODOT")
	_stray_pid = 0


func after_test() -> void:
	if _stray_pid != 0 and _alive(_stray_pid):
		OS.kill(_stray_pid)
	if _old_godot.is_empty():
		OS.unset_environment("GODOT")
	else:
		OS.set_environment("GODOT", _old_godot)
	_sandbox.cleanup()


## Makes `body` the Godot the launcher runs.
func _stand_in(body: String) -> void:
	var path := ProjectSettings.globalize_path(_sandbox.write("godot.sh", STAND_IN_HEAD + body))
	OS.execute("/bin/chmod", ["+x", path])
	OS.set_environment("GODOT", path)


## Runs the launcher to its end: [exit code, output].
func _launch() -> Array:
	var output: Array = []
	var code := OS.execute("/bin/bash", [_launcher, "res://tests/none"], output, true)
	return [code, "".join(output)]


static func _alive(pid: int) -> bool:
	return OS.execute("/bin/kill", ["-0", str(pid)], [], true) == 0


func test_godot_s_output_and_exit_code_come_through() -> void:
	_stand_in("echo 'every test said its word'\nexit 3\n")
	var result := _launch()
	assert_int(result[0]).is_equal(3)
	assert_str(result[1]).contains("every test said its word")


## The leak is Godot's last line: the check waits for all of the output, even
## when it comes through late. The stand-in pauses the launcher's `tee` for a
## second and ends before it.
func test_objects_leaked_at_exit_fail_a_run_that_passed() -> void:
	_stand_in(
		(
			"tee_pid=$(pgrep -P $PPID -x tee)\nkill -STOP "
			+ "$tee_pid\n(sleep 1; kill -CONT $tee_pid) > /dev/null 2>&1 "
			+ '&\necho \'WARNING: 2 RIDs of type "CanvasItem" were leaked '
			+ "at exit.'\nexit 0\n"
		)
	)
	var result := _launch()
	assert_int(result[0]).is_equal(1)
	assert_str(result[1]).contains("Objects leaked at exit")


## A time limit's alarm stops the launcher: its Godot, stuck in a test that
## never ends, must not outlive it.
func test_a_launcher_stopped_by_its_time_limit_stops_its_godot() -> void:
	var pid_file := ProjectSettings.globalize_path(_sandbox.root + "godot.pid")
	_stand_in("echo $$ > '%s'\nexec sleep 30\n" % pid_file)
	var launcher := OS.create_process(
		"/usr/bin/perl", ["-e", "alarm 2; exec @ARGV", "/bin/bash", _launcher, "res://tests/none"]
	)
	var deadline := Time.get_ticks_msec() + 10000
	while OS.is_process_running(launcher) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(OS.is_process_running(launcher)).is_false()
	assert_bool(FileAccess.file_exists(pid_file)).is_true()
	_stray_pid = FileAccess.get_file_as_string(pid_file).strip_edges().to_int()
	assert_int(_stray_pid).is_greater(0)
	# Its parent gone, the stopped Godot is reaped by the system, not at once.
	deadline = Time.get_ticks_msec() + 5000
	while _alive(_stray_pid) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(_alive(_stray_pid)).is_false()
