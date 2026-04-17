Church SMS AutoReply - Final native fix notes

What was fixed in this package:
1. Default SMS app native registration
   - Added SMS role candidate components in AndroidManifest.xml
   - Added SENDTO intent filter to MainActivity
   - Added placeholder native classes:
     - BootReceiver.kt
     - HeadlessSmsSendService.kt
     - SmsDeliverReceiver.kt
     - MmsDeliverReceiver.kt

2. Call reject native bridge
   - Added MethodChannel in MainActivity.kt for:
     - requestCallScreeningRole
     - isCallScreeningRoleHeld
   - Existing CallRejectService.kt kept and now can be reached by Flutter bridge.

3. Gradle cleanup
   - Moved Google Services plugin version to settings.gradle.kts plugins block
   - Simplified root build.gradle.kts

Important limitation for Google Drive sign-in:
- The current google-services.json still has no OAuth client entries.
- That means Google sign-in / Drive backup can still fail with ApiException: 10 until the Firebase/Google Cloud config is corrected.
- Native code is ready, but the Google console configuration must match the build you are testing.

Do this in Firebase / Google Cloud before testing Google sign-in again:
1. Open Firebase project settings.
2. Select the Android app with package name:
   com.example.church_sms_auto_reply
3. Add BOTH SHA-1 fingerprints:
   - debug SHA-1 (for flutter run / debug testing)
   - release SHA-1 (for APK release testing)
4. Download a fresh google-services.json after adding the fingerprints.
5. Replace android/app/google-services.json with the new file.
6. Ensure Google Sign-In / OAuth is enabled in the Google Cloud project used by this Firebase project.
7. Rebuild the app:
   flutter clean
   flutter pub get
   cd android && ./gradlew clean && cd ..
   flutter run

Why the previous Google sign-in failed:
- ApiException: 10 usually means SHA-1 / package / OAuth mismatch.
- In the current json, the Android package names exist, but oauth_client entries are empty.

Notes about Default SMS app:
- On some OEM devices, the app will appear as a candidate only after reinstalling the app after manifest changes.
- Recommended test:
  1. uninstall old app
  2. flutter clean
  3. flutter run
  4. open Permissions screen and request default SMS again

Notes about Call Reject:
- Role request works only on Android 10+ using RoleManager.
- On Android 7-9, the app may still need manual caller ID / spam app selection by the device UI.
- OEM support varies by phone brand.
