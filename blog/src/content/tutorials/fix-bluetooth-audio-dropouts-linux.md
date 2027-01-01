---
title: Fix Bluetooth audio that keeps dropping out on Linux
summary: Your headphones cut out every few seconds, and every log says all is well. The Bluetooth link may be going to sleep between packets.
date: 2026-12-31
topic: linux
testedOn: Ubuntu 24.04, PipeWire 1.0.5, BlueZ 5.72, MacBook Pro 11,3, AirPods Pro 1
---

My AirPods dropped out every few seconds on Ubuntu, and nothing on the machine
admitted to it. PipeWire counted no errors, the kernel log was quiet, and a
Bluetooth trace showed every packet delivered.

When nothing reports an error, all you can do is guess, and Linux audio gives you a
lot to guess at: the codec, the buffer, the CPU, real-time priority, Wi-Fi. Each one
sounds right, and some of them even make the logs look better while the sound still
cuts out. I went through them all before I looked at the link itself.

The cause was **sniff mode**, a Bluetooth power-saving feature. The laptop was
letting the link doze between audio packets, and waking it took long enough
that the AirPods ran out of audio to play. The data did arrive, only too late,
so neither end reported a problem.

## Check that this is your problem

You need `hciconfig` and `hcitool`. Connect your headphones, play something,
and find their address:

```sh
bluetoothctl devices Connected
```

Then look at the link policy, first the default for the controller and then
the one on the live connection. Use your own address in place of
`AA:BB:CC:DD:EE:FF`, here and below:

```sh
hciconfig -a hci0 | grep 'Link policy'
sudo hcitool lp AA:BB:CC:DD:EE:FF
```

If either one lists `SNIFF`, keep going. Before you do, watch PipeWire while
the audio cuts out:

```sh
pw-top
```

If the `ERR` column stays at 0 for your Bluetooth output through a dropout,
the sound is leaving PipeWire on time, and that points at the link. If it
climbs, you have a different problem, and this fix probably isn't the one you
need.

## Try the fix

Turn sniff mode off for new connections, and for the one you have open now:

```sh
sudo hciconfig hci0 lp NONE
sudo hcitool lp AA:BB:CC:DD:EE:FF NONE
```

Play something for a minute. I used 40 seconds of pink noise, because a gap in
steady noise is easy to hear. With sniff mode on it dropped out again and
again, and with it off it played clean.

These commands last until Bluetooth restarts, so nothing is permanent yet.

## Make it stick

Have systemd set the policy each time the Bluetooth service starts. Create
`/etc/systemd/system/bluetooth.service.d/no-sniff.conf`:

```ini
[Service]
ExecStartPost=/bin/sh -c 'for i in 1 2 3 4 5; do /usr/bin/hciconfig hci0 lp NONE && break; sleep 1; done'
```

The loop is there because the controller may not be ready the moment the
service starts. Load it:

```sh
sudo systemctl daemon-reload
sudo systemctl restart bluetooth
```

It's set on the controller and not on one pair of headphones, because new connections
take the controller's default. Yours stay out of sniff mode when they reconnect, and so
does the next pair you buy.

## Check that it worked

Reconnect the headphones and ask again:

```sh
hciconfig -a hci0 | grep 'Link policy'
sudo hcitool lp AA:BB:CC:DD:EE:FF
```

Both should now show nothing after the colon.

The cost is a little more battery drain on the headphones while they are
connected and silent.

## What didn't fix it

You'll see these suggested for the same symptom. Some of them cleaned up the logs,
but none of them stopped the dropouts:

- Switching codec from AAC to SBC-XQ to plain SBC. This did clear up some
  errors in the log, which turned out to be a
  [separate BlueZ bug](https://github.com/bluez/bluez/issues/1093).
- Doubling the audio buffer from 42 ms to 85 ms.
- Setting the CPU governor to `performance`.
- Raising PipeWire's real-time priority.
- Turning Wi-Fi off, to rule out interference.
- Turning off the headset (HFP) profile.

My full notes, the other settings I kept and an install script are in
[airpods-linux-audio-fix](https://github.com/rgardam/airpods-linux-audio-fix).
