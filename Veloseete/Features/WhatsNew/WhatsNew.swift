import Foundation

/// What shipped, release by release.
///
/// - `notes` is the changelog: every release, small things included.
/// - `features` is the announcement: only big, visible features get a full-screen page,
///   shown once on the first launch after an update.
///
/// To announce something: add a `Feature` to the release (and a case in `WhatsNewArt` if it
/// needs a new illustration). Keep `notes` in step with `tools/testflight/RELEASE_NOTES_BUILD_NN.md`.
enum WhatsNew {
    enum Art {
        case appearance, obd, lists
    }

    /// Extra control shown on the announcement page itself.
    enum Action {
        case appearancePicker
    }

    struct Feature: Identifiable {
        let id: String
        let art: Art
        let title: String
        let detail: String
        var action: Action?
    }

    struct Release: Identifiable {
        let build: Int
        let date: String
        let headline: String
        let notes: [String]
        var features: [Feature] = []
        var id: Int { build }
    }

    /// Newest first.
    static let releases: [Release] = [
        Release(
            build: 51,
            date: "16 Dec 2026",
            headline: "Appearance fix",
            notes: [
                "Switching between Light and Dark now updates the Profile drawer straight away, and other open sheets too",
                "A sliding highlight on the Garage and Drives switches",
            ]
        ),
        Release(
            build: 50,
            date: "15 Dec 2026",
            headline: "Auto-start made clear",
            notes: [
                "Auto-start is now part of the intro: a new step explains it and turns it on, and the permissions page has an Auto-start row",
                "On Drives, a card above the drive panel offers to switch Auto-start on, and the map chip shows whether it is on",
                "If Auto-start stays off, you get a gentle reminder notification",
                "Cleaner icons without the tinted boxes, and one matching switch style for Garage and Drives, with a sliding highlight",
                "Easier-to-read grey, green, red and amber text in light mode",
            ]
        ),
        Release(
            build: 49,
            date: "11 Dec 2026",
            headline: "What's new and clearer light-mode maps",
            notes: [
                "What's new in Profile lists every update, and big features get a one-time announcement",
                "Light mode maps: routes are a vivid violet with a white edge so they stand out",
                "Privacy policy now covers OBD adapters, and Sign in with Apple is revoked when you delete your account",
            ]
        ),
        Release(
            build: 48,
            date: "10 Dec 2026",
            headline: "Light mode and a fresher look",
            notes: [
                "Light mode: Profile → App setup → Appearance has System, Light and Dark. Maps, cards, sheets and the bottom bar all follow it",
                "A calmer lime in light mode that is easier on the eyes",
                "OBD adapters: pair a Bluetooth adapter, link it to a car and see what your car reports",
                "Fuel fills and service history get icon tiles, and service history is grouped by month",
                "New onboarding illustrations and modern switches",
            ],
            features: [
                Feature(
                    id: "light-mode",
                    art: .appearance,
                    title: "Light mode is here",
                    detail: "Veloseete can now match your phone, or stay light or dark whichever you prefer. You can change it any time in Profile.",
                    action: .appearancePicker
                ),
            ]
        ),
        Release(
            build: 47,
            date: "14 Nov 2026",
            headline: "Easier bulk review",
            notes: [
                "Select drives shows only the drives still waiting for review, with a clear tick circle beside each one",
                "The \"Needs review\" badge is hidden while you pick, leaving more room for place names and times",
            ]
        ),
        Release(
            build: 46,
            date: "14 Nov 2026",
            headline: "Smoother drawer and cleaner totals",
            notes: [
                "My Drives drawer drags and opens more smoothly, and the map behind it is lighter",
                "Select drives… marks several drives at once as someone else driving another vehicle",
                "Another vehicle's kilometres no longer add to a car's total distance or this month's km",
                "Lock it in: the next drive opens fresh, without the leftover progress circle",
            ]
        ),
        Release(
            build: 45,
            date: "13 Nov 2026",
            headline: "Fast with long drive histories",
            notes: [
                "My Drives opens quickly even with 100+ drives and a big review queue",
                "Confirming or discarding a drive is instant",
                "A smoother review sheet and quicker place names",
            ]
        ),
        Release(
            build: 44,
            date: "27 Oct 2026",
            headline: "Smarter drive review",
            notes: [
                "Choose who drove and which vehicle as two separate choices, so a passenger trip, rental or Uber is recorded correctly",
                "A recent rental or other vehicle is suggested again for your next drive",
                "Confirming drives is much faster, including \"Lock in all\" in My Drives",
                "Trip maps always show the whole route, centred, and re-fit when you fold or rotate",
                "Odometer and distance totals follow the new vehicle choice",
            ]
        ),
        Release(
            build: 43,
            date: "25 Oct 2026",
            headline: "Breathing room on Trips",
            notes: [
                "The Tracking and My Drives panels keep a clear gap above the bottom navigation",
                "Header sync cloud, counts in the Fuels and Service headers, and My Drives loading 40 drives at a time",
            ]
        ),
    ]

    // MARK: Seen state

    private static let seenKey = "whatsNew.seenFeatures"

    private static var seen: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: seenKey) ?? [])
    }

    static func markSeen(_ features: [Feature]) {
        let all = seen.union(features.map(\.id))
        UserDefaults.standard.set(Array(all).sorted(), forKey: seenKey)
    }

    /// A fresh install starts with everything seen: onboarding already covers it.
    static func markAllSeen() {
        markSeen(releases.flatMap(\.features))
    }

    static var currentBuild: Int {
        #if DEBUG
        // `-whatsNewBuild N` runs as build N; `-whatsNewReset YES` forgets what was seen.
        if UserDefaults.standard.bool(forKey: "whatsNewReset") {
            UserDefaults.standard.removeObject(forKey: seenKey)
            UserDefaults.standard.set(false, forKey: "whatsNewReset")
        }
        let override = UserDefaults.standard.integer(forKey: "whatsNewBuild")
        if override > 0 { return override }
        #endif
        return Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0
    }

    /// Announcement pages for this build the phone hasn't shown yet, oldest feature first.
    static var unseenFeatures: [Feature] {
        let build = currentBuild // first: in debug it may reset what was seen
        let seen = seen
        return releases
            .filter { $0.build <= build }
            .sorted { $0.build < $1.build }
            .flatMap(\.features)
            .filter { !seen.contains($0.id) }
    }
}
