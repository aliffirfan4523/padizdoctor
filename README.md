<p align="center">
  <img src="docs/images/banner.png" alt="PadizDoctor. Photograph a paddy leaf, see which disease it has and how to treat it. Drawings of four leaves show bacterial leaf blight, rice blast, brown spot and leaf scald, each marked with a detection box.">
</p>

PadizDoctor is an Android app for rice farmers and the people who advise them. You photograph a paddy leaf, and the app marks the diseased area, names the disease and suggests organic and chemical treatments.

**[Download the latest APK](https://github.com/aliffirfan4523/padizdoctor/releases/latest)**. Most phones need `app-arm64-v8a-release.apk`. If that one won't install, use `app-release.apk`.

> [!NOTE]
> The current version (1.3) needs an internet connection and an account. Version 2, which will run on the phone itself, is [being planned](#version-2-planned).

## A scan from start to finish

<table>
  <tr>
    <td width="25%"><img src="docs/images/home.png" alt="Home screen with a Start New Scan button and a list of recent scans"></td>
    <td width="25%"><img src="docs/images/result.png" alt="Result screen showing a leaf with a box around the diseased area, labelled rice blast, high severity, 77% confidence"></td>
    <td width="25%"><img src="docs/images/treatment.png" alt="Treatment screen listing an organic method and a chemical method for rice blast"></td>
    <td width="25%"><img src="docs/images/activity.png" alt="Activity screen with healthy and alert counts, a weekly line chart and a disease pie chart"></td>
  </tr>
  <tr>
    <td valign="top"><b>Scan.</b> Take a photo or pick one from the gallery, then crop it if you need to.</td>
    <td valign="top"><b>Diagnose.</b> See the disease, where it is on the leaf and how confident the model is.</td>
    <td valign="top"><b>Treat.</b> Read the symptoms and the suggested organic and chemical methods.</td>
    <td valign="top"><b>Track.</b> Follow detections by week or month and see which diseases turn up most.</td>
  </tr>
</table>

## Diseases it detects

| Disease | What to look for on the leaf |
|:--|:--|
| Bacterial leaf blight | Yellow to straw-coloured streaks with wavy edges, spreading from the tip and margins |
| Rice blast | Spindle-shaped spots with grey centres and brown borders |
| Brown spot | Many small, oval brown spots, often with a yellow halo |
| Leaf scald | Alternating light and dark brown bands, usually starting at the tip |

When the model finds none of these, the app shows the leaf as "Healthy". That only means none of the four was detected. The leaf could still have another disease, a pest or a nutrient problem.

Results come from AI and can be wrong. Check with an agricultural specialist before you treat a crop.

## What else it does

- **Guided camera:** a frame on the screen turns green when a leaf is in view and the phone is steady. If a photo is too blurry, the app asks for another one.
- **History:** search past scans, filter them by alerts or healthy, and delete the ones you don't need.
- **Calendar and map:** look up scans by date, or by where they were taken if you allow location access.
- **Reports:** export your activity as a PDF, or share a single diagnosis as an image.
- **Accounts:** sign in with email and password or with Google.
- **Themes:** light, dark, or the same as your phone.

## How it works

```mermaid
flowchart LR
    app["PadizDoctor app<br>(Flutter)"]
    api["Detection server<br>(FastAPI, Python)"]
    fb["Firebase<br>(sign-in, history, photos)"]
    osm["OpenStreetMap<br>(map and place names)"]

    app -- "leaf photo" --> api
    api -- "disease, location on leaf, treatment" --> app
    app <--> fb
    app <--> osm
```

The server checks the photo for blur, detects diseases with a YOLOv8 model and uses a language model to write the treatment advice. The server code and the model are not in this repository.

## Run it from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.35 to 3.44 and an Android device or emulator. The repository also has folders for iOS, web and desktop, but only Android is set up and released. Flutter 3.47 needs newer Gradle, Android Gradle Plugin and Kotlin versions than this project uses, so it stops the build.

```bash
git clone https://github.com/aliffirfan4523/padizdoctor.git
cd padizdoctor
flutter pub get
flutter run
```

The app connects to PadizDoctor's own Firebase project and detection server. To use yours instead:

1. **Firebase:** run [`flutterfire configure`](https://firebase.google.com/docs/flutter/setup) to replace `lib/firebase_options.dart` and `android/app/google-services.json`. Turn on Authentication (email and Google), Cloud Firestore and Cloud Storage. Cloud Storage needs the pay-as-you-go Blaze plan, and scans can't be saved without it.
2. **Google sign-in:** replace the client ID in `lib/features/auth/services/auth_service.dart`, and add your signing key's SHA-1 to the Firebase project.
3. **Detection server:** change the `api.padizdoctor.me` address used by `inferenceImage` in `lib/features/camera_gallery/services/gallery_service.dart`. The app sends the photo there with `POST /detect`.

### Where things are

```text
lib/
  core/        theme, location service and shared widgets
  features/    one folder per area: auth, camera_gallery, homepage,
               main_wrapper, onboarding, settings, user
  model/       data classes and route names
  l10n/        interface text (English)
```

History, results, the activity screen and PDF reports are all under `features/user`.

## Version 2 (planned)

Version 2 aims to work without internet and without a server, so it costs nothing to run however many people use it. None of this is built yet, and the details may change.

- **Detection on the phone:** the YOLO model runs in the app instead of on a server.
- **Disease information on the phone:** a language model explains the disease using a built-in set of reference guides. The app checks the phone's specs and suggests a model it can handle.
- **Records on the phone:** scans and photos are saved on the phone. Signing in to sync them to Firebase may come later, and using the app as a guest will stay an option.
- **A redesigned interface.**
