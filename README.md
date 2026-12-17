# NutriScan AI (MVP)

An offline-first Flutter Android experiment for food image classification and rough nutrition estimation.

## Important limitations
- The bundled model is Google's AIY Food Classifier (MobileNet-based, quantized, about 21 MB) downloaded from the upstream FoodLens repository during GitHub Actions.
- This classifier returns top predictions for the whole image. It is **not** a multi-object detector and cannot reliably separate several foods on one plate.
- A photo cannot accurately reveal food weight, oil, recipe, or portion depth. Portion grams are user-adjustable; nutrition values are estimates based on a small local lookup table.
- Bangladeshi dishes may not be recognized well by a model trained on broad international food categories.
- The model's upstream license and redistribution terms must be reviewed before public redistribution. This repo downloads it from the original project rather than silently claiming ownership.

## Build locally
Install Flutter stable and Android SDK, then:
```bash
flutter create --platforms=android --org com.example .
flutter pub get
mkdir -p assets/ml
# Obtain the two model assets from the upstream repository:
# https://github.com/suryapamungkas/food-lens
# Place food_model.tflite and labels.txt in assets/ml/
flutter run
```

## GitHub Actions
Push this folder to a GitHub repository. The workflow `.github/workflows/android-build.yml` downloads the model assets, checks that the model is below 60 MB, runs tests, and builds a debug APK. Download the APK from Actions → workflow run → Artifacts.

The workflow generates the standard Android Gradle wrapper with Flutter before building. The workflow uses the upstream raw asset paths. If the upstream maintainer changes or removes those files, update the URLs in the workflow.

## GitHub push
```bash
git init
git add .
git commit -m "Initial NutriScan AI MVP"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/nutriscan-ai.git
git push -u origin main
```

## Model source
- Upstream project: https://github.com/suryapamungkas/food-lens
- Model described by upstream as a quantized MobileNet-based AIY Food Classifier, 2,023 food labels, 224×224 RGB uint8 input, approximately 21 MB.
- This app expects `[1, 224, 224, 3]` uint8 input and a 1D class score output. If the upstream model tensor contract changes, adjust `lib/food_classifier.dart`.

## Privacy
Images are processed on-device and are not uploaded by this MVP. The app has no account, analytics, or API integration.

## Build-log fixes
- The widget test is a valid minimal Flutter test and does not reference the generated counter-app `MyApp`.
- Tensor input/output type detection uses the `Tensor.type` runtime type string, avoiding the incompatible `TfLiteType` enum comparisons in tflite_flutter 0.11.0.
