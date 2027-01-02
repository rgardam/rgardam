---
title: Claude brought my 12-year-old MacBook Pro back to life
summary: It had a worn-out battery and a Wi-Fi card that nobody supports any more. I replaced the battery, and Claude updated the driver.
date: 2026-04-14
updated: 2027-01-02
topic: linux
---

I bought a 15-inch MacBook Pro in 2013, back when they had Intel chips inside. Twelve years
on, by any sensible measure, it was finished. The battery was crap. The last macOS that Apple
supports on it is Big Sur, from 2020.

Neither of those has to be the end. You can buy a new battery, and you can run Linux.
What finishes off a laptop like this is usually something smaller, and mine had that
too. On Ubuntu with kernel 6.17, the Wi-Fi driver wouldn’t build:

```text
src/shared/linux_osl.c:23:10: fatal error: typedefs.h: No such file or directory
```

This Mac has no Ethernet port. Without Wi-Fi, it’s a very nice paperweight.

## Nobody’s job

The card is a Broadcom BCM4360. The open-source driver, `b43`, finds it and gives up:

```text
b43-phy0 ERROR: FOUND UNSUPPORTED PHY (Analog 12, Type 11 (AC), Revision 1)
```

That leaves Broadcom’s own driver, `wl`. Part of it is source code, and the rest is a file
that Broadcom ships already compiled. The copyright on that source says 2015. Linux changes
its internals all the time and expects every driver to keep up. This one is kept going by
whoever still cares enough to patch it, so each new kernel is a chance for it to stop working.

None of it is hard to fix, if you already know how the kernel’s timers and Wi-Fi layer have
changed, and you’re happy to read somebody else’s C from 2015. Hardly anyone learns that for the
sake of one old laptop, and that’s how good machines end up in a drawer.

So I gave it to Claude.

## What Claude changed

The first error is a lie. `typedefs.h` isn’t missing: it comes with the driver and it was on my
disk the whole time. The driver’s Makefile lists its include folders in `EXTRA_CFLAGS`, and the
kernel’s build system had stopped reading that name. It doesn’t warn you. The folders just
vanish, and the compiler trips over the first header it needs:

```diff
-EXTRA_CFLAGS       += -I$(src)/src/include -I$(src)/src/common/include
+ccflags-y       += -I$(src)/src/include -I$(src)/src/common/include
```

With that out of the way, the real errors showed up. Two were renames in the kernel’s
timers, `from_timer()` to `timer_container_of()` and `del_timer()` to `timer_delete()`.

The last one is easy to get wrong. The kernel’s Wi-Fi layer now passes three of
the driver’s functions an extra argument, `radio_idx`, in the middle of the list:

```diff
+#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 17, 0)
+static s32 wl_cfg80211_set_wiphy_params(struct wiphy *wiphy, int radio_idx, u32 changed)
+#else
 static s32 wl_cfg80211_set_wiphy_params(struct wiphy *wiphy, u32 changed)
+#endif
```

You can silence that error with a cast, and the driver will build. It’ll also read the
radio’s number as the list of settings to change. Claude gave the functions the arguments that
the kernel really sends, and kept the old form for older kernels.

Four files changed in the end. The first was saved at 9:13 in the morning and the last at 9:19.

## If you have one of these in a drawer

Check what’s inside before you spend anything on it:

```sh
lspci -nn | grep -i broadcom
```

If it says `14e4:43a0`, you have the same card. You won’t need my patches on Ubuntu 24.04,
because its package has since picked up fixes for the same three things:

```sh
sudo apt update
sudo apt install broadcom-sta-dkms
```

You want version `6.30.223.271-23ubuntu1.2` or later. Use your phone over USB to get online
for this. If your system still ships an older one, the patches and a script that applies them
are in [mbp2013-ubuntu-broadcom](https://github.com/rgardam/mbp2013-ubuntu-broadcom).

Do the battery once the Wi-Fi works. Until then you don’t know that you’re keeping the laptop.

Claude can’t fit a battery, so that part was mine. Everything else that stood between this Mac and
a few more years was a few lines of code that were never worth anyone’s time. Now they’re a
morning’s work, and there are a lot of drawers out there.

Then I tried my AirPods with it, and that’s
[the next story](/blog/fix-bluetooth-audio-dropouts-linux/).
