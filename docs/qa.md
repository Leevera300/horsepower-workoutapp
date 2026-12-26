# QA by section

What to check in every section of the app. The automatic checks start the whole app on an empty phone and use it by its buttons and fields only: `test/qa/qa_test.dart`. CI runs them on every pull request.

```sh
flutter test test/qa                        # every section
flutter test test/qa --name "Workout log"   # one section, by its heading
```

When a screen changes, change this list, `docs/qa.ko.md` and the check together.

## Automatic

### Sign up

| # | Check |
|---|---|
| SU-1 | A new phone starts at Welcome, without tabs |
| SU-2 | An empty form says what is missing and saves nothing |
| SU-3 | Impossible age, height and weight are refused; the limits themselves work |
| SU-4 | A full form opens Home, and Character shows the name |
| SU-5 | The whole sign up works in Korean |
| SU-6 | Pounds and inches can be chosen before the form |

### Coming back

| # | Check |
|---|---|
| CB-1 | The app reopens at Home with profile, workouts and medals kept |

### Workout log

| # | Check |
|---|---|
| WL-1 | Three exercises are saved as typed, with the right volume |
| WL-2 | An empty or wrong form shows errors and is not saved |
| WL-3 | A set that is not ticked is asked about, then left out |
| WL-4 | An unfinished workout survives closing the app, and can be cleared |
| WL-5 | An own exercise can be made, logged and found again |
| WL-6 | A past date can be picked, a future one cannot |
| WL-7 | A tapped box is empty, and leaving it brings the number back |
| WL-8 | Each exercise names its target muscles in the list, the log and the saved workout |

### Running

| # | Check |
|---|---|
| RU-1 | 5 km in 30 minutes is 6:00 per km and sets records |
| RU-2 | A run without a time, or impossibly fast, is refused |

### Workout summary

| # | Check |
|---|---|
| SM-1 | A first workout of three exercises earns 20 + 10 + 20 medals |
| SM-2 | A second workout that day does not pay again |

### Workout history

| # | Check |
|---|---|
| HI-1 | Editing recalculates the workout and its record |
| HI-2 | Deleting asks, then takes back medals and records |
| HI-3 | Repeating fills in the form without ticking it |

### Home

| # | Check |
|---|---|
| HO-1 | A new user sees zeros and where to start |
| HO-2 | A saved workout shows at once |
| HO-3 | The suggestion opens a filled-in form |

### Stats and records

| # | Check |
|---|---|
| ST-1 | A workout moves the stats, and records list it |
| ST-2 | Progress of one exercise compares two days |
| ST-3 | A logged body weight replaces the number in the box, shows the change and updates the profile |
| ST-4 | A body weight can be logged for a past day, deleted and brought back |

### Muscle map

| # | Check |
|---|---|
| MM-1 | What was trained moves from missed to trained |

### Rankings

| # | Check |
|---|---|
| RA-1 | My record gets a rank, filters start at my groups, and Total names the missing lifts |
| RA-2 | A filter changes the rank, never the division |
| RA-3 | Tapping a person or my own card shows their character and their rank in every category |
| RA-4 | All three lifts give a total, by estimated one-rep max |

### Character and shop

| # | Check |
|---|---|
| CH-1 | An item is bought with earned medals and stays worn |
| CH-2 | Without enough medals the shop says how many are missing |
| CH-3 | Medal history adds up to the balance |
| CH-4 | With too few medals, Buy leads to the medal packs and back to the item; free medals are spent first |
| CH-5 | Tapping the medal count on Home or Character opens the medal page |
| CH-6 | Every medal pack adds the bought and free medals it says, and changes no stats |
| CH-7 | Deleting a workout never takes bought medals, and a pack bought afterwards still arrives in full |
| CH-8 | Without any gear both bodies wear black swimwear, and every slot says None |

### Coach

| # | Check |
|---|---|
| CO-1 | One full workout unlocks a plan that fills the log; after a change to pounds it asks for plate weights |
| CO-2 | A free user waits 7 days for a new plan |

### Pro

| # | Check |
|---|---|
| PR-1 | Buying Pro (a test purchase) removes the ads and survives a restart |
| PR-2 | After cancelling, Pro lasts to the paid day |

### Ads and bonuses

| # | Check |
|---|---|
| AD-1 | The banner is not on Log, and closing it hides it for the day |
| AD-2 | Three bonuses of 5 medals a day, again the next day |
| AD-3 | An ad closed early pays nothing |
| AD-4 | An ad doubles a workout once, and its message never covers Done |

### Settings

| # | Check |
|---|---|
| SE-1 | Language changes at once and is remembered |
| SE-2 | Pounds change what is shown, not what is saved |
| SE-3 | An edited profile shows in Character and Rankings |
| SE-4 | Reset asks first, then empties the phone |
| SE-5 | Reset keeps the bought medals that are left |
| SE-6 | Weight, distance and height units are chosen apart |

## Cannot run yet: sign in

There are no accounts yet. Sign up today makes a profile on this phone only. D28 to D30 build accounts; automate these checks with them.

| # | Check |
|---|---|
| SI-1 | Sign in with Apple and with Google |
| SI-2 | Cancelling the sign-in sheet leaves the app usable |
| SI-3 | Sign out and back in keeps all data |
| SI-4 | Workouts made before the first sign-in join the account |
| SI-5 | Signing in on a second phone shows the same data |
| SI-6 | Deleting the account leaves nothing on the server |
| SI-7 | Without internet, sign-in says so and the app keeps working |

## By hand, on a real phone

| # | Check |
|---|---|
| PH-1 | Install, close and reopen on an iPhone and an Android phone |
| PH-2 | The keyboard never hides the field being typed in |
| PH-3 | Google's test ads: rewarded video and banner |
| PH-4 | Export my workouts opens the share sheet, and the file opens in Excel |
| PH-5 | Android's back button and the iPhone's back swipe |
| PH-6 | The purple horse icon shows on the home screen |
| PH-7 | Updating from an older version keeps the workouts, medals and profile |
