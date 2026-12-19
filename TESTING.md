# On-device test checklist

Run `flutter test` first, then `flutter run` on an Android phone or emulator and go through this
list. Tick each box; note anything odd (screen, steps, what you expected). Test both light and dark
mode, and once with the system font size set to "Large".

Demo mode accepts any 16-digit card number, any MM/YY expiry (even a past one) and any 3-4 digit CVV, plus a
name. These endings fail on purpose: `0002` declined, `9995` insufficient funds, `0119` bank timeout.
`4242 4242 4242 4242` is the usual test card.

## 1. Start-up and sign-in
- [ ] Splash plays: a small player faces you from far away, runs in and grows, leaps and kicks, the ball fills the screen, camera pulls back to the stadium, no stutter (about 4.7 s)
- [ ] Tapping the splash skips it
- [ ] Sign up with an empty form shows field errors; bad email, short password, mismatched confirm all rejected
- [ ] Sign up works, lands on Matches; keyboard "next" moves through fields; "done" submits
- [ ] Sign up again with the same email is refused
- [ ] Sign out, then sign in with wrong password shows an error; correct password works
- [ ] Close and reopen the app: still signed in

## 2. Matches
- [ ] Skeleton shows briefly, then featured carousel and list
- [ ] Search by team, city or stadium filters the list; clearing restores it
- [ ] Filter sheet: date, price and team filters work and the count badge updates; "Clear" resets
- [ ] No-results state appears with a clear button
- [ ] Open a match: details, tiers and countdown show; back works

## 3. Seats
- [ ] Stadium map shows 6 stands with availability counts
- [ ] Open a stand: seat grid pans and pinches; tap selects (pop animation), tap again deselects
- [ ] Booked seats cannot be selected
- [ ] 7th seat is refused with a message (limit 6)
- [ ] Bottom bar total and count update; amount never wraps or overflows
- [ ] Continue goes to checkout

## 4. Checkout and payment
- [ ] Card preview updates live; number groups in fours; expiry auto-inserts "/"
- [ ] Invalid card, expired date, bad CVV are rejected
- [ ] 4242 card: processing state, then animated success page
- [ ] 0002, 9995 and 0119 cards each show a clear error; seats are NOT lost (go back and they are still free)
- [ ] After a successful booking the same seats show as booked

## 5. Tickets
- [ ] My Tickets lists the booking under Upcoming
- [ ] Open ticket: flip animation front/back, one QR per seat, swipe between seats
- [ ] QR scans with a phone camera and shows text starting `KO1:`
- [ ] On a narrow phone and with large text the ticket does not overflow
- [ ] Cancel a booking more than 24 h before kick-off: refund shown, moves to Past, seats free again
- [ ] Booking on the Tonight match shows cancellation closed

## 6. Reminders and Settings
- [ ] Book the Tonight match; the reminder banner appears on Matches and Tickets; dismiss hides it
- [ ] Settings: change reminder lead time; switch theme Light, Dark, Auto; choice survives a restart
- [ ] Edit profile saves name and phone; shown on Profile tab
- [ ] Sign out clears tickets from the screen; signing in as someone else shows only their tickets

## 7. General
- [ ] Rotate the phone on each screen: nothing overflows (yellow-black stripes)
- [ ] Android back button behaves on every screen, including from success page
- [ ] Turning on "remove animations" in system settings does not break the splash
- [ ] Airplane mode: everything still works (all data is local)

## 8. Look and feel
- [ ] Dark theme is the default on a fresh install; Settings switches to Light and Auto and back
- [ ] Text is readable everywhere (lime on dark, green on white), nothing too bright
- [ ] Hover a card with the mouse (Chrome/desktop): it rises, grows slightly and glows. On a phone, resting a finger on a card does the same
- [ ] Match cards, featured cards, ticket cards, summary cards and buttons all react

## 9. Fan points, teams, players
- [ ] Matches tab shows the Fan Points card (Rookie, 0 points) and Top Teams / Players / Leaders tiles
- [ ] After booking 2 seats the card shows 80 points and "Upcoming 1"; cancelling returns it to 0
- [ ] Top Teams: grid of 8 teams with form dots, tapping a team opens its sheet; "See matches" returns to the dashboard filtered by that team; "Star player" opens his profile
- [ ] Players: list sorted by rating; a profile shows shirt number, Games/Goals/Assists/Rating, Impact bars and the attribute radar
- [ ] Match details: "Predicted line-ups" switches between both teams, formation label changes, tapping a player opens his profile; names do not overlap on a small phone
- [ ] Leaders: your row is highlighted with "(you)"; points match the Fan Points card

## 10. View and change seat
- [ ] Open a ticket, tap "View my seats": the stadium shows your stand(s) lit, a card per seat, and the stand grid with your seat ringed
- [ ] Tapping a seat card or a lit stand switches the grid to that seat's stand
- [ ] Text says "You can change a seat until ... (3 hours before kick-off)" with the time left
- [ ] "Change this seat": other categories show "Other category" and cannot be opened; same-category stands open
- [ ] In the grid your own seats are ringed ("Yours"), taken seats are grey; tapping a free seat selects it and tapping another moves the choice
- [ ] "Confirm change" is disabled until a seat is chosen; the dialog names old and new seat; after confirming you return to "Your seats" and the new seat shows
- [ ] The ticket QR changes after the swap (scan it: the text still starts `KO1:`), the old seat is free again on the booking seat map
- [ ] Booking on the Tonight match (kick-off under 3 hours away): every seat says "Locked" and the page explains why
- [ ] With large text and a narrow phone nothing overflows on either new page

## 11. Firebase (needs FIREBASE_SETUP.md done first)
- [ ] Settings > Database says "Firebase (online)"
- [ ] Sign up in window 1, sign out, sign in again: works. The user shows in Firebase console > Authentication
- [ ] Book seats: documents appear in Firestore under `bookings` and `matches/<id>/seats`, and `fans/<uid>` shows 40 points per seat
- [ ] Two windows (second one Incognito, different account) on the same match: booking in window 1 greys the seats in window 2 **without refresh**
- [ ] In window 2, pick a seat, then book the same seat in window 1: window 2 shows "Another fan just booked..." and the seat is removed from the selection
- [ ] Both windows try to pay for the same seat at nearly the same time: one gets a ticket, the other "seat just taken"
- [ ] Cancel in window 1: seat is free in window 2 again; leaderboard points drop
- [ ] Change seat (View my seats): old seat frees, new seat greys in window 2
- [ ] Fan Leaders: shows real fans, "Live ranking" note, your row highlighted; points change live when another fan books
- [ ] Sign in with the same account in a second browser: tickets and profile are there
- [ ] Turn the network off (Chrome DevTools > Network > Offline) and try to pay: a clear error, no ticket, and the seat is not left held
