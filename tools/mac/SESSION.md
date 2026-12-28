# What a session on the owner's Mac does

The owner on 28 December: "just start using local mac". So the Mac takes over what waits for hours on GitHub's Macs. Read `AGENTS.md` and `HANDOFF.md` first. In this order, and write down what came out after each step.

**Limits.** Work only in a fresh clone (`git clone -b free-talk https://github.com/diwaspoudell/nepali-bhasha.git nepali-bhasha-mac`), on the branch `free-talk`. Nothing is installed (Homebrew, Xcode parts, simulators) before the owner said yes to that one
thing. No signing, no upload to TestFlight, nothing on a real iPhone, no change to the Mac's settings. Large downloads (the 3.7 GB of step 3) are named to the owner before they start. Nothing about the Mac or its owner goes into the public repository: only chip, memory, versions and times.

1. **Apple's model as Aama and Buwa** (a few minutes, installs nothing): `bash tools/mac/run.sh`. Give back the whole `tools/mac/results.json`. If it stops, give back what it says and change nothing.
2. **The app's own tests.** `bash ci/xcodegen.sh` fetches the listening model and Microsoft's ONNX Runtime into the clone (about 300 MB, each checked by its hash) and makes the project. If this Mac lacks xcodegen or Apple's Metal toolchain, it stops and says so: ask the
   owner, and only with their yes run it again as it says. Never `sudo`, never `xcode-select -s`: choose an Xcode with `DEVELOPER_DIR` for the one command. Then `xcodebuild test -project NepaliBhasha.xcodeproj -scheme NepaliBhasha -derivedDataPath build
   CODE_SIGNING_ALLOWED=NO` with an iPhone simulator that's already there as the `-destination`, Xcode 27 if the Mac has it. Give back which tests failed, with their words.
3. **Real talks at a real speed.** Look at the memory first: with 8 GB the 3.7 GB model beside a simulator leaves nothing for the rest of the Mac. Then leave this step out, say so, and do only step 2. Build for the simulator as `.github/workflows/talk.yml` does, fetch the parts it fetches into a folder of their own, then `BRING=<folder> UDID=<running simulator> PLAY=real PART=voices bash ci/pictures.sh <the app>`, and after that `PART=openings` and `PART=talks`.
   Give back every line with `voice`, `round`, `began`, `opened`, and the turns (heard, means, plan, reply, first, sound). A talk has to begin at once from the second one on. A simulator still isn't an iPhone: its times are only a hint.
4. **From then on:** steps 2 and 3 after every push to `free-talk` that changes `App`, `Core` or `Widget`.

If a step shows a mistake in the code, describe it and leave the repair to the build session, so that two don't write the same files.
