# Real voices: free talk, heard by the listening

Made 2026-12-26 21:39 UTC by `tools/listening/free.py`. 360 stretches of 1 to 8 seconds (1433 seconds in all) of fluent, free talk by 153 people, each heard once, in one of three conditions. What the model wrote down ("said") is scored by letter and by word against the verbatim words a person wrote. No sound is in this repository; it stays in the folder the command was given.

## Where the voices come from

- **IndicVoices, Nepali** (AI4Bharat), Creative Commons Attribution 4.0. The full-length archives its dataset card links to, fetched without an account: `https://iv-release.objectstore.e2enetworks.net/dmu_release/v1_Nepali_valid.tgz`, `https://iv-release.objectstore.e2enetworks.net/dmu_release/v2_Nepali_valid.tgz`, `https://iv-release.objectstore.e2enetworks.net/dmu_release/v3_Nepali_valid.tgz`, `https://iv-release.objectstore.e2enetworks.net/dmu_release/v5_Nepali_train.tgz`. Extempore recordings (answering a prompt, no script) and conversation recordings only; read speech is left out. **The model may have learned from this**: AI4Bharat's IndicConformer was trained on IndicVoices, so these numbers are a floor for free talk, not a blind test.
- **Music**: "Meditation Impromptu 02", Kevin MacLeod (incompetech.com), Creative Commons Attribution 3.0, mixed under the voice 15 dB softer. Made here, not found in the recording.
- **Two people at once**: another person's stretch from the same collection at the same loudness, mixed here. Made, not found.
- A podcast's own public feed (the Sushant Pradhan Podcast, Podbean) was looked at and not used: it carries no transcript, so there are no human-written words to score against, and scoring against another model's words would not be the test asked for. It needs the owner, or a transcript, to go further.

## How much is right

"Wrong" is errors over the written total (substitutions, insertions and deletions). Folded counts the app's own spelling folding (`cost.plain`: long and short i and u, the three s, the nasal mark) as the same; raw does not. Punctuation and the danda are dropped in both.

| | stretches | exact | letters wrong, folded | words wrong, folded | letters wrong, raw | words wrong, raw |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| all | 360 | 49 | 27.1% | 46.8% | 27.7% | 47.9% |
| quiet, as recorded | 120 | 24 | 15.0% | 35.7% | 15.8% | 37.4% |
| music under it | 120 | 25 | 13.0% | 32.9% | 13.6% | 33.9% |
| two people at once | 120 | 0 | 51.8% | 71.1% | 52.2% | 71.8% |
| extempore | 203 | 26 | 24.0% | 44.2% | 24.6% | 45.5% |
| conversation | 157 | 23 | 32.7% | 50.9% | 33.2% | 51.7% |
| quiet / extempore | 62 | 11 | 13.7% | 34.6% | 14.4% | 36.8% |
| quiet / conversation | 58 | 13 | 16.8% | 37.0% | 17.7% | 38.1% |
| music / extempore | 69 | 15 | 12.3% | 33.4% | 13.1% | 34.4% |
| music / conversation | 51 | 10 | 14.3% | 32.0% | 14.6% | 33.0% |
| two / extempore | 72 | 0 | 41.8% | 61.3% | 42.3% | 62.2% |
| two / conversation | 48 | 0 | 76.1% | 92.0% | 76.4% | 92.3% |
| women | 207 | 28 | 27.4% | 45.9% | 28.1% | 47.0% |
| men | 151 | 21 | 26.8% | 48.0% | 27.3% | 49.2% |
| gender marked other | 2 | 0 | 20.3% | 43.8% | 20.3% | 43.8% |

Speakers: 153 people, at most 20 stretches from one person. Stretches by archive: v1_Nepali_valid 92, v2_Nepali_valid 114, v3_Nepali_valid 142, v5_Nepali_train 12.

## Stretches that answer a scene moment

22 of the 360 stretches answer one of the 19 moments, or a near one, by the written words. Marked by narrow patterns in `free.py` and read by eye here; the archive, file and second say where to hear each one.

| turn | kind | condition | where | written | heard |
| --- | --- | --- | --- | --- | --- |
| eat | ok | quiet | v1_Nepali_valid/0cb66910-ba8a-4ac0-aa11-b36ea7e99b35_0@187.84 | हुन्छ हुन्छ | हुन्छ हुन्छ |
| eat | ok | quiet | v1_Nepali_valid/0cb66910-ba8a-4ac0-aa11-b36ea7e99b35_0@194.94 | हुन्छ थ्याङ्क यू हुन्छ | ल थ्याङ्कयू हुन्छ |
| eat | ok | quiet | v1_Nepali_valid/847c5b7a-882f-47b1-9970-f4103f7d9ac3_1@181.62 | हुन्छ भन्दिनुस् न | न्छ भनिदिनुहोस् |
| eat | ok | quiet | v2_Nepali_valid/3940649673996804@182.94 | ल ल ल राखेको | ल ल ल राखेँ ल |
| eat | ok | music | v2_Nepali_valid/3e9b98be-4e10-415a-9020-3b62bd21cd56_1@200.03 | हुन्छ हुन्छ | हुन्छ हुन्छ |
| eat | ok | quiet | v2_Nepali_valid/856ac5db-637a-4bd5-85d0-e6bf47b1acd2_1@196.29 | हुन्छ हुन्छ थ्याङ्क यु | हुन्छ हुन्छ थ्याङ्कयु |
| eat | ok | quiet | v2_Nepali_valid/b5c2817b-b87e-4354-b0ff-97ad670e23ab_0@88.29 | हुन्छ नि घुम्न आको चैँ मिलाइदिम्ला | हुन्छ नि घुम्न आएपछि मिलाइदिउँ ल |
| eat | ok | two | v2_Nepali_valid/d9d03376-6cc2-445c-8f15-88564f87d755_1@109.50 | हुन्छ स्योर एकदमै वेलकम छ | हुन्छ त्यो एकदम वेलकम छ |
| eat | ok | quiet | v2_Nepali_valid/d9d03376-6cc2-445c-8f15-88564f87d755_1@117.28 | हुन्छ एकदमै हुन्छ | हुन्छ एकदमै हुन्छ |
| eat | ok | quiet | v3_Nepali_valid/29ec97b8-75fa-4c7a-b8a7-a655bca0d7e9_0@128.99 | हुन्छ हुन्छ मो ऐले भरै आउचु नि ल | हुन्छ हुन्छ म अहिले भर आउँछु नि ल |
| eat | ok | music | v3_Nepali_valid/31478f80-779c-4e64-a63f-17cbe489f764_0@179.10 | हुन्छ हुन्छ तपै भोलि दस बजीतिर आउनोस् न ल हुन्छ धन्यवाद | हुन्छ हुन्छ तपाईँ भोलि दसबलतिर आउनुस् न ल हुन्छ धन्यवाद |
| eat | ok | quiet | v3_Nepali_valid/4bf17ecb-1406-4e25-9b2b-2ceafc7705c0_0@275.36 | हुन्छ हुन्छ डेट त अब मैले भने तपाईँलाई दस तारिकको चाहिँ त्यहाँ आइपुग्छ हामी हजर | हुन्छ हुन्छ डेट त मैले भने तपाईँ तारिक चाहिँ त्यहाँ आइपुग्छ हामी हजुर |
| eat | ok | music | v3_Nepali_valid/528a6136-78fd-4814-bd4b-253bd020debb_0@191.68 | ल हुन्छ हुन्छ फेरि केही पऱ्यो भने भन्नुहोस् न | ल हुन्छ हुन्छ फेरि केही पऱ्यो त भन्नुहोस् न |
| eat | ok | quiet | v3_Nepali_valid/7599a291-8f90-4d1c-93d8-c8016855cacd_0@181.68 | हुन्छ तेसो भने म आउँछु नि भरै लेर ल | हुन्छ त्यसो भने म आउँछु नि भरे लिएर ल |
| eat | ok | two | v3_Nepali_valid/7a8ad7ff-7c51-421b-ae2d-681dfd7ad899_1@176.60 | हुन्छ त्यसो भने म तपाईँलाई आउनुभन्दा अगाडि ए एकपल्ट हजुर कन्फोर्मेसनको लागि चैँ म एकपल्ट कल गर्छु है ल | हुन्छ त्यसो भने म कल गर्छु है ल |
| eat | ok | music | v3_Nepali_valid/877d0d46-167a-42b0-ac03-968757561b90_0@217.88 | हुन्छ हजर | हुन्छ हजुर |
| eat | ok | music | v3_Nepali_valid/e3834075-da3f-4e27-9099-61b1e970b7a8_0@149.53 | हुन्छ भरे म लिन पठाउँछु मिलाएर दिनुहोस् न | हुन्छ भरे म लिनु पठाउँछु मिलाएर दिनुहोस् न |
| ill | care | quiet | v3_Nepali_valid/528a6136-78fd-4814-bd4b-253bd020debb_0@169.69 | ए एन्टिबाइटिकहरूम् खाएर पनि ठिक भएन त्यसो हो भने त डाक्टर एकपल्ट देखाउनुम् पर्छ नि भाइ | ए एन्डिबेटहरू पनि खाएर पनि ठिक भएन त्यसो भ त डक्टर एकपल्ट देखाउनु पर्छ नि भाइ |
| namaste | hello | quiet | v3_Nepali_valid/9c0aed2e-03e3-4e1f-921e-230506af0610_1@15.13 | नमस्ते अन्त तपाईँको क्यान्टिनमा के के छ हौ अहिले खाने कुराहरू | नमस्ते अन्त तपाईँको कन्डिनमा के के छ होौ अहिले खानेकुरा |
| well | fine | two | v3_Nepali_valid/3940649673969279@49.30 | ठिकै छ त्यो बढी चढाई गरेको र त्यो देखाउँदै नदेखाको चैँ ठिक लाग्दैन | ठिकै छ त्यो बढी चढाइ गरेको र त्यो देखाउँदै नदेखाएको चाहिँ ठिक लाग्दैन |
| well | fine | two | v3_Nepali_valid/7599a291-8f90-4d1c-93d8-c8016855cacd_0@59.47 | अँ अरू त इन्जिनहरू सबै ठिकै छ | तपाईँ त तपाईले कहाँबाट बोले |
| well | fine | quiet | v3_Nepali_valid/ddac03e7-733b-414b-a5d7-fc3977a24195_1@44.40 | हजुर होइन ठिकै छ ठिकै छ म अब मैले गर्दैछु याँनेरि जजस्को तपाईँहरको एप्लिकेसनहरू सप्पै मैले | हजुर हजुर होइन ठिकै छ ठिकै छ म अब मैले गर्दैछु यहाँनिर ज ज तपाईँहरूको एप्लिकेसनहरू सबै मैले |

## What this does not show

- Nobody here is a learner, nobody has an English accent, and the speakers are Nepali speakers in India (IndicVoices records in Indian districts), not relatives on a phone call from Nepal.
- The music and the second voice are mixed in here at fixed levels; a real room, a television or a family talking over each other will differ.
- The written words are a transcriber's verbatim, unchecked by anyone here; where the model and the transcriber disagree, either can be the one that's wrong.
- Model: the file `ci/model.sh` names, sha256 `d0ebb2298f49af137296169a9b2e7511e0aae62a780649a941ec7e10d2071513`. The same command again gives the same numbers; `--only 12` hears the first twelve again from the sound.
