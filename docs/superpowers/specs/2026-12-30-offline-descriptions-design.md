# Offline disease descriptions

Aliff asked for a second model: after YOLO finds a disease, a language model
with RAG writes the description, and the app checks the phone and suggests a
model it can run.

## Approaches
- **LiteRT (picked, easy to swap).** Ready-made models, can use the graphics
  chip. The AI part needs Android 11+ on a 64-bit phone.
- llama.cpp. More models, likely slower on Android.

The coordinator picked LiteRT for now. Aliff can change it.

## Design
- `DescriptionEngine` is the only interface the screens use.
- The "retrieval" is looking up the built-in guide for the detected disease.
  Four diseases need no search index. The model never sees the photo.
- Chemical advice is never sent to the model or written by it.
- Models by the memory a phone reports: from 5.2 GB Qwen2.5 1.5B, from 7.2 GB
  Gemma 4 E2B, from 10.8 GB Gemma 4 E4B. Below that, or below Android 11,
  scans and guides work as before.
- The model is an optional download from Hugging Face, pinned to one revision.
  The app downloads it itself and resumes with range requests. The library's
  downloader started again from zero after 9 minutes on these files.

## Open
- Speed and memory on the Galaxy A14 are not measured yet.
- English only.
