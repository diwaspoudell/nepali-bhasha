"""Signs and uploads without Xcode's automatic signing, whose service refuses App Store Connect keys that work everywhere else.
  sign.py prepare <dir>   makes a certificate and two App Store profiles for this one upload, and Xcode's export options
  sign.py group           makes sure there's an internal TestFlight group with only the account holder in it
  sign.py clean <dir>     removes the certificate and profiles that prepare made, by the IDs it wrote down, and nothing else
Changes the owner's Apple account: run it only after they said yes to it."""
import base64, os, plistlib, subprocess, sys
from appstore import APP, app, ask, get, stop
SSL = "/usr/bin/openssl"; GROUP = "group." + APP; IDS = (APP, APP + ".widgets")

def sh(*a, **k): return subprocess.run(a, check=True, capture_output=True, **k).stdout
def made(d, kind, i):
    with open(d + "/made", "a") as f: f.write(f"{kind} {i}\n")
def prepare(d):
    run = os.environ.get("GITHUB_RUN_NUMBER", "0")
    sh(SSL, "req", "-new", "-newkey", "rsa:2048", "-nodes", "-keyout", d + "/sign.key", "-out", d + "/sign.csr", "-subj", "/CN=Nepali Teacher upload " + run)
    c = ask("certificates", "POST", {"type": "certificates", "attributes": {"certificateType": "DISTRIBUTION", "csrContent": open(d + "/sign.csr").read()}})["data"]; made(d, "certificates", c["id"])
    open(d + "/sign.cer", "wb").write(base64.b64decode(c["attributes"]["certificateContent"]))
    sh(SSL, "x509", "-inform", "DER", "-in", d + "/sign.cer", "-out", d + "/sign.pem")
    sh(SSL, "pkcs12", "-export", "-inkey", d + "/sign.key", "-in", d + "/sign.pem", "-out", d + "/sign.p12", "-passout", "env:P12_PASSWORD")
    ids = {x["attributes"]["identifier"]: x["id"] for x in get("bundleIds", limit=200)["data"]}; names = {}; os.makedirs(d + "/profiles")
    for b in IDS:
        names[b] = f"Nepali Teacher upload {run} {b.split('.')[-1]}"
        p = ask("profiles", "POST", {"type": "profiles", "attributes": {"name": names[b], "profileType": "IOS_APP_STORE"}, "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": ids[b]}}, "certificates": {"data": [{"type": "certificates", "id": c["id"]}]}}})["data"]; made(d, "profiles", p["id"])
        raw = base64.b64decode(p["attributes"]["profileContent"]); i, j = raw.index(b"<?xml"), raw.index(b"</plist>") + 8; x = plistlib.loads(raw[i:j])
        if GROUP not in x["Entitlements"].get("com.apple.security.application-groups", []): stop(f"The App ID {b} isn't linked to the App Group {GROUP} yet. That's done by hand: Certificates, Identifiers & Profiles > Identifiers > the App ID > App Groups > Configure.")
        open(f"{d}/profiles/{x['UUID']}.mobileprovision", "wb").write(raw)
    plistlib.dump({"method": "app-store-connect", "destination": "export", "signingStyle": "manual", "signingCertificate": "Apple Distribution", "teamID": os.environ["TEAM_ID"], "provisioningProfiles": names, "testFlightInternalTestingOnly": True, "manageAppVersionAndBuildNumber": False}, open(d + "/options.plist", "wb"))
    print("Made a certificate and two profiles for this upload.")
def group():
    a = app(); g = [x for x in get("betaGroups", **{"filter[app]": a, "limit": 50})["data"] if x["attributes"].get("isInternalGroup")]
    if g: return print("There is an internal TestFlight group.")
    me = [u["attributes"] for u in get("users", limit=200)["data"] if "ACCOUNT_HOLDER" in u["attributes"]["roles"]]
    if len(me) != 1: stop("Can't tell who the account holder is, so the internal TestFlight group has to be made by hand.")
    n = ask("betaGroups", "POST", {"type": "betaGroups", "attributes": {"name": "Owner", "isInternalGroup": True, "hasAccessToAllBuilds": True}, "relationships": {"app": {"data": {"type": "apps", "id": a}}}})["data"]["id"]
    ask("betaTesters", "POST", {"type": "betaTesters", "attributes": {"email": me[0]["username"], "firstName": me[0]["firstName"], "lastName": me[0]["lastName"]}, "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": n}]}}})
    print("Made an internal TestFlight group with only the account holder in it.")
def clean(d):
    if not os.path.exists(d + "/made"): return
    for l in reversed(open(d + "/made").read().split("\n")):
        if l: kind, i = l.split(); ask(f"{kind}/{i}", "DELETE")
    print("Removed the certificate and profiles that were made for this upload.")
if __name__ == "__main__": {"prepare": prepare, "group": group, "clean": clean}[sys.argv[1]](*sys.argv[2:])
