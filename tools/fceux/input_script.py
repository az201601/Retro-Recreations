"""Input schedules for headless runs.

Format (one schedule per player, comma-separated holds):

    "60-61:START, 120:A, 200-260:B+RIGHT"

Each item is `STARTFRAME[-ENDFRAME]:BTN[+BTN...]` (frames count from 0 at
power-on; ranges are inclusive). Button names: A B SELECT START UP DOWN
LEFT RIGHT. Frames not covered press nothing. Whitespace is ignored.

    parse("60-61:START") -> {60: {"START"}, 61: {"START"}}
    expand(schedule, nframes) -> [set(), ...] one set of buttons per frame
"""
BUTTONS = ("A", "B", "SELECT", "START", "UP", "DOWN", "LEFT", "RIGHT")


def parse(spec):
    sched = {}
    if not spec or not spec.strip():
        return sched
    for item in spec.split(","):
        item = item.strip()
        if not item:
            continue
        try:
            frames, btns = item.split(":")
        except ValueError:
            raise ValueError("bad input item %r (want F[-F]:BTN[+BTN])" % item)
        frames = frames.strip()
        if "-" in frames:
            lo, hi = frames.split("-", 1)
            lo, hi = int(lo), int(hi)
        else:
            lo = hi = int(frames)
        if lo < 0 or hi < lo:
            raise ValueError("bad frame range %r" % frames)
        names = set()
        for b in btns.split("+"):
            b = b.strip().upper()
            if b not in BUTTONS:
                raise ValueError("bad button %r (want one of %s)" % (b, "/".join(BUTTONS)))
            names.add(b)
        for f in range(lo, hi + 1):
            sched.setdefault(f, set()).update(names)
    return sched


def expand(spec_or_sched, nframes):
    sched = parse(spec_or_sched) if isinstance(spec_or_sched, str) else spec_or_sched
    return [set(sched.get(f, ())) for f in range(nframes)]
