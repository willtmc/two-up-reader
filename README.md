# TwoUp

Read any web article full screen on a Mac as a two-page spread, like an open book.

![TwoUp showing a Wikipedia article as a two-page spread](docs/screenshot.png)

TwoUp pulls the article text out of a page (with Mozilla's [Readability](https://github.com/mozilla/readability)), sets it in two columns (or a single centered column on narrow windows), and turns pages a spread at a time. It can also read your [Readwise Reader](https://readwise.io/read) queue.

## Install

Requires macOS 13 or later and the Xcode command line tools (`xcode-select --install`).

```bash
git clone https://github.com/willtmc/two-up-reader.git
cd two-up-reader
./build.sh
```

`build.sh` compiles the app and installs it to `~/Applications/TwoUp.app`. Pass `./build.sh --build-only` to build `build/TwoUp.app` without installing.

## Use

- **Read the tab you're on:** with an article open in Safari, Chrome, Arc, Brave, or Edge, launch TwoUp. It reads the front tab and goes full screen. ⌘B does the same later.
- **Read a URL:** ⌘L and paste it, or ⌘V a URL anywhere in the app. From a terminal: `open -a TwoUp --args https://example.com/article`.
- **Read your Reader queue:** paste a token from [readwise.io/access_token](https://readwise.io/access_token) on the start screen. Inbox, Later, Shortlist, and Feed (unseen RSS and newsletter items from the last 30 days) appear there.

### Choosing what to read

TwoUp loads every page of the selected queue and counts the articles, emails, and RSS items it can display. You can start reading from the first page while it loads the rest. The quick picks become available when the full list is ready. During a refresh, you can still use the last complete list.

Click **Saved** to switch between newest and oldest first. TwoUp uses the date you saved the item in Reader, falling back to its creation date if needed. Changing the sort order does not change what the quick picks do.

| Queue control | Key | What opens |
|---|---|---|
| Newest | N | The most recent save |
| Oldest | O | The earliest save |
| Alternate | X | Newest, oldest, second newest, second oldest, and so on |
| Random | S | A random item from the whole selected queue |

Press **X** each time you return to the queue to continue alternating. TwoUp tracks Newest, Oldest, and Alternate picks separately for each queue until you quit. Going back without archiving still advances Alternate. Random leaves that sequence alone.

### Reading an article

**Back to Queue** in the lower left returns to the start screen from any spread without archiving or marking anything read. While an article is loading, the same button says **Cancel Loading**. Both the button and **File → Back to Queue** (⌘[) work even if the article fails to render.

Use the arrows beside the spread count to turn pages, or click **Shortcuts** for the full keyboard guide. On the last spread of a Reader Library article, **Mark as read** saves 100% reading progress, moves the article to Archive, and returns to your queue. On a **Feed** item, **Mark as read** marks it seen with 100% reading progress without moving it into your Library Archive, and **Save to Later** (`S`) moves keepers into Later.

| Key | Action |
|---|---|
| → ↓ space, click right half, swipe | Next spread |
| ← ↑ ⇧space, click left half | Previous spread |
| Home / End | First / last spread |
| + / − / 0 (or ⌘+ / ⌘− / ⌘0) | Increase, decrease, or reset text size |
| T | Theme: paper, sepia, dark (follows macOS appearance by default) |
| F | Serif or sans |
| O | Open the original page in your browser |
| A | Archive in Readwise Reader (or mark a Feed item seen) and return to the queue. On the last spread, also mark as read. |
| S | Save a Feed item to Later and return to the queue |
| ⌘L / ⌘B / ⌘V | New URL / read front browser tab / paste a URL |
| ? | Show or hide keyboard shortcuts |
| ⌘[ | Back to queue without archiving |
| Esc | Close help, cancel loading, or return from an article to the queue. From the queue, leave full screen. |
| ⌃⌘F | Toggle full screen without leaving the article |

### Logged-in and paywalled pages

When TwoUp reads your browser tab, it asks the browser for the page as you see it, so pages you're logged in to come through. That needs one browser setting:

- **Chrome, Arc, Brave, Edge:** View → Developer → Allow JavaScript from Apple Events
- **Safari:** Develop → Allow JavaScript from Apple Events

Without it, TwoUp loads the URL on its own, without your login. The first tab read also asks you to let TwoUp control the browser (System Settings → Privacy & Security → Automation).

## Privacy

No accounts, analytics, or servers of its own. Pages load directly from their sites. Your Readwise token is stored in the macOS Keychain and sent only to readwise.io.

## Credits

- [Readability](https://github.com/mozilla/readability) by Mozilla, Apache License 2.0, vendored in `Resources/Readability.js`.
- The screenshot shows the Wikipedia article [Gutenberg Bible](https://en.wikipedia.org/wiki/Gutenberg_Bible) (CC BY-SA 4.0).

## License

MIT. See [LICENSE](LICENSE).
