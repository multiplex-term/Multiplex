# Links, viewport & file viewer

Load-bearing decisions split from AGENTS.md — read before touching terminal
link/path resolution, the ⌗ viewport, or the ▤ file viewer.

- **A terminal link is confirmed, never followed** (`TerminalLink`, pure +
  tested; `TerminalLinkSheet`). **A press is the activation route** — a
  tap over a target the app claims confirms it at any mouse mode, and the
  remote gets the click only on cells the app declines (2026-08-18; the
  earlier long-press-only rule kept every tap for the remote under mouse
  tracking, which made the feature unfindable under tmux `mouse on`, this
  app's default). Accepted trade: over a path or URL, tmux stops switching
  panes and vim stops placing the cursor — the same trade the visionOS
  gaze regions already make. Long press stays the second route, local at
  any mouse mode. Rules:
  the scheme allowlist handed to the system is `http`/`https`/`mailto`
  and nothing else — notably NOT `multiplex:`, which
  `ExternalActionRouter` would accept, so pane output can't launch an
  agent on another host. A valid local-authority `file:` URI is the one
  terminal-only handoff: activation asks `TerminalPathTarget` FIRST and
  confirms the decoded absolute path through the file-viewer sheet;
  malformed/non-local file URIs remain blocked + copy-only here.
  Filesystem-path matches otherwise resolve to nil here (they confirm
  through that same path sheet); interior whitespace disqualifies
  (`warning: unused variable` is not a `warning:` link). **Schemeless URLs
  resolve as links too**
  (`TerminalLink.schemelessLink`): the authority must be domain-shaped
  (≥2 ASCII labels, alphabetic ≥2-char TLD) or dotted-quad IPv4
  (`ViewportReach.isIPv4Literal`, the one parser), with URL evidence
  beyond the dot (`/`/`?`/`#` rest or `www.` — a markdown link's
  `setup.md` stays a document), userinfo rejected; the scheme defaults by
  reach (`ViewportReach.classify(host:)`: http for LAN/loopback, https
  elsewhere) and `raw` is the *composed* URL so the sheet states the
  chosen scheme. Markdown destinations opt out
  (`resolve(_:schemelessHosts: false)` — a schemeless href is a relative
  reference by spec). A dotted non-allowlisted-scheme candidate declines
  to nil. The sheet renders the resolved target with the host on its own
  line (which is what exposes `https://github.com@evil.example/x`);
  blocked/malformed targets still get a sheet with COPY. The target is an
  editable field (`TerminalSheetEditableValueBox`): every keystroke
  re-runs resolve, and the actions carry the *resolved* value. ⚠ OSC 8
  does not survive a tmux attach today — tmux 3.6a emits hyperlinks only
  to terminals advertising `Hls`, and the app requests
  `TERM=xterm-256color` — so implicit detection is the live path in tmux
  tabs. Don't "fix" it with a server-scoped `terminal-features` default
  (the leak the per-host conf documents). On visionOS links glow under
  the eye (`TerminalLinkHoverOverlay`, a `TerminalView` subview): system
  hover regions stood over the fork's link enumeration, rebuilt debounced
  on output/scroll — deferred while keystrokes flow (the fork's send-path
  stamp via `hasRecentUserInput`; typing echoes retrigger the debounce
  ~3×/s for no visible benefit), and an unchanged region set is a
  comparison, never a rebuild (each region is a cross-process
  hover-effect registration). Hover regions ARE hit regions — a pinch on a lit link
  outranks the remote click on those cells (accepted trade); only targets
  `resolve` would confirm get a region; obscured tabs clear theirs. Full
  record: `local-plan/terminal-links.md`.
- **The viewport is summoned, never restored** (`TerminalRoute.Mode
  .viewport`; `ViewportReach`/`ViewportOffer` pure + tested; bake-off in
  `local-plan/viewport-bakeoff/`): a *confirmed* web link docks as a ⌗ tab
  beside its session; the WKWebView is controller-owned and re-parents
  through merge/split (live page, HMR socket included, survives); its cell
  never wears a tally dot. The link sheet stays the only gate and grows a
  REACH row: `localhost` printed in a pane is the *host's* loopback — the
  chip becomes `⌗ OPEN VIA <host>` and rewrites the authority to
  `Host.hostname`, said in the open. The rail readout is tap-to-edit: a
  typed address is the user's own intent, so it skips the sheet but rides
  the same admit path (`ViewportOffer.fromTypedInput`; web schemes only,
  schemeless defaulted by reach, loopback rewritten); the editor lives in
  the pane's TOP contextual slot (the pane opts out of keyboard
  avoidance). Controllers live only in `TerminalWorkspace`'s memory and
  register BEFORE the tab enters any route, so `syncTabs` strips exactly
  the tabs a dead process restored, never a live move.
- **Classic visionOS moves both auxiliary rails into the bottom ornament**
  (2026-08-10): the ▤ rail rides above the UMD row in one slab, the ⌗ rail
  becomes three slabs with the address readout as the window identity.
  Inventory, sizing rules, and the resize-bar/anchor traps live in
  `input-and-windows.md`; Shell/iPad keep the in-window rails.
  `WKNavigationDelegate` re-applies the allowlist per navigation
  (`multiplex:` never navigable; mailto re-presents the sheet); the PAGE
  gets no JS bridge (no message handler in any world — agent tabs below
  included), no send path into any terminal. One app-scoped persistent
  `WKWebsiteDataStore` shared by every user viewport; **Clear Browsing Data…**
  on the readout's long-press menu wipes it globally after a confirmation.
  A viewport never claims `TerminalFocusArbiter` (switching to ⌗ releases
  the previous responder). ATS is relaxed for web content only
  (`NSAllowsArbitraryLoadsInWebContent`); app networking keeps full ATS.
  Load failures render a chassis NO ROUTE panel naming the network.
- **Agent tabs: the host drives a viewport, the page still gets nothing**
  (`AgentBrowserService`, `AgentBrowserLink`, `AgentBrowserDriver`; pure
  `Models/AgentBrowser/`; experiment log `local-plan/agent-browser.md`).
  Opt-in per host (`Host.agentBrowser`, synced, default off; excluded from
  `connectionModelConfiguration`). A dedicated SSH connection runs
  `mpx bridge` as a PTY-less login shell (`SSHConnection.openLineChannel`,
  login PATH finds Homebrew/cargo; no sshd forwarding needed); the bridge
  serves `~/.mpx/run/browser-<device>.sock` (dir 0700) to `mpx browser`.
  Wire = JSON lines, one contract with mpx-cli's `bridge.rs`. Rules:
  - An agent drives only tabs it opened (`⌗ AGENT …`, rail `AGENT ·`),
    never the user's. Each agent tab uses the host's own data store
    (`WKWebsiteDataStore(forIdentifier: host.id)`).
  - Helpers live in the isolated `WKContentWorld` `multiplex-agent`; a
    page-world console hook only re-dispatches DOM events. Answers are
    JSON strings, so error codes survive.
  - ROUTE: agent tabs load THROUGH THE HOST (`AgentBrowserProxy`; DEBUG
    `MULTIPLEX_AGENT_ROUTE=device` restores the older device route for
    measurement). The per-host data store's `proxyConfigurations` points at
    a loopback CONNECT proxy (random credential, no failover, set before
    the store's first load) that opens every connection from the host over
    SSH direct-tcpip — a page sees the host's network, never the device's,
    so DNS-to-private-address tricks have nothing to reach. Everything
    arrives as CONNECT, plain HTTP included, so keep-alive lives inside each
    tunnel (non-CONNECT gets 501). Tunnels are backpressured both ways
    (`AgentProxySplice`); only the device socket takes a write watermark —
    NIOSSH's child channel `setOption` traps on unsupported options. A
    splice joined to a partner that already ended closes its own side:
    WebKit drops spare connections while the host side is still opening,
    and that end fired into no splice (one host connection leaked per
    abandoned load). Bulk
    throughput is capped by NIOSSH's per-channel receive window (= max
    packet size, 128 KiB): ~7 MB/s at Wi-Fi RTT; raising it naively hung
    fetches.
  - ⚠ A real device NEVER proxies `localhost`, `127.0.0.1`, `*.localhost`
    (the simulator does) — they reach the phone itself. Host loopback ports
    are FORWARDED: a listener on the device's 127.0.0.1 (+ ::1, best
    effort) at the same port, piped to the host's `localhost:<port>`.
    `open`/`navigate` forward the URL's port; links and redirects to
    another loopback port wait in the navigation policy for theirs (a
    FRAME gets one only inside a page that is itself host loopback — a
    page from elsewhere could spend the host's forwards with hidden
    frames; unforwarded, the frame meets the loopback guard); a port
    only `fetch`ed or used by a WebSocket needs `mpx browser forward`.
    Device loopback is shared by every app, so a forward admits a
    connection only when its first request carries `__mpx_forward` — a
    random per-proxy cookie set HttpOnly for `localhost`/`127.0.0.1` in the
    agent store (`AgentProxyHead.forwardVerdict`); others get 403, TLS is
    closed. ⚠ The cookie must go in through the NEW TAB's own store before
    its first load (agent tabs don't auto-load at init): set on a
    `WKWebsiteDataStore(forIdentifier:)` no web view uses yet, WebKit drops
    it. Clear Browsing Data wipes it with the rest, for every agent tab of
    the host (one store): `clearBrowsingData` re-seeds it before the reload
    (`installAgentCookies`), or every forward answers 403 until a new tab
    opens. Admission is decided at a connection's first bytes, not at accept
    (WebKit pre-opens spare connections). Measured on iPhone: navigations, same-origin fetches, and
    WebSocket handshakes carry it; a cross-port fetch WITHOUT credentials
    does not (Fetch spec) and is refused unless the agent opens that port
    explicitly (`mpx browser forward <port> --open`: no cookie check, any
    device app can reach it while the tab lives; `tabs` marks it `(open)`;
    a plain `forward` restores the check AND closes the kept-alive
    connections the open mode admitted; the mode belongs to a forward —
    `setOpen` ignores a port that is not forwarded, and `admitIfOpen`
    checks and records a client under one lock, or a connection could
    outlive the mode that admitted it). `*.localhost` is not admitted;
    `https://localhost` only on an open port. `matchDomains` listing loopback
    does NOT make a device proxy it (tried). Forwards close with the
    host's last agent tab — and with an `open` that made no tab (no
    window, a revoke): the slot's `opening` count holds them only while a
    tab is on its way. A forward left bound made the same port `port_busy`
    for another host. At most 16 per host (`AgentBrowserProxy.maxForwards`,
    `too_many_forwards`): a page can ask for one per loopback port it
    navigates a frame to, and each is two listeners. ⚠ A forward's
    listener binds plain first and with `SO_REUSEADDR` only when nothing
    accepts on the port (`listen(on:port:)`): a connection the forward
    closed FIRST (a refused client, a host that closed an idle keep-alive)
    sits in TIME_WAIT for ~30 s and fails a plain re-bind — close the last
    tab, open the port again, `port_busy` (reproduced in the simulator).
    `SO_REUSEADDR` alone would also bind over another app's wildcard
    listener (measured on Darwin) and take its loopback clients.
    While a tunnel's host side opens, the device socket is not read
    (`autoRead` off until the splice joins): an upload that starts during
    an SSH dial would otherwise buffer whole.
  - Loopback guard (`loopbackRuleListJSON`): every loopback URL is blocked
    except forwarded ports — otherwise a page could reach other apps'
    servers on the device — in every spelling: bare and behind userinfo
    (`http://x@127.0.0.1/` puts text between scheme and host), `[::]`, and
    IPv4-mapped literals (`[::ffff:7f00:1]`); a test compiles both rule
    lists in WebKit, since one it refuses opens no tab at all.
    Recompiled when forwards change and swapped
    into the host's open tabs; no rules → no tab (fail closed). A compile
    is a wait: `contentRules` answers only with rules for the forwards as
    they are when it returns (two ports forwarded at once used to race,
    and the older set applied last blocked a forwarded port). The device
    route's private-network rules (`AgentBrowserAddressPolicy.admit`,
    `contentRuleListJSON`) remain only behind the DEBUG switch.
    WebRTC is removed from agent tabs (page world, all frames, best
    effort): its UDP leaves the device directly, past any proxy or rule.
  - Docks beside the agent's tmux session tab (`$TMUX` → `session`), else
    the host's active tab — windows on screen first (a restored background
    window for the same session lays the tab out at 0×0). Never takes focus
    unless `--focus`/`show`, and `AgentFocusGate` refuses those while the
    user typed in the last 5 s and past once per 30 s per host (the
    phishing-interrupt bound). No terminal open for the host → `no_window`.
    A granted focus also reveals the window: `WindowEntry.reveal` raised a
    scene only through a tab's terminal, which a ⌗ tab does not have, and a
    new tab's dock never called it (compact Shell: behind the deck). The
    same bound covers the external-link sheet: a non-web navigation in an
    agent tab raises it only while the tab is on screen (`policy(for:)`) —
    it is a sheet over the whole window, and a hidden tab's pane is still
    mounted. A typed address in an agent tab is admitted like the agent's
    (`admitViaHost`: `localhost` stays the host's).
  - Several devices on one host each run a bridge; the socket is
    `browser-<name>-<install id>.sock` (iOS names devices generically —
    two iPads are both "iPad" — and a shared name made the newer bridge
    evict the older). `mpx browser` picks the newest unless `--device` /
    `MPX_BROWSER_DEVICE` names one; a substring matching several is an
    error. Each device has its own tabs.
  - Input is synthetic DOM events (`isTrusted` false); typing prefers
    `execCommand("insertText")`. No network interception. Only HTML
    elements have `click()` — an `<svg>` button gets a dispatched click.
    `eval` bodies catch what the code throws (`{thrown}`): the only
    exception WebKit then reports is a body that did not compile, the one
    case for the statement-body retry. A SyntaxError thrown at run time
    (`r.json()` on an HTML error page) used to retry too, and a POST went
    out twice. The compile failure of the expression body is also reported
    to the window, as a sourceless "Script error." the console listener
    recorded — one fake page error per `return …` eval. After that failure
    the driver asks the helper (`dropEvalCompileError`) to drop the newest
    sourceless error recorded since the eval began — after each body that
    fails to compile, so source valid as neither leaves none either; a
    page's own errors with a source are never touched. The page's own `onerror` still sees
    it (no way to compile-check without `new Function`, which CSP blocks
    and reports).
  - The keyboard stays the user's: a ⌗ tab's web view is a
    `ViewportWebView`, which refuses `becomeFirstResponder` (WebKit's
    content view forwards it there) unless the tab is on screen and no
    agent request is running (`ViewportController.drivenByAgent` wraps
    every tab request and `open`'s load). Measured 2026-12-05 (iPad sim,
    no hardware keyboard): a hidden tab's `fill` (focus + `select()` +
    `insertText`) started a WebKit input session — the page took first
    responder from the terminal and raised its keyboard over a LOCKED one;
    `click`/`type`/`press` did not. The refused page still gets its DOM
    focus and value.
  - Polls end on cancellation (`AgentBrowserDriver.pause`): a cancelled
    task's sleep returns at once, and `try?` around it turned `settle` /
    `wait` into a main-actor spin until their deadline (the bridge's
    `cancel`, a redial, and a revoke all cancel requests mid-load).
  - Scheduling (measured 2026-10-08, sims): an inactive tab's pane is
    `isHidden`, not unmounted, and WebKit keeps it fully live (rAF,
    timers, `takeSnapshot`); `inactiveSchedulingPolicy = .none` covers a
    truly unparented view. visionOS: another app opening does NOT
    background Multiplex. iPad: answers through `inactive` and the first
    ~6 s of `background` (`visibilityState` hidden, rAF stops, timers run),
    then suspension → bridge timeouts; the SSH channel survived a ~40 s
    suspension and answered at once on resume.
  - A request queued during suspension must not run late: the bridge
    stamps `t`/`ttl` on its monotonic clock, pongs carry `t`, and
    `BridgeClock` skips requests older than their TTL (a `cancel` line
    alone loses the race — request and cancel arrive in separate reads).
    Only the pong answering the ping in flight, back within 2 s, teaches
    the clock (a pong queued through a suspension would make every stale
    request look fresh); the clock resets per bridge process. A session
    that never says hello ends after `helloDeadline` (45 s from the dial):
    only the connect has a deadline of its own, pings start at the hello,
    and a channel that opened onto a stalled shell sat in `.connecting`
    for good.
  - The host is untrusted input: wire integers go through `wireInteger`
    (finite, whole, 0…2^53 — an unchecked `Double`→`Int` traps the app);
    8 requests in flight per link, 6 agent tabs per host (counted again
    after `open`'s waits), 16 forwards per host, one screenshot
    at a time, answers capped (16 MiB line, 4 M chars from the page), a
    bounded SSH read stream that drops the session when flooded.
  - Permission is re-checked after every wait before a side effect;
    switching the host off (or disabling/deleting it) cancels in-flight
    requests and closes its agent tabs. No content rules → no agent tab
    (fail closed). Work in flight at a teardown undoes itself: a link
    session torn down before its SSH connection exists does not dial
    (`AgentBrowserLink.adopt` — it would start a second bridge nobody reads
    or ends, which takes the socket from the live one); a proxy dial
    retired by a host edit, a network change, or `stop` is closed, not
    adopted (`epoch`); a stopped proxy binds nothing.
  - The page is untrusted too: forged console events are size-checked,
    levels allowlisted, the buffer has a character budget.
  - **The skill comes from the host's own `mpx`, never from the app**
    (Host Settings ▸ Agent browser ▸ INSTALL SKILL; `AgentSkillInstaller`,
    pure `AgentSkillInstall`). The button runs `mpx skill install --json`
    on the host, which writes the `SKILL.md` embedded in that binary into
    `~/.agents/skills` (Codex and the agents that share it) and
    `~/.claude/skills` (Claude Code reads only its own) — so what an agent
    reads matches the `mpx browser` it calls, and upgrading `mpx` is the
    only way the text changes. Rejected: bundling the skill in the app and
    writing it over SFTP/exec (two copies, and the app's would describe a
    CLI the host may not have), and a Claude Code plugin marketplace in
    mpx-cli (a second channel with its own version, for one agent only).
    Rules:
    - It rides the bridge's road — a throwaway connection, a PTY-less
      login shell, the one `mpx` search (`AgentBrowserLaunch.exec`) — not
      an exec. An exec gets sshd's bare PATH and would say "mpx wasn't
      found" on a host whose agent browser is working.
    - A login shell prints what it likes (motd, rc chatter), so the
      answer is the one JSON line carrying `skill` + `installed`; nothing
      else on stdout is read. No answer line + a clap usage error on
      stderr = an `mpx` from before the command (`outdatedCLI`).
    - It uses the form's credentials like the Signal check, so it works
      on a host not saved yet; an edit to where the form connects retires
      the result (`connectionFingerprint` — narrower than the Signal
      check's, which mosh and the backend also retire). The button exists
      only while the switch is on; the install itself does not depend on
      the switch being saved.
    - `mpx` counts a skill directory that is a symlink to the other one as
      installed (skill managers link `~/.claude/skills/x` to
      `~/.agents/skills/x`); a symlink that leads anywhere else is refused
      and comes back in `failed`, shown as a CHECK row under what did
      install.
- **The file viewer is the viewport's sibling for paths — and path presses
  confirm instead of falling to selection** (`TerminalRoute.Mode
  .fileViewer`; pure models in `Models/FileViewer/`; records in
  `local-plan/file-viewer-bakeoff/` + `local-plan/file-viewer.md`). Two
  summons: + TAB ▸ File Viewer roots at the pane cwd ($HOME when no pane
  answers), and a pressed path (`TerminalPathTarget`; `:12[:col]` and
  tool-call-style `:12-18[:col]` suffixes ride as line targets) raises
  `TerminalFilePathSheet` → ▤
  VIEW. `file:///absolute/path` and `file://localhost/absolute/path` take
  the same road: percent escapes decode to the REMOTE path, URI syntax
  proves spaces/trailing marks are filename bytes (no prose trimming),
  and query/fragment/non-local-authority shapes stay blocked + copy-only.
  This file-URI check MUST precede `TerminalLink`, while ordinary links
  MUST precede ordinary paths so `example.com/docs` stays a URL. Only text
  BOTH resolvers decline ($VAR/…, colon prose, whitespace in a
  bare-relative shape) still falls to selection. **A press on an agent's
  slash command is not a path** (`TerminalPathTarget.resolvePressed`, the
  press road only; the sheet's field keeps `resolve`, a typed path being
  intent): a lone dotless first segment needs a well-known system root
  (`/tmp`) to count, so `/compact` and `/review src/foo.ts` decline to the
  remote while `/data/x`, `/data/`, and `/notes.md` still confirm. Accepted
  trade: bare `/data` and spaced `/My Dir/x` no longer confirm from a press.
  The fork's pointer-hover underline is regex-only and still lights them.
  Paths with spaces resolve
  when rooted by a base marker (`/`, `~/`, `./`, `$HOME/`); bare relatives
  keep the prose guard. `trimmingProseTail` sheds trailing
  chunks carrying neither `/` nor `.` — hence the sheet's OPENS row
  (verbatim mono) whenever the resolved spelling differs from the field.
  Split panes: detection is pane-aware in the fork (a border-glyph row
  scopes matching + wrap-joining to the pressed pane's columns — see
  `swiftterm-fork.md`), and a path press carries its screen cell so a
  relative path resolves against the PRESSED pane's cwd
  (`TmuxProbe.parsePathAnchorDirectory` / `HerdrProbe
  .parsePaneWorkingDirectory`, rect-containment with active/focused-pane
  fallback — a split's panes routinely sit in different repos). The cell
  lives in `TerminalSessionController.pathPressScreenCell`, overwritten
  per press rather than cleared with the sheet (the ▤ VIEW confirm reads
  it after dismissal), and rides the summon (`anchorCell`) so the mosh
  re-ask aims at the same pane; + TAB browse and the debug hooks pass no
  cell and keep the active-pane anchor.
  Wrapped-row glue: hard wraps leave no seam space, so `LinkMatch
  .rowTexts` carries per-row fragments (built only for multi-row matches;
  deliberately NOT via the OSC-8-authored `params` dictionary) and
  `WrappedRowGlue.cutTarget` (pure + tested) cuts at the first seam whose
  butting chunk carries neither `/` nor `.`; the cut suffix resolves
  link-then-path with the join as fallback, so a wrong cut can never kill
  a working press. Accepted trade: a bare path whose whole first segment
  sat on the upper row (`local-p`⏎`lan/x`) cuts wrong — visible in the
  editable field. The fork's row-join *heuristic* (rows never
  `isWrapped`) also refuses a finished-file⏎word seam
  (`test.ts`⏎`modified`, the `git status` shape) before any join —
  see `swiftterm-fork.md`; the cut here handles seams that still join.
  `strippingWrappedProseHead` is the textual fallback for
  seamless callers (edited field, gaze regions). visionOS gaze regions
  stay URL-only on purpose (hover regions are hit regions; build logs are
  walls of paths). Details: **the viewer dials its own SSHConnection** —
  never the probe's (a disabled host must not be revived) and never the
  tab's transport (merge/split moves the viewer) — redialed once per op
  after suspension; works for mosh hosts (SSH stays the control plane).
  A mosh summon carries its full `SessionKey`, so that connection re-asks
  tmux's active pane or herdr's focused pane for the cwd before `$HOME` — a
  bare session name regressed herdr to home when backend support landed.
  **SFTP for listings/bytes** (structural, never parse `ls`; reads fill
  fixed chunks concurrently — sequential chunk walks cost seconds per MB
  at real RTT). **Exec for git**: Citadel's `executeCommand` THROWS on
  nonzero exit, so every git command tails `printf '\nMPXFV_EXIT:%s' "$?"`
  (`GitCommands.splitExit`) — "not a repo" ≠ "empty diff", and
  `--no-index` exits 1 routinely; `-c core.quotepath=false`,
  `--no-ext-diff`. **Rendering is zero-dependency on purpose** (2026
  survey: no maintained pure-Swift highlighter exists): `CodeHighlighter`
  (line-oriented, carry state survives breaks — diff rows highlight
  per-side), `MarkdownDocument` (GFM subset), `GitDiff`/`GitFileStatus`,
  all fixture-tested; graduation seam is exactly
  `CodeHighlighter.highlight(_:language:)`. **Code/diff screens are ONE
  selectable TextKit 2 view** (`FileViewerTextView`, content assembled
  off-main): the text is exactly what a copy should carry; numbers,
  grounds, and washes are decor drawn by pinned companion views,
  unselectable by construction. Traps on record: the
  `usingTextLayoutManager:` convenience init crashes a Swift subclass
  (hand-build the stack), and a `path:12` / `path:12-18` centered scroll
  (the range starts centered and every requested row is washed) must defer
  one main-queue hop past first layout. Rendered markdown keeps SwiftUI
  blocks; a rail SELECT chip re-hosts the raw source on the selectable
  screen. **A markdown image is a captioned placeholder that a press turns
  into the picture, in place** (`MarkdownInline.image(alt:destination:)`;
  `FileViewerController.InlineImage`): rendering a document still fetches
  nothing — the press is the only thing that does, and it SHOWS rather
  than navigates (the tab stays on the README). The caption is the switch:
  `⟨image: alt⟩` in link ink while hidden, `⌄ image: alt` above the
  picture once shown, pressed again to put it away. A web URL is not a
  file this viewer fetches — it goes to the link sheet exactly as it does
  in prose, with both ⌗ VIEWPORT and the external OPEN handoff — and a
  destination-less `![alt]()` stays the inert caption it
  always was. Load-bearing details:
  - **Pictures ride INSIDE the block that names them**
    (`FileViewerMarkdownProseBlockView`), never as extra rows of the
    document stack: that stack is index-paired with `blocks`, and
    mounting, restyling, and the reader's scroll anchor all count on it.
  - **The height is a constraint re-derived from the width Auto Layout
    actually gave the view**, never a cached `intrinsicContentSize`. The
    column's width arrives after the picture does, and one stale
    measurement leaves the picture floating in a band of empty chassis —
    shipped and caught on the sim, 2026-08-08. Fit is the column, capped
    by the picture's own pixels (never upscaled) and by
    `maximumHeight` (one figure can't take the whole screen); tapping it
    opens the full ▤ screen, where zoom lives.
  - Decoded at `inlineImageMaxPixelEdge` (1600, against the full screen's
    4096) because a README shows many at once; keyed by the destination as
    written, so one fetch serves every repeat of it, and cleared when the
    screen moves to another document.
  - `FileTree.resolve(reference:from:)` is the one resolver the picture
    and link roads share — percent escapes decode to the REMOTE path,
    `#anchor` is dropped (there is nothing to scroll to), an anchor-only
    reference resolves to nothing; `MarkdownDocument` sheds the two
    decorations CommonMark allows around a target (a `"title"` and `<…>`
    brackets) so a press can't aim at a path the document never named.
  - A picture this screen can't draw (an SVG, a PDF, a stat failure) says
    so where it would have been, with an OPEN FILE chip onto the ▤ screen
    — a press is never a dead end. Table cells keep the old road outright
    (a picture would wreck the measured column widths). Honesty rules: NUL-sniff says BINARY; >1.5 MB renders its head
  under TRUNCATED; a deleted file's row opens its diff; failures name the
  cause. A browse summon starts the drawer OPEN (the tree is the subject
  until a file is chosen). `FileTree.hiddenNames` hides only the
  editor-default set (.git/.svn/.hg/CVS/.DS_Store/Thumbs.db — NOT all
  dotfiles; content untouched). **Watching is polling, the deck's way**
  (never a remote inotify/fswatch — nothing long-running is assumed onto
  the host): active tab + `applicationState == .active` → a 5 s tick runs
  ONE combined git exec (`GitCommands.watchProbe`/`parseWatchProbe`) plus
  one SFTP stat; expanded listings sweep every third tick. Results land
  as QUIET swaps (no .loading, no scroll reset) and a `contentGeneration`
  counter drops stale results. Known blind spot: a net-zero-delta edit
  under an unchanged porcelain line escapes the repo-wide diff until
  REFRESH; a vanished watched document flips to FILE GONE, transport
  blips change nothing. Shared auxiliary-pane rules with the viewport: no
  tally dot, no focus claim, `syncTabs` strips controller-less tabs and
  must NEVER mint a `TerminalSessionController` for an auxiliary route.
  **Reading size is a quantized ladder, app-wide and device-local**
  (`FileViewerTextScale` pure + tested; `FileViewerTextScaleStore`, the
  `ThemeStore` precedent): it multiplies the *authored* size,
  `Theme.typeScale` still last. A pinch snaps to a rung and writes only on a
  change (`FileViewerTextScalePinch` — a rung costs a rebuild, so never a
  continuous multiplier); A− / A+ ride the tab's UMD rail
  (`ViewportUMDConfiguration.textScale`) on EVERY platform —
  Designed-for-iPad has no pinch — with the percentage in front of them,
  readout and reset, only off 100%; a ⌗ viewport tab passes nil. The pane
  reads the store inside its observation, so one pinch resizes every open ▤
  tab, and the size stays out of `BodyKey`: the live screen rebuilds in
  place, scroll position and selection with it. Three measured rules keep
  that rebuild off a second (iPad sim, 2026-08-06). **Clear a TextKit view
  before refilling it** (`FileViewerTextView.setContent`): assigning over a
  populated document makes TextKit reconcile the two — 1.4 s for 8 000 lines
  against 1 + 10 ms, and every screen swap pays it, watch ticks included.
  **A rendered-markdown resize restyles mounted blocks in place, near the
  viewport first** (`restyleNearViewport`/`restyleAhead`), the rest catching
  up as they are scrolled toward with the anchor block held still —
  remounting costs the whole scroll depth (2.7 s for 160 blocks: every block
  above the reader is rebuilt before theirs has a position). Only fences and
  tables are rebuilt, their geometry being measured into constraints.
  **`FileViewerMarkdownTextView` caches its height per width** — a stack
  view asks EVERY arranged subview for its intrinsic size on any layout
  pass, so one restyled block re-ran CoreText over the whole screen.
  ⚠ `mountBlocksIfNeeded` must `setNeedsLayout` the scroll view before
  reading `contentSize`, or a teardown's stale tall height reads as a full
  viewport and the screen stays BLANK until the reader scrolls.
- **FIND searches what the screen shows, and the bar is pane chrome**
  (2026-11-06; `FileViewerFind` / `FileViewerFindCorpus` /
  `MarkdownFindText` pure + tested, `FileViewerFindBarView`,
  `FileViewerFindTarget`). The query runs literal and case-insensitive over
  the screen's own text (UTF-16 `NSRange`s, capped at 5 000 hits, so the
  count reads `5000+`). Code, diff, markdown source, AND the rendered
  markdown preview are searchable. **The preview is searched as it reads,
  never flipped to source** (the first cut flipped it, which threw away the
  rendering the reader was searching and their place in it). It is one run per
  text surface — heading, paragraph, list prose, fence, table cell — and a
  hit never spans two runs. `MarkdownFindText` spells each run exactly as
  the renderer does (an empty run is one space, an image is its `⟨image: …⟩`
  / `⌄ image: …` caption), and a UIKit test holds the two together. Blocks
  past the mount frontier have no view: they wash as they mount, and a
  reveal mounts through the hit's block first. That is the price of
  scrolling there, paid in one go: measured ~1.5 s to reach paragraph 350
  of 400 (visionOS sim, Debug), split between building the TextKit views and
  laying out the stack. A width hint to skip the second measurement saved
  only ~0.1 s and was dropped. Estimated heights stay rejected (see the
  mount record above). A picture, PDF, sound,
  BINARY, or failure screen closes the bar; loading/idle keep it, so a query
  survives a walk through the tree. Rules:
  - Hits are DECOR, like the row grounds: `FileViewerTextView` washes them in
    the backdrop (per text segment, only on visible rows), and a preview
    text surface carries a `FileViewerFindWashView` behind its TextKit
    canvas (inside the text view, so a sideways-scrolled fence keeps its
    washes). Never text attributes, never the selection, and a copy carries
    none of it.
  - The screen fires `findCorpusDidChange` when its text changes (a rescale,
    an appearance flip, a watch tick's quiet swap, a picture shown in place
    re-spelling its caption), and the pane re-searches in place. A re-search never moves the reader: only a typed query or a
    step reveals a hit, and a reveal leaves an already-visible hit alone and
    centers an off-screen one. Large texts (>200 k units) wait 120 ms after
    each keystroke; the scan runs detached.
  - The bar sits under the header on every platform, so a raised keyboard
    never covers it. The rails carry only a FIND chip (in-window rail,
    visionOS ornament, side-panel header with `⋯` fallback). Return/⇧Return
    and ◂ ▸ step, Esc and DONE close, and the query is kept for next time.
  - ⌘F / ⌘G / ⇧⌘G are the standard `find:` / `findNext:` / `findPrevious:`
    actions on the pane, so a selection in the screen still reaches them. **A
    tab-road ▤ pane becomes first responder while active**
    (`claimsHardwareKeys`): switching to it released the terminal, so nothing
    else in the window holds keys, and with no responder ⌘F would reach no
    one. It is not a text input, so `TerminalFocusArbiter` has no input
    session to juggle. A side panel does NOT claim (the host terminal keeps
    the keyboard, and ⌘F goes to the remote there). Its find field borrows
    the terminal's keyboard (`lend`) and hands it back on close
    (`resumeAfterPresentation`).
- **The side panel is the first home for a terminal-summoned ▤/⌗ on iPad and
  visionOS** (2026-08-21; `SidePanelViewController`, `SidePanelPolicy`,
  `SidePanelWidth`): an overlay over the pane on regular-width iPad (≥ 660 pt)
  and a trailing ornament on visionOS, so SwiftTerm never receives a resize.
  One panel per host terminal tab — it follows the tab through merge/split,
  hides without stopping behind another tab, and a second summon replaces and
  shuts down the first. Path/link confirmations and external file actions on
  an active terminal use it; + TAB ▸ File Viewer, tree-row "open in new tab",
  summons anchored to an auxiliary tab, and README links from ▤ stay on the
  tab road. ↗ TAB re-registers the live controller as an auxiliary tab
  (`routeMode`); closing the panel or host tab shuts it down; panels are never
  restored; a Stage Manager shrink below the floor makes the same panel→tab
  move. Width is device-local and dragged live (iPad 320 … pane − 320;
  visionOS from a handle on either edge, stored glass-relative). DEBUG
  `MULTIPLEX_SIDE_PANEL=0` forces the tab road.
- **PDFs and sound files are screens, not BINARY** (2026-08-15;
  `FileRenderKind.pdf` / `.audio`, `FileViewerPDFContentView`,
  `FileViewerAudioContentView`, `FileViewerAudioClip`). Both are read WHOLE
  over SFTP under one 60 MB `mediaByteLimit` (`readWhole`, shared with
  images; TOO LARGE names the cap) — PDFKit wants random access and there is
  no streaming road over SFTP. Video containers stay `.binary`.
  - **PDF = PDFKit's `PDFView`** with a PAGE n / m badge and the image
    screen's `%·FIT` chip (`FileViewerZoomReadout`). ⚠ ANY write to
    `minScaleFactor` / `maxScaleFactor` / `scaleFactor` (a pinch included)
    switches `autoScales` OFF, after which a resize no longer refits
    (measured on the visionOS sim); so nothing sets the bounds and FIT
    re-arms `autoScales` instead of assigning a scale. **A URL link inside a
    PDF is untrusted document text**: `pdfViewWillClick(onLink:with:)` is
    implemented because PDFKit otherwise opens the URL itself — it rides
    `openMarkdownLink` into the link sheet. A quiet watch swap keeps the
    reader's page (LaTeX build loops). Locked PDFs get a LOCKED panel with
    UNLOCK… (system secure field, cleared in every button action, password
    never kept); PDFKit unlocks IN PLACE, so `unlockPDF` re-publishes the
    same `Document` and the pane rebuilds only because `BodyKey` flips
    `pdfLocked → pdf`.
  - **The audio clip belongs to the `Document`, the screen is its remote**
    (`Document.audio`, an `AVAudioPlayer` over the bytes): merge/split
    rebuilds the pane, not the document, so the position survives; a quiet
    reload hands position + playing state to the replacement
    (`adoptPosition`); `shutdown()` silences it. ⚠ Build the player ON the
    main actor: `AVAudioPlayer(data:)` inside `Task.detached` measured
    100–400× slower on the visionOS sim (~9 s for a mismatched hint). The
    screen polls at 4 Hz only while playing; `UIKitChassisChip.setContent`
    and `FileViewerBadgeView.setText` gate themselves, so readouts may be
    set from timers and layout. **The document leaving the screen pauses,
    hiding it does not**: `FileViewerController.content`'s `didSet` pauses a
    clip whose document left (another file, a diff, a failure); a hidden tab
    keeps playing, and merge/split never touches `content`. The `.playback`
    session is claimed only at PLAY and handed back on pause / finish /
    release. A decode failure keeps the AUDIO verdict (CAN'T PLAY panel; the
    Ogg family is admitted on purpose so `.opus` plays and Vorbis fails
    honestly). **Volume is the listener's, not the file's**
    (`FileViewerAudioVolume` + `FileViewerAudioVolumeStore`, the text-size
    store's shape: device-local, never synced): every clip and every panel
    follow the store through `withObservationTracking` (its hook fires
    before the write lands — hence the main-actor hop before re-reading),
    and the slider only writes the store, in whole percents. No
    background-audio mode is claimed.
