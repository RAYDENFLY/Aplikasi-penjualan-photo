# Photo Marketplace Mobile App

A Flutter application for the Photo Marketplace.

## Setup

1.  Make sure you have Flutter installed (`flutter doctor`).
2.  Navigate to this folder:
    ```bash
    cd mobile
    ```
3.  Get dependencies:
    ```bash
    flutter pub get
    ```

## Configuration

The API URL is hardcoded in `lib/services/api_service.dart`.
- Default: `http://10.0.2.2:3000` (for Android Emulator to access localhost)
- If running on iOS Simulator, change to `http://localhost:3000`
- If running on Physical Device, change to your PC's LAN IP (e.g., `http://192.168.1.5:3000`)

## Running

Run the app on your connected device or emulator:
```bash
flutter run
```

Ensure the Backend API is running before starting the app.
