# Traffic Analysis Mobile App

Traffic Analysis Mobile App is the Flutter camera client for [TrafficAnalyticsSystem](https://github.com/chobanekhaketla/TrafficAnalyticsSystem). It counts vehicles in a photo, labels them on screen and can report each detection to the backend. The phone runs the bundled YOLOv8n TensorFlow Lite model locally, so you can try detection without a server.

## Run on Android

Install [Flutter](https://docs.flutter.dev/get-started/install) 3.35.6 or later with Dart 3.9.2 or later in the Dart 3 series. Set up the Android SDK and install **NDK (Side by side) 28.2.13676358** in Android Studio's SDK Manager. Enable USB debugging on an Android phone, connect it and approve the debugging prompt.

```bash
git clone https://github.com/chobanekhaketla/TrafficAnalysisMobileApp.git
cd TrafficAnalysisMobileApp
flutter doctor
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the phone ID from `flutter devices`. The model is included at `assets/yolov8n.tflite`. Use the default debug build for network testing. The Android release manifest currently lacks the Internet permission.

## Capture traffic

1. Allow camera access and rotate the phone to landscape. The shutter is disabled in portrait.
2. Point the camera at traffic and tap the camera button. The app counts cars, trucks, motorcycles and buses with at least 50% confidence. Each box shows the vehicle type and confidence.
3. When vehicles are detected, choose whether to save the annotated image to your gallery. Tap the download icon to export the JSON detection log. The app displays the saved file path.

Each capture is independent. A car visible in two photos can produce two events. The count describes one image, so it cannot measure how many distinct vehicles passed a location over time.

## Connect to TrafficAnalyticsSystem

For a local backend, install Docker with Compose and run these commands in a separate terminal.

```bash
git clone https://github.com/chobanekhaketla/TrafficAnalyticsSystem.git
cd TrafficAnalyticsSystem
cp .env.example .env
```

Fill in the required values in `.env`, including a real `AUTH_API_KEY` and `DASHBOARD_PASSWORD`. Then start the stack.

```bash
docker compose up --build
```

This starts the backend without synthetic traffic. On the host computer, check [proxy health](http://localhost:5000/health) and open the [dashboard](http://localhost:8080).

On the phone, open **Settings** using the gear icon and enter the following values before capturing traffic.

| Setting | Value |
| --- | --- |
| Base URL | The address of **Traffic.Ingestion.Proxy** reachable from the phone, such as `https://traffic.example.com`. Omit the trailing slash and API path. |
| API Key | The same value as `AUTH_API_KEY` in the backend's `.env`. |
| Camera ID | A stable label for the observation point, such as `MAIN-ST-EAST`. |
| Producer ID | A read-only identifier generated on first launch for this app installation. |

Tap the save icon. On a physical phone, `localhost` refers to the phone itself. The Compose stack exposes plain HTTP on port 5000. Android can block cleartext requests, so use a trusted HTTPS endpoint that forwards to the proxy on port 5000. The example address and development key bundled with the app are placeholders.

## How detections reach the dashboard

The app queues one `VehicleDetected.v1` event per vehicle and posts it to `/api/v1/telemetry` with the `X-Api-Key` header. The JSON envelope carries a Base64-encoded Protocol Buffers payload defined in [contracts.proto](protos/contracts.proto). It includes the camera ID, timestamp, vehicle type, confidence and bounding box. The photo stays on the device.

The proxy authenticates and validates the event, records it for publication and returns HTTP 202. Backend services process events asynchronously through RabbitMQ and store observations in PostgreSQL for the dashboard.

To check delivery, capture a photo with a visible vehicle and export the detection log. A `sent` entry means the proxy accepted the event. Match its event ID against the proxy logs with `docker compose logs ingestor` in the backend directory.

- **queued** or **retrying** means the event is stored locally pending delivery. The app processes the queue when it adds a detection or connectivity returns. After correcting the URL, capture another vehicle to trigger a retry.
- **failed** means the app stopped retrying after a malformed request (HTTP 400) or failed authentication (HTTP 401). Check the settings and take a new photo.
