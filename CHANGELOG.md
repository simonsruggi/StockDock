# Changelog

Every released version of StockDock. Updates are delivered through Sparkle
(auto-update) and Homebrew; each version is also a
[GitHub release](https://github.com/simonsruggi/StockDock/releases).

## 1.15.1 — 2026-12-31

*Markets closed? No false alarms*

- **No more "today" alerts on days off.** On weekends, on holidays and before the opening, portfolio alerts and the daily summary could report the last session's move as if it were today's. Now they wait until something you hold has traded that day. Crypto and stocks with a 24/7 price still count, and value milestones work as before

## 1.15.0 — 2026-12-29

*What's moving your stocks?*

- **The latest news, stock by stock.** Open a stock from your watchlist, or a position in a portfolio, and you'll find its latest stories at the bottom (#38)
- **News about everything you follow.** With a long watchlist, Home only looked up the first six symbols. Now it goes through all of them, a few at each refresh, and it also finds stories about European stocks and crypto
- **Take your watchlist with you.** Export it to a file and import it on another Mac or in StockDock for iPhone (beta). Importing adds the symbols you don't have yet and leaves the rest of your list alone
- **Your order, on every device.** Your watchlist's order now syncs over iCloud too: move a symbol and it moves everywhere. Your other devices need this version, or StockDock for iPhone 1.15.0
- **In your language, everywhere.** Some windows followed the Mac's language instead of the one chosen in StockDock, and a few watchlist labels were still in English

## 1.14.8 — 2026-12-27

*Everything you sync now arrives*

- **No more missing positions.** When a new portfolio came in from another device over iCloud, some of its positions might not show up on this one. They were still in iCloud, and now they all appear. If you're missing any, turn "Sync with iCloud" off and on again in Settings → About and choose the data in iCloud
- **StockDock asks again.** If it quit before you answered "New data from iCloud", those changes were never offered again. Now they come back the next time it opens
- **For AI assistants, really read-only.** When Claude or another MCP client starts StockDock, it no longer syncs with iCloud or saves anything, and every answer uses your latest portfolios and watchlist

## 1.14.7 — 2026-12-24

*Your portfolio, in your currency*

- **21 more currencies.** Portfolio totals and stock prices can now be shown in Indian rupees, Hong Kong and Singapore dollars, Swedish kronor, Polish zloty and 16 others: 28 in all. Pick yours in Settings (#37)
- **London, Johannesburg and Tel Aviv, at their real value.** Many stocks there are quoted in pence, cents and agorot, and StockDock didn't take that into account: in portfolio totals they counted for 100 times their value or more. If you hold any of them, your total will drop to the right figure
- **More accurate exchange rates.** Rates between less traded currencies, such as won to zloty, were missing or rounded too much. Now they are worked out through the US dollar

## 1.14.6 — 2026-12-23

*Is StockDock draining your battery? Not anymore*

- **Closed means closed.** After you opened the Portfolio window and closed it, StockDock kept redrawing it in the background on every price update. Now it stops. In our test, CPU use with the window closed went from about 16% of one core to about 1%

## 1.14.5 — 2026-12-14

*Tidier, and the same everywhere*

- **How many shares, at a glance.** In the menu bar's Portfolios tab, the list of your symbols across all portfolios now shows how many shares you hold of each
- **Lined up.** In the window, every page's cards now line up with its title. In the menu bar, column headings and totals line up with the rows below them
- **Same look in both places.** Percentages in the menu bar show their sign, the 52-week bar uses the app's green, and the window's settings use the same sections as the menu bar's
- **Commissions from the watchlist too.** Adding a symbol to a portfolio from the menu bar's watchlist now asks for commissions, and names the currency of the average price

## 1.14.4 — 2026-12-11

*Commissions on every position*

- **Add what you paid to buy.** Each position now has a Commissions field, in the stock's currency. They are added to the cost, so profit and loss are net of them
- **Synced with your iPhone.** Commissions travel over iCloud with the rest of the position
- **How much, not just how much percent.** The price chart now shows the change over the selected period as an amount as well as a percentage

## 1.14.3 — 2026-12-10

*See what iCloud would change before you sync*

- **Know what's coming in.** When another device sends changes, StockDock now lists them before asking: symbols added to or removed from the watchlist, new, renamed or removed portfolios, and positions that were added, changed or removed
- **Settings too, with old and new value.** If the other device changed a setting, such as the currency, the appearance or the watchlist order, you see what it is now and what it would become
- **In your language.** The iCloud question is now translated into every language StockDock speaks

## 1.14.2 — 2026-12-09

*Small touches*

- **Sponsor, your way.** The Sponsor button now lets you choose between GitHub Sponsors and Buy Me a Coffee
- **StockDock for iPhone.** A clearer row in Settings takes you straight to the iPhone beta

## 1.14.1 — 2026-12-09

*Safer iCloud sync, and updates that install on their own*

- **You decide what comes in from iCloud.** When another device sends changes, StockDock asks whether to sync them. Say no and this Mac keeps its data and sends it to your other devices
- **Your data is never cleared to make room.** If another device replaces the iCloud copy, StockDock asks first and keeps a backup of what was on this Mac
- **Changes from your iPhone arrive within a minute**, even when StockDock has been open for days
- **Updates install by themselves.** StockDock lives in the menu bar and rarely quits, so updates used to wait for a restart. Now they install as soon as you're not using the app

## 1.14.0 — 2026-12-09

*StockDock is now on iPhone too, and stays in sync with your Mac*

- **StockDock for iPhone, in public beta.** Watchlist, portfolios with live P&L, price alerts and news, free and open source like the Mac app. [Join the beta on TestFlight](https://testflight.apple.com/join/VAgGY34F), or open it from Settings → About
- **Sync with iCloud, if you want it.** Turn it on in Settings → About, on the Mac and on the iPhone: your watchlist, portfolios and settings stay the same on both. It's off unless you turn it on
- **Nothing gets overwritten by surprise.** If iCloud and this Mac both already have data, StockDock asks which copy to keep
- **Your data stays yours.** Sync uses your own private iCloud through Apple's CloudKit. It never passes through a server of ours, and price alerts stay on each device

## 1.13.7 — 2026-11-30

*How did your year in the market go? Now it fits in one picture*

- **Your 2026.** Your portfolio's return this year against the S&P 500 over the same days and in your currency, with your best and worst performers, best day and toughest month. Open it from the popover or from the window's sidebar
- **Made to share, amounts never shown.** Copy, save or share it as an image. It only has percentages, and you can hide the symbols. It is made on your Mac, and nothing is posted unless you share it
- **Your watchlist too.** See how many of your symbols beat the S&P 500 this year
- **Numbers you can trust.** Buying more during the year doesn't count as a gain. If a purchase date is missing or a price looks wrong, StockDock asks you to fix the position or leave it out. The review covers the positions you still hold, without dividends
- **Available for a limited time.** StockDock asks stockdockapp.com whether to show the review. The request contains nothing about your portfolio

## 1.13.6 — 2026-11-30

*Tired of the menu bar moving while the ticker runs? Now it can stay still*

- **Fixed-width ticker.** A new option in the menu bar settings reserves room for the widest item, so the icons next to StockDock stay put while the ticker cycles. Off by default. Requested by [@koehntopp](https://github.com/koehntopp) ([#33](https://github.com/simonsruggi/StockDock/issues/33))
- **Search in your language.** The desktop window's ⌘K search showed its headings in the macOS language instead of the one chosen in Settings. The window's sheets and alerts now follow that choice too
- **Search opens the right ticker setting.** Searching for "Show name instead of symbol" opens its own row in the ticker modes
- **A request, twice at most.** After a week of use, StockDock may ask if you want to star it on GitHub. It asks at most twice, 60 days apart, and never again once you click Star. The count stays on your Mac

## 1.13.5 — 2026-11-21

*Find anything, fast*

- **Search everything.** One search box finds stocks, positions, portfolios, every setting and quick actions, and adds new symbols from the market. In the menu bar it sits under the tabs; in the window press ⌘K. Pick a setting and it opens right on that row
- **Cleaner menu bar Settings.** Every option is a tidy row with the same menus and switches as the desktop app, grouped in cards, with far less text
- **One row per position.** In the menu bar portfolios, several buys of the same stock show as a single position; the arrow next to it reveals each buy
- **All price alerts on or off at once.** A single switch disables every alert, or re-arms them all
- **Updates arrive sooner.** StockDock checks for new versions every hour instead of every six

## 1.13.4 — 2026-11-21

*The chart follows the market around the clock*

- **24H and 7D follow the 24/7 price.** With "Overnight & weekends" on, the portfolio chart and the symbol 24H chart keep moving with Hyperliquid's prices at night and over the weekend, instead of a flat line from the last Yahoo bar
- **Hover shows every position.** Pointing at the portfolio chart lists, for that moment, each position's price, value and gain or loss against what you paid
- **Past values at that day's exchange rate.** The estimated portfolio curve converts each day at the exchange rate of that day, not today's

## 1.13.3 — 2026-11-20

*Today's P&L, done right*

- **Lots bought today count from your buy price.** Today's P&L used to count the whole move since the previous close, even for shares bought mid-session; it now starts from the purchase price, following the exchange's trading session. Thanks to [@hamidi-dev](https://github.com/hamidi-dev) ([#32](https://github.com/simonsruggi/StockDock/pull/32))
- **Purchase date starts empty.** New lots no longer default to today, so a position held for years doesn't show its whole gain as today's P&L. The date stays "Not set" until you pick a day, and can be cleared
- **Sort the watchlist by Trend and 52-week.** Trend sorts by the change over the selected range, 52-week by where the price sits in its yearly range
- **Overview chart color fixed.** The portfolio curve is green or red by the period's gain, not by its ends, which rose on every buy

## 1.13.2 — 2026-11-19

*Trend over any range*

- **Pick the Trend column's range.** The watchlist has a range switch (24H to All) for the Trend column, with the period's % change next to each sparkline. It shares the symbol chart's remembered range, so picking 6M in either place shows 6M in both. Thanks to [@hamidi-dev](https://github.com/hamidi-dev) ([#30](https://github.com/simonsruggi/StockDock/pull/30))
- **Menus follow the app language.** Dropdowns, menus and the date picker showed their items in the macOS language instead of the one chosen in Settings

## 1.13.1 — 2026-11-19

*Weights by market value*

- **Choose what weights are based on.** Settings → "Weights based on": Cost basis (the default, unchanged) or Market value. It applies to the allocation donut, the Concentration tile and the weight in Positions, so long-held winners show their real share of the portfolio. Thanks to [@berndinberlin](https://github.com/berndinberlin) ([#31](https://github.com/simonsruggi/StockDock/issues/31))

## 1.13.0 — 2026-11-17

*More ways to read a chart*

- **New ranges: 3M, 6M, YTD and 5Y** on the symbol chart and the portfolio chart. YTD starts from last year's final close; 5Y uses weekly closes. Thanks to [@hamidi-dev](https://github.com/hamidi-dev) ([#29](https://github.com/simonsruggi/StockDock/pull/29))
- **Change over the range.** Next to today's move, the symbol chart shows how much the price changed over the selected range (e.g. "+38% · 5Y")
- **Drag to measure.** Click and drag across a chart to see the change between two dates, in % and in price
- **Your average price on the chart.** A holding's chart draws a dashed line at your average purchase price, so you see at a glance whether you are above or below it
- **Smoother charts.** Moving the mouse over a chart uses about 60% less CPU
- **No more endless spinner.** If Yahoo does not return a price history, the chart says so instead of loading forever
- **Lighter over long sessions.** Charts of symbols you no longer follow are released from memory after a few hours

## 1.12.2 — 2026-11-15

*Trend lines are back*

- **Watchlist Trend column fixed.** Yahoo changed the format of its batched price history, so the 1-month sparklines stayed empty; they load again and are no longer re-requested on every refresh. Thanks to [@hamidi-dev](https://github.com/hamidi-dev) ([#28](https://github.com/simonsruggi/StockDock/pull/28))

## 1.12.1 — 2026-11-11

*Alerts around the clock*

- **Alerts follow 24/7 prices.** With 24/7 prices on, alerts and portfolio notifications check the Hyperliquid price shown off-hours, not the last regular close — before, they never fired outside market hours

## 1.12.0 — 2026-11-05

*Allocation by what you invested*

- **Weights follow your cost basis.** The allocation donut, the Concentration tile and the weight in Positions are shares of what you invested, so they no longer drift with prices
- **Hover a slice for the details.** Hovering a donut sector or a legend row shows invested, value, P&L, shares, average price and how many lots and portfolios hold the stock

## 1.11.1 — 2026-11-04

*Same numbers everywhere*

- **Positions show the price you're valued at.** Last and Change in the window follow the extended-hours setting, as Value and P&L already did — before, they showed the regular close during pre/post-market
- **Menu bar percentages match.** The ticker, best/worst mover and portfolio notifications measure today's move on the price shown, not the regular session's
- **Same P&L % in the menu and the window.** The per-stock list in the menu uses the Positions table's calculation (preferred currency, purchase-date FX, after tax)

## 1.11.0 — 2026-11-03

*See the whole position*

- **Same stock in several portfolios, one row.** Positions held more than once (e.g. INTC in two brokers) show a single row with total shares, average price, value and P&L; click it to see each portfolio's position
- **The overview follows the chart range.** On 7D / 1M / 1Y the change tile and the movers card show what happened over that period — how much each stock gained or lost you — instead of always today

## 1.10.0 — 2026-10-30

*Ask your AI assistant*

- **MCP server**: Claude, Cursor and other MCP clients can read your portfolios, P&L and watchlist and get live quotes for any ticker (`StockDock --mcp`). Read-only: nothing is saved or changed

## 1.9.25 — 2026-10-22

*Lighter on memory*

Fixed a memory leak that could make StockDock use several GB of RAM after a few days running.

- **Memory leak fixed.** With *Overnight & weekends (Hyperliquid)* on, a symbol without a 24/7 market kept the live connection reconnecting in a loop, and memory grew over time. StockDock now stays light no matter how long it runs.
- **Steadier live prices.** When a live feed drops, StockDock now waits longer between retries instead of reconnecting every few seconds.

## 1.9.24 — 2026-10-19

*Your portfolio, even on weekends*

Tired of not being able to follow your portfolio on weekends, or between the after-hours close and the next pre-market? Now you can.

- **Overnight & weekend prices.** Turn on *Settings → Extended hours → Overnight & weekends (Hyperliquid)* and, when there's no Pre/Post session (overnight, weekends, holidays), StockDock shows the 24/7 price from Hyperliquid, marked with a purple **24/7** badge.
- **Your portfolio keeps moving.** Value, P&L, today's change and the menu bar follow the 24/7 price in those hours, just like they follow Pre/Post. Price alerts keep using the official price.
- **Where it works.** Major US stocks, plus gold, silver, oil, copper, the S&P 500, Nasdaq 100, Nikkei and EUR/GBP/JPY. Symbols without a 24/7 market simply keep their last price.
- Off by default. 24/7 prices are perpetual futures that track the stock, not official exchange quotes.

## 1.9.23 — 2026-10-15

*Steadier pre-market and charts*

- **Pre-market stays pre-market.** Prices no longer jump back to the previous close now and then before the open: the regular price only shows between the exchange's opening and closing time.
- **Correct "today" before the open.** In pre-market, today's change and the menu bar P&L count only the pre-market move, not the previous session as well.
- **Reliable chart periods.** The 24H / 7D / 1M / 1Y / All buttons are always there, show a spinner while loading and load faster.
- **Charts end at the live value.** Every period ends on your current portfolio value, so its change matches the headline figure.
- **24H with extended hours.** Before the open, the 24H chart shows the last session followed by today's pre-market.
- **Mixed exchanges.** Portfolios holding stocks from different exchanges (e.g. Milan and New York) now draw their 24H and 7D charts.

## 1.9.22 — 2026-10-12

*Your profit after tax*

- **P&L net of tax.** Set your capital-gains tax rate in Settings → Trading → "Tax on gains" and every profit figure — menu bar, portfolios, positions — is shown net. Losses stay as they are; 0 keeps the gross figures.
- **Translated settings.** The explanations under the menu-bar settings now follow the app language.

## 1.9.21 — 2026-10-03

*Exact cost in your currency*

- **Purchase exchange rate kept on import.** When an imported portfolio file includes the exchange rate a position was bought at, StockDock now keeps it and values the cost with it, so the profit in your currency includes the currency effect.

## 1.9.20 — 2026-10-01

*Import what you want*

- **Choose what to import.** Importing a file now lists its portfolios: tick the ones you want, then keep your current portfolios or replace them with the imported ones.
- **Delete all portfolios at once.** A new "Delete All Portfolios…" action, in the window's + menu and as a trash button in the menu bar, clears everything after a confirmation.
- **Import stays in the menu bar.** Importing from the menu bar no longer turns StockDock into a Dock app: the menu reopens after you pick the file, with the list ready.

## 1.9.19 — 2026-09-28

*A menu bar that adds up*

- **The menu bar P&L now matches the window.** With short or leveraged positions, the profit and loss in the menu bar used the plain average price times quantity, while the window used the real cost basis. Both now use the same valuation.
- **Short-only portfolios show their percentage.** A portfolio made only of short positions always showed 0% in the menu bar; it now shows its real change.

## 1.9.18 — 2026-09-22

*StockDock speaks Chinese*

- **Simplified Chinese is the seventh language.** Every string in the popover, the window and Settings is translated; pick 简体中文 from Settings → Language. (#26)

With thanks to [Chuhan1112](https://github.com/Chuhan1112), whose pull request added this.

## 1.9.17 — 2026-09-13

*A popover that holds its shape*

- **Long holding lists stay inside the popover.** With many positions across your portfolios, the per-symbol list used to grow past the popover, pushing the tabs off the top and the portfolio list and Import/Export off the bottom. It now scrolls within its own area, and everything else stays in reach. (#21)
- **Short lists take only the room they need.** With a handful of symbols the panel shrinks to its content instead of leaving an empty gap.

## 1.9.16 — 2026-09-10

*Price alerts, organised*

- **Alerts are grouped by symbol.** A ladder of levels on the same stock used to fill Settings with one row per level. Each symbol is now a single row with a count; click the arrow to open it.
- **Above and Below have their own groups.** Inside a symbol, levels are split by condition and sorted by price, so a ladder reads top to bottom. A group only gets an arrow when it holds more than one alert.
- **Re-arm a whole group at once.** The switch on an Above or Below group re-arms every alert in it, or turns them all off.
- **Edit and duplicate from the right-click menu.** Right-click an alert to change its condition or price, or to use it as the starting point for a new one. An edited alert is armed again.

## 1.9.15 — 2026-09-05

*Prices in the currency they say they're in*

- **The Portfolio window converts the price columns.** Last and Change printed the stock's native figure under your portfolio currency's symbol, while Value and P&L on the very same row were genuinely converted — a $190 holding read "€190" next to a real euro value. Both columns now carry the conversion, as the compact list already did.
- **Your average price is shown next to a comparable one.** The `3×190` under a converted Last was still in the stock's own currency, so the two prices on a row could not be compared. It converts now, in the positions list and in the cross-portfolio "avg / now" view.
- **A price and its currency symbol can no longer disagree.** Switching currency in Settings clears the exchange rates before fetching the new ones, and in that gap every price was printed unconverted under the new symbol. The rate and the currency are now decided together: prices stay in the stock's own currency, symbol included, until the rate lands, then switch over on their own. A dropped rate request is retried once instead of stranding every converted figure until the next poll.
- **The average price field names its currency.** It has always been stored in the stock's own currency whatever the display settings say, but the field just said "Avg price" — so the figure was converted by hand before being typed in, and then counted twice. All three holding forms now read "Avg price (USD)".
- **The compact watchlist opens in your own order.** It always sorted by the day's change and offered no way back, so the order arranged in the main window was unreachable from the menu bar. Rows can now be dragged to rearrange, Move Up / Move Down join the right-click menu, and clicking a column header a third time returns to your own order. Dragging is withheld while a column sort or a search filter is active, so a drag can never move the wrong row.

With thanks to [Indianhedgehog](https://github.com/Indianhedgehog) and [nez329](https://github.com/nez329), whose issues drove this release.

## 1.9.14 — 2026-08-23

*See the day's move on every position*

- **A Change column in the Portfolio window.** The holdings list showed Last, Value, P&L and Weight, but not the figure that moves minute to minute — how much each position has changed today. There's now a Change column between Last and Value, showing the day's move in your currency with the percent below it, in the usual green/red. The figures drop trailing zeros, so a move reads as +12 rather than +12.00.

With thanks to [Greg](https://github.com/barereef), whose pull request added this.

## 1.9.13 — 2026-08-06

*The 24H chart stops going blank*

- **24H draws a chart outside market hours.** Every evening, all weekend and on holidays, the 24H range showed "Value history builds up day by day" instead of a curve — even on a portfolio with years of history, and even while the other ranges drew perfectly. Yahoo's intraday endpoint returns nothing until today's session actually prints, so the app now fetches two days and charts the most recent session that traded, the way Stocks shows the previous session when the market is shut. Sessions are split on the gap between bars rather than the calendar day, so a US session isn't cut in half for anyone east of London.
- **Chart gridlines you can actually see.** They reused the border hairline at 7% alpha — and the horizontal axis then halved it again — which left the plot area looking empty. Gridlines now have their own colour, set separately for the light and dark themes, on both axes of both charts. The portfolio value chart had no vertical gridlines at all.

With thanks to [Pete Kasson](https://github.com/pete-kasson), whose issue drove this release.

## 1.9.12 — 2026-08-05

*Name your symbols, and a portfolio that doesn't count*

- **Give a symbol the name you actually call it.** `CAD/USD` and `^GSPC` tell you nothing at a glance and eat menu bar space. Right-click any symbol in your watchlist → **Rename…** and call it *CAD* or *S&P*. The name shows in the menu bar ticker and in your lists; the real ticker is still there, on the second line. Clearing the field puts the ticker back.
- **A portfolio can sit outside your total.** Right-click a portfolio → **Count in Total** and uncheck it. Paper-trade an idea, or follow a position you haven't taken, without it moving what you're actually worth. It stays a real portfolio — its own chart, history, notifications and export are untouched — it just doesn't reach the menu bar, "All Portfolios" or the total at the bottom of the window. Excluded portfolios are greyed in the list so you can see it at a glance.
- **Your positions show how many shares you hold.** The share count was only in the compact list and the holding detail; it's now on the positions row in the Portfolio window, next to the company name.
- **Charts open where you left them.** The range picker used to snap back to 1M (or All, for the portfolio chart) every single time. It now remembers the last range you picked, separately for each kind of chart.

With thanks to [macOS-Mavericks](https://github.com/macOS-Mavericks) and [Pete Kasson](https://github.com/pete-kasson), whose issues drove this release.

## 1.9.11 — 2026-08-03

*Today's P&L in the menu bar*

- **A new "Daily P&L" display option.** The menu bar could show your total P&L, its percentage or the portfolio value — but not the one figure you check most during the session: how much you are up or down *today*. Pick it under Settings → Display.
- **It counts what your positions really are.** The daily figure converts every holding into your preferred currency, follows short positions in the right direction, applies leverage, and uses the extended-hours price when you have extended hours turned on — exactly like the Portfolio window's TODAY row.

With thanks to [Jérôme Siau](https://github.com/JeromeSiau), who contributed this feature.

## 1.9.10 — 2026-07-30

*The value chart starts when you actually bought*

- **"All" no longer invents decades of history.** The estimated portfolio curve was reconstructed from each stock's full price history, so a position opened this year could be charted all the way back to the 1990s or 2000s — whenever that symbol first traded. It now starts at your oldest purchase.
- **Each position joins the curve on its own purchase date.** The chart steps up as you actually built the portfolio, instead of pretending you always held today's shares. Holdings saved without a purchase date are unchanged.
- **A finer curve on "All".** With a realistic window, the range now draws the daily series when your oldest purchase fits inside it, rather than a handful of monthly steps.
- **Clearer dates on the axis.** Labels follow the period actually drawn, and the year is spelled out in full — "Jan 05" could be read as the 5th of January rather than January 2005.

Your figures are unaffected: total P&L, invested amount and the all-time percentage have always come from your real cost and current value, never from the estimated curve. Only the shape of the chart was wrong.

## 1.9.9 — 2026-07-28

*Much lighter on your Mac*

- **Idle CPU use is down to near zero.** With the Portfolio window open, StockDock used to sit around 60-70% CPU for as long as the market was open — enough to warm up the machine and slow everything else down. In the background it now measures about 0.1%.
- **Live prices no longer animate non-stop.** Price-driven animations were slower to settle than the once-a-second price feed, so the app was redrawing continuously and never went idle. They are now short and snappy, and finish between updates.
- **The Portfolio window does far less work per update.** Positions are valued once per refresh instead of a dozen times, and the value chart no longer re-animates every mark on every tick.
- **Updates slow down when you're in another app.** Prices refresh once a second while you're looking at StockDock, and less often when you're not — bringing the app back to the front shows the latest figures immediately.

No feature or visual changes: everything looks and behaves exactly as before, it just costs a fraction of the CPU.

## 1.9.8 — 2026-07-28

*Current price next to your average buy price*

- **Cost and market price side by side.** Each line of the per-stock average buy price block now shows the live price too — *avg* is what you paid, *now* is what it trades at — so you can read your entry and the market in one glance, without opening the position.
- **Same currency, same precision.** The current price uses the stock's own price currency and follows your extended-hours setting, exactly like the rest of the app.

## 1.9.7 — 2026-07-23

*Average buy price across all your portfolios*

- **Global cost at a glance.** The portfolios list now shows, right under the overall *Total value*, one line per stock with its average buy price — weighted across *every* portfolio you own it in — and the current price return next to it, in green or red.
- **See your true entry.** If you hold the same ticker in more than one portfolio, you no longer have to average it by hand: the number you see is the real blended cost.

## 1.9.6 — 2026-07-23

*Edit a holding from its detail page*

- **Edit button where you expect it.** Open any position from a portfolio and there's now a pencil in the header — tap it to edit shares, price, date, or leverage. Previously editing was only reachable by right-clicking the row, so it was easy to miss.

## 1.9.5 — 2026-07-20

*Portfolio performance — fixed*

- **"Today" now counts pre/post-market.** The portfolio value already used the extended-hours price, but the daily change only looked at the regular session — so on a gap day the value could be up while "today" showed down. They now share the same baseline and always agree.
- **Accurate performance pills.** The header pill now shows the real figure for each range: *today* on 24H (matching the TODAY stat), and your true *all-time* P&L on All (no more inflated numbers from the reconstructed curve).
- **Cleaner 24H chart.** The intraday curve is pinned to your live portfolio value, so it no longer ends below the headline total.

## 1.9.4 — 2026-07-17

*Gain/loss colors, everywhere*

- Your custom colors now apply across the whole app — the gain and loss colors you pick (Settings › Menu Bar › Colors) are no longer limited to the menu bar. They now color the watchlist, portfolios, movers and every P&L figure in the app.
- Always editable — the color pickers stay available even when "use system color in the menu bar" is on, so you can keep the menu bar text neutral while still theming the rest of the app.
- Leave a color unset to fall back to the classic emerald / terracotta.

## 1.9.3 — 2026-07-17

*Portfolio chart*

- Change now follows the selected period — the percentage next to your portfolio value updates with the range you pick (24H, 7D, 1M, 1Y, All) instead of always showing the day's move.
- No more text over the curve — the value and change now sit above the chart, so the line never hides behind them, on any period.
- Smoother transitions — switching periods crossfades and the curve settles in gently as data loads.
*Settings, tidied up*

- Collapsible categories — the menu bar Settings are grouped (General, Currency, Positions & Market, Watchlist, Menu Bar, Notifications, About) and each section expands only when you need it.
- Support options — you can now star the repo on GitHub as well as sponsor. StockDock stays free and open source.

## 1.9.2 — 2026-07-16

*Your app, your way*

- Dark mode is back — Settings › Appearance now has a Theme control: follow the system, or force Light or Dark. No more being stuck on the bright theme.
- Hide the News tab — a new "Show News tab" switch removes the Home/News feed entirely. For the record, the feed never ran in the background: it only fetched while its tab was open, throttled, no battery or data drain when hidden.
*Fixed*

- Tab bar label — the Settings tab no longer shows a stray "Portfolios" label next to it.

## 1.9.1 — 2026-07-16

*Improved: a clearer watchlist*

- Every price now shows its own % move right below it — the regular price carries today's change, the after-hours price carries the pre/post-market change. No more guessing which percentage belongs to which number.
- The live session leads — during pre/post-market the after-hours price and its % move come forward, while the previous close steps back to context. In regular hours it's the other way around, so what's moving now always reads first.
- Sort by what you see — clicking a column header sorts by that column's % move (not the raw after-hours price). Biggest movers on top.
*Fixed*

- “Show extended hours” now works in the watchlist — turning it off hides the after-hours column and shows only regular market values.

## 1.9.0 — 2026-07-16

*New: the full desktop window*

- Try the new desktop app — StockDock now has a complete window, not just the menu-bar popover. Open the popover and click the “Open” button to try the new view: News, Watchlist, Portfolios and Settings in a spacious, redesigned interface. Everything stays in sync with the menu bar.
*Added*

- Watchlist — Price & After-hours side by side — separate columns for the regular price and the pre/post-market price (with its own % move). Every column is sortable.
- Search your news — filter stories by headline, ticker or publisher.
- Add to portfolio from a stock’s detail — open any symbol and add it as a position in one click.
- More price precision — forex pairs and sub-dollar prices now show extra decimals (e.g. 0.7119 instead of 0.71).
- Decimal controls — choose how many decimals to show for percentages and for values, and a menu-bar option to hide the percentage entirely.

## 1.8.2 — 2026-07-15

*Fixed*

- Prices no longer freeze — fixed a bug where live prices could stop updating after your Mac woke from sleep or after the app had been running for a long time. StockDock now detects a stalled connection and reconnects automatically.
- Correct price outside market hours — with extended hours turned off, prices now stay on the last regular close during pre-market and after-hours instead of briefly showing the extended-hours price.

## 1.8.1 — 2026-07-13

*Improved*

- Ticker on every news story — each story in the Home feed now shows a clear ticker badge for the stock it's about (the one you follow), plus any other related tickers, so you can tell at a glance which of your holdings the news concerns.
- Faster update checks — StockDock now checks for new versions a few times a day, so you get improvements sooner.

## 1.8.0 — 2026-07-13

*New*

- Home tab — finance news — a new Home tab shows the latest finance news for the stocks you follow (and general market news when your watchlist is empty). Each story shows the source, when it was published and related tickers; tap to open it in your browser. No account, no API keys — same privacy-first approach as the rest of the app.
- Support the project — StockDock is free and open source, and always will be. If it's useful to you, there's now a "Become a Sponsor" button in Settings to help fund development. Every feature stays free for everyone.
*Fixed*

- More reliable price updates — a single delisted or suspended ticker in your watchlist could stop live prices from loading for every other symbol. Prices now load reliably even when one ticker returns incomplete data.

## 1.7.2 — 2026-06-25

*New*

- Long / Short picker — when Advanced positions is on, add/edit holding now has a clear Long / Short selector instead of typing a negative quantity. Works in the quick "Add to Portfolio" sheet from the watchlist right-click too.
- Clear all — one-tap buttons to delete all price alerts, and all portfolio notifications, from Settings → Notifications.
*Fixed*

- Too many portfolio notifications — the "Daily move ≥ %/amount" notification fired at every step (+1%, +2%, +3%…) on a trending day. It now fires at most once per direction per day: once when today's move first crosses +threshold and once when it crosses −threshold.

## 1.7.1 — 2026-06-25

*New*

- Short positions & leverage — enable them in Settings → Advanced, then enter a negative quantity for a short and an optional leverage multiplier per holding. P&L, exposure and daily change are computed correctly in every case, so a portfolio can be tracked as a relative long/short basket. Long-only stays the default and untouched.

## 1.7.0 — 2026-06-25

*New*

- Show name instead of symbol — optional toggle so the menu bar ticker shows the readable name (e.g. "S&P 500") instead of the raw symbol ("^GSPC"). Settings → Menu Bar Display, in the Ticker modes.
- Ticker order — choose how watchlist entries cycle in the menu bar: as added, grouped by type (stocks, ETFs, indices, futures…), or alphabetical.
*Fixed*

- No currency symbol on indices — index values (e.g. S&P 500, DAX) no longer show a currency prefix, since an index has no associated currency.

## 1.6.2 — 2026-06-23

*Fixed*

- Pre-market alerts — price alerts no longer fire against the previous day's close while pre-market or after-hours data hasn't arrived yet. An alert now waits for the real extended-hours price, so you won't get a spurious "now $1,100" notification at the previous close.

## 1.6.1 — 2026-06-15

*New*

- Languages — StockDock is now localized in English, German, French, Spanish, Italian and Portuguese. Pick one in Settings → Language (English stays the default).
- Custom menu bar colors — set your own gain/loss colors in Settings → Menu Bar Colors, or switch on "Use system text color" to stay readable on any background (up/down is still shown by + / − and ▲ ▼).
- Ticker + Portfolio cycle — a new menu bar mode that rotates through your watchlist and a portfolio summary in the same cycle.
- 2-decimal percentages — optional toggle to show percentages with two decimals instead of one (off by default to keep the bar compact).
*Fixed*

- Portfolio cost line — the quantity × average price line no longer wraps and hides its decimals for large positions.

## 1.6.0 — 2026-06-12

*Improved*

- Thousands separator — numbers above 1,000 are now grouped for readability across the menu bar, watchlist, portfolio, alerts and notifications (e.g. €23.922,36 instead of €23922,36). Grouping and decimal separators follow your system locale.

## 1.5.2 — 2026-06-11

*Fixed*

- No more notification spam — portfolio notifications (daily move and value milestones) now fire only on genuinely new highs or lows. When your portfolio hovers around a threshold or bounces back and forth, you'll no longer get a flood of repeat alerts. You still get one ping for each new step up or down.
*Improved*

- Version shown in the header — the popover header now always shows the app version next to the StockDock title.

## 1.5.1 — 2026-06-11

*Improved*

- Portfolio notifications now show what moved — daily move alerts and the daily summary list your holdings with their change % and value (biggest movers first), instead of just a single top mover. At a glance you can see which stocks drove the change. Works in the macOS notification and in your Discord/Slack mirror.

## 1.5.0 — 2026-06-08

*New*

- Portfolio notifications — get notified when a whole portfolio moves, not just single stocks. Right-click a portfolio → “Notifications…” and pick a mode: daily move over a % or amount, a value milestone, or a once-a-day summary with today's P&L and top mover.
- Discord & Slack — mirror every notification to a Discord or Slack channel so you get them on your phone too. Set your webhook in Settings → Notifications and hit “Send test”. Messages arrive as StockDock with the app icon, colored green/red by direction.
- Unified Notifications settings — webhook channels, price alerts and portfolio notifications are now all in one place, with toggles and delete for each.
*Improved*

- Currency symbol now appears before the amount everywhere (e.g. €42,300.00, +€820.00).

## 1.4.0 — 2026-06-04

*New*

- Price alerts — get a notification when a stock rises above or drops below a price, moves more than a set % in a day, or comes near its 52-week high or low. Right-click a stock in the watchlist to set one. Alerts fire once, then disable themselves so you're never spammed.
- 52-week range bar — each watchlist row now shows where the price sits between its yearly low and high at a glance.
- Manage alerts in Settings — re-arm, review or delete your alerts from the new Price Alerts section.
- Customizable watchlist — new Watchlist Display settings let you show or hide the company name, day range, 52-week bar and absolute change in each row.
