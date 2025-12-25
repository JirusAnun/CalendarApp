# Google Sign-In Setup for Mobile App

## iOS Setup

1. **Get your iOS Client ID from Google Cloud Console:**
   - Go to [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
   - Select your OAuth 2.0 Client ID for iOS
   - Copy the Client ID (looks like: `123456789-abc.apps.googleusercontent.com`)

2. **Add to Info.plist:**
   - Open `ios/Runner/Info.plist`
   - Add the following (replace with your actual Client ID):
   ```xml
   <key>CFBundleURLTypes</key>
   <array>
     <dict>
       <key>CFBundleTypeRole</key>
       <string>Editor</string>
       <key>CFBundleURLSchemes</key>
       <array>
         <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
       </array>
     </dict>
   </array>
   ```

3. **Add GoogleService-Info.plist:**
   - Download from Firebase Console (if using Firebase)
   - Or configure in Google Cloud Console
   - Place in `ios/Runner/` directory

## Android Setup

1. **Get your Android Client ID from Google Cloud Console:**
   - Go to [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
   - Select your OAuth 2.0 Client ID for Android
   - Copy the SHA-1 fingerprint:
     ```bash
     # Debug keystore (default)
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
     
     # Release keystore
     keytool -list -v -keystore your-release-key.keystore -alias your-key-alias
     ```

2. **Add to AndroidManifest.xml:**
   - Open `android/app/src/main/AndroidManifest.xml`
   - Add inside `<application>` tag:
   ```xml
   <meta-data
       android:name="com.google.android.gms.version"
       android:value="@integer/google_play_services_version" />
   ```

3. **Configure OAuth Client in Google Cloud Console:**
   - Package name: `com.yourcompany.calendarapp` (check in `android/app/build.gradle`)
   - SHA-1 certificate fingerprint: (from step 1)

## Testing

1. Run the app: `flutter run`
2. Tap "Sign in with Google"
3. Select your Google account
4. App should authenticate and navigate to dashboard

## Troubleshooting

- **"Sign in failed"**: Check that Client IDs are correctly configured
- **"PlatformException"**: Ensure SHA-1 fingerprint is added to Google Cloud Console
- **iOS build error**: Verify Info.plist has correct URL scheme

## Notes

- The same Google OAuth Client IDs used for backend can be used, but you need separate ones for iOS and Android
- Make sure the package name/bundle ID matches what's configured in Google Cloud Console

