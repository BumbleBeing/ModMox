extends GutHookScript
## GUT's post-run script (.gutconfig.json and tools/test.sh name it), run once every test of
## a process has run: it takes what the run would otherwise leave for Godot to count as
## leaked when it quits (conventions, "The run ends clean").


func run() -> void:
	# The art asked for on worker threads for faces that were never made.
	ArtLibrary.take_shared_requests()
