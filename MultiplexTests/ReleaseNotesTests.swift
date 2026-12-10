import XCTest
@testable import Multiplex

final class ReleaseNotesTests: XCTestCase {
    // MARK: Content

    /// The card speaks for the newest release only — 1.6's features, not a
    /// merge of every release the log still carries.
    func testTheCardAnnouncesTheNewestRelease() {
        XCTAssertEqual(ReleaseNotes.version, "1.6")
        XCTAssertEqual(
            ReleaseNotes.releases.map(\.version),
            ["1.6", "1.5.2", "1.5.1", "1.5", "1.4.2", "1.4.1", "1.4", "1.3.1", "1.3"]
        )
        XCTAssertEqual(ReleaseNotes.releases.first?.version, ReleaseNotes.version)
        XCTAssertEqual(ReleaseNotes.promise, ReleaseNotes.current.promise)
    }

    /// Rex and the Agent browser lead on every device; the fourth row is the
    /// one about this device — the Live Activity fix on iPhone, the Pencil
    /// on iPad, and the lit backend key where neither applies.
    func testTheCardLeadsWithTheRowAboutThisPlatform() {
        XCTAssertEqual(
            ReleaseNotes.highlights(for: .phone).map(\.id),
            ["rex", "rexpanes", "agentbrowser", "duoliveactivity"]
        )
        XCTAssertEqual(
            ReleaseNotes.highlights(for: .pad).map(\.id),
            ["rex", "rexpanes", "agentbrowser", "pencillock"]
        )
        XCTAssertEqual(
            ReleaseNotes.highlights(for: .vision).map(\.id),
            ["rex", "rexpanes", "agentbrowser", "windowkey"]
        )
    }

    func testThePlatformScopedFixesKeepTheirScoping() {
        for platform in ReleaseNotePlatform.allCases {
            let ids = ReleaseNotes.entries(for: platform).map(\.id)
            XCTAssertEqual(ids.contains("pencillock"), platform == .pad)
            XCTAssertEqual(ids.contains("duoliveactivity"), platform == .phone)
            XCTAssertTrue(ids.contains("rex"))
            XCTAssertTrue(ids.contains("agentbrowser"))
        }
    }

    /// The 1.5.2 record rides along under the 1.6 log with its card intact.
    func testTheBankedOneFiveTwoRecordKeepsItsPlatformScoping() throws {
        let v152 = try XCTUnwrap(ReleaseNotes.releases.first { $0.version == "1.5.2" })
        XCTAssertEqual(
            v152.highlights(for: .phone).map(\.id),
            ["viewerfind", "duokeyrow", "slashcommand"]
        )
        XCTAssertEqual(
            v152.highlights(for: .pad).map(\.id),
            ["viewerfind", "displayzoom", "slashcommand"]
        )
        XCTAssertEqual(
            v152.highlights(for: .vision).map(\.id),
            ["viewerfind", "visionkeylock", "slashcommand"]
        )
        for platform in ReleaseNotePlatform.allCases {
            let ids = v152.entries(for: platform).map(\.id)
            XCTAssertEqual(ids.contains("visionkeylock"), platform == .vision)
            XCTAssertEqual(ids.contains("duokeyrow"), platform == .phone)
            XCTAssertEqual(ids.contains("phonelockkeys"), platform == .phone)
            XCTAssertEqual(ids.contains("displayzoom"), platform == .pad)
        }
    }

    /// The 1.5.1 record rides along under the 1.6 log with its card intact.
    func testTheBankedOneFiveOneRecordKeepsItsPlatformScoping() throws {
        let v151 = try XCTUnwrap(ReleaseNotes.releases.first { $0.version == "1.5.1" })
        for platform in ReleaseNotePlatform.iOS {
            XCTAssertEqual(
                v151.highlights(for: platform).map(\.id),
                ["fullscreen", "herdrselect", "keepscreen", "textsize"]
            )
        }
        XCTAssertEqual(
            v151.highlights(for: .vision).map(\.id),
            ["fullscreen", "herdrselect", "deckbuttons", "textsize"]
        )
        for platform in ReleaseNotePlatform.allCases {
            let ids = v151.entries(for: platform).map(\.id)
            XCTAssertEqual(ids.contains("keepscreen"), platform != .vision)
            XCTAssertEqual(ids.contains("hiddendeck"), platform == .phone)
            XCTAssertEqual(ids.contains("duofixes"), platform == .phone)
        }
    }

    /// The 1.5 record rides along under the 1.6 log with its card intact.
    func testTheBankedOneFiveRecordKeepsItsPlatformScoping() throws {
        let v15 = try XCTUnwrap(ReleaseNotes.releases.first { $0.version == "1.5" })
        XCTAssertEqual(
            v15.highlights(for: .phone).map(\.id),
            ["duo", "composermic", "noisereduction", "landscape"]
        )
        XCTAssertEqual(
            v15.highlights(for: .pad).map(\.id),
            ["singlewindow", "composermic", "noisereduction", "airpods"]
        )
        XCTAssertEqual(
            v15.highlights(for: .vision).map(\.id),
            ["composermic", "noisereduction", "airpods", "hermes"]
        )
        for platform in ReleaseNotePlatform.allCases {
            let ids = v15.entries(for: platform).map(\.id)
            XCTAssertEqual(ids.contains("duo"), platform == .phone)
            XCTAssertEqual(ids.contains("singlewindow"), platform == .pad)
        }
    }

    func testTheBankedOneFourTwoRecordKeepsItsPlatformScoping() throws {
        let v142 = try XCTUnwrap(ReleaseNotes.releases.first { $0.version == "1.4.2" })
        for platform in ReleaseNotePlatform.allCases {
            XCTAssertEqual(
                v142.highlights(for: platform).map(\.id),
                ["arrangekeys", "shells", "viewport", "ctrl"]
            )
            XCTAssertEqual(v142.entries(for: platform).map(\.id).contains("guide"), platform == .vision)
        }
    }

    func testTheBankedOneFourOneRecordKeepsItsPlatformScoping() throws {
        let v141 = try XCTUnwrap(ReleaseNotes.releases.first { $0.version == "1.4.1" })
        for platform in [ReleaseNotePlatform.pad, .vision] {
            XCTAssertEqual(v141.highlights(for: platform).count, 4)
            XCTAssertEqual(v141.highlights(for: platform).first?.id, "sidepanel")
            XCTAssertTrue(v141.entries(for: platform).map(\.id).contains("sidepanel"))
        }
        XCTAssertEqual(v141.highlights(for: .phone).count, 3)
        XCTAssertFalse(v141.entries(for: .phone).map(\.id).contains("sidepanel"))
        XCTAssertTrue(v141.entries(for: .phone).map(\.id).contains("handoff"))
    }

    /// The 1.4 record rides along under the 1.4.1 log, and its platform
    /// scoping still holds: keys tap back never on a Vision Pro.
    func testTheBankedOneFourRecordKeepsItsPlatformScoping() throws {
        let v14 = try XCTUnwrap(
            ReleaseNotes.releases.first { $0.version == "1.4" },
            "the log dropped the 1.4 record"
        )
        XCTAssertEqual(v14.highlights(for: .pad).last?.id, "haptics")
        XCTAssertEqual(v14.highlights(for: .vision).last?.id, "fvmedia")
        XCTAssertEqual(v14.highlights(for: .phone).last?.id, "haptics")

        let padIDs = v14.entries(for: .pad).map(\.id)
        XCTAssertTrue(padIDs.contains("haptics"))
        XCTAssertTrue(padIDs.contains("keycommands"))

        let visionIDs = v14.entries(for: .vision).map(\.id)
        XCTAssertFalse(visionIDs.contains("haptics"))
        XCTAssertTrue(visionIDs.contains("keycommands"))
        XCTAssertTrue(visionIDs.contains("fvmedia"))

        let phoneIDs = v14.entries(for: .phone).map(\.id)
        XCTAssertTrue(phoneIDs.contains("haptics"))
    }

    /// The 1.3.1 record rides along under the 1.4 log, and its platform
    /// scoping still holds: the floating bars never on an iPad, the key rail
    /// never on a Vision Pro.
    func testTheBankedOneThreeOneRecordKeepsItsPlatformScoping() throws {
        let v131 = try XCTUnwrap(
            ReleaseNotes.releases.first { $0.version == "1.3.1" },
            "the log dropped the 1.3.1 record"
        )
        let padIDs = v131.entries(for: .pad).map(\.id)
        XCTAssertFalse(padIDs.contains("ornaments"))
        XCTAssertFalse(padIDs.contains("ninety"))
        XCTAssertFalse(padIDs.contains("wheelpin"))
        XCTAssertTrue(padIDs.contains("keyrail"))
        XCTAssertTrue(padIDs.contains("metal"))

        let visionIDs = v131.entries(for: .vision).map(\.id)
        XCTAssertTrue(visionIDs.contains("ornaments"))
        XCTAssertTrue(visionIDs.contains("ninety"))
        XCTAssertFalse(visionIDs.contains("keyrail"))

        let phoneIDs = v131.entries(for: .phone).map(\.id)
        XCTAssertTrue(phoneIDs.contains("keyrail"))
        XCTAssertFalse(phoneIDs.contains("ornaments"))
    }

    /// The 1.3 record rides along too, and its platform scoping still holds:
    /// GLASS never on an iPad, keep-alive never on a Vision Pro.
    func testTheBankedThirteenRecordKeepsItsPlatformScoping() throws {
        let v13 = try XCTUnwrap(
            ReleaseNotes.releases.first { $0.version == "1.3" },
            "the log dropped the 1.3 record"
        )
        let padIDs = v13.entries(for: .pad).map(\.id)
        XCTAssertFalse(padIDs.contains("glass"))
        XCTAssertTrue(padIDs.contains("keepalive"))
        XCTAssertTrue(padIDs.contains("titlebar"))

        let visionIDs = v13.entries(for: .vision).map(\.id)
        XCTAssertTrue(visionIDs.contains("glass"))
        XCTAssertFalse(visionIDs.contains("keepalive"))
        XCTAssertFalse(visionIDs.contains("titlebar"))
    }

    /// A highlight shown where the change it summarises does not exist would
    /// promise a feature the reader cannot find.
    func testNoHighlightIsShownWhereItsOwnChangeIsNot() {
        for release in ReleaseNotes.releases {
            let byID = Dictionary(
                uniqueKeysWithValues: release.entries.map { ($0.id, $0) }
            )
            for highlight in release.highlights {
                XCTAssertFalse(highlight.covers.isEmpty, "\(highlight.id) covers nothing")
                for id in highlight.covers {
                    let entry = try? XCTUnwrap(byID[id], "\(highlight.id) names a missing entry")
                    guard let entry else { continue }
                    XCTAssertTrue(
                        highlight.platforms.isSubset(of: entry.platforms),
                        "\(highlight.id) is shown where \(id) does not ship"
                    )
                }
            }
        }
    }

    func testABankIsOnlyHeadedWhenThisPlatformHasSomethingInIt() {
        for release in ReleaseNotes.releases {
            for platform in ReleaseNotePlatform.allCases {
                for (_, entries) in release.banks(for: platform) {
                    XCTAssertFalse(entries.isEmpty)
                }
            }
        }
        // Before 1.4, APPEARANCE held only GLASS, so it must not head an empty
        // section on iPad in those records; 1.4's live theme editing is for
        // every platform, so there it heads a section everywhere. 1.4.1 has
        // nothing under APPEARANCE at all.
        for release in ReleaseNotes.releases where release.version != "1.4" {
            XCTAssertFalse(release.banks(for: .pad).map(\.bank).contains(.appearance))
        }
        let v13 = ReleaseNotes.releases.first { $0.version == "1.3" }
        XCTAssertEqual(v13?.banks(for: .vision).map(\.bank).contains(.appearance), true)
        let v14 = ReleaseNotes.releases.first { $0.version == "1.4" }
        for platform in ReleaseNotePlatform.allCases {
            XCTAssertEqual(v14?.banks(for: platform).map(\.bank).contains(.appearance), true)
        }
    }

    /// The card says what it is leaving out, and must never re-offer something
    /// it already showed. A card that showed everything (1.4.1) says nothing.
    func testTheAlsoLineNeverRenamesSomethingTheCardAlreadyShowed() throws {
        for release in ReleaseNotes.releases {
            for platform in ReleaseNotePlatform.allCases {
                let shown = release.highlights(for: platform)
                    .reduce(into: Set<String>()) { $0.formUnion($1.covers) }
                guard release.entries(for: platform).contains(where: { !shown.contains($0.id) })
                else {
                    XCTAssertNil(release.alsoLine(for: platform), "\(release.version) \(platform)")
                    continue
                }
                let also = try XCTUnwrap(release.alsoLine(for: platform))
                for id in shown {
                    guard let mention = release.entries
                        .first(where: { $0.id == id })?.mention else { continue }
                    XCTAssertFalse(
                        also.contains(mention),
                        "\(release.version) \(platform)'s also line re-offers \(id)"
                    )
                }
            }
        }
    }

    /// The count is derived, so it can never drift from what is on screen.
    func testTheAlsoLineCountsExactlyTheChangesItDoesNotName() throws {
        for release in ReleaseNotes.releases {
            for platform in ReleaseNotePlatform.allCases {
                let shown = release.highlights(for: platform)
                    .reduce(into: Set<String>()) { $0.formUnion($1.covers) }
                let remaining = release.entries(for: platform)
                    .filter { !shown.contains($0.id) }
                let named = remaining.compactMap(\.mention).prefix(3)
                guard !remaining.isEmpty else {
                    XCTAssertNil(release.alsoLine(for: platform))
                    continue
                }
                let also = try XCTUnwrap(release.alsoLine(for: platform))

                XCTAssertTrue(also.hasPrefix("Also in \(release.version): "))
                for mention in named {
                    XCTAssertTrue(also.contains(mention), "\(platform) dropped \(mention)")
                }
                let unnamed = remaining.count - named.count
                if unnamed > 0 {
                    XCTAssertTrue(
                        also.hasSuffix("— and \(unnamed) more."),
                        "\(platform) miscounts the rest: \(also)"
                    )
                }
            }
        }
    }

    func testEveryChangeIsWrittenOnce() {
        let versions = ReleaseNotes.releases.map(\.version)
        XCTAssertEqual(Set(versions).count, versions.count, "duplicate release")
        for release in ReleaseNotes.releases {
            let ids = release.entries.map(\.id)
            XCTAssertEqual(Set(ids).count, ids.count, "duplicate entry id in \(release.version)")
            let highlightIDs = release.highlights.map(\.id)
            XCTAssertEqual(Set(highlightIDs).count, highlightIDs.count)
            for entry in release.entries {
                XCTAssertFalse(entry.platforms.isEmpty, "\(entry.id) ships nowhere")
            }
        }
    }

    // MARK: The launch gate

    /// The rule no fresh install can prove by hand: 1.2 stamped nothing, so a
    /// missing stamp on an install that is already in use means "updated",
    /// not "new". Getting this backwards silences the notes for exactly the
    /// people they were written for.
    func testAnInstallUpdatingFromAVersionThatStampedNothingIsShownTheNotes() {
        XCTAssertEqual(
            ReleaseNotesGate.decide(
                lastSeen: nil,
                current: "1.3.1",
                installHasPriorUse: true
            ),
            .show
        )
    }

    func testAFirstRunIsStampedWithoutEverShowingTheNotes() {
        XCTAssertEqual(
            ReleaseNotesGate.decide(
                lastSeen: nil,
                current: "1.3.1",
                installHasPriorUse: false
            ),
            .stampSilently
        )
    }

    /// A release that writes notes of its own reopens the card at any version
    /// component — `ReleaseNotes.version` moving to 1.3.1 is what carries
    /// 1.3.1's notes to the people who already saw 1.3's.
    func testANewNotesReleaseReopensTheCard() {
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.5.2", current: ReleaseNotes.version, installHasPriorUse: true),
            .show
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.3", current: "1.3.1", installHasPriorUse: true),
            .show
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.3", current: "1.4", installHasPriorUse: true),
            .show
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.9", current: "2.0", installHasPriorUse: true),
            .show
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1", current: "1.1", installHasPriorUse: true),
            .show
        )
    }

    /// A patch BUILD without notes of its own leaves `ReleaseNotes.version`
    /// alone, compares equal, and must not re-present old notes.
    func testABuildWithoutItsOwnNotesDoesNotReopenTheCard() {
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.6", current: ReleaseNotes.version, installHasPriorUse: true),
            .nothing
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.3", current: "1.3", installHasPriorUse: true),
            .nothing
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(
                lastSeen: "1.3.1",
                current: "1.3.1",
                installHasPriorUse: true
            ),
            .nothing
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(
                lastSeen: "1.3.0",
                current: "1.3",
                installHasPriorUse: true
            ),
            .nothing
        )
    }

    /// A TestFlight build older than the stamp, and a stamp nobody can parse.
    /// Neither is a reason to nag; a broken stamp is repaired by showing once.
    func testADowngradeIsSilentAndAnUnreadableStampRecovers() {
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.4", current: "1.3.1", installHasPriorUse: true),
            .nothing
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.3.9", current: "1.3.1", installHasPriorUse: true),
            .nothing
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "beta", current: "1.3.1", installHasPriorUse: true),
            .show
        )
        XCTAssertEqual(
            ReleaseNotesGate.decide(lastSeen: "1.3", current: "", installHasPriorUse: true),
            .nothing
        )
    }

    // MARK: The stamp

    func testTheSeenStampReadsBackAndStartsEmpty() throws {
        let suite = "app.multiplexterm.tests.releaseNotes.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ReleaseNotesStore(defaults: defaults)
        XCTAssertNil(store.lastSeenVersion)
        store.markSeen("1.3.1")
        XCTAssertEqual(ReleaseNotesStore(defaults: defaults).lastSeenVersion, "1.3.1")
    }
}
