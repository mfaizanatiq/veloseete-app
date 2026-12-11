# Veloseete 1.0 — App Store submission pack

Audited 11 Dec 2026 against Apple's current requirements (Xcode 27.2 / iOS 27 SDK, which meets the 2026 SDK rule).
Demo login for App Review is in `tools/demo-account/APP_REVIEW_CREDENTIALS.md`.

## 1. Verified in the project (done)

| Area | Status |
|------|--------|
| Bundle IDs `com.veloseete.ios` + `.TripWidget`, team `X978QRK3WP`, iPhone-only, iOS 17+ | OK |
| Built with current SDK (Xcode 27.2, iOS 27.2 SDK) | OK |
| App icon: single 1024×1024 PNG, no alpha; 8 alternate icons present | OK |
| `ITSAppUsesNonExemptEncryption = false` (no export-compliance prompt) | OK |
| Purpose strings for every permission the code uses: location (when in use + always), motion, Bluetooth, photo library | OK — no unused permissions, no missing ones |
| Camera / contacts / microphone / tracking APIs | not used, so no strings needed |
| Privacy manifests for app and widget (required-reason APIs + collected data) | OK |
| Sign in with Apple offered alongside Google and email (guideline 4.8) | OK |
| In-app account deletion at Profile → Delete account (5.1.1(v)) | OK |
| Debug-only preview screens and launch flags sit behind `#if DEBUG` | OK |
| No ads, no tracking, no in-app purchases, no ATT prompt | OK |
| 141 unit tests pass | OK |

## 2. Fixed in this pass

1. **Privacy Policy / Terms links were dead (404).** They pointed to `…/Veloseete-iOS/…` but the repo is `veloseete-app`. They now use `https://mfaizanatiq.github.io/veloseete-app/privacy/` and `…/terms/` (both return 200). Fixed in the app (`AppLegal.swift`), the bundled legal text, the hosted pages and the docs. **Use these URLs in App Store Connect.**
2. **Privacy Policy did not mention Bluetooth/OBD.** Added a Bluetooth (OBD adapters) line to both the in-app and hosted policy and updated the date. The hosted copy updates when `docs/` is pushed to `main`.
3. **Sign in with Apple token was not revoked on account deletion.** Apple requires it. Deleting an account now revokes the Apple token when the user signed in with Apple during that session.
4. **`UIRequiredDeviceCapabilities` said `armv7`.** Changed to `arm64`.

## 3. Still needs you (cannot be done from the repo)

### Before you submit
- [ ] **Push to `main`** so the updated privacy policy goes live (`git push`; Pages deploys from `/docs`). Until then the live policy lacks the Bluetooth line.
- [ ] **Test on a real iPhone**, not only the simulator: sign in (email, Apple, Google), auto trip tracking with the phone locked, "Always" location prompt flow, Live Activity, widget, light/dark switch, delete account. Reviewers use real devices; background tracking cannot be proven in the simulator.
- [ ] **OBD:** pairing has never been tried on a real adapter. Reviewers will not have one. Either test it on the Coolray or mention in review notes that it is optional.
- [ ] **Bump the build** to 49 or higher (48 is already uploaded) and upload through your usual script.
- [x] **Screenshots** captured (see section 5).
- [ ] **Firestore security rules**: they are not in this repo. Confirm in the Firebase console that production rules restrict each user to their own data.

### App Store Connect
- [ ] App Information: name, subtitle, category, **Privacy Policy URL**, support URL (section 4).
- [ ] **Age rating**: answer the updated questionnaire (it blocks submissions if missing). Expected result is 4+. See section 6.
- [ ] **App Privacy** labels (section 7).
- [ ] **EU Digital Services Act trader status**: declare it or you cannot sell in the EU.
- [ ] Pricing: Free; availability: countries you want. Content rights: you own or license all content.
- [ ] Version 1.0.0: choose the uploaded build, paste "What's New" and review notes, add the demo login, add a contact phone and email for App Review.
- [ ] Release option: manual release is safest for a first version.

## 4. Listing copy (ready to paste)

**Name** (30): `Veloseete`
**Subtitle** (28/30): `Fuel, drives and service log`
**Category**: Utilities (secondary: Lifestyle). Avoid Navigation: it invites extra scrutiny of maps and driving features.
**Support URL**: `https://mfaizanatiq.github.io/veloseete-app/`
**Privacy Policy URL**: `https://mfaizanatiq.github.io/veloseete-app/privacy/`
**Terms (EULA)**: `https://mfaizanatiq.github.io/veloseete-app/terms/` (put under License Agreement, or leave Apple's standard EULA)
**Keywords** (94/100): `fuel,mileage,odometer,trip,log,car,service,maintenance,efficiency,garage,vehicle,l/100km,drive`
**Promotional text** (157/170):
> Track every fill, drive and service for your car. Auto-detect trips, see real fuel efficiency and keep your whole garage in one place. Now in light and dark.

**Description**:
> Veloseete is a car co-pilot for everyday drivers. It captures your drives automatically, helps you log fuel fills in seconds, shows how efficiently your car really runs, and keeps service history in one place.
>
> DRIVES
> • Automatic trip detection, with a review step so you stay in control
> • Routes on a map, distance, duration and top speed for every drive
> • Mark drives as someone else driving, or another vehicle, so your totals stay honest
>
> FUEL
> • Log a fill in seconds: litres, cost and odometer
> • Real-world efficiency (L/100 km or km/L) against your car's baseline
> • Fuel spend by month and estimated range
>
> SERVICE
> • Service history grouped by month, with reminders for what's due
>
> GARAGE
> • Add several cars, switch between them, archive one you sold and keep its history
> • Optional OBD adapter support to read what your car reports
>
> MORE
> • Light and dark mode, widgets and a Live Activity while you drive
> • Sign in with Apple, Google or email. Delete your account any time from Profile
>
> Veloseete is a logging companion, not a navigation app. Estimates are informational. Background location is used only while trip auto-tracking is on.

**What's New (1.0)**: `First release of Veloseete: automatic drive tracking, fuel and service logs, garage, light and dark mode.`
**Copyright**: `2026 <your name or company>`

## 5. Screenshots

- iPhone only (the app is iPhone-only), so **no iPad screenshots**.
- Required set: **6.9-inch, 1320 × 2868 px** (1290 × 2796 also accepted), PNG or JPEG, 1 to 10 images. Other iPhone sizes are scaled from it.
- Suggested six, in order: Drives map with a route, Fuels hero, Service history, Garage, Driver profile, one light-mode screen.
- **Captured, in `tools/appstore/screenshots/`** (1320 × 2868, demo account, build 49 code): `01-drives`, `02-fuels`, `03-service`, `04-garage`, `05-driver`, `06-drive-detail`. Upload them in that order.
- All are light mode. If you want a dark one in the set, say so and I will capture it.
- Note: the Fuels screen shows "Spent this month 0.00" because the demo data is from earlier months. Re-seed with `tools/demo-account/seed_demo_account.py` if you want current figures.

## 6. Age rating answers (updated 2026 questionnaire)

All "None": violence, sexual content, profanity, horror, alcohol/tobacco/drugs, gambling, mature themes, medical/wellness content.
Unrestricted web access: No. User-generated content visible to others: No (feature requests are visible only to their author and moderators). Messaging/chat: No. Parental controls / age assurance: not applicable. Expected rating: **4+**.

## 7. App Privacy labels (must match `PrivacyInfo.xcprivacy`)

Tracking: **No.** Third-party advertising: **No.** All of the following are **linked to the user**, used only for **App Functionality**:

| Data type | Why |
|-----------|-----|
| Contact info → Name, Email address | Account |
| Identifiers → User ID | Account / sync |
| Location → Precise location | Drive detection, routes, optional fuel-station tagging |
| User content → Other user content | Vehicles, fills, service records, feedback, feature requests |
| Usage data → Product interaction | Roadmap votes |

Not collected: photos (kept on the device), Bluetooth/OBD readings (kept on the device), contacts, health, financial info, browsing history, diagnostics, advertising data.
Third parties: Firebase (Google) for sign-in and database; Google Sign-In; Apple services.

## 8. App Review notes (paste into "Notes")

> Veloseete logs fuel, service and drives for personal cars. Sign in with the demo account given above; it already has three cars, 27 fills and 38 drives (Dubai).
>
> Background location: trip auto-tracking uses "Always" location to detect and record drives while the app is closed. It runs only if the user turns on auto-tracking in onboarding or Profile, and the "Always" prompt explains this. Motion access reduces false trip starts. Without background location the app still works for fuel, service and manual logging.
>
> Bluetooth is used only if the user adds an optional OBD-II adapter under Profile. No hardware is needed to review the app.
>
> Account deletion: Profile → scroll to the bottom → Delete account. Sign in with Apple is offered together with Google and email.
>
> The app is a logging companion and not a navigation app. It does not use the camera, microphone, contacts or advertising identifiers.

## 9. Known limits (be aware, none block review)

- **CarPlay:** the scene code is in the app but the CarPlay entitlement is not in the release build, so CarPlay will not appear for users. Do not mention CarPlay in the listing.
- Apple token revocation on delete works when the user signed in with Apple in the same session. Someone with Apple linked who signed in some other way will not have the token revoked (they can remove it in iOS Settings → Apple ID → Sign in with Apple).
- The GitHub repo is public and contains the demo account login. It is a demo account, but consider making the repo private after submission.
- Apple's "upcoming requirements" page mentions a future minimum deployment target. The app targets iOS 17, which is well above it.

## Sources

- [Apple: Upcoming requirements](https://developer.apple.com/support/upcoming-requirements/)
- [Apple: Updated age ratings](https://developer.apple.com/news/?id=ks775ehf)
- [Apple: Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [Apple: App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
