# untitled

A new Flutter project.

## Voice calls

The voice-call API must return an Agora token and channel name for the call.
Return the Agora App ID in the call payload, or provide it at build time:

```shell
flutter run --dart-define=AGORA_APP_ID=your-agora-app-id
```

Generate Agora tokens on the backend; do not put an App Certificate or token
generator secret in the app.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
