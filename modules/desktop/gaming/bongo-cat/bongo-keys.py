# Never log or pass on anything about the real key or button, scancodes included.
import fcntl
import os
import random
import selectors
import struct
from collections import deque

from evdev import InputDevice, UInput, ecodes
from inotify_simple import INotify, flags

# Must stay unassigned, above the console keymap (0xff) and in the range the game counts (0x160-0x21f).
NEUTRAL = range(0x1C4, 0x1D0)
# The game looks for these: declare them, never send them.
KEYBOARD = {ecodes.KEY_A, ecodes.KEY_SPACE}
# Left, middle and right are the only ones that the game does not count twice in X11 windows.
CLICK = ecodes.BTN_LEFT
BUTTONS = range(ecodes.BTN_LEFT, ecodes.BTN_TASK + 1)
EVIOCSMASK = 0x40104593

# One report lists its keys in a fixed order, which would show.
shuffle = random.SystemRandom().shuffle


class Relay:
    def __init__(self):
        self.out = UInput({ecodes.EV_KEY: [*KEYBOARD, *NEUTRAL, CLICK]}, name="bongo-keys")
        self.free = deque(NEUTRAL)

    def send(self, changes, held):
        changes = list(changes.items())
        shuffle(changes)
        for key, down in changes:
            if down and key not in held and self.free:
                held[key] = self.free.popleft()
                self.out.write(ecodes.EV_KEY, held[key], 1)
            elif not down and key in held:
                code = held.pop(key)
                self.out.write(ecodes.EV_KEY, code, 0)
                self.free.append(code)
        self.out.syn()

    def click(self):
        for down in (1, 0):
            self.out.write(ecodes.EV_KEY, CLICK, down)
            self.out.syn()


class Input:
    def __init__(self, device, relay):
        self.device = device
        self.relay = relay
        self.changes = {}
        self.held = {}

    def release_all(self):
        self.changes.clear()
        self.relay.send(dict.fromkeys(self.held, False), self.held)

    def read(self):
        for event in self.device.read():
            if event.type == ecodes.EV_KEY and event.code in BUTTONS:
                if event.value == 1:
                    self.relay.click()
            elif event.type == ecodes.EV_KEY and event.value != 2 and not ecodes.BTN_MISC <= event.code < ecodes.KEY_OK:
                self.changes[event.code] = event.value == 1
            elif event.type == ecodes.EV_SYN and event.code == ecodes.SYN_DROPPED:
                self.release_all()
            elif event.type == ecodes.EV_SYN and self.changes:
                self.relay.send(self.changes, self.held)
                self.changes.clear()


def open_input(name):
    # Skips uinput devices, or the service would read its own.
    if "/devices/virtual/input/" in os.path.realpath(f"/sys/class/input/{name}"):
        return None
    try:
        device = InputDevice(f"/dev/input/{name}")
        keys = device.capabilities().get(ecodes.EV_KEY, [])
        if KEYBOARD <= set(keys) or ecodes.BTN_LEFT in keys:
            # An empty mask: the kernel keeps movement and scancodes to itself.
            for kind in (ecodes.EV_REL, ecodes.EV_ABS, ecodes.EV_MSC):
                fcntl.ioctl(device, EVIOCSMASK, struct.pack("IIQ", kind, 0, 0))
            return device
        device.close()
    except OSError:
        pass
    return None


def main():
    relay = Relay()
    inputs = {}
    selector = selectors.DefaultSelector()

    def add(name):
        if name.startswith("event") and name not in inputs and (device := open_input(name)):
            inputs[name] = Input(device, relay)
            selector.register(device, selectors.EVENT_READ, name)

    watch = INotify()
    watch.add_watch("/dev/input", flags.CREATE | flags.ATTRIB)
    selector.register(watch, selectors.EVENT_READ)
    for name in os.listdir("/dev/input"):
        add(name)

    while True:
        ready = [key for key, _ in selector.select()]
        # New devices last: they can reuse the name of one just unplugged.
        for key in sorted(ready, key=lambda key: key.fileobj is watch):
            if key.fileobj is watch:
                for event in watch.read():
                    add(event.name)
                continue
            try:
                inputs[key.data].read()
            except OSError:
                selector.unregister(key.fileobj)
                inputs.pop(key.data).release_all()
                key.fileobj.close()


main()
