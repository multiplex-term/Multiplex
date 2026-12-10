import Foundation

/// Which platforms a release note is true for. Resolved by the view (the
/// models layer imports no UIKit), the way `TerminalGuideContext` already is.
enum ReleaseNotePlatform: CaseIterable, Equatable {
    case phone
    case pad
    case vision

    static let all: Set<ReleaseNotePlatform> = Set(allCases)
    static let iOS: Set<ReleaseNotePlatform> = [.phone, .pad]
}

/// The banks the full record is grouped into, in reading order.
enum ReleaseNoteBank: CaseIterable, Equatable {
    case backends
    case terminal
    case away
    case appearance
    case elsewhere

    var title: String {
        switch self {
        case .backends: "BACKENDS"
        case .terminal: "TERMINAL"
        case .away: "WHILE YOU’RE AWAY"
        case .appearance: "APPEARANCE"
        case .elsewhere: "ELSEWHERE"
        }
    }
}

/// One change, as the full record states it.
struct ReleaseNoteEntry: Equatable {
    let id: String
    let bank: ReleaseNoteBank
    let title: String
    let body: String
    /// Shown only where the change is platform-scoped — an entry every
    /// platform gets would spend a row saying so.
    let tag: String?
    let platforms: Set<ReleaseNotePlatform>
    /// Short noun phrase for the card's "also in" line. Entries without one
    /// are still counted there, just not named.
    let mention: String?
}

/// One row of the launch card. It summarises one or more entries of the full
/// record, and `covers` is what keeps the card's "also" line from re-naming
/// something the card already said.
struct ReleaseNoteHighlight: Equatable {
    let id: String
    let covers: Set<String>
    let title: String
    let body: String
    let tag: String?
    let platforms: Set<ReleaseNotePlatform>
}

/// One release's record: its promise line, every entry, and the card rows
/// that summarise them. `ReleaseNotes.releases` keeps one per release the
/// full log still carries, so a reader updating across two releases at once
/// is shown the newest card and misses neither record.
struct ReleaseNotesRelease: Equatable {
    let version: String
    /// The one sentence the release notes already lead with.
    let promise: String
    let entries: [ReleaseNoteEntry]
    /// Order matters: the card takes the first `ReleaseNotes.highlightCount`
    /// that this platform gets, so each device's fourth row is the one that
    /// is actually about it.
    let highlights: [ReleaseNoteHighlight]

    func entries(for platform: ReleaseNotePlatform) -> [ReleaseNoteEntry] {
        entries.filter { $0.platforms.contains(platform) }
    }

    /// The full record, grouped. A bank with nothing on this platform is
    /// dropped whole — an empty APPEARANCE header on iPad would be a heading
    /// for nothing.
    func banks(
        for platform: ReleaseNotePlatform
    ) -> [(bank: ReleaseNoteBank, entries: [ReleaseNoteEntry])] {
        let visible = entries(for: platform)
        return ReleaseNoteBank.allCases.compactMap { bank in
            let banked = visible.filter { $0.bank == bank }
            return banked.isEmpty ? nil : (bank, banked)
        }
    }

    func highlights(for platform: ReleaseNotePlatform) -> [ReleaseNoteHighlight] {
        Array(
            highlights
                .filter { $0.platforms.contains(platform) }
                .prefix(ReleaseNotes.highlightCount)
        )
    }

    /// What the card admits it is leaving out: the first three unshown changes
    /// by name, then a count of the rest. Derived rather than authored, so it
    /// can never drift from what the card above it is actually showing.
    func alsoLine(for platform: ReleaseNotePlatform) -> String? {
        let shown = highlights(for: platform).reduce(into: Set<String>()) {
            $0.formUnion($1.covers)
        }
        let remaining = entries(for: platform).filter { !shown.contains($0.id) }
        guard !remaining.isEmpty else { return nil }

        let named = remaining.compactMap(\.mention).prefix(3)
        let unnamed = remaining.count - named.count
        guard !named.isEmpty else {
            return "Also in \(version): \(unnamed) more \(unnamed == 1 ? "change" : "changes")."
        }

        var sentence = "Also in \(version): " + Self.listed(Array(named), closing: unnamed == 0)
        if unnamed > 0 {
            sentence += " — and \(unnamed) more."
        }
        return sentence
    }

    /// "a, b, and c" when the list ends the sentence; "a, b, c" when a count
    /// is about to follow it.
    private static func listed(_ items: [String], closing: Bool) -> String {
        guard closing, items.count > 1 else { return items.joined(separator: ", ") }
        guard items.count > 2 else { return items.joined(separator: " and ") + "." }
        return items.dropLast().joined(separator: ", ") + ", and \(items[items.count - 1])."
    }
}

/// What each release changed, said once. The launch card renders the newest
/// release's `highlights`; the full record renders every release's `banks`,
/// newest first. Both filter by platform, so GLASS is never promised to an
/// iPad and background keep-alive never to a Vision Pro.
///
/// Reconciled with `fastlane/metadata/*/release_notes_*.txt` whenever it
/// changes — same release, same words (docs/agents/release-and-metadata.md).
enum ReleaseNotes {
    /// Newest first. The launch card speaks only for the first; the log
    /// carries them all.
    static let releases: [ReleaseNotesRelease] = [v16, v152, v151, v15, v142, v141, v14, v131, v13]

    /// The release the launch card announces.
    static var current: ReleaseNotesRelease { releases[0] }

    /// Deliberately not the running build's `CFBundleShortVersionString`:
    /// this moves only when new notes are written, so a patch build without
    /// notes of its own cannot present itself as a release that has some.
    static var version: String { current.version }

    static var promise: String { current.promise }

    /// The card is a five-second read. Four rows is what fits every device
    /// without scrolling; the rest is one press away. A patch release with
    /// fewer changes for a platform shows what it has — 1.4.1 is three rows
    /// on an iPhone, which the side panel never reaches.
    static let highlightCount = 4

    static var allEntries: [ReleaseNoteEntry] { current.entries }
    static var allHighlights: [ReleaseNoteHighlight] { current.highlights }

    static func entries(for platform: ReleaseNotePlatform) -> [ReleaseNoteEntry] {
        current.entries(for: platform)
    }

    static func banks(
        for platform: ReleaseNotePlatform
    ) -> [(bank: ReleaseNoteBank, entries: [ReleaseNoteEntry])] {
        current.banks(for: platform)
    }

    static func highlights(for platform: ReleaseNotePlatform) -> [ReleaseNoteHighlight] {
        current.highlights(for: platform)
    }

    static func alsoLine(for platform: ReleaseNotePlatform) -> String? {
        current.alsoLine(for: platform)
    }

    // MARK: - 1.6

    private static let v16 = ReleaseNotesRelease(
        version: "1.6",
        promise: "Rex sessions join the wall beside tmux and herdr, and a "
            + "host's agents can open web pages beside your terminal.",
        entries: [
            ReleaseNoteEntry(
                id: "rex",
                bank: .backends,
                title: "Rex sessions on the wall",
                body: "A host that runs Rex (superlogical.com/rex) can show "
                    + "its Rex sessions as tiles beside its tmux and herdr "
                    + "ones. Press + REX on the host's rail, or check REX in "
                    + "Host Settings → Backends. Agents in a Rex terminal "
                    + "show RUNNING and NEEDS YOU on the tile.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "rexpanes",
                bank: .backends,
                title: "A Rex tab draws its panes",
                body: "A tile opens the Rex window as a tab, with its panes "
                    + "laid out as in Rex. Tap a pane to type in it; drag the "
                    + "line between two panes to resize them. The REX key "
                    + "splits the focused pane right or down, zooms or closes "
                    + "it, opens a new Rex tab, or switches to another "
                    + "terminal of the session.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "rexnew",
                bank: .backends,
                title: "New Rex sessions",
                body: "New Session and + TAB can create a Rex session while "
                    + "a Rex server is running on the host. Without one, the "
                    + "app says so and creates nothing.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "new Rex sessions"
            ),
            ReleaseNoteEntry(
                id: "agentbrowser",
                bank: .terminal,
                title: "Agent browser (experimental)",
                body: "Host Settings → Agent browser lets a host's agents "
                    + "open and operate web pages in tabs beside your "
                    + "terminal, loaded through the host. It is off by "
                    + "default and needs mpx 0.2 on the host; INSTALL SKILL "
                    + "shows the agents how to use it.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "windowkey",
                bank: .terminal,
                title: "The backend key lights for more windows",
                body: "The TMUX, HRDR or REX key lights up when the session "
                    + "has more than one window to switch between.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "a backend key that lights for more windows"
            ),
            ReleaseNoteEntry(
                id: "pencillock",
                bank: .terminal,
                title: "Apple Pencil respects a locked keyboard",
                body: "With the keyboard locked, Apple Pencil no longer "
                    + "writes on the terminal: a stroke taps, selects and "
                    + "scrolls like a finger. Unlocked, the Pencil still "
                    + "handwrites text.",
                tag: "iPad",
                platforms: [.pad],
                mention: "Apple Pencil that respects a locked keyboard"
            ),
            ReleaseNoteEntry(
                id: "duoliveactivity",
                bank: .terminal,
                title: "The side column clears a Live Activity",
                body: "When a Live Activity pushes the clock and Wi-Fi "
                    + "symbols down the side column, the column's buttons "
                    + "move down with them instead of sitting underneath, "
                    + "and move back up when it ends.",
                tag: "iPhone Duo",
                platforms: [.phone],
                mention: "a side column that clears a Live Activity"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "rex",
                covers: ["rex"],
                title: "Rex sessions on the wall",
                body: "Press + REX on a host's rail: one tile per Rex "
                    + "session.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "rexpanes",
                covers: ["rexpanes"],
                title: "A Rex tab draws its panes",
                body: "Tap a pane to type; the REX key splits, zooms and "
                    + "closes.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "agentbrowser",
                covers: ["agentbrowser"],
                title: "Agent browser (experimental)",
                body: "Agents open web pages beside your terminal. Turn it "
                    + "on in Host Settings.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "pencillock",
                covers: ["pencillock"],
                title: "Apple Pencil respects a locked keyboard",
                body: "A stroke scrolls and selects instead of writing.",
                tag: nil,
                platforms: [.pad]
            ),
            ReleaseNoteHighlight(
                id: "duoliveactivity",
                covers: ["duoliveactivity"],
                title: "The side column clears a Live Activity",
                body: "On iPhone Duo its buttons move below the clock.",
                tag: nil,
                platforms: [.phone]
            ),
            ReleaseNoteHighlight(
                id: "windowkey",
                covers: ["windowkey"],
                title: "The backend key lights for more windows",
                body: "TMUX, HRDR or REX lights when there is a window to "
                    + "switch to.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.5.2

    private static let v152 = ReleaseNotesRelease(
        version: "1.5.2",
        promise: "Find text in the file viewer, lock the keyboard closed on "
            + "Vision Pro, and give the iPhone Duo key row the full width.",
        entries: [
            ReleaseNoteEntry(
                id: "viewerfind",
                bank: .terminal,
                title: "Find in the file viewer",
                body: "Press FIND on the file viewer's bar, or Command-F with "
                    + "a keyboard, and type: every match is marked, with a "
                    + "count, and Return or the arrows step through them "
                    + "(Command-G and Shift-Command-G from the keyboard). It "
                    + "works on code, diffs and rendered markdown, and stays "
                    + "open as you pick other files from the tree.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "visionkeylock",
                bank: .terminal,
                title: "Lock the keyboard closed",
                body: "Hold the keyboard key under the window, or use "
                    + "three-dot menu → Lock Keyboard Closed: the key turns "
                    + "into a padlock and selecting the terminal no longer "
                    + "brings up the keyboard. The other keys under the "
                    + "window keep working.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: "Lock Keyboard Closed"
            ),
            ReleaseNoteEntry(
                id: "slashcommand",
                bank: .terminal,
                title: "Slash commands are not file paths",
                body: "Tapping a slash command such as /compact in an agent's "
                    + "input bar or command list no longer offers to open it "
                    + "as a file. Real paths still open.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "slash commands no longer taken for paths"
            ),
            ReleaseNoteEntry(
                id: "duokeyrow",
                bank: .terminal,
                title: "The iPhone Duo key row takes the full width",
                body: "On both displays the key row runs under the side "
                    + "column, so the keys have more room, and the keys at "
                    + "its ends stay clear of the rounded corners. The bottom "
                    + "bar of a file viewer or web page tab clears the "
                    + "corners too, and the closed display in landscape "
                    + "loses its grey bands.",
                tag: "iPhone Duo",
                platforms: [.phone],
                mention: "a full-width iPhone Duo key row"
            ),
            ReleaseNoteEntry(
                id: "phonelockkeys",
                bank: .terminal,
                title: "A locked keyboard keeps the key row",
                body: "Locking the keyboard no longer takes keys off a roomy "
                    + "key row: in landscape, ~ and / stay, with RET added "
                    + "alongside them.",
                tag: "iPhone",
                platforms: [.phone],
                mention: "a key row that keeps its keys when locked"
            ),
            ReleaseNoteEntry(
                id: "displayzoom",
                bank: .terminal,
                title: "The terminal fits under More Space",
                body: "With Display Zoom set to More Space, the terminal no "
                    + "longer draws magnified, cutting off its top row and "
                    + "landing taps off the rows you see.",
                tag: "iPad",
                platforms: [.pad],
                mention: "a terminal that fits under More Space"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "viewerfind",
                covers: ["viewerfind"],
                title: "Find in the file viewer",
                body: "FIND or Command-F marks every match; Return steps "
                    + "through them.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "visionkeylock",
                covers: ["visionkeylock"],
                title: "Lock the keyboard closed",
                body: "Hold the keyboard key under the window; the keys "
                    + "beside it keep working.",
                tag: nil,
                platforms: [.vision]
            ),
            ReleaseNoteHighlight(
                id: "duokeyrow",
                covers: ["duokeyrow"],
                title: "A full-width key row on iPhone Duo",
                body: "It runs under the side column and clears the rounded "
                    + "corners.",
                tag: nil,
                platforms: [.phone]
            ),
            ReleaseNoteHighlight(
                id: "displayzoom",
                covers: ["displayzoom"],
                title: "The terminal fits under More Space",
                body: "Display Zoom no longer magnifies the grid or throws "
                    + "taps off.",
                tag: nil,
                platforms: [.pad]
            ),
            ReleaseNoteHighlight(
                id: "slashcommand",
                covers: ["slashcommand"],
                title: "Slash commands stay commands",
                body: "Tapping /compact no longer offers to open a file.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.5.1

    private static let v151 = ReleaseNotesRelease(
        version: "1.5.1",
        promise: "Give the whole window to the terminal, and select text in "
            + "herdr panes the way a mouse drag does on your desktop.",
        entries: [
            ReleaseNoteEntry(
                id: "herdrselect",
                bank: .backends,
                title: "Select Text stays inside the herdr pane",
                body: "On herdr 0.9 and later, a selection stays inside the "
                    + "pane you pressed. A multi-line copy no longer picks up "
                    + "the sidebar's border or drops the pane's right edge, "
                    + "and a zoomed pane selects as the whole pane.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "herdrdrag",
                bank: .backends,
                title: "Long-press and drag to select in herdr",
                body: "Long-press text in a herdr pane and keep going into a "
                    + "drag: herdr selects inside the pane, as a mouse drag "
                    + "does in iTerm or Ghostty, and puts the text on the "
                    + "clipboard when you lift. A long press that doesn't "
                    + "move still opens SELECT / SELECT ALL / PASTE.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "herdrsidebar",
                bank: .backends,
                title: "Show or hide herdr's sidebar",
                body: "The HRDR panel's Workspaces group gains Toggle Sidebar.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "Toggle Sidebar in the HRDR panel"
            ),
            ReleaseNoteEntry(
                id: "fullscreen",
                bank: .terminal,
                title: "Full screen for the terminal",
                body: "Three-dot menu → Full Screen hands the window to the "
                    + "terminal: the rails, tabs and keys step aside, and the "
                    + "agent bar folds to its dot. One button in the corner "
                    + "brings them back, and a locked keyboard unlocks from "
                    + "its KEYBOARD LOCKED tip.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "textsize",
                bank: .terminal,
                title: "Step the text size without reopening the menu",
                body: "Smaller Text and Larger Text leave the three-dot menu "
                    + "open, so you can keep tapping while you watch the "
                    + "terminal resize.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "text size steps that keep the menu open"
            ),
            ReleaseNoteEntry(
                id: "keepscreen",
                bank: .terminal,
                title: "Keep the screen on",
                body: "Settings → Screen → Keep screen on keeps the display "
                    + "lit while a terminal or the file viewer is on screen, "
                    + "instead of dimming on Auto-Lock. The deck alone still "
                    + "sleeps as usual. Off by default.",
                tag: nil,
                platforms: ReleaseNotePlatform.iOS,
                mention: "Keep screen on"
            ),
            ReleaseNoteEntry(
                id: "hiddendeck",
                bank: .terminal,
                title: "A hidden deck stays hidden",
                body: "A deck you hid with HIDE stays hidden when you rotate "
                    + "between landscape and portrait, or leave the app and "
                    + "come back.",
                tag: "iPhone",
                platforms: [.phone],
                mention: "a hidden deck that stays hidden"
            ),
            ReleaseNoteEntry(
                id: "duofixes",
                bank: .terminal,
                title: "iPhone Duo fixes",
                body: "On the open display, the file viewer's top bar clears "
                    + "the clock, so CLOSE is no longer hidden. On the closed "
                    + "display, the TMUX / HRDR panel opens beside the side "
                    + "column and gets the full screen.",
                tag: "iPhone Duo",
                platforms: [.phone],
                mention: "iPhone Duo fixes"
            ),
            ReleaseNoteEntry(
                id: "newhost",
                bank: .elsewhere,
                title: "New hosts land at the top",
                body: "A host you add, or bind with mpx, appears at the top "
                    + "of the host list instead of the bottom.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "new hosts at the top of the list"
            ),
            ReleaseNoteEntry(
                id: "deckbuttons",
                bank: .elsewhere,
                title: "SHELL and the three-dot button answer every press",
                body: "A host's SHELL and three-dot buttons on the deck "
                    + "respond anywhere on them. A press near their top edge, "
                    + "where Vision Pro often lands a pinch, used to do nothing.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "deck buttons that answer every press"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "fullscreen",
                covers: ["fullscreen"],
                title: "Full screen for the terminal",
                body: "Three-dot menu → Full Screen. One button in the corner "
                    + "brings the chrome back.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "herdrselect",
                covers: ["herdrselect", "herdrdrag"],
                title: "Select text in herdr panes",
                body: "Selections stay inside the pane; long-press and drag "
                    + "to let herdr select.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "keepscreen",
                covers: ["keepscreen"],
                title: "Keep the screen on",
                body: "Settings → Screen keeps a terminal lit past Auto-Lock.",
                tag: nil,
                platforms: ReleaseNotePlatform.iOS
            ),
            ReleaseNoteHighlight(
                id: "deckbuttons",
                covers: ["deckbuttons"],
                title: "Deck buttons answer every press",
                body: "A pinch near the top of SHELL or the three-dot button "
                    + "lands now.",
                tag: nil,
                platforms: [.vision]
            ),
            ReleaseNoteHighlight(
                id: "textsize",
                covers: ["textsize"],
                title: "Step the text size in one go",
                body: "Smaller / Larger Text keep the three-dot menu open.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.5

    private static let v15 = ReleaseNotesRelease(
        version: "1.5",
        promise: "Talk to your agent through the message box, with background "
            + "noise filtered out — and a layout that follows the device "
            + "you hold.",
        entries: [
            ReleaseNoteEntry(
                id: "duo",
                bank: .terminal,
                title: "The shell follows iPhone Duo",
                body: "On the closed display the chips stack beside the clock, "
                    + "on the camera's side in landscape. Folded as a book, the "
                    + "deck takes the left page and the terminal the right; "
                    + "folded as a laptop, the terminal sits above the fold and "
                    + "the deck below. HIDE hands the whole display to the "
                    + "terminal and stays hidden when you rotate. In Split View "
                    + "a half behaves like an iPhone.",
                tag: "iPhone Duo",
                platforms: [.phone],
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "landscape",
                bank: .terminal,
                title: "Small iPhones get the whole width in landscape",
                body: "The deck rail steps aside whenever it would leave the "
                    + "terminal too narrow, so SE-size phones get a full-width "
                    + "terminal. Swipe from the edge to return to the deck.",
                tag: "iPhone",
                platforms: [.phone],
                mention: "full-width landscape on small iPhones"
            ),
            ReleaseNoteEntry(
                id: "singlewindow",
                bank: .terminal,
                title: "Single-window mode on iPad",
                body: "Settings → Window mode → Single-window mode runs "
                    + "Multiplex in one window, as on iPhone: the deck beside "
                    + "the terminal, sessions as tabs. Off by default; it takes "
                    + "effect the next time Multiplex launches.",
                tag: "iPad",
                platforms: [.pad],
                mention: "single-window mode"
            ),
            ReleaseNoteEntry(
                id: "composermic",
                bank: .terminal,
                title: "A mic in the message box",
                body: "Tap the mic beside the send button and talk; words land "
                    + "in the message as you speak. Sending mid-sentence waits "
                    + "for the last words.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "a mic in the message box"
            ),
            ReleaseNoteEntry(
                id: "noisereduction",
                bank: .terminal,
                title: "Dictation filters out background noise",
                body: "Settings → Voice input downloads a noise-reduction model "
                    + "that cleans the microphone before dictation hears it. "
                    + "Turn Noise reduction off there at any time.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "noise reduction for dictation"
            ),
            ReleaseNoteEntry(
                id: "airpods",
                bank: .terminal,
                title: "Dictation listens through AirPods",
                body: "With AirPods or another Bluetooth headset connected, "
                    + "its microphone does the listening instead of the "
                    + "device's own.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "AirPods dictation"
            ),
            ReleaseNoteEntry(
                id: "hermes",
                bank: .terminal,
                title: "Hermes Agent is recognized again",
                body: "Hosts with Hermes Agent's current installer get its "
                    + "chips and deck label back.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "Hermes Agent recognized again"
            ),
            ReleaseNoteEntry(
                id: "claudetrust",
                bank: .away,
                title: "Claude Code's folder-trust question alerts you",
                body: "Claude Code asking whether to trust a folder now raises "
                    + "an agent alert, like its other prompts.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "an alert for Claude Code's folder-trust question"
            ),
            ReleaseNoteEntry(
                id: "notmux",
                bank: .elsewhere,
                title: "The NO TMUX hint reads across the tile",
                body: "A NO TMUX or NO HERDR tile's hint wraps across the tile "
                    + "instead of one character per line.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "duo",
                covers: ["duo"],
                title: "The shell follows iPhone Duo",
                body: "Closed, folded as a book or as a laptop — deck and "
                    + "terminal take the layout the pose suggests.",
                tag: "iPhone Duo",
                platforms: [.phone]
            ),
            ReleaseNoteHighlight(
                id: "singlewindow",
                covers: ["singlewindow"],
                title: "Single-window mode",
                body: "Settings → Window mode puts the deck and your sessions "
                    + "in one window, as on iPhone.",
                tag: "iPad",
                platforms: [.pad]
            ),
            ReleaseNoteHighlight(
                id: "composermic",
                covers: ["composermic"],
                title: "A mic in the message box",
                body: "Tap it and talk; words land as you speak, and send "
                    + "waits for the last ones.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "noisereduction",
                covers: ["noisereduction"],
                title: "Dictation filters out background noise",
                body: "Download the model in Settings → Voice input.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "landscape",
                covers: ["landscape"],
                title: "Full width in landscape",
                body: "SE-size iPhones give the terminal the whole width; "
                    + "swipe from the edge for the deck.",
                tag: "iPhone",
                platforms: [.phone]
            ),
            ReleaseNoteHighlight(
                id: "airpods",
                covers: ["airpods"],
                title: "Dictation listens through AirPods",
                body: "A connected Bluetooth headset's mic does the listening.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "hermes",
                covers: ["hermes"],
                title: "Hermes Agent is recognized again",
                body: "Its chips and deck label return on hosts with the "
                    + "current installer.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.4.2

    private static let v142 = ReleaseNotesRelease(
        version: "1.4.2",
        promise: "Arrange the keys your way, connect to fish and csh hosts, "
            + "and open remote web addresses more reliably.",
        entries: [
            ReleaseNoteEntry(
                id: "shells",
                bank: .backends,
                title: "Hosts with fish or csh now work",
                body: "Multiplex runs its remote commands through sh, so "
                    + "Test Connection, deck refresh, New Session and attach "
                    + "work without changing the host's login shell. If a "
                    + "probe still fails, the error includes shell diagnostics.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "arrangekeys",
                bank: .terminal,
                title: "Arrange the keys your way",
                body: "Open the terminal's three-dot menu and choose Arrange "
                    + "Keys. Drag a key onto another to reorder, then press "
                    + "DONE; RESET restores the shipped order. The layout "
                    + "stays on this device and applies to every tab. On "
                    + "Vision Pro, keys can cross to the other side of the title.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "ctrl",
                bank: .terminal,
                title: "CTRL panels no longer stack",
                body: "Holding CTRL replaces an open C / B quick-key panel "
                    + "with Key Commands instead of leaving both open.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "CTRL panels that no longer stack"
            ),
            ReleaseNoteEntry(
                id: "viewport",
                bank: .terminal,
                title: "Remote web addresses take the right route",
                body: "The viewport recognises IPv4-mapped IPv6 addresses "
                    + "in every spelling. A mapped localhost opens via the "
                    + "SSH host rather than connecting to this device, and "
                    + "local-network addresses get the right reach label.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "guide",
                bank: .terminal,
                title: "Guide moves into the three-dot menu",
                body: "Find Guide in the terminal's three-dot menu instead "
                    + "of the console row.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: "Guide in the three-dot menu"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "arrangekeys",
                covers: ["arrangekeys"],
                title: "Arrange the keys your way",
                body: "Three-dot menu → Arrange Keys. Drag to reorder, then "
                    + "DONE. Remembered on this device, across every tab.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "shells",
                covers: ["shells"],
                title: "Hosts with fish or csh now work",
                body: "Connect, create and attach without changing the "
                    + "host's login shell.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "viewport",
                covers: ["viewport"],
                title: "Remote links take the right route",
                body: "Mapped IPv6 localhost addresses open via the SSH "
                    + "host, not this device.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "ctrl",
                covers: ["ctrl"],
                title: "CTRL panels no longer stack",
                body: "Hold CTRL to replace C / B with Key Commands "
                    + "instead of leaving both open.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.4.1

    private static let v141 = ReleaseNotesRelease(
        version: "1.4.1",
        promise: "Links and paths open beside the terminal, the app speaks "
            + "Traditional Chinese and Japanese, and Antigravity CLI and "
            + "Hermes Agent join the agent roster.",
        entries: [
            // MARK: Terminal
            ReleaseNoteEntry(
                id: "sidepanel",
                bank: .terminal,
                title: "Links and paths open beside the terminal",
                body: "A confirmed web link or file path opens in a side panel "
                    + "next to the pane instead of a new tab — the terminal "
                    + "never changes size. Drag its edge to resize it, open "
                    + "another and it takes the first one's place, or press "
                    + "↗ TAB to move it into a tab. Open File from Shortcuts "
                    + "lands there too.",
                tag: "iPad · Vision Pro",
                platforms: [.pad, .vision],
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "agents",
                bank: .terminal,
                title: "Antigravity CLI and Hermes Agent join the agent roster",
                body: "Both are detected in panes, each with its own chip "
                    + "strip, NEW SESSION launch with model and first prompt, "
                    + "and a place in widgets and Shortcuts. Hermes Agent runs the "
                    + "prompt, then reopens on that conversation.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "Antigravity CLI and Hermes Agent on the roster"
            ),

            // MARK: Elsewhere
            ReleaseNoteEntry(
                id: "languages",
                bank: .elsewhere,
                title: "Traditional Chinese and Japanese",
                body: "Sheets, alerts, menus, the Guide and notifications are "
                    + "translated; pick the language per app in Settings ▸ "
                    + "Multiplex ▸ Language — the LANGUAGE row in Multiplex "
                    + "Settings takes you there. The short key labels stay "
                    + "English.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "Traditional Chinese and Japanese"
            ),
            ReleaseNoteEntry(
                id: "handoff",
                bank: .elsewhere,
                title: "Copy a session's attach command",
                body: "Long-press a session tile and pick Copy Command for "
                    + "Handoff: the clipboard gets the line that attaches that "
                    + "very session from a terminal on the host machine itself "
                    + "— tmux and herdr alike.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "copy-for-handoff on session tiles"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "sidepanel",
                covers: ["sidepanel"],
                title: "Links and paths open beside the terminal",
                body: "A side panel next to the pane — resize it, replace it, "
                    + "or press ↗ TAB to make it a tab. The terminal never "
                    + "changes size.",
                tag: "iPad · Vision Pro",
                platforms: [.pad, .vision]
            ),
            ReleaseNoteHighlight(
                id: "languages",
                covers: ["languages"],
                title: "Traditional Chinese and Japanese",
                body: "Pick the language per app in Settings ▸ Multiplex ▸ "
                    + "Language; the LANGUAGE row takes you there.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "agents",
                covers: ["agents"],
                title: "Antigravity CLI and Hermes Agent join the roster",
                body: "Detected in panes, with their own chips and NEW SESSION "
                    + "launch with model and first prompt.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "handoff",
                covers: ["handoff"],
                title: "Copy a session's attach command",
                body: "Long-press a tile for the line that attaches that "
                    + "session from a terminal on the host itself.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.4

    private static let v14 = ReleaseNotesRelease(
        version: "1.4",
        promise: "Hold CTRL for the chords your keyboard cannot press, write "
            + "to your agent in a message box, and watch every host's latency "
            + "from the deck.",
        entries: [
            // MARK: Terminal
            ReleaseNoteEntry(
                id: "keycommands",
                bank: .terminal,
                title: "Hold CTRL for Key Commands",
                body: "Hold CTRL on the key rail or the key cluster for saved "
                    + "chords the software keyboard cannot press — Shift+Enter, "
                    + "a double Ctrl-C, Option+Backspace to delete a word. "
                    + "CUSTOM SETUP adds any Ctrl/Shift/Option chord or a "
                    + "one-line text macro, repeated up to five times, closing "
                    + "the panel or not, synced to your other devices. Free "
                    + "keeps five; Pro raises the set to twelve. The Guide "
                    + "gains a HOLD CTRL card.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "messagebox",
                bank: .terminal,
                title: "A message box for your agent",
                body: "The speech-bubble key on the key rail opens a chat-style "
                    + "field under the terminal: write with autocorrect and "
                    + "your keyboard's dictation, attach photos or files "
                    + "(uploaded to the pane's folder), then send it all as one "
                    + "message. The rail keeps driving the pane while you "
                    + "write; the Guide gains a MESSAGE BOX card.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "tmuxpanel",
                bank: .terminal,
                title: "The TMUX panel stays open — and resizes panes",
                body: "The shortcut panel holds while you switch or move "
                    + "between windows, workspaces and panes, with ACTIVE "
                    + "following where you land. An arrow row resizes panes — "
                    + "tap to nudge, hold to repeat. Every command runs over "
                    + "the control connection, so no more stray letters from a "
                    + "dropped prefix; Rename Window gets its own name field, "
                    + "and the cycling rows are gone — those are directly "
                    + "selectable.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "a TMUX panel that stays open and resizes panes"
            ),
            ReleaseNoteEntry(
                id: "dictation",
                bank: .terminal,
                title: "Dictate in your own languages",
                body: "Tap the globe in the LISTENING bar to switch among your "
                    + "preferred languages.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "dictation in your own languages"
            ),
            ReleaseNoteEntry(
                id: "taplinks",
                bank: .terminal,
                title: "Tap a link or path",
                body: "Its sheet comes up on the first press, tmux mouse on or "
                    + "not, and a file name at the right edge no longer "
                    + "swallows the next row's word.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "links and paths that open on tap"
            ),
            ReleaseNoteEntry(
                id: "fvmedia",
                bank: .terminal,
                title: "PDFs and sound files in the File Viewer",
                body: "PDFs open as continuous pages with pinch to zoom and a "
                    + "page readout; locked ones offer UNLOCK. MP3, M4A, WAV, "
                    + "FLAC, AIFF and CAF play with PLAY/PAUSE, a scrubber, "
                    + "15 s skips and a remembered volume — and keep playing "
                    + "while you type elsewhere.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "grok",
                bank: .terminal,
                title: "Grok Build joins the agent roster",
                body: "Detected in panes, with its own chip strip, NEW SESSION "
                    + "launch with model and first prompt, and Pro alerts when "
                    + "it needs permission or an answer.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "Grok Build on the agent roster"
            ),
            ReleaseNoteEntry(
                id: "haptics",
                bank: .terminal,
                title: "Keys tap back",
                body: "The key rail, panel buttons and agent chips give a light "
                    + "haptic on press.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS,
                mention: nil
            ),

            // MARK: Appearance
            ReleaseNoteEntry(
                id: "themelive",
                bank: .appearance,
                title: "Theme edits show live",
                body: "Open terminal windows follow the editor as you change "
                    + "colors — Save keeps them, Back restores the old theme.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "live theme editing"
            ),

            // MARK: Elsewhere
            ReleaseNoteEntry(
                id: "stats",
                bank: .elsewhere,
                title: "Connection Stats",
                body: "A live latency chip on every host rail, and a Pro board "
                    + "with per-host drill-in: round-trips, typing echo, mosh "
                    + "loss and roams, reconnects, and data volume. Off switch "
                    + "in Settings.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "widgetsession",
                bank: .elsewhere,
                title: "Widgets show the session you last opened",
                body: "On each host, herdr included — or the one you pick in "
                    + "the widget's Session setting.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "widgets that follow your last session"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "keycommands",
                covers: ["keycommands"],
                title: "Hold CTRL for Key Commands",
                body: "Saved chords the software keyboard cannot press — "
                    + "Shift+Enter, a double Ctrl-C — plus your own, synced "
                    + "across devices.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "messagebox",
                covers: ["messagebox"],
                title: "A message box for your agent",
                body: "Write with autocorrect and dictation, attach photos or "
                    + "files, and send it all as one message.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "stats",
                covers: ["stats"],
                title: "Connection Stats",
                body: "A live latency chip on every host rail; Pro drills into "
                    + "round-trips, echo, mosh loss and reconnects.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "haptics",
                covers: ["haptics"],
                title: "Keys tap back",
                body: "The key rail, panel buttons and agent chips give a light "
                    + "haptic on press.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS
            ),
            ReleaseNoteHighlight(
                id: "fvmedia",
                covers: ["fvmedia"],
                title: "PDFs and sound files in the File Viewer",
                body: "Continuous pages with pinch to zoom; sound files play "
                    + "on while you type elsewhere.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )

    // MARK: - 1.3.1

    private static let v131 = ReleaseNotesRelease(
        version: "1.3.1",
        promise: "Pictures in your READMEs, file paths that work in split "
            + "panes, and a cleanup pass over selection, scrolling and mosh.",
        entries: [
            // MARK: Terminal
            ReleaseNoteEntry(
                id: "mdimages",
                bank: .terminal,
                title: "Pictures in your READMEs",
                body: "In a rendered document the “image: …” placeholder is a "
                    + "link — press it and the picture appears in the text "
                    + "column. Press the caption to hide it, tap for "
                    + "full-screen zoom; web-hosted images stay behind the "
                    + "link confirmation, which now offers a docked ⌗ viewport.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "splitpaths",
                bank: .terminal,
                title: "File paths work in split panes",
                body: "A path wrapped at a pane border is stitched back "
                    + "together, a match never picks up the neighbouring "
                    + "pane's text, and a relative path resolves against the "
                    + "pane you pressed.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "selectanchor",
                bank: .terminal,
                title: "Selection stays where you pressed",
                body: "The SELECT block and the SELECT TEXT bar could drift a "
                    + "keyboard height up — or off screen — on mosh tabs and "
                    + "in scrolled-back terminals. Both anchor to the press "
                    + "now, and with a second client attached the selection "
                    + "waits for the shared geometry to settle.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "selection that stays put"
            ),
            ReleaseNoteEntry(
                id: "moshscrollback",
                bank: .terminal,
                title: "mosh tabs keep one screen",
                body: "mosh syncs one live screen, but stale frames were "
                    + "archived above it on every keyboard show and hide. The "
                    + "junk scroll area is gone; only the live screen remains.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "mosh scrollback cleaned up"
            ),
            ReleaseNoteEntry(
                id: "tmuxfixes",
                bank: .terminal,
                title: "Split shortcuts and pane directories",
                body: "The tmux split shortcuts no longer type a stray % on "
                    + "iPad, and the File Viewer opens in the pressed pane's "
                    + "working directory on tmux and herdr alike.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "split-shortcut and pane-directory fixes"
            ),
            ReleaseNoteEntry(
                id: "ornaments",
                bank: .terminal,
                title: "Bars float below the window",
                body: "The bottom bars of ▤ File Viewer and ⌗ viewport tabs "
                    + "sit outside the window, clear of the resize corners, "
                    + "holding their size as the window resizes.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "keyrail",
                bank: .terminal,
                title: "The key rail meets the window's edge",
                body: "On iPad the rail runs to the window's bottom edge "
                    + "instead of floating above the home-indicator strip — "
                    + "more daylight below the keys, in iPhone landscape too.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "ninety",
                bank: .terminal,
                title: "Smoother streaming output",
                body: "Repaints align to the 90 Hz display instead of a 60 Hz "
                    + "clock, so fast-scrolling output advances evenly.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: "90 Hz repaints"
            ),
            ReleaseNoteEntry(
                id: "wheelpin",
                bank: .terminal,
                title: "Scrolls stay in their lane",
                body: "A long scroll could drift the reported wheel position "
                    + "onto herdr's tab bar or the tmux status line — which "
                    + "switch content on scroll. Wheel events stay pinned to "
                    + "where the pan began.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "metal",
                bank: .terminal,
                title: "A Metal renderer, if you want it",
                body: "Settings ▸ Terminal renderer draws terminal text on "
                    + "the GPU instead of CoreGraphics. Off by default, and "
                    + "applied to newly opened terminal windows.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "an optional Metal renderer"
            ),

            // MARK: Elsewhere
            ReleaseNoteEntry(
                id: "hostkeys",
                bank: .elsewhere,
                title: "Host keys are verified",
                body: "Every connection checks the server against the host's "
                    + "recorded fingerprints — from Bind Host, a key pasted "
                    + "into Add Host ▸ Host key, or pinned on first "
                    + "connection. Host Settings ▸ Host key lists them, with "
                    + "FORGET.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "verified host keys"
            ),
            ReleaseNoteEntry(
                id: "openfile",
                bank: .elsewhere,
                title: "Open File from Shortcuts",
                body: "A host, a remote path, and an optional line: "
                    + "Sources/App.swift:10-15 opens read-only in a ▤ File "
                    + "Viewer tab with the range highlighted. Pressed paths "
                    + "in the terminal carry line ranges the same way.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "restore",
                bank: .elsewhere,
                title: "Restore Purchases recovers",
                body: "When the App Store's restore sync fails, Restore "
                    + "checks your owned purchases directly — and errors now "
                    + "name something you can act on.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "a sturdier Restore Purchases"
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "mdimages",
                covers: ["mdimages"],
                title: "Pictures in your READMEs",
                body: "Press an “image: …” placeholder in a rendered README "
                    + "and the picture appears right in the document.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "splitpaths",
                covers: ["splitpaths"],
                title: "File paths work in split panes",
                body: "A wrapped path is stitched back together, and a "
                    + "relative path resolves against the pane you pressed.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "openfile",
                covers: ["openfile"],
                title: "Open File from Shortcuts",
                body: "A host, a path, and an optional line — straight into a "
                    + "read-only ▤ File Viewer tab.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "ornaments",
                covers: ["ornaments"],
                title: "Bars float below the window",
                body: "▤ File Viewer and ⌗ viewport bars float outside the "
                    + "window, clear of the resize corners.",
                tag: "Vision Pro",
                platforms: [.vision]
            ),
            ReleaseNoteHighlight(
                id: "keyrail",
                covers: ["keyrail"],
                title: "The key rail meets the window's edge",
                body: "Flush with the window's bottom instead of floating "
                    + "above the home-indicator strip.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS
            ),
        ]
    )

    // MARK: - 1.3

    private static let v13 = ReleaseNotesRelease(
        version: "1.3",
        promise: "Run herdr instead of tmux, select text in any pane, and "
            + "hear from your agents after you’ve walked away.",
        entries: [
            // MARK: Backends
            ReleaseNoteEntry(
                id: "herdr",
                bank: .backends,
                title: "herdr on any host",
                body: "Host Settings ▸ Backend switches a host between tmux and "
                    + "herdr — one deck tile per session either way, with the "
                    + "shortcut panel, file attachment, split resizing, and "
                    + "Claude Code history all following.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "mixed",
                bank: .backends,
                title: "Both on one host",
                body: "When the other multiplexer has sessions, the host rail "
                    + "offers to add them and says what the extra checking costs. "
                    + "Accept and both share one wall, herdr's tiles in a lighter "
                    + "chassis. Long-press the offer to stop being asked here.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "tmux and herdr sharing one wall"
            ),

            // MARK: Terminal
            ReleaseNoteEntry(
                id: "selecttext",
                bank: .terminal,
                title: "Select text",
                body: "Long-press, double-tap, or right-click a pane for SELECT / "
                    + "SELECT ALL / PASTE right at the gesture. The selection "
                    + "stays inside the pane you pressed, with COPY and DONE "
                    + "floating beside it. On herdr tabs the block adds MENU.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "guide",
                bank: .terminal,
                title: "Guide",
                body: "An illustrated field manual of that tab's gestures, on the "
                    + "title rail.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "an illustrated Guide on every tab"
            ),
            ReleaseNoteEntry(
                id: "titlebar",
                bank: .terminal,
                title: "A title bar of its own",
                body: "DECK, the session, LIVE, A− A+, + TAB, FILE, TMUX and "
                    + "DETACH on one slim rail that matches the key rail at the "
                    + "other end of the pane.",
                tag: "iPad",
                platforms: [.pad],
                mention: "a terminal title bar of its own"
            ),
            ReleaseNoteEntry(
                id: "fileviewer",
                bank: .terminal,
                title: "File viewer tabs",
                body: "Open several files at once, browse back and forth with "
                    + "◂ ▸, and set reading size with A− / A+ or a pinch — "
                    + "remembered, and applied to every file viewer tab.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "file viewer tabs and reading size"
            ),
            ReleaseNoteEntry(
                id: "tabreorder",
                bank: .terminal,
                title: "Tabs drag to reorder",
                body: "Drag a window's tabs into the order you want.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "window tabs that drag to reorder"
            ),
            ReleaseNoteEntry(
                id: "taps",
                bank: .terminal,
                title: "Every tap reaches the remote",
                body: "Under mouse reporting each tap lands immediately, one "
                    + "click per tap, so a TUI's own double-click works.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "stop",
                bank: .terminal,
                title: "The STOP chip is gone",
                body: "Press ESC to interrupt a turn — the key rail and the "
                    + "visionOS key cluster both carry it.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),

            // MARK: While you're away
            ReleaseNoteEntry(
                id: "keepalive",
                bank: .away,
                title: "Keep a host alive after you leave",
                body: "Host Settings ▸ Monitoring, off by default. That host keeps "
                    + "running for the extra time iOS grants a departing app, and "
                    + "iOS can wake Multiplex later to check again — so a turn "
                    + "that ends after you leave can still reach you. The timing "
                    + "is iOS's call, and nothing runs for a host you did not "
                    + "switch on.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS,
                mention: nil
            ),
            ReleaseNoteEntry(
                id: "alerts",
                bank: .away,
                title: "Agent alerts find you",
                body: "Including for the session you just walked away from — the "
                    + "one case that used to stay silent. Permission is asked "
                    + "while Multiplex is on screen, never from the background.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "agent alerts that find you"
            ),

            // MARK: Appearance
            ReleaseNoteEntry(
                id: "glass",
                bank: .appearance,
                title: "Glass",
                body: "A fourth appearance beside SYSTEM, LIGHT and DARK, live "
                    + "across the deck, terminals, forms and popovers. Typing "
                    + "repaints only the rows that changed.",
                tag: "Vision Pro",
                platforms: [.vision],
                mention: "the GLASS appearance"
            ),

            // MARK: Elsewhere
            ReleaseNoteEntry(
                id: "licenses",
                bank: .elsewhere,
                title: "Open Source Licenses",
                body: "Settings ▸ About lists every open-source component in the "
                    + "binary with its full license text.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: "the open-source licenses in Settings"
            ),
            ReleaseNoteEntry(
                id: "uikit",
                bank: .elsewhere,
                title: "Rebuilt on UIKit",
                body: "Every surface was rewritten, for steadier typing, "
                    + "scrolling and window handling.",
                tag: nil,
                platforms: ReleaseNotePlatform.all,
                mention: nil
            ),
        ],
        highlights: [
            ReleaseNoteHighlight(
                id: "backends",
                covers: ["herdr", "mixed"],
                title: "herdr, or both at once",
                body: "Switch a host's backend in its settings — or let one wall "
                    + "show tmux and herdr sessions side by side.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "selecttext",
                covers: ["selecttext"],
                title: "Select text",
                body: "Long-press, double-tap, or right-click a pane. The "
                    + "selection stays inside the pane you pressed.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
            ReleaseNoteHighlight(
                id: "keepalive",
                covers: ["keepalive"],
                title: "Keep a host alive after you leave",
                body: "Opt a host in under Monitoring and an agent that finishes "
                    + "while you are away can still reach you.",
                tag: "iPhone · iPad",
                platforms: ReleaseNotePlatform.iOS
            ),
            ReleaseNoteHighlight(
                id: "glass",
                covers: ["glass"],
                title: "Glass",
                body: "A fourth appearance beside SYSTEM, LIGHT and DARK — live "
                    + "across every window.",
                tag: "Vision Pro",
                platforms: [.vision]
            ),
            ReleaseNoteHighlight(
                id: "titlebar",
                covers: ["titlebar"],
                title: "A title bar of its own",
                body: "DECK, the session, LIVE, + TAB, FILE, TMUX, DETACH — one "
                    + "slim rail instead of the system bar.",
                tag: "iPad",
                platforms: [.pad]
            ),
            ReleaseNoteHighlight(
                id: "alerts",
                covers: ["alerts"],
                title: "Agent alerts find you",
                body: "Including for the session you just walked away from — the "
                    + "one case that used to stay silent.",
                tag: nil,
                platforms: ReleaseNotePlatform.all
            ),
        ]
    )
}

/// Whether this launch owes the reader the release notes.
///
/// Pure so the one rule that cannot be re-tested by hand — a person updating
/// from a version that never stamped anything — is pinned by a test rather
/// than by a fresh install.
enum ReleaseNotesGate {
    enum Decision: Equatable {
        /// Present the card, then stamp.
        case show
        /// Stamp without presenting: a first run, which owes nobody a
        /// changelog for a release they never missed.
        case stampSilently
        /// Already seen, or a build older than the stamp.
        case nothing
    }

    /// - Parameters:
    ///   - lastSeen: the stamp this device carries, `nil` before any version
    ///     that wrote one.
    ///   - current: `ReleaseNotes.version`.
    ///   - installHasPriorUse: whether this install was already in use — the
    ///     only thing separating "updated from 1.2" from "installed today",
    ///     since neither carries a stamp. The deck answers it with its own
    ///     locally cached host list.
    static func decide(
        lastSeen: String?,
        current: String,
        installHasPriorUse: Bool
    ) -> Decision {
        guard let currentRelease = release(current) else { return .nothing }
        guard let lastSeen else {
            return installHasPriorUse ? .show : .stampSilently
        }
        guard let seenRelease = release(lastSeen) else { return .show }
        return seenRelease < currentRelease ? .show : .nothing
    }

    /// Every component of the NOTES version counts: 1.3 → 1.3.1 reopens the
    /// card, because `ReleaseNotes.version` only reaches 1.3.1 when 1.3.1
    /// writes notes of its own. A patch BUILD that leaves the constant alone
    /// compares equal here and stays silent — that is the guard, not the
    /// version arithmetic.
    private static func release(_ version: String) -> (major: Int, minor: Int, patch: Int)? {
        let parts = version.split(separator: ".").prefix(3).map { Int($0) }
        guard let first = parts.first, let major = first else { return nil }
        guard let minor = parts.count > 1 ? parts[1] : 0 else { return nil }
        guard let patch = parts.count > 2 ? parts[2] : 0 else { return nil }
        return (major, minor, patch)
    }
}
