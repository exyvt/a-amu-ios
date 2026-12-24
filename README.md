<img width="1098" height="741" alt="the app icon" src="https://github.com/user-attachments/assets/8de1cb1f-b51f-461c-b0f2-d04f7c609e4d" />

a native swiftui client for the [a-amusement](https://github.com/a-amusement) social platform. it's the first and only native ios client for a-amusement, and it's written entirely in swift.

it talks only to `https://app.a-amu.uk/api/v1`, so it uses the same account, posts and data as the website. no web views, no wrappers. everything is built with swiftui and liquid glass.

## feature showcase

**home feed**
- glass post cards with pull to refresh and infinite scroll
- swipe a card left to like, right to comment and repost
- like, comment and repost straight from the card, with a little burst animation
- the home title is your `@username`, so you always know which account you're on

**posts and media**
- write new posts from the center `+` button
- tap an image to open it full screen, pinch to zoom, then share it with the native share sheet
- share any post as a link or as a screenshot of the post card
- `#hashtags`, `@mentions` and web links are all tappable
- tap any avatar to open that profile

**comments**
- full screen comment composer with the post right above it
- delete your comments, with an optional confirm step

**search and trends**
- search posts, users and tags, with trends in the same place
- one search button at the top right of home

**notifications**
- activity notifications for likes, reposts, comments, mentions and new followers
- pick how often the app checks, from every minute to every 15 minutes
- settings for previews, sound and app badge
- a heads up when a new github release is out

**accounts**
- log in with a personal token, or with your email and password
- password managers work, since the login fields are set up for a-amu.uk
- save multiple accounts and switch between them from settings or a long press on Me
- guest mode for browsing without an account (likes, comments and posts ask you to log in)

**profiles and streaks**
- big profile card with stats, join date and a bio with tappable mentions
- streak bar on the Me tab, plus a calendar view of your streak days
- the profile title is the `@username` you're looking at

**make it yours**
- accent colors, plus a custom color picker
- light, dark or system appearance
- gradient or plain background, with adjustable intensity
- card roundness, image roundness and image height sliders
- pick fonts for posts, usernames, comments and tab labels, and change their sizes
- import your own `.ttf` or `.otf` fonts in any font picker
- animation toggles and speed
- lots more: labels on the tab bar, slide to switch tabs, compact cards, relative dates, hide like counts, image cache clearing and more

**extras**
- home screen widgets: latest post and trends
- siri and shortcuts action: post to a-amusement
- release checker inside the app
- a tab bar with home, the `+` button and Me, with your pfp on Me

## requirements

- an iphone with iOS 26.0 or newer (liquid glass needs it)
- either the `.ipa` from [releases](https://github.com/exyvt/a-amu-ios/releases), installed with a sideloading tool like Sideloadly or 3uTools
- or a mac with xcode 26 or newer to build it yourself

## installation

### from a release

1. download `a-amusement.ipa` from the [latest release](https://github.com/exyvt/a-amu-ios/releases/latest)
2. sideload it with Sideloadly or 3uTools
3. trust the app in settings → general → vpn & device management
4. log in with your token or your email and password
5. enjoy!

the release ipa is signed with a development profile, so sideloading tools may ask you to sign it again with your own apple id. that's normal.

### from source

1. download or clone this repository
2. open `a-amusement.xcodeproj` in xcode
3. select the `a-amusement` scheme and your device
4. set your own team in signing & capabilities
5. click play. enable developer mode on your iphone if xcode asks
6. trust the app on your device, then you can quit xcode

free apple ids need a re-sign every 7 days.

## what's new in 2.0.0

this release is a full rewrite. the old webview wrapper is gone and the whole app is native swiftui now: liquid glass cards, a custom tab bar, widgets, a siri shortcut, custom font import, share screenshot, streaks and a long list of settings. see the [2.0.0 release notes](https://github.com/exyvt/a-amu-ios/releases/tag/v2.0.0) for the full list.

## known issues

- notifications are checked by polling the api while the app is running, so they are not instant. true push notifications need server support
- the release ipa is signed with a development profile and will need signing again after it expires

## links

- website: [app.a-amu.uk](https://app.a-amu.uk)
- api docs: [app.a-amu.uk/api-docs](https://app.a-amu.uk/api-docs)
- platform: [github.com/a-amusement](https://github.com/a-amusement)
- releases: [github.com/exyvt/a-amu-ios/releases](https://github.com/exyvt/a-amu-ios/releases)

found a bug or want a feature? open an issue. i made this for fun, and because i wanted a nice app for the platform my boyfriend [ralseimai](https://github.com/ralseimai) built.

hope you'll like the client!
-exyvt

made with love by @exyvt ([telegram](https://exyvt.t.me))
