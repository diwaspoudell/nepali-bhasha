# TestFlight

The workflow **TestFlight** uploads a build, for the owner's own testers only, and only when the owner
starts it by hand. Builds are marked "TestFlight Internal Only", so they can't reach outside testers or the App Store.

## What the owner has to supply, once

**In the Apple developer account** (Certificates, Identifiers & Profiles > Identifiers)

1. An App Group: `group.com.diwaspoudel.nepalibhasha`
2. An App ID: `com.diwaspoudel.nepalibhasha`, with App Groups turned on and that group chosen
3. An App ID: `com.diwaspoudel.nepalibhasha.widgets`, the same way

**In App Store Connect**

4. Any agreement that's waiting under Business. Apple blocks new apps until it's signed.
5. A new app: platform iOS, the name `Nepali Teacher`, primary language, the bundle ID from step 2, and a SKU of your
   choice, such as `nepalibhasha`. If Apple says the name is taken, add a word to it there. The name under the icon comes
   from the app itself and stays Nepali Teacher.
6. An API key with the role Admin. If you already have one, use it. Otherwise: Users and Access > Integrations > App Store Connect API > Team Keys, role **Admin**. Apple's cloud signing
   refuses lesser roles. An Admin key can change the whole account, so keep the file safe and revoke the key when it's no
   longer needed. It can be downloaded only once.
7. In the app's TestFlight tab: an internal group with yourself in it. Then install the TestFlight app on the iPhone.

**In the GitHub repo** (Settings > Environments > New environment, named exactly `testflight`)

8. Required reviewers: yourself. Deployment branches: only `ios-app`.
9. Four environment secrets, not repository secrets:

| Name | What goes in it |
| --- | --- |
| `ASC_KEY_ID` | the key's ID, from step 6 |
| `ASC_ISSUER_ID` | the issuer ID shown above the keys |
| `ASC_KEY_P8` | everything inside the downloaded .p8 file |
| `APPLE_TEAM_ID` | the team ID, under Membership details |

The run first asks App Store Connect whether the key works and the app and both App IDs are there, and names what's missing.
Xcode 27 signs it with a certificate that Apple keeps in your account. If Apple refuses that, tick `own_certificate`: it then
makes a certificate and two profiles for that one upload, and removes them again.
After the upload it waits until Apple has processed the build.

The build uses Xcode 27 and the iOS 27 kit, which Apple asks for from April 2027. The app still runs on iOS 26: the archive
step stops if either is not so.

Never put any of these in a file, an issue or a chat.

## Uploading

Actions > TestFlight > Run workflow > branch `ios-app`, then approve it. Apple takes a few minutes to process a build. Add it
to the internal group, and the iPhone gets it. A build works for 90 days.

## Without any keys

On a Mac with Xcode 27 the owner can skip steps 6, 8 and 9: run `xcodegen generate`, open the project, choose their team, and
use Product > Archive > Distribute App > TestFlight Internal Only. To only try it, plug in the iPhone and press Run, which
needs none of the steps in App Store Connect.

## Why this is safe in a public repo

- It starts by hand only, on `ios-app` only, by the owner only. Pull requests and forks never start it.
- The keys belong to the environment, which waits for the owner's approval. Other workflows can't see them.
- Building happens before the keys are loaded. Only the last step sees them, in a folder that's deleted after it.
- Its only actions are GitHub's own, to hand the build from one Mac to the other, and the app has no outside packages.

## What has been tried

One build reached the owner's own TestFlight on 25 December 2026, made with the iOS 26 kit and signed by Xcode 27 with Apple's
cloud certificate. `HANDOFF.md` says which builds came after it. `own_certificate` has never been used: ask the owner first.
