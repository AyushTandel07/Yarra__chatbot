# yaara

A Flutter chat app with a server-side API proxy.

## Local setup

1. Copy `server/.env.example` to `server/.env`.
2. Add your OpenRouter API key to `server/.env`.
3. Start the proxy:

   ```text
   npm --prefix server run start
   ```

4. Run the Flutter app with the proxy URL:

   ```text
   flutter run --dart-define=YAARA_API_BASE_URL=http://localhost:3000
   ```

The API key remains on the server and must not be added to Flutter source or
build arguments. For Android emulators, use `http://10.0.2.2:3000` as the
backend URL.
