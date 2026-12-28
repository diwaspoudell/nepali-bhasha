# The small model that says it in Nepali

English to Nepali, 212 million numbers, a byte each, for ONNX Runtime on the iPhone. The app's build puts the pieces together (`ci/model.sh` on the working branch) and checks them to the byte.

- From **IndicTrans2** by AI4Bharat, the smaller rotary version (`prajdabre/rotary-indictrans2-en-indic-dist-200M`), MIT licence.
- Taught (`tools/small/tune.py`) with this app's own phrases and with single house words and 1,112 real spoken lines out of **IndicVoices, Nepali** by AI4Bharat, Creative Commons Attribution 4.0. The lines were written the usual way and put into English by open models. None of them stands here.
- Made with `tools/small/export.py`. A new version is a new commit here, never a change of an old one.
