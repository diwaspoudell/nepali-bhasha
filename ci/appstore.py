"""Asks App Store Connect, with the owner's key, whether the setup is there, and later whether a build is ready. It only reads,
except for fix, which changes the owner's Apple account: run that only after they said yes to it.
It never prints a key, an ID or a name, because the log of this repo is public.
  appstore.py check          is there an app, and are both App IDs there with App Groups on?
  appstore.py fix            adds the App ID for the app, turns App Groups on for both, and gives the app entry its bundle ID
  appstore.py wait <build>   waits until Apple has processed that build
KEY_ID, ISSUER_ID and KEY_FILE come from the environment."""
import base64, json, os, re, subprocess, sys, time, urllib.error, urllib.parse, urllib.request
APP = "com.diwaspoudel.nepalibhasha"

def b64(b): return base64.urlsafe_b64encode(b).rstrip(b"=").decode()
def raw(der):  # openssl writes the signature's two numbers as ASN.1, a token wants them as 32 bytes each
    i, out = 2 + (der[1] & 127 if der[1] > 127 else 0), b""
    for _ in range(2):
        n = der[i + 1]; out += der[i + 2:i + 2 + n].lstrip(b"\0").rjust(32, b"\0"); i += 2 + n
    return out
def token():
    now = int(time.time()); t = ".".join(b64(json.dumps(x).encode()) for x in ({"alg": "ES256", "kid": os.environ["KEY_ID"], "typ": "JWT"}, {"iss": os.environ["ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}))
    p = subprocess.run(["openssl", "dgst", "-sha256", "-sign", os.environ["KEY_FILE"]], input=t.encode(), capture_output=True)
    if p.returncode: stop("The key in ASC_KEY_P8 can't be read. It has to be the whole .p8 file.")
    return t + "." + b64(raw(p.stdout))
def stop(why): print("::error::" + why); sys.exit(1)
def get(path, **q): return ask(path + "?" + urllib.parse.urlencode(q))
def ask(path, how="GET", data=None):
    r = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, method=how, data=data and json.dumps({"data": data}).encode(), headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try: body = urllib.request.urlopen(r, timeout=30).read(); return json.loads(body) if body else {}
    except urllib.error.HTTPError as e:
        try: why = "; ".join(x.get("title", "") + " " + x.get("detail", "") for x in json.load(e)["errors"])
        except Exception: why = ""
        if e.code == 401: stop("Apple doesn't accept the key. ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8 have to belong together, and the key has to be a Team key that wasn't revoked. " + why)
        stop(f"Apple answered {e.code} for {path}. {why}")

def can(path, **q):
    r = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path + "?" + urllib.parse.urlencode(q), headers={"Authorization": "Bearer " + token()})
    try: urllib.request.urlopen(r, timeout=30).close(); return True
    except urllib.error.HTTPError as e: print(f"{path}: {e.code}"); return False
def app():
    a = [x for x in get("apps", **{"filter[bundleId]": APP})["data"] if x["attributes"]["bundleId"] == APP]
    return a[0]["id"] if a else None
def check():
    all = get("bundleIds", limit=200)["data"]; ids = {x["attributes"]["identifier"]: x["id"] for x in all}; bad = []
    team = [x["attributes"].get("seedId") for x in all if x["attributes"]["identifier"] == APP]
    want = os.environ.get("TEAM_ID", ""); shape = "ten letters and digits, as it should be" if re.fullmatch("[A-Z0-9]{10}", want) else "not the ten capital letters and digits of a team ID"
    print("APPLE_TEAM_ID is " + shape + ("" if not team or not team[0] else ", and it's the team these App IDs belong to" if team[0] == want else ", but these App IDs belong to another team"))
    if team and team[0] and team[0] != want: bad.append("the right APPLE_TEAM_ID")
    # only an Admin key may read the team's list of users; what's in it is never looked at
    print("The key's role is Admin" if can("users", limit=1) else "::warning::The key's role is lower than Admin, and Apple's cloud signing needs Admin.")
    print("Certificates in the account: " + (", ".join(sorted(x["attributes"]["certificateType"] for x in get("certificates", limit=100)["data"])) or "none"))
    apps = [x["attributes"]["bundleId"] for x in get("apps", limit=200)["data"]]
    # only what belongs to this app may show in a public log
    for what, found in (("App ID", ids), ("app in App Store Connect with the bundle ID", apps)):
        for x in sorted(found):
            if "nepali" in x.lower(): print(f"There is an {what} {x}")
    for b in (APP, APP + ".widgets"):
        if b not in ids: bad.append(f"the App ID {b}"); continue
        if not any(c["attributes"]["capabilityType"] == "APP_GROUPS" for c in get(f"bundleIds/{ids[b]}/bundleIdCapabilities")["data"]): bad.append(f"App Groups on the App ID {b}")
    a = app()
    if not a: bad.append(f"an app in App Store Connect with the bundle ID {APP}")
    elif not any(g["attributes"].get("isInternalGroup") for g in get("betaGroups", **{"filter[app]": a, "limit": 50})["data"]): print("::warning::The app has no internal TestFlight group yet, so nobody will be offered the build.")
    if bad: stop("The key works. Missing: " + "; ".join(bad) + ".")
    print("The key works, and the app and both App IDs are there.")
def fix():
    ids = {x["attributes"]["identifier"]: x["id"] for x in get("bundleIds", limit=200)["data"]}
    for b, name in ((APP, "Nepali Teacher"), (APP + ".widgets", "Nepali Teacher widgets")):
        if b not in ids:
            ids[b] = ask("bundleIds", "POST", {"type": "bundleIds", "attributes": {"identifier": b, "name": name, "platform": "IOS"}})["data"]["id"]; print(f"Added the App ID {b}")
        if not any(c["attributes"]["capabilityType"] == "APP_GROUPS" for c in get(f"bundleIds/{ids[b]}/bundleIdCapabilities")["data"]):
            ask("bundleIdCapabilities", "POST", {"type": "bundleIdCapabilities", "attributes": {"capabilityType": "APP_GROUPS"}, "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": ids[b]}}}}); print(f"Turned App Groups on for {b}")
    if app(): return
    wrong = [x["id"] for x in get("apps", limit=200)["data"] if x["attributes"]["bundleId"] == "group." + APP] # the App Group's name was put in as the bundle ID
    if len(wrong) != 1: stop("There's no app entry to correct.")
    ask("apps/" + wrong[0], "PATCH", {"type": "apps", "id": wrong[0], "attributes": {"bundleId": APP}}); print(f"The app entry now has the bundle ID {APP}")
def wait(build):
    a = app(); end = time.time() + 20 * 60; last = ""
    while time.time() < end:
        d = get("builds", **{"filter[app]": a, "filter[version]": build, "limit": 5})["data"]; s = d[0]["attributes"]["processingState"] if d else "not listed yet"
        if s != last: print(f"Build {build}: {s}", flush=True); last = s
        if s == "VALID": return print(f"Build {build} is ready in TestFlight" + (", for internal testers only." if d[0]["attributes"].get("buildAudienceType") == "INTERNAL_ONLY" else "."))
        if s in ("FAILED", "INVALID"): stop(f"Apple turned build {build} down: {s}.")
        time.sleep(30)
    print(f"::warning::Apple is still processing build {build}."); sys.exit(3)
if __name__ == "__main__": {"check": check, "fix": fix, "wait": wait}[sys.argv[1]](*sys.argv[2:])
