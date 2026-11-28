on run
	set projectFolder to "/Users/mikatomkuhn/Documents/ChatGPT/art deco game"
	set launcherFile to projectFolder & "/cornertest_b/run.py"
	set logFolder to projectFolder & "/cornertest_b/captures/launcher"
	do shell script "/bin/mkdir -p " & quoted form of logFolder
	do shell script "cd " & quoted form of projectFolder & " && /usr/bin/nohup /opt/homebrew/bin/python3 " & quoted form of launcherFile & " > " & quoted form of (logFolder & "/latest.log") & " 2>&1 < /dev/null &"
end run
