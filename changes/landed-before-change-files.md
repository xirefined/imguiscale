- The first release published on GitHub: a preview, for testing, and reports are what it is for. What it does is in the
  README ("What you get"); the changes before it are in the sections below (1.5.0 was not published).
- A little less work each frame: the screen's size is still checked every frame, but its name is made only when it
  changes.
- The update check costs a frame almost nothing once it is done: whether the release it found is newer than yours
  is worked out once, when it is read or found, not every frame, and whether you are in game is asked only while
  there is something to say (about 2 microseconds less a frame, in each of the suite's addons).
- Until you set a size, it starts at your system's own display scale for the monitor (on Windows, 125% is 1.25), not
  2.5, which was far too big on a 1080p screen. It isn't saved, so it follows the system until you set one; sizes
  you've set are kept as they are. Under Wine (macOS, Linux) that's Wine's own dpi setting, used only when it has been
  set (its default 96 starts at 2.5, as before). `report` shows the system's scale too.
- `/imguiscale system` makes this screen size follow your system's display scale: read again at each start, each
  change of screen and about once a second, so another monitor or a new setting is followed. A screen size not seen
  before, nearest to one that follows the system, follows it too. Setting a size stops it on that screen.
- While no size is set, the system's scale is followed the same way.
