on run
	my launchDistrict()
end run

-- Keep launch variables local so repeated runs do not rewrite the signed app.
on launchDistrict()
	set projectFolder to (system attribute "HOME") & "/Documents/ChatGPT/art deco game"
	set launcherFile to projectFolder & "/cornertest_b/run.py"
	set logFolder to projectFolder & "/cornertest_b/captures/launcher"
	do shell script "/bin/mkdir -p " & quoted form of logFolder
	set sceneOption to do shell script "if test -f " & quoted form of (projectFolder & "/lantern/scene.gd") & "; then /bin/echo --scene=lantern; fi"
	do shell script "cd " & quoted form of projectFolder & " && /usr/bin/nohup /opt/homebrew/bin/python3 " & quoted form of launcherFile & " " & sceneOption & " > " & quoted form of (logFolder & "/latest.log") & " 2>&1 < /dev/null &"
end launchDistrict
