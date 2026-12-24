# SAZ Fashion Android App

A Flutter client for the SAZ Fashion backend. It covers sign-in and registration, browsing, product selection, cart, checkout with Razorpay, and order tracking.

## 1. Create the Flutter project

The project files in this folder (`pubspec.yaml` and `lib/`) go into a standard Flutter project:

```bash
flutter create --org com.sazfashion --platforms=android saz_fashion_app
cd saz_fashion_app
```

Replace the generated `pubspec.yaml` and `lib/` folder with the ones from this package, then:

```bash
flutter pub get
```

## 2. Android configuration

**a) Minimum SDK.** `flutter_secure_storage` requires Android API 23. In `android/app/build.gradle.kts`, set:

```kotlin
defaultConfig {
    minSdk = 23
    // keep the other values the template generated
}
```

(In a Groovy `build.gradle`, use `minSdkVersion 23`.)

**b) Permissions and local HTTP.** The backend runs on plain HTTP locally, so Android must allow cleartext traffic. Edit `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:label="SAZ Fashion"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:usesCleartextTraffic="true">
        <!-- keep the existing activity block -->
    </application>
</manifest>
```

Remove `android:usesCleartextTraffic="true"` before releasing the app. Release builds must use HTTPS.

**c) FragmentActivity for Razorpay.** The Razorpay Checkout sheet needs a `FragmentActivity`. In `android/app/src/main/kotlin/.../MainActivity.kt`, keep the package line the template generated and change the base class:

```kotlin
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity()
```

## 3. Point the app at your backend

Edit `lib/config.dart`:

| Where you run the app | `apiBaseUrl` |
|---|---|
| Android emulator | `http://10.0.2.2:8080` (default, maps to your Mac's localhost) |
| Physical phone on the same Wi-Fi | `http://<your-Mac-LAN-IP>:8080`, for example `http://192.168.1.20:8080` |

Find your Mac's address with `ipconfig getifaddr en0`. The backend must be running (`mvn spring-boot:run`), and Kafka must be running for payments to be confirmed.

## 4. Run

```bash
flutter run
```

Pick an Android emulator or a connected phone (USB debugging enabled).

## 5. Test a purchase

1. Register a customer account in the app, or sign in with one you created.
2. Add a delivery address in **Checkout**.
3. Browse to a product, choose a size and colour, and add it to the cart. The product must be published by an admin first (see `docs/API_FLOW.md`).
4. Open the cart, tap **Checkout**, choose an address, and tap **Pay**.
5. Complete payment with Razorpay's test card details from the Razorpay docs, in test mode.
6. The app verifies the signature, then waits for the webhook. The order shows **Paid** once the webhook is processed.

Razorpay's webhook must reach your backend for the order to become paid. Use ngrok and the webhook setup described in the backend README.

## Structure

```
lib/
  main.dart                  App startup, providers, sign-in gate
  config.dart                Backend URL and timeouts
  api/
    api_client.dart          HTTP client, bearer token, error handling
    api_services.dart        One class per feature (auth, catalog, cart, ...)
    models.dart              Models that mirror the backend responses
  state/session.dart         Signed-in state; token kept in secure storage
  payments/razorpay_checkout.dart   Opens the Razorpay sheet
  ui/common.dart             Money format, messages, error view, status labels
  screens/
    auth_screen.dart         Sign in and register
    main_shell.dart          Bottom navigation: Shop, Cart, Orders
    catalog_screen.dart      Product list
    product_screen.dart      Variant selection and add to cart
    cart_screen.dart         Cart with quantity changes and totals
    checkout_screen.dart     Address selection, place order, pay
    orders_screen.dart       Order history
    order_detail_screen.dart Order details, payment confirmation, cancel
```

## Known limitations

- **No admin screens.** Catalogue setup, stock adjustments, and shipping are done through the API or Swagger.
- **No way to retry a failed payment.** The backend has no endpoint that creates a new Razorpay session for an existing order. A failed payment can be cancelled, then the purchase started again. A retry endpoint would fix this.
- **Only the first page of products and orders is shown.** Pagination is not wired up yet.
- **The product list has no prices.** The browse endpoint returns names only. Prices appear on the product page.
- **Country is fixed to India (`IN`)** when adding an address.
- **Stock is checked when adding to cart and again at checkout.** The product page doesn't show stock levels.
