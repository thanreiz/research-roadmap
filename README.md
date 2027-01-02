# Research Roadmap

A small app with widgets for Mac, iPad and iPhone. They show where I am on my 2027 roadmap, my next step and my study hours this week.

Everything comes from one file, `roadmap.json`. Edit that file on GitHub and every device picks up the change.

| Device | Widget sizes |
|---|---|
| iPhone (iOS 17 or later) | Small, Medium, Large, and two Lock Screen sizes |
| iPad (iPadOS 17 or later) | Small, Medium, Large, Extra Large, and two Lock Screen sizes |
| Mac (macOS 14 or later) | Small, Medium, Large |

## 1. Where the data lives

The app reads `https://raw.githubusercontent.com/thanreiz/research-roadmap/main/roadmap.json`. This is already set up. Open the address in a browser to check what your devices will show.

Anyone can read a public repository, so keep private details out of this file.

To use your own copy, put `roadmap.json` at the top level of a public repository and change `ROADMAP_PATH` in `Config/Settings.xcconfig`.

Before the first download, the app and widgets show the copy of `roadmap.json` that was built into the app.

## 2. Sign with your Apple ID

You need a Mac with Xcode. A free Apple ID is enough.

1. In Xcode, open **Settings > Accounts** and add your Apple ID.
2. Open `ResearchRoadmap.xcodeproj` and click the blue project icon at the top of the file list.
3. Select the **ResearchRoadmap** target, open **Signing & Capabilities** and choose your team.
4. Do the same for the **RoadmapWidget** target. Use the same team.

If Xcode says the identifier is not available, change `APP_ID` in `Config/Settings.xcconfig` to something unique, such as `com.yourname.researchroadmap`.

## 3. Run it

Choose the **ResearchRoadmap** scheme at the top of the Xcode window, then pick a device.

**Mac:** choose **My Mac** and press Run (Command-R).

**iPhone or iPad:**

1. Connect the device with a cable and tap **Trust**.
2. Turn on **Settings > Privacy & Security > Developer Mode**. The device restarts.
3. Choose the device in Xcode and press Run.
4. If the device says the developer is not trusted, open **Settings > General > VPN & Device Management**, tap your Apple ID and trust it. Then press Run again.

**With a free Apple ID, the app stops working on iPhone and iPad after 7 days.** Connect the device and press Run again to renew it. A paid Apple Developer account extends this to one year.

## 4. Add the widgets

Open the app once on each device first.

**Mac:** Control-click the desktop, choose **Edit Widgets**, search for "Research Roadmap" and drag a size onto the desktop.

**iPhone and iPad Home Screen:** touch and hold an empty area, tap **Edit**, then **Add Widget** (on iOS 17, tap the **+** button). Search for "Research Roadmap", swipe to the size you want and tap **Add Widget**.

**Lock Screen:** touch and hold the Lock Screen, tap **Customize**, then **Lock Screen**. Tap the widget area and choose Research Roadmap. The circle shows your hours. The rectangle shows your current module and next step.

Tapping a widget opens the app, which then opens the link in `next_step`. If there is none, it opens `roadmap_url`.

## 5. Update your roadmap

Edit `roadmap.json` on GitHub and commit the change. The parts you will change most:

| What | Field |
|---|---|
| Hours studied this week | `weekly_commitment.hours_logged_this_week` |
| Where you are | the `status` of each module (see below) |
| What to do next | `next_step` |
| This week's minimum win | `weekly_commitment.this_week_done` (`true` or `false`) |
| Checklist before the first reproduction | `done` in `reproduction_prereqs` |
| FDE lane | `status` in `fde_lane`: `Not started`, `In progress` or `Done` |
| Date shown in the app | `updated` |

To move to the next module, set the finished one in `stations` to `"done"` and the new one to `"current"`. Change `current_module` to the new name too.

`weekly_commitment.week_of` is the Monday the hours belong to, such as `2027-01-04`. When a new week starts, the app and widgets show `0` hours and no minimum wins until that date changes. If you edit the hours by hand, set `week_of` too.

If you delete a field, its section disappears. If the file has a typing mistake and cannot be read, the widgets keep showing the last good copy.

**When do widgets change?** They ask for new data every 3 hours, but Apple decides the exact moment, so allow a few hours. To update now, open the app or press **Refresh now**. GitHub itself can take about 5 minutes to serve a change.

**Without internet,** the widgets and the app show the last copy they downloaded.

## How the project is organized

| Folder | What is inside |
|---|---|
| `App/` | the app with the full roadmap and the Refresh button |
| `Widget/` | the widget and its 3-hour schedule |
| `Shared/` | reading the data, saving the last copy, and drawing each size |
| `Tests/` | tests for the data, the saved copy and the layouts |
| `Config/` | names, web address and permissions |

To run the tests, choose **My Mac** or a simulator in Xcode and press Command-U.
