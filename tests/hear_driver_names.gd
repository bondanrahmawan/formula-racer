extends SceneTree

# Not a test: says every driver name aloud with the race engineer's Windows voice, so the
# respellings in team_grid.gd SPOKEN can be tuned by ear. Prints each name as it is said.
# godot --headless --path . --quit-after 600 -s tests/hear_driver_names.gd
const Teams := preload("res://src/data/team_grid.gd")

func _initialize() -> void:
	if OS.get_name()!="Windows":
		print("The race engineer's voice helper runs on Windows only.")
		quit(1)
		return
	# The same voice the engineer's helper picks: the first enabled English one.
	var script := "Add-Type -AssemblyName System.Speech;$s=New-Object System.Speech.Synthesis.SpeechSynthesizer;$v=$s.GetInstalledVoices()|Where-Object{$_.Enabled -and $_.VoiceInfo.Culture.Name -like 'en*'}|Select-Object -First 1;if($v){$s.SelectVoice($v.VoiceInfo.Name)};'Voice: '+$s.Voice.Name"
	for pair: Array in Teams.DRIVERS:
		for name: String in pair:
			var said := Teams.spoken(name)
			script += ";'%s';$s.Speak('%s')" % [(name if said==name else "%s  (said as %s)" % [name,said]).replace("'","''"),said.replace("'","''")]
	var output := []
	OS.execute("powershell.exe",["-NoProfile","-NonInteractive","-Command",script],output,true)
	for line: String in output: print(line.strip_edges())
	quit()
