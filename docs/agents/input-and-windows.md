# Terminal input, windows & scenes

Load-bearing decisions split from AGENTS.md — read before touching keyboard
focus, key rails/ornaments, window chrome, dictation, selection modes, scene
routing, tab moves, keyboard avoidance, or secret fields.

- **Keyboard focus goes through `TerminalFocusArbiter`, never per-view**:
  every visionOS window is its own always-key scene, so per-view responders
  leave input stuck on the first session; claiming resigns the previous
  owner and activates the claimed scene. Its visibility tracking must ride
  the frame-change notifications (`KeyboardAvoidance.isPresented`, pure):
  floating keyboards never post didShow/didHide, and stuck-false visibility
  makes a terminal tap tear down the input session. Stage Manager's
  zero-height frame while a floating keyboard stays active is ambiguous,
  not a hide — preserve the previous state. Stage Manager also transiently
  clears a moving window's `isKeyWindow`: an already-owned claim must stay
  a no-op, never `makeKey()`. The compact shell's deck is a focus-exclusion
  surface: restoration passes stage visibility through
  `TerminalFocusArbiter.restore` and refuses/resigns a hidden responder.
- **The shell spends the safe areas; its panes hand back the clearance**
  (`SingleWindowShell`). The GeometryReader stays *inside* the safe area
  (ignoring an edge zeroes that edge's inset), the pane stack spans the
  bands, and each pane restores its own: FleetWall as wall padding
  (`shellSafeArea`), the terminal as content insets (`contentSafeArea`,
  down to `KeyBarRow`'s own padding inside the ViewThatFits proposal).
  Traps: a landscape Dynamic Island sits mid-edge and iOS reports BOTH
  landscape edges unsafe without saying which holds it — no band is safe to
  read in; heights are `height + safeArea.bottom` (this reader is inset by
  whichever bottom region applies, so adding it back lands on the window
  edge, keyboard or not). The key rail takes the bottom strip at compact
  vertical size class and on every iPad stage (shell or classic window) —
  the rail IS the window's bottom edge there, so a reserved strip would only
  park a dead band under the row. Where it does,
  `SwiftTermView.railOwnsBottomSafeArea` moves `restingBottom` with it — a
  static fact per pane, never read from the live frame (the strip's padding
  would feed back) — and the rail buys its own daylight back below the key
  faces (`TerminalKeyBar.keyBottomInset(isIOSAppOnMac:spendsBottomStrip:)`:
  3 → 8, which is also the iPhone-landscape padding fix, so the bar's height
  moves with the fact). The auxiliary panes' rails instead paint through the
  strip and lift their controls by the classic window's `contentSafeArea
  .bottom`, which is why a classic window now hands that inset down.
  Panes are placed
  with `.offset` (claims no width): align the frame `.topLeading` or
  SwiftUI centers the lot.
- **iPhone's left-edge right-swipe arbitrates above SwiftTerm**
  (`ShellBackSwipeRecognizer`, one `UIScreenEdgePanGestureRecognizer` on
  the shell window): at the edge, horizontal movement gets first refusal;
  vertical intent fails immediately back to SwiftTerm (remote scrolling
  preserved); an active local selection rejects the touch before tracking
  and re-checks at begin. A SwiftUI gesture does not reliably receive drags
  begun inside `TerminalView`.
- **The iPad/iPhone key rail is app-owned chrome, never an
  `inputAccessoryView`** (`TerminalKeyBar`): ESC / latching CTRL / TAB, the
  shell symbols `~ | / -`, DECCKM-aware autorepeat arrows, RET (iPad, and
  iPhone while locked), autorepeating PgUp/PgDn (`CSI 5~`/`6~`), and one
  slot that is the keyboard toggle or — with a physical keyboard — the
  dictation key. Keep `TerminalView.inputAccessoryView = nil`: a
  physical-iPad A/B proved TextInputUI rehosts even a custom accessory
  during Stage Manager moves, stalling the UI. The keyboard key holds
  (~0.5 s) into the **keyboard lock** (`TerminalFocusArbiter.lock` — a
  zero-size custom `inputView`, so the input session, rail, and hardware
  keys stay live while taps stop summoning); a KEYBOARD LOCKED tip
  top-center carries the dictation action, latching while permissions
  resolve then yielding to the LISTENING bar (it shares the dictation
  bar's slot — the top-trailing slot belongs to window chrome the tip
  used to cover). Without a physical keyboard, the lock is also a named
  action in the `⋯` menu at every width (`toggleKeyboardLock`; wide chrome
  passes `displacesDirectActions: false` so it never duplicates chips).
  `HardwareKeyboardMonitor` hides the redundant LOCK action while a keyboard
  is connected (an already-held lock keeps UNLOCK reachable). State is
  app-wide (`KeyboardLock.shared`, arbiter-written, never persisted); `claim`
  re-applies it to whichever terminal takes focus.
  **visionOS carries the same lock** (2026-11-14): the ornament cluster's
  keyboard key holds into it and wears the latched padlock (a different
  face, so the slab rebuilds — `TerminalKeyClusterContext` observes
  `KeyboardLock`), `⋯` always offers it (no `HardwareKeyboardMonitor`
  there), and the tip has no mic (no app-owned dictation) but ALWAYS
  carries the unlock — the padlock key sits in an ornament below the
  window. The Talkback rules are shared: locking closes the box, opening
  one releases the lock. ⚠ Proven headlessly only as state and chrome
  (`debug.kbdlock`, screenshot): the simulator bridges the Mac keyboard as
  hardware and cannot hold a key, so whether the zero-size `inputView`
  keeps the spatial keyboard down is device-verified only.
  Narrow tiers drop page keys, then symbols; `SingleWindowShellLayout`'s
  390/420 pt cutoffs must stay in lockstep with the measured `KeyBarRow`
  tiers (375 pt locked floor keeps RET; narrow locked phones move TMUX to
  a top-right button, and the overflow deliberately has no duplicate tmux
  entry). "TMUX" names the shortcut-key SLOT: a herdr tab fills it with
  HRDR — four mono characters, so every tier and cutoff holds unchanged —
  and both open the shared `ShortcutPanelViewController`, whose content
  (`ShortcutPanelContent.tmux`/`.herdr`) is the ONE place a backend's
  shortcut set lives. The key LIGHTS (primary ink + signal border, the
  UMD chips' `prominent`; never the latch's fill, which means ON) while
  the session's switch list has somewhere else to go —
  `TmuxSession.hasSwitchChoices`: more than one window (herdr: workspace),
  or on Rex more than one TERMINAL, since its Switch Terminal list has a
  row per terminal and a single split window already has a second. (A Rex
  tab draws its panes itself; which pane the keyboard, the rail and the
  rest of the chrome follow is in `panes.md`.) The fact comes from the
  wall probe's record (`probedSession(for:)` in the window), so it trails
  a new window by up to one ~5 s tick, and it is re-inked IN PLACE on both
  rails: the probe moves it while the key's own panel may be open (New
  Window is a row there), and a rebuilt UMD bar would pull the chip out
  from under its popover — which is why `shortcutHasChoices` stays out of
  `UMDBarPresentationKey`. Pane cycling (both backends) and herdr tab cycling are
  deliberately absent because those targets are already directly tappable;
  tmux Last Window is absent because the live switch list targets a window
  directly. The panel root scrolls when a phone popover clamps
  its height — never clip rows. The top popover opens downward; while presented, the arbiter
  resigns the terminal (a docked keyboard would clip the grid) and
  restores only if that tab still owns focus. Every key sends through
  `TerminalView.send` → delegate → ordered pump — never a side channel;
  CTRL rides `controlModifier`, latch released on
  `.terminalViewControlModifierReset`. **Hold CTRL (0.3 s,
  `KeyCommandPanelViewController.controlHoldDuration`; a tap still
  latches and never fires the hold) opens KEY COMMANDS** — the recognized
  hold cancels the control's tap at source, and opening it first retires any
  already-raised C / B quick slab, so the two CTRL surfaces never coexist. The panel is
  anchored to the CTRL key on both platforms (`KeyCommandPanelViewController`
  in `KeyCommandPanel.swift`; ONE `KeyCommandPanelPresenter` owns present /
  dismiss / focus-resume / popover delegate for both hosts — `TerminalKeyBar`
  and the visionOS `TerminalKeyClusterGroupView` supply only the anchor and
  their appearance step, the ornament carrying the C / B popover's appearance
  and glass mirroring). The panel stands on the shortcut panel's now-shared
  grammar (`ShortcutPanelRootView`, `ShortcutPressControl`,
  `TallyHairlineGrid`, `TallyPanelHeader`, `UIKitChassisMonoLabel`) and the
  agent editor's shared controls in `Design/TallyEditorControls.swift`
  (`TallyEditorSwitch`, `TallyEditorRowActionButton`, `TallyEditorRowActions`,
  `TallyEditorLegend`, `TallyEditorFooter`). Two tabs: COMMANDS is a two-column hairline grid of
  saved rows (tap sends; a row with CLOSE ON PRESS off keeps the panel up;
  a 0.5 s hold jumps to that row's setup); CUSTOM SETUP is the agent editor's
  numbered list with an inline composer (TYPE KEYS | TEXT, ⌃ ⇧ ⌥ + one key
  from ↩ ⇥ ⎋ ⌫ ␣ ↑ ↓ ← → or a one-character field, or one line of text with
  SUBMIT = CR ~160 ms later, REPEAT count + gap under the guard ×5 · 50–500 ms ·
  burst ≤ 2 s, PANEL, SENDS readout of the live bytes) — a draft
  transaction, DONE normalizes once, CANCEL/outside dismissal discards.
  The model (`KeyCommand`, `KeyChord`, `KeyTextSnippet`, `KeyCommandSet`
  with the three shipped defaults ⇧↩ · ⌃C×2 · ⌥⌫-stays, `KeyCommandRepeatGuard`)
  is pure; **chords are never bytes** — `KeyCommandDispatcher` asks the fork
  (`TerminalView.bytes(for:)`, fourteenth patch group) at press time, so a
  chord sends exactly what a hardware press would in the terminal's current
  mode (kitty flags, DECCKM, backspace mode), and text rows ride
  `send(txt:)` + a delayed CR like slash chips. Every send is
  `TerminalView.send`, i.e. the ordered pump. Storage is app-wide
  (`KeyCommandStore.shared`: `keycommands.json` beside `hosts.json` plus one
  synchronizable Keychain item; `KeyCommandSync.merge` is the pure
  last-writer-wins rule; refreshed at launch and when the panel opens, at
  most once a minute — no CloudKit/KVS entitlement exists). Tier: free
  keeps `EntitlementStore.freeKeyCommandLimit` (5) commands, Pro the model's
  cap (12) — the same rule as hosts: a set that already holds more (synced
  from a Pro device) is never trimmed and every row keeps sending; only
  ADD COMMAND is gated, turning into the prominent "ADD COMMAND · PRO"
  chip that opens the paywall (a legend line says why the cap is 5). The
  rail and cluster never learn about Pro: the terminal window builds a
  `KeyCommandPlan` (limit + paywall route) from its `EntitlementStore` and
  hands it down — iPad through `TerminalPaneConfiguration` →
  `TerminalSurfaceView.Configuration` → `TerminalKeyBar.keyCommandPlan`,
  visionOS onto both `TerminalKeyClusterContext`s (shell + ornament) — and
  the presenter wraps the route so the popover is down before the paywall
  sheet presents (`presentPaywall` refuses while anything is presented).
  `entitlements.isPro` is in the window's observation set, so a purchase
  re-renders with the lifted plan. The terminal
  GUIDE carries a HOLD CTRL card (figure 12) and a MESSAGE BOX card (figure 13). Focus: the
  panel never suspends the terminal; only if one of its own fields took the
  keyboard does dismissal `resumeAfterPresentation`. Design record + grill:
  `local-plan/key-commands-bakeoff/`. visionOS: `TerminalKeyCluster`
  (same keys + latch + DEBUG hook) flanks the UMD on ONE console line in
  the bottom ornament. ViewThatFits compacts key faces first; when even
  compact can't fit, a `fixedSize` floor lets the row overflow the window
  edges symmetrically. Never re-add a keys-under-UMD restack (the system
  CLIPS ornament content hanging below the anchor) and never let the UMD
  compress (its title truncates). `UIHostingOrnament` centers the root's
  geometric bounds; a descendant alignment guide does not cross that host.
  `TerminalVisionConsoleLayout` therefore makes the console row's top the
  root's actual midpoint, with the helper in the upper half. Do not regress
  it to a plain VStack/alignment guide: helper-less keys will straddle the
  window until an agent grows the stack. Re-verify visually when touching
  it. DECK and the text-size chips live in the UMD title row. ⚠ SwiftTerm
  still *builds* its stock accessory on
  visionOS and `commitTextInput` prefers its `controlModifier` —
  `SwiftTermView` nils `inputAccessoryView` there; don't remove that.
- **Arrange Keys (2026-08-27)** — `⋯` → Arrange Keys… (a menu row: every
  key hold is taken and a held key is unfindable); per tab, never persisted
  (`TerminalSessionController.keyBarArranging`). The ORDER is a slot
  permutation (`KeyBarOrder`; a slot names a position — keyboard/mic share
  `.keyboard`, TMUX/HRDR `.shortcuts`), device-local in `KeyBarOrderStore`;
  gaps and widths never move (rail groups are counted at layout, the
  ornament's ten keys split 3 lead / 7 trail, CTRL's slab follows the key).
  **The move is the tab strip's drag and drop**: each key is a
  `UIDragInteraction` source (`TerminalChromeDragItem`, the item recipe tabs
  share — the pane's file gate refuses any `TerminalChromeDragPayload`), one
  `KeyBarDropCoordinator` is the drop delegate for the rail and the cluster
  (`KeyBarDropSurface`); target = nearest other key by centre
  (`RowDropGeometry`), rightward lands after it, leftward before
  (`KeyBarOrder.moving` moves only the dragged key in the full order).
  Never a custom recognizer drag: the keys stay live and hoverable (visionOS
  gaze targets interactive elements) and the system preview is the one
  thing that floats over the UMD's glass.
  Rails reconcile the order in layout, never in the render signature, so
  nothing re-creates a key mid-mode. iPad: the ARRANGE KEYS bar (RESET ·
  DONE) hangs over the rail like the C / B slab (`mountOverRail`); leaving
  the window ends the mode.
  visionOS: drop hosts are both slabs plus the UMD and bar slabs (a release
  over the title lands beside the nearer key); the bar is ornament role
  `.arrange` below the console row, one `ArrangeKeysBarViewController` per
  tab that watches the store for RESET; a tab switch ends the mode; GUIDE
  rides the `⋯` (`guideIsDirectChip`). Proofs: `debug.arrangekeys`,
  `debug.arrangekeysmove`, `build.sh uitest ipad` (the visionOS sim lifts
  nothing; fake `UIDropSession` tests cover the coordinator).
- **Full screen (`⋯` → Full Screen) is per-window state on
  `TerminalWindowViewController`** (`isFullScreen`, never persisted).
  - Chrome steps aside: rail, tab row, the Talkback card (the box stays
    open), the side panel (a new summon or any ▤/⌗ tab ends the mode), the
    key rail (`keyRailHidden`: zero height, CTRL latch dropped), and every
    visionOS ornament but the agent strip.
  - The agent strip stays, folded to its dot on entry; exit unfolds it only
    if full screen folded it (a Talkback fold changes hands, never fights).
  - One EXIT chip: iPad/iPhone a dimming ⤡ at the pane's top-trailing
    corner; visionOS `⤡ EXIT` at the bottom-trailing corner on the opaque
    floating-chrome ground, never dimmed (gaze cannot wake it).
  - The pane fills the window inside its safe area
    (`TerminalFullScreenInsets`: a phone's safe area, iPad through the
    rail's top-strip and pill rules) and spends the home strip wherever the
    windowed key rail does, keeping the rail's daylight. iOS hides the
    status bar and home indicator (scene root → content → the shell's
    terminal).
  - iPhone Duo inner display: zero insets beside its 55 pt corners once the
    bar hides, so the pane clears them with a band at top and bottom
    (`bareCornerClearance`); side insets are rejected (24 pt a side costs
    ~6 columns).
  - iPhone Duo outer display keeps its side column (`keepsSideColumn`:
    compact width + a `verticalBarEdge` side; a launch into closed landscape
    never sees a hinge): status glyphs, the UMD column owning TMUX/HRDR, ⋯
    reading Exit Full Screen. No cell sits beside the camera.
  - The shell only lends frames (`resolve(terminalFullScreen:)`), so neither
    side re-renders; the back swipe is off, going to the deck ends the mode,
    and on the Duo the pane spans the fold like ◧ HIDE.
  - The `⋯` row acts a turn later so the menu dismisses before its ornament
    goes. ⚠ iPhone has no keyboard-dismiss key while the rail is away.
- **Auxiliary tabs wear their whole bottom chrome in the ornament
  (2026-08-10)** — on classic visionOS windows the in-window ▤/⌗ rails are
  not mounted (`showsInWindowRail: false`); their end chips collided with
  the system resize corners. The ▤ file viewer stacks its file row above
  the verbatim UMD row in ONE slab (`ViewportUMDRootView
  .installStackedDeck`; the rail's duplicate CLOSE is deleted — the window
  row's CLOSE is the only one). The ⌗ viewport replaces rail + UMD with
  three content-sized slabs (`ViewportSwitchboardViewController`:
  navigate DECK ◂ ⟳ / locate address+reach / act SYSTEM ⋯ CLOSE; the caps
  `⌗ port · host` title is retired — the address readout is the identity,
  and MERGE folds into ⋯). Both mount `.fixedSize()` — NEVER window-width:
  a slab that tracks the window permanently covers the system resize bar
  (shipped and caught same day). `TerminalVisionStackedDeckGeometry`
  biases the deck so its top edge sits half a window row above the anchor
  and the extra file row hangs BELOW it, off the pane's last lines;
  auxiliary slab content below the anchor does render — the CLIPS trap
  above is about restacking keys under the UMD console line. Shell/iPad
  keep the in-window rails unchanged; re-verify placement visually when
  touching any of this.
- **The side panel never participates in terminal layout or focus.** iPad
  mounts the card over the pane container's inset rectangle, reuses the
  pane's `keyboardObstruction`, and the address field borrows the host
  terminal through `TerminalFocusArbiter.lend`. Its action row is a header on
  iPad and a bottom bar on visionOS (`SidePanelRowEdge`) and surfaces chips in
  measured priority order — `⋯` only for what did not fit. Classic visionOS
  hangs it from a third trailing ornament whose content is ONE static mount:
  a transparent strip twice the window's width, centred on the glass edge
  (`SidePanelWidth.visionStripWidth(windowWidth:)`); the card lives inside it
  as (width, `overhang` = right edge past the GLASS) with a handle on each
  edge above the row, and the strip's empty part passes hits through
  (`SidePanelStripView`). Decisions that cost device rounds — don't re-open
  without new facts: geometry persists GLASS-relative, never strip-relative
  (a strip-relative inset outlived a strip-width change and pinned the card);
  a drag FREEZES the card into one blurred bitmap until RELEASE (no mid-drag
  settle thaw — gaze-and-pinch events arrive with gaps), moves only frames,
  and under GLASS the system platter steps out for the drag; nothing about
  the ornament changes per tick (a SwiftUI-driven drag and a per-tick UIKit
  relayout were both unusable on device) and its content carries no
  animation/transition. ⚠ visionOS 27 sim only: after ↗ TAB on a ▤ panel the
  glass keeps the old frame 3–6 s (CPU idle; ⌗, iPad and the shell present
  in ≤ 1 s) — judge on device, don't chase it.
- **A terminal window's title bar is app-owned, and its scene asks for
  `.minimal` window controls** (`TerminalClassicRailInsets`;
  `MultiplexSceneDelegate.preferredWindowingControlStyle(for:)`). Two
  system pieces had to go. **The navigation bar**: iPadOS 26+ sizes it for
  system controls and it CANNOT be shortened — measured 54 pt above a
  10 pt scene inset (64 pt of chrome for 21 pt faces), where
  `sizeThatFits` is consulted and ignored, a `frame` clamp never lands
  (constraint-driven layout), and a `bounds` clamp shrinks the bar but
  leaves UIKit centring it in the band it still reserves, pushing the
  content inset to 74.5 pt. Don't retry those; the classic window mounts
  the same `UMDBarViewController` `.shell` rail a full-screen iPad wears,
  and the navigation controller stays only as the hosting plan with its
  bar hidden. **The window-control pill**: iPadOS 26's default
  `.unifiedStyle` parks it INSIDE the scene's content, 21–43 pt below the
  window's top edge, and nothing app-side moves it (hidden status bar, no
  navigation controller, rail heights 54/41/31 all left it exactly there).
  `.minimalStyle` — "occupy as little of the scene's space as possible" —
  lifts it to 6–27.5 pt, in line with the rail's own chips. It is scoped
  to terminal and shell scenes: the classic deck still hosts a system
  navigation bar, and `.unified` is what insets THAT bar around the pill
  (the shell's deck header is FleetWall's own row). The iPad Shell
  (Settings → Window mode) follows the same geometry rule through
  `ShellWindowChrome`: its top strip is the part of the window under the
  status bar (a resized window spent the reported 32 pt as an empty
  title-bar band above both panes, reported on device 2026-10-04), the
  leading header row — MULTIPLEX beside a terminal, the rail when the deck
  is hidden or single-pane — clears the pill through `ShellHeaderChrome
  .cornerInset`, a 0.5 s position watch catches drags, and the rail's
  `padShell` profile is 45 pt so its rule meets the deck header's
  (44 pt row + hairline below; the rail's hairline is inside). Total
  chrome: 44 pt in a window — the rail matches `TerminalKeyBar.barHeight`
  at the pane's other end (`minimumContentHeight`; the faces keep their
  size and centre in it, and the padding becomes a floor) — pill
  contained, versus the old 64 pt. The rail spends a top strip ONLY where the scene reaches the
  display's top chrome, and never on the Mac (its scene already sits below
  a real title bar). Both halves are caught regressions: spending it
  always paints the row below a floating window's pill and under a second,
  empty Mac title bar; spending it never paints the rail UNDER the status
  bar when the window is maximised. ⚠ Under iPadOS 26 windowing NONE of
  the obvious signals answer this (all measured 2026-08-04):
  `safeAreaInsets.top` reports the display's 32 pt status bar even for a
  711x941 window floating in the middle of a 1032x1376 display,
  `statusBarManager` likewise answers for the display, and
  `UIWindowScene.isFullScreen` is Mac Catalyst's property — it stays false
  even when the window is maximised. ⚠ Nothing reports a window MOVE
  either: `UIWindowSceneGeometry` on iOS carries no origin (coordinate
  space, orientation, `isInteractivelyResizing`; `systemFrame` is Mac
  Catalyst only), so `windowScene(_:didUpdateEffectiveGeometry:)` —
  iOS 26's replacement for the deprecated `didUpdateCoordinateSpace`,
  adopted here — covers resizes and screen moves but NOT a drag, and
  the rail kept stale insets (user-reported as "doesn't always expand
  or collapse when the window is moved"). A 0.5 s position watch
  closes it: one rect conversion per tick while the scene is active,
  layout invalidated only on a real change — watching is polling, the
  deck's way. Geometry is what's left, and a
  window's own frame is scene-relative (origin always zero) — the position
  comes from `window.convert(window.bounds, to: screen.coordinateSpace)`,
  which DOES report where a scene sits on the display (measured: a
  floating window at y 217.5 on a 1376 pt display). `meetsSystemTopChrome`
  (spans the display) compares the dimensions UNORDERED — `UIScreen
  .bounds` does not follow the scene's orientation, so a maximised
  landscape window is 1376x1032 against a 1032x1376 screen. Same trap for anything else asking "am I full
  screen" — the shell-mode decision's own `isFullScreen` read is worth
  re-checking. TMUX/HRDR names one road and exactly one rail may draw it: the
  pane's key rail owns the chip wherever it fits, and the rail above takes
  it over only at the widths where the key rail drops it. The rail
  therefore measures the KEY RAIL's content width (`keyRailContentWidth`),
  never its own — a classic window's rail clears the window-control pill
  and is ~90 pt narrower than the pane below it, while the shell's wide
  row stays above the cutoff on any landscape phone (drawing a second chip
  there was a shipped bug, 2026-08-06). No key rail at all (visionOS)
  means the rail owns the chip outright.
  MERGE rides the wide row beside DETACH (the overflow carries it only
  when it displaces the direct actions).
  ⚠ The clearances are the RAIL's (`umdSafeArea`), never a pane's
  (`contentSafeArea`): the leading inset reaching
  `TerminalPaneConfiguration` shoves the terminal and key rail off their
  own window (shipped-and-caught, 2026-08-04; `paneAndRailInsetsForTesting`
  pins them apart). `umdAvailableWidth` must likewise stay non-nil or the
  rail never chooses its compact row. There is still NO way to touch the
  Mac's own title bar from a Designed-for-iPad binary (`UITitlebar` is
  Mac Catalyst-only and absent from the iOS SDK).

- **A physical keyboard or software-keyboard lock exposes app-owned
  dictation** (`HardwareKeyboardMonitor`, `DictationSession`,
  `DictationStream`/`DictationText` pure + tested; the pane's
  `DictationBar`). Hardware detection is `GCKeyboard.coalesced` + its
  notifications — UIKit cannot answer it (keyboard-frame notifications
  describe only the software keyboard). iOS exposes no way to trigger
  system dictation, so the app runs recognition itself (Speech +
  AVAudioEngine), requesting on-device recognition wherever the locale
  supports it — terminal input must not leave the device outside the
  user's own SSH connection. The engine (`DictationSession`) also drives the
  Talkback mic, on visionOS too. Invariants:
  - **RNNoise sits in front of both engines** when Settings → Voice input
    has the model and the switch on (`AudioDenoiser`, logged `denoise=` on
    `dictation-start`): tap buffers resample to 48 kHz mono, re-block into
    480-sample frames (`AudioFrameAssembler`), go through at int16 scale —
    so the recognizers see one format whatever the route did. The model is
    never shipped: `RNNoiseModelStore` downloads upstream's archive, checks
    upstream's SHA-256, converts the C tables to `dump_weights_blob`'s bytes
    and checks that blob's own SHA-256 (`Vendor/rnnoise/README.md`).
  - ⚠ `.record` routes a Bluetooth headset's mic only with
    `.allowBluetoothHFP` — without it a take with AirPods in listened
    through the device's own mic.
  - ⚠ visionOS refuses server-backed recognition outright ("On device
    models required for speech recognition on this platform"), so
    `adoptRecognizer` fails a take up front when the language has no
    on-device model instead of burning six born-dead restarts.
  - **Nothing typed is ever retracted** — a byte handed to
    `TerminalView.send` has left the app, and backspaces would aim at a
    remote composer this app cannot see. Words type as they settle:
    `DictationStream` never commits the newest `tailHold` (2) words, a
    word must hold its index across `holdUpdates` (2) hypotheses, and ~1 s
    without a hypothesis means settled → `flush()` types the held tail.
  - ⚠ The "already typed" baseline is the typed **text**, never a position
    in the hypothesis (`DictationStream.rebase`): recognizers endpoint
    mid-task and restart their hypothesis shorter, and a positional
    baseline silently swallowed every later word forever (LISTENING, mic
    open, nothing typed — the bug that survived two rounds of fixing the
    Speech API instead). Comparison ignores case/punctuation; a real
    divergence drops the baseline to the agreement point. Worst case is a
    visible duplicate word. `testANewUtteranceInTheSameSegmentKeepsTyping`
    is that bug's shape.
  - Two engines, choice logged as `engine=analyzer|sfspeech`. iOS 26's
    `SpeechAnalyzer` + `DictationTranscriber` is the point: one analyzer
    per take, no rolling, results marked volatile/final by the recognizer
    (the stream's hold rules go unused — `absorb`/`endSegment` only).
    Quiet flush asks the analyzer to `finalize`; STOP is
    `finalizeAndFinishThroughEndOfInput`; `AnalyzerFeed` re-derives its
    format converter on route changes. The analyzer is on **probation**:
    no result within 10 s → fall back to `SFSpeechRecognizer` mid-flight
    (nothing typed yet, so it costs nothing); a missing dictation model
    falls back too and requests the model in the background.
  - **The language is pickable from the LISTENING bar**: a globe chip
    ("EN·US") opens a native `UIMenu` (checkmark rows — deliberately NOT a
    TALLY panel; a hand-built popover fought iOS 26's corner curves and
    was replaced) listing `Locale.preferredLanguages` kept where the
    recognizer supports them (`DictationLanguages` pure + tested —
    identifiers match on *maximal* language forms, bridging Settings'
    "zh-Hant-TW" to Speech's "zh-TW", with a region-stripping fallback
    because a real device tags EVERY preferred language with the device
    region: "en-TW" must land on en-US, not vanish). The pick is app-wide
    (`DictationLanguageSetting`, UserDefaults; `choices()` memoized on the
    preferred-language list — the bar re-renders per hypothesis), rides
    `DictationSession.start(locale:)` into both engines, and a mid-take
    pick RESTARTS the take in the new language (typed words stay; only the
    unsettled queue drops — deliberate: an in-place engine swap walks into
    the born-dead-task trap the restart ladder exists for). Nothing stored
    means the system default; a stale pick falls back rather than lingers.
    One preferred language → no chip and no menu
    (`DictationLanguages.effective`), matching the system keyboard. ⚠ A
    mic long-press was the first entry point and was replaced — nobody
    discovers a hold with no visible affordance; don't rebuild it. The
    chip is provable headlessly (`debug.dictation` + screenshot); the open
    menu is system UI and is not.
  - The `SFSpeechRecognizer` path rolls tasks (one utterance per task, and
    the server-backed path dies after ~a minute). Every roll waits
    `restartDelays` (200 ms → 500 ms/1 s/2 s) — a task created while the
    daemon tears the last one down comes back dead. Only a task that died
    without hearing anything inside 2 s counts toward the cap of six;
    exhausting the cap surfaces the failure bar, never a silent close.
    Each task gets its OWN capture graph (tap removed + engine stopped
    before build) — a reused tap comes back deaf. A route change re-taps
    via an ordinary roll; a task silent for 12 s is replaced
    (`deafSegmentTimeout`). Audio-session deactivation checks that no
    other take has claimed the mic meanwhile.
  - Chunks ride `TerminalView.send` → ordered pump, sanitized to one line
    with no control bytes (`DictationText.words` is the one splitter — no
    CR can ride a chunk) and **never submitted**. LISTENING means the mic
    is open, never merely that the key was pressed. The bar shows the
    queue (heard, not yet typed, drawn dimmer); STOP types it, CANCEL
    abandons it; a starting history jump cancels dictation outright.
    Recognition stops after 30 s of quiet (5 min hard cap — an agent
    prompt's mid-sentence think must not end the take); auto-punctuation
    on. One session holds the mic app-wide (a second tab takes it). Free
    rail plumbing, not an agent-helper surface. ⚠ The simulator always
    reports a hardware keyboard, so screenshot runs capture the mic slot;
    the no-hardware branch needs a real device.
- **Copy Mode is an app-owned interaction state over tmux's remote mode**:
  the shortcut sends stock `Ctrl-B [` through the ordered pump, then the
  controller disables SwiftTerm mouse reporting and enables
  `forceRemoteCursorScroll` (tmux can render in the primary buffer, so
  alternate-screen detection alone is insufficient). Pans continue as
  cursor keys; hold/double-tap selection stays local and copies to the
  device pasteboard. The contextual bar's Done (and keyboard Escape) sends
  Escape through the same path. Always restore mouse reporting when the
  mode ends or the transport closes, or tmux touch interaction silently
  stops. **Select Text is the backend-agnostic sibling**
  (`selectTextModeUIActive`; entered ONLY from the selection block's SELECT /
  SELECT ALL on tmux AND herdr — a shortcut-panel Screen row
  shipped and was removed 2026-08-03, don't re-add one without asking):
  the same tap-ownership flip with NO
  remote mode entered — mouse reporting off so native selection owns
  taps, pans suppressed outright (`suppressRemotePanScroll`, a fork
  patch: with no copy-mode view answering cursor keys, the
  alternate-screen fallback would type arrows into the remote app). DONE
  or Escape exits; the Escape byte is consumed app-side (it must not
  interrupt a running agent) unless tmux copy mode is active too and
  needs it to leave. **Selection is clamped to the TARGET pane**
  (`PaneScreenRect`/`PaneScreenRectEntry`; `SelectionService.clampRect`
  in the fork): entry and every resize run one read-only control exec
  listing EVERY visible pane — tmux `list-panes -F` geometry (content
  cells, no inset), herdr the snapshot's layout rects border-inset by
  the `viewport_rows` oracle and placed on screen against the tab's grid
  (`layoutScreenOrigin`). ⚠ herdr 0.9 reports those rects relative to the
  pane area, whose origin is (0, 0); the sidebar/rail and tab bar exist
  only as the gap between `area` and the client grid. 0.7.5 reported screen
  cells. Read as screen cells, 0.9's rects swept the collapsed rail's `│`
  into an iPhone tester's copies and cut the pane's right edge (TestFlight,
  2026-10-12). A `tab_bar_position = "bottom"` config is indistinguishable
  from the snapshot and clamps one row low; an area overflowing the grid
  (another client's viewport) clamps nothing; a zoomed layout clamps to the
  focused pane across the area — and the target is the pane under the gesture
  that raised the block (the focused pane when no position rides along), so
  drags can't bleed across a split, Select All means the pane
  (not herdr's sidebar/tab bar), and extraction joins per-pane-row
  slices with newlines instead of splicing neighbor-pane bytes. **The
  backend's focus follows a pressed non-focused pane** — the switch a
  click would have made: tmux `select-pane` by `%id`; herdr's only
  focus verb is directional (0.7.5 has no focus-by-id), so ONE step
  fires and only in a two-pane layout, where a single step is exact.
  Clamp rows are SCREEN-relative (converted through `yDisp` per
  operation); a failed fetch falls back to whole-screen, and a clamp
  arriving after a Select All *re-clamps* the live selection
  (`reclampActiveSelection`), never drops it. **In this mode the app
  owns ALL selection chrome in ONE floating block**
  (`TerminalView.selectionUIHandler`, a fork patch;
  `TerminalSelectionActionsOverlay`, a TerminalView subview — the link
  hover overlay's pattern): the deprecated UIMenuController never
  shows, a plain tap or long press seeds a word selection directly (no
  PASTE/SELECT detour; links wait until the mode ends), and every
  selection change reports its screen box so the block — SELECT TEXT
  lamp, COPY (hidden without a selection), SELECT ALL, DONE — floats
  beside the selection, parking top-center without one so the mode and
  its exit stay visible; there is deliberately NO separate top-center
  HUD. COPY rides the fork's `copy(_:)` (pasteboard + clear) and then
  ENDS the mode — the grab is what the mode was entered for; SELECT
  ALL rides the clamped `selectAll`. Detach restores the stock flow and
  clears the selection. **Outside the mode, a long press or touch double-tap
  raises the app's own SELECT / SELECT ALL / PASTE block**
  (`selectionMenuHandler` + `TerminalSelectionMenuOverlay`, every live pane)
  in UIMenuController's place. Long press resolves links/paths first; double
  tap goes straight to selection. SELECT / SELECT ALL enter the mode (seeded
  at the gesture's word / the whole pane — a Select All taken before the
  async pane rect lands is *re-clamped*, never dropped); PASTE types the
  pasteboard as ever; a tap dismisses-and-consumes, the native menu's
  contract (`appMenuDismiss`). A pointer's secondary click runs the SAME
  local chain (`presentLocalPressActions`, shared by the long press and a tap
  recognizer pinned to
  `allowedTouchTypes = [.indirectPointer]` +
  `buttonMaskRequired = .secondary` — the mask alone does NOT filter
  direct finger taps, verified on device). Designed-for-iPad adds a physical
  `GCMouse.rightButton` HID fallback aimed by the terminal's last
  `UIPointerInteraction` location; a 200 ms gate deduplicates mice that reach
  both roads. Thus either road resolves a link/path into its confirmation
  sheet first, else the block — deliberately never a remote button-2 report,
  or links would be pointer-unreachable under mouse tracking (the MENU chip
  below is the explicit road to a TUI's right-click surface). Mac synthetic
  clicks exercise the UIKit road; no headless route can drive the GCMouse
  hardware callback or an iPad pointer. On herdr tabs the block adds
  MENU — one right-button press+release reported at the pressed cell
  (`sendRemoteRightClick`; the SGR release must name the true button —
  a *left* up would dismiss the menu — which upstream's release encoding
  does since SwiftTerm 1.99; pinned by `TerminalRemoteMouseTests`)
  so herdr's own pane menu, unreachable by touch, opens where the finger
  was. herdr-only on purpose: tmux's right-click menu would fight the
  shortcut panel and the block itself. **On herdr tabs a long press that
  raised the block and then travels hands the drag to herdr**
  (`longPressDragSelectsRemotely`, a fork patch; the press's phases are
  public `longPressBegan/Moved/Ended` so the DEBUG hook drives the real
  path): past a 10 pt slop — the long press recognizer's own movement
  allowance; a ~6 pt iPhone cell would let a lift's wobble take the block —
  the block gives way and one left-button press is reported at the cell the
  finger went down on, then cell-quantized motion and a release on lift.
  herdr selects inside the pane (its own sidebar never joins; its
  scrollback can) and on release copies over OSC 52 into the device
  pasteboard (`clipboardCopy`) — herdr's defaults `mouse_capture` +
  `copy_on_select`, and its client writes OSC 52 only when it sees
  `SSH_CONNECTION` or `SSH_TTY` (else it copies to the HOST's clipboard;
  verified 0.9.3 and 0.9.5, sshd sets both). A pane app that tracks the
  mouse itself owns the drag instead, and herdr forwards its OSC 52. This is
  the selection iTerm/Ghostty users get: local selection sees only the
  composited screen, so it sweeps whatever a TUI draws beside its text
  (reported 2026-10-12 against Hermes's side panel). A press that lifts in
  place keeps the block; select-text mode and tmux tabs are untouched (tmux
  `mouse on` would start copy mode). mosh tabs work too (verified
  2026-10-17, mosh 1.4.0): the herdr client under mosh-server inherits
  `SSH_CONNECTION` from the SSH exec that launched it (no `SSH_TTY`; one
  suffices), and the OSC 52 rides mosh's state sync into the clean-room
  client. Local selection covers the
  visible screen only (herdr's scrollback lives host-side) and nothing
  freezes — a busy pane keeps drawing under the selection.
- **"Back to deck" reuses the one deck scene**: `UIKitSceneRouting`
  resolves DECK to `.activateExisting` whenever a deck session exists
  (legacy and native restoration activities both decode); `DeckScene`
  destroys a second session. Raising can never resize (an activation
  request cannot carry geometry); only scene *creation*
  (`sceneRequestsInitialGeometry`) runs `configureGeometry` — DEBUG env →
  `SceneWindowSizeStore` remembered size → authored default. That ordering
  preserves `.defaultSize`'s advisory semantics (an imperative
  `requestGeometryUpdate` per create snapped user-resized windows back).
  Symmetrically, a deck tile press focuses the already-attached window
  (`TerminalWorkspace.focusTab` → `WindowEntry.reveal` → `revealWindow()`,
  which raises the scene explicitly); long-press "Attach in New Window"
  stays the duplicate-client path.
- **Tabs move between windows without dropping the shell**: a terminal
  window's scene value (`TerminalWindowRoute`) *is* its tab list —
  merge/split mutate the window-value binding, never close-and-reopen.
  Controllers strongly own their `TerminalView`; `SwiftTermView`
  re-parents it when a tab lands in a new window (buffer + scrollback
  survive). An emptied window dismisses via plain `dismiss()` — not
  `dismissWindow(id:value:)`, whose lagging committed-value matching
  leaves ghost windows. `onDisappear` closes remaining tabs, so a merge
  empties the source first and never detaches moved tabs. Closing (and
  only closing) also releases the view's SwiftTerm frame driver
  (`updateUiClosed()` in `detach()`) — a moved view keeps its own.
- **Input is one ordered AsyncStream pump per shell**, not a Task per
  keystroke (which could reorder bytes). Citadel already sets
  `TCP_NODELAY`.
- **iPad keyboard clearance has exactly one owner** — `SwiftTermView`'s
  keyboard-frame handler, gated by the pure `KeyboardAvoidance.isDocked`.
  The terminal window opts out of SwiftUI's avoidance
  (`.ignoresSafeArea(.keyboard)` in `TerminalWindow`) — SwiftUI reserves
  space for *floating* keyboards and goes stale across dock/float; don't
  remove the opt-out or re-add a second responder. The handler
  re-measures on didChangeFrame, container layout, and a settle delay;
  only bottom-pinned, window-spanning frames inset. Zero-height end
  frames are deliberately no-ops (the app-owned rail already occupies
  real layout space) — never infer rail geometry from keyboard
  notifications. The container backfills the strip a docked keyboard
  covers with `Theme.bezel` (iOS 26's translucent keyboard samples
  what's behind it; a light theme read as a washed-white keyboard) —
  don't let the terminal theme extend under a docked keyboard. The
  helper strip pads itself by the published
  `TerminalSessionController.keyboardObstruction` (measured against the
  *window*, so it never feeds back); while nonzero the pane ignores the
  bottom container safe area (else the corner inset double-counts and
  clips tmux's status row) — keep that opt-out conditional. The
  interactive rail stays inside the rounded-corner boundary; the passive
  bezel paint runs through it. SwiftTerm's fractional row remainder
  moves into the top gutter for tmux routes (remainder-derived, one
  pixel of safety — an unconditional inset can drop a row). Stage
  Manager spams didChangeFrame during moves: classify presentation
  before touching layout, coalesce docked settle remeasures, and require
  a real docked keyboard to span the screen (short shortcut frames
  classify only, never produce clearance).
- **Host secrets never use `isSecureTextEntry`** (`MaskedSecretField` in
  `AddHostSheet.swift`): iOS hard-wires the Passwords QuickType chip and
  save prompt to secure entry — every `textContentType` opt-out is
  ignored, and one secure field drags the sheet's OTHER fields into
  login-form treatment (an SSH secret must never be offered to
  Passwords). Bullets are drawn app-side; the real string lives only in
  the binding; copy/cut/select refused while masked. The sheet clears
  all secret state before dismissal, and the key-unlock alert (which can
  only host a system `SecureField`) empties its field in every button
  action. Don't regress any of these.

- **Talkback — the chat-style message box under a pane — is per-tab state
  rendered by one composer per window** (`Models/Talkback.swift` pure +
  tested; `TerminalSessionController.talkbackOpen` is what the window / rail
  / cluster observe, the draft is observed by the composer alone and WITHOUT
  its text — the field is the text's writer, so a keystroke re-renders
  nothing; `Views/Terminal/TalkbackComposer.swift`; decided B "MESSAGE CARD",
  `local-plan/talkback-bakeoff/`, 2026-08-17). The talk key sits at
  `RET · talk · keyboard` on the rail and in the visionOS cluster, latched
  while open; **the phone rail runs 36 pt faces** since it joined (40 pt
  overflowed every phone cutoff — the 390 / 420 / 375 rules are unchanged;
  a 768 pt iPad pays with its page keys). Docking: iPad/iPhone mount it in
  the window's `talkbackContainer` above the rail and the pane insets by
  its measured height — `renderTalkback()` runs FIRST in `renderNow()`
  because `terminalBottomChromeHeight` is read before the panes are
  configured; visionOS mounts it as its own slab BELOW the console row
  (`TerminalVisionConsoleGeometry.talkbackSize`, never in-window; growth
  reaches the ornament through the window's render → `revision`). Opening
  folds the helper strip (deferred a turn — the collapse posts app-wide and
  runs inside a render); closing unfolds only what this window folded.
  iPad/iPhone motion (`animateTalkbackTransition`, the strip's spring):
  opening mounts unanimated and runs `renderNow` inside the spring — the
  card rises from behind the rail band and the pane cedes its rows in the
  same motion. ⚠ That render lands inside an animation block, so
  `TerminalKeyBar.layoutSubviews` wraps its key layout in
  `performWithoutAnimation` and the talk latch is NOT part of the rail's
  rebuild signature (a rebuilt row flew every key in from a zero frame —
  shipped-and-caught 2026-08-17). **Focus**: the field is a native
  `UITextView` (hardware ↩ = SEND, ⇧↩ newline, ⌘↩ SEND, Escape hands the
  keyboard back); the arbiter still counts the TERMINAL as owner — on
  begin-editing `TerminalFocusArbiter.lend` steps the terminal down, keys
  the field's window and remembers the field as the keyboard's BORROWER,
  which the next `claim` of any terminal (a pane tap, Escape, a scene
  activation) resigns. ⚠ visionOS: the card lives in the ornament's window
  and UIKit resigns responders only within one window — without the lend
  the terminal stayed first responder and every keystroke went to the pane
  (shipped-and-caught 2026-08-17; proof is the `kbd` log line `talkback
  field focused key=true terminalResponder=false`). A per-press
  `focusRequest` counter is what focuses the field, so a tab switch back to
  an open box never steals the keyboard. ⚠ Closing the box hands the
  keyboard to the pane: `renderTalkback` claims the terminal BEFORE
  `prepareForRemoval`, and `claim` resigns the borrower only AFTER the
  terminal became first responder — an explicit resign first dismisses and
  re-presents the keyboard (2026-08-18, `kbd` log: WillHide → WillShow).
  **Bytes**: SEND = ONE paste (landed attachment paths via
  `DropText.typedPaths`, then the sanitized body — `ComposedText`, bracketed
  only when the pane has mode 2004 on) through `TerminalView.send`, then a
  CR as its own write ~160 ms later (the slash chips' Codex-safe shape;
  long-press SEND omits it). Attachments upload ON PICK through the drop
  path's one primitive (`uploadForTypedPaths`; `canUploadFiles` is the shared
  eligibility rule — mosh / `.shell` tabs fail the chip); SEND waits on
  uploads and refuses a failed chip. **Locking the keyboard closes every box
  in the window, and a box opened while locked releases the lock first** —
  both halves live in `renderTalkback`, so every opener inherits the rule
  (`testLockingTheKeyboardClosesEveryTalkbackBoxInTheWindow`). **The mic**
  (between field and ↑, every platform) runs the dictation engine into the
  FIELD (its own `DictationDriver`, the pane's take type): settled chunks
  insert at the caret, spaced against their real neighbours
  (`TalkbackMessage.dictatedInsertion` — none through CJK); the eyebrow
  turns LISTENING only once the mic is open;
  SEND mid-take finishes the take, then sends; a tab switch or close cancels
  it. Pane and composer takes cancel each other (one mic app-wide). ⚠ Not
  verified headlessly: the docked software keyboard under the card (the sim
  reports a hardware keyboard). Hooks: `docs/agents/e2e-headless.md`.

## Known limit: held-backspace input filler

- **Held-backspace auto-repeat rides an input filler and is NOT verified**
  (`inputFillerLength`/`inputFillerCharacter`, `seedInputFillerIfNeeded`/
  `clearInputFiller`). iOS reads the `UITextInput` document's real
  characters to accelerate a held delete into word-wise deletion, and
  `textInputStorage` is empty for text the remote echoed — the repeat
  starved (`hasText` = true and `inputDelegate` reporting were tried
  first; neither moved it). The buffer is stocked with filler when it
  holds nothing real; each consumed filler char becomes one backspace
  byte. Invariant: **filler exists only while there is no real text** —
  `commitTextInput`, `setMarkedText`, and `replace` clear it before
  reading the buffer (keeps it away from word-wise over-counting,
  auto-period, and Korean resyllabification; filler deletions can't open
  a resyllabification transaction). Restocking happens *after*
  `endTextInputEdit` so the keyboard sees the shortened document.
  Geometry is unaffected (caret answers from the terminal caret). ⚠ No
  headless route can drive a held software key, so this shipped on
  device testing alone; if IME regresses, suspect a mutation path that
  reads the buffer without clearing filler first. Both constants are
  tuning knobs. SwiftTerm 1.99.5 ships its own answer (#861, a
  placeholder of spaces sized from the cursor column); it is merged but
  never seeded — `swiftterm-fork.md` has why and what would reopen it.

## Key rail and the keyboard lock

The lock also refuses Apple Pencil Scribble (`LockedScribbleGate`, a
`UIScribbleInteraction` whose delegate answers `shouldBeginAt` from
`KeyboardLock`). The zero-size `inputView` only stops UIKit presenting a
keyboard; a `UITextInput` view still takes handwriting, so a locked terminal
kept drawing ink and typing instead of letting the Pencil tap, select, and
scroll. `SwiftTermView.installTerminal` installs the gate on EVERY terminal
view, not at claim — Scribble focuses whichever text view the Pencil lands
on, including one that never held the input session. Unlocked, Scribble
stays on as text input. Unit-tested at the delegate; no simulator route
drives a Pencil, so the on-glass behavior is device-verified only.

On a phone RET exists only while the keyboard is locked. A row on the regular
faces keeps its unlocked tier when locked and narrows the faces 2 to 4 pt for
the extra key (`returnOnlyWhileLocked`), so locking never drops `~`, `/`, or the
page keys. The tight and floor tiers stay on the RET ladder, which
`SingleWindowShellLayout`'s 390 / 420 cutoffs read.
