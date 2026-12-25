#!/usr/bin/env python3
"""The learner's answers in, the order of the course out. check.py walks every order this can produce, with the real lines.
The phone's model only talks and fills in these fields. These rules, not the model, build the course."""
import itertools
CORE = [1, 2, 3, 4]                       # everyone starts here: the quick daily call
TOPICS = {                                # what a learner can want -> the unit that serves it
 "everyone at home": 5, "showing my life": 6, "food and cooking": 7, "their week and mine": 8,
 "health and feelings": 9, "children": 10, "visits and plans": 11}
DEFAULT = [5, 6, 7, 8, 9, 10, 11]
FINAL, FINAL_NEEDS = 12, {5, 8, 11}       # the whole catch-up

def path(purpose="family", first="adult", how="calls", wants=(), weeks=None, knows="nothing", they_say="not sure"):
    """Every argument has a default, so a learner who says nothing gets the family course in full."""
    want = [TOPICS[w] for w in wants]
    if weeks is not None and weeks <= 10:                 # a date: plans first, then what a visit needs most
        want = [11] + want + [7, 5]
    elif how == "visits": want = want + [7, 5]            # face to face: food, then dinner, straight after what they asked for
    elif how == "both": want = want + [7]
    if first == "child": want = [10] + want               # the first person is a child: their unit opens the choice
    rest = list(dict.fromkeys(want + DEFAULT))
    done, out = 0, []
    for u in rest:
        out.append(u); done = {*out}
        if FINAL not in out and FINAL_NEEDS <= done and len([x for x in out if x != FINAL]) >= max(3, len(set(want))): out.append(FINAL)
    if out[-1] != FINAL: out.remove(FINAL); out.append(FINAL)   # it always closes the course; a shorter version of it runs weekly
    return dict(units=CORE + out, dinner_after=7, form="timi" if first == "child" or they_say == "timi" else "tapai",
                open_as="call" if how != "visits" else "visit", ready=purpose in ("family", "friends"),
                start="placement call" if knows != "nothing" else "call 1")

def answers():
    """Every set of answers the setup can end with."""
    wants = [()] + [p for k in (1, 2, 3) for p in itertools.permutations(TOPICS, k)]
    for p, a, h, w, d, k, t in itertools.product(("family", "travel"), ("adult", "child"), ("calls", "visits", "both"), wants, (None, 2, 10, 20), ("nothing", "some"), ("timi", "not sure")):
        yield dict(purpose=p, first=a, how=h, wants=w, weeks=d, knows=k, they_say=t)
