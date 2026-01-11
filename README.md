# ChronoLex-version-manager
A tool to manage the growth rate of the Android versionCode when it is tied to Unix time

## BACKSTORY

With ChronoLex, like much of the software that I write, I have versioning
done automatically at the source code control level, and in the case of
ChronoLex with git hooks. I chose to version ChronoLex with `YYYYMMDD-hhmm`
style versioning (human visible) while mapping the Android versionCode
directly to the underlying Unix time integer. In so doing, I unwittingly
created a "year 2038 problem" for myself with the first Google Play Store
release of ChronoLex.

After discovering that problem, I solved it with this program (well, I now
have everything in place and ready to solve it). In brief, I will draw a
line in the sand (`ANCHOR_EPOCH_SECS`) at some point in the future and then,
from that point forward, the Android versionCode will increment only once
every 60 seconds instead of one-to-one with Unix time. The configuration
comments below outline example dates for making that switch and how much
"future time" each will buy. In short, with a little thinking it through,
this turned out to be a fairly small problem.

All of ChronoLex's build and validation code has been swung over to use this
program and so this program is the only place that anything needs to change. I
did not bother to write any "backwards compatability" into this because it's
like not needed (validations for versions prior to ANCHOR_EPOCH_SECS), but that will be
easy enough to add later if needed.

I decided to put this onto GitHub in hopes of maybe helping any other Google
Play software authors that may have put themselves into a similar jam and
need a way out.

### CONFIGURATION
```
# Today: 1/1 matches legacy raw Unix seconds (versionCode grows every second).
# Future:
#  - Set SECS_PER_INCREMENT to 60 for every 1-minute versionCode growth.
#  - Set ANCHOR_EPOCH_SECS to a recent but passed Unix epoch value.
#    Examples:
#    - 1775000000 == Tue 03/31/2026@19:33:20 (+618 years, runs out in 2644)
#    - 1800000000 == Fri 01/15/2027@03:00:00 (+571 years, runs out in 2597)
#    - 1900000000 == Sun 03/17/2030@13:46:40 (+380 years, runs out in 2410)
#    - 2000000000 == Tue 05/17/2033@23:33:20 (+190 years, runs out in 2223)
#    - 2050000000 == Sun 12/17/2034@15:26:40 (+100 years, runs out in 2130)
my $SECS_PER_INCREMENT = 1; # To be 60 in the future
my $ANCHOR_EPOCH_SECS = 1;
```
### SOME RELATED READING
Android Developers "Version your app" documentation
 - https://developer.android.com/studio/publish/versioning
 - "The greatest value Google Play allows for versionCode is 2100000000."
