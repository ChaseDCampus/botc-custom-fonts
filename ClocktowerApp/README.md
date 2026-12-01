# Clocktower — iPhone app

A simple iPhone app that opens the online Blood on the Clocktower game (botc.app)
full-screen, like a real app:

- No Safari address bar, tabs or toolbars getting in the way
- Its own icon on your home screen
- Stays logged in
- Works sideways (landscape) and upright
- Microphone works for voice chat
- Screen won't go to sleep while you wait through the night

It's still the real game, so you play with the same account and friends as on your Mac.

## The phone layout

Holding the phone upright, the seating circle sits at the top of the screen and the space
underneath shows the game's own panels. A bar along the bottom switches between them:

- **💬 Chat**: the game's full text chat. The buttons along the top (Public, Spectators,
  Private, Session, your Storyteller, your neighbours) pick which conversation you're in
  and who your message goes to. Unread counts show on them and on the Chat icon.
- **🗣 Voice**: the voice rooms and Request Private Chat.
- **📋 Characters**: the full character sheet.
- **🌙 Night**: the night order: First Night through Day 1, then Other Nights.
  Press and hold to swap between the two.
- **🎤 Mute**: appears once voice chat is on. Tap to mute (turns red), tap again to unmute.
- **⚙️ Settings**: sound, mic, the user list and the game's cog menu.

Tap a button again to close its panel. Your **NPCs** and **Bluffs** sit under the circle
and show whenever no panel is open. The app remembers the last panel you had open.

Sideways, the app uses the game's normal layout, with a floating Mute button.

## How to put it on your iPhone (about 20 minutes the first time)

You need your **Mac**, your **iPhone**, and a **charging cable** that connects them.

### 1. Get Xcode (free)
Open the **App Store** on your Mac, search for **Xcode**, and install it.
It's big, so it can take a while. Open it once and let it finish setting up.
If it asks which platforms to install, make sure **iOS** is ticked.

### 2. Download this app
On GitHub, open this repository, switch to the branch `claude/focused-faraday-x7fvri`,
click the green **Code** button → **Download ZIP**. Double-click the ZIP in your
Downloads folder to unzip it.

### 3. Open it
Go into the unzipped folder → `ClocktowerApp` → double-click **Clocktower.xcodeproj**.
Xcode opens.

### 4. Sign in with your Apple ID
- In Xcode's menu bar: **Xcode → Settings → Accounts**, click **+**, choose **Apple ID**, and sign in.
- Close Settings. In the left sidebar click the blue **Clocktower** icon at the very top.
- Click **Signing & Capabilities**. Under **Team**, pick your name (it says "Personal Team").

### 5. Plug in your iPhone
- Connect it to the Mac with the cable. Unlock it and tap **Trust** if asked.
- On the iPhone: **Settings → Privacy & Security → Developer Mode** → turn it **on**.
  The phone restarts; confirm when it asks.
- At the top of the Xcode window, click the device name next to "Clocktower" and choose **your iPhone**.

### 6. Install
Press the **▶ Play** button at the top-left of Xcode. Wait for it to finish.

The first time, your iPhone won't let it open yet. On the iPhone go to
**Settings → General → VPN & Device Management**, tap your Apple ID, and tap **Trust**.

Now tap the **Clocktower** icon on your home screen and log in. 🎉

## Good to know

- **With a free Apple ID, the app stops opening after 7 days.** To fix it, plug the phone in
  and press ▶ in Xcode again (steps 3, 5 and 6) — it only takes a minute.
  With a paid Apple Developer account ($99/year) it lasts a year instead.
- If Xcode says the **bundle identifier** is not available, go to **Signing & Capabilities**
  and change the end of **Bundle Identifier** to anything else (e.g. add your initials).
- This app just shows the botc.app website. It's for your own use, not for the App Store.
