
# For Libreelec/Lakka, note that we need to add system paths
# import sys
# sys.path.append('/storage/.kodi/addons/virtual.rpi-tools/lib')
import gpiod
import os
import time

# This function is the thread that monitors activity in our shutdown pin
# The pulse width is measured, and the corresponding shell command will be issued

def argonpowerbutton_monitor(writeq):

	try:
		# Updated to use new gpiod API (version 2.x)
		# Pin Assignments
		LINE_SHUTDOWN=4

		# Create line request using new API
		request = gpiod.request_lines(
			"/dev/gpiochip0",
			consumer="argon",
			config={
				LINE_SHUTDOWN: gpiod.LineSettings(
					direction=gpiod.line.Direction.INPUT,
					edge_detection=gpiod.line.Edge.BOTH
				)
			}
		)

		while True:
			if request.wait_edge_events(timeout=10.0):
				events = request.read_edge_events()

				for event in events:
					if event.event_type == gpiod.EdgeEvent.Type.RISING_EDGE:
						# Time pulse data - count cycles while pin is high
						pulsetime = 1
						while request.get_value(LINE_SHUTDOWN) == gpiod.line.Value.ACTIVE:
							time.sleep(0.01)
							pulsetime += 1

						if pulsetime >=2 and pulsetime <=3:
							# Reboot action
							writeq.put("OLEDSTOP")
							os.system("reboot")
							break
						elif pulsetime >=4 and pulsetime <=5:
							# Shutdown action
							writeq.put("OLEDSTOP")
							os.system("shutdown now -h")
							break
						elif pulsetime >=6 and pulsetime <=7:
							# OLED switch action
							writeq.put("OLEDSWITCH")

		request.release()
	except Exception:
		writeq.put("ERROR")


def argonpowerbutton_monitorswitch(writeq):

	try:
		# Updated to use new gpiod API (version 2.x)
		# Pin Assignments
		LINE_SHUTDOWN=4

		# Create line request using new API
		request = gpiod.request_lines(
			"/dev/gpiochip0",
			consumer="argon",
			config={
				LINE_SHUTDOWN: gpiod.LineSettings(
					direction=gpiod.line.Direction.INPUT,
					edge_detection=gpiod.line.Edge.BOTH
				)
			}
		)

		while True:
			if request.wait_edge_events(timeout=10.0):
				events = request.read_edge_events()

				for event in events:
					if event.event_type == gpiod.EdgeEvent.Type.RISING_EDGE:
						# Time pulse data - count cycles while pin is high
						pulsetime = 1
						while request.get_value(LINE_SHUTDOWN) == gpiod.line.Value.ACTIVE:
							time.sleep(0.01)
							pulsetime += 1

						if pulsetime >= 10:
							writeq.put("OLEDSWITCH")

		request.release()
	except Exception:
		writeq.put("ERROR")
