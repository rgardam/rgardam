---
title: Claude got my AirPods working on a 12-year-old MacBook
summary: They dropped out every few seconds, and every log said all was well. Claude read the logs, I did the listening, and the Bluetooth link turned out to be falling asleep.
date: 2026-04-22
topic: linux
testedOn: 15-inch MacBook Pro from 2013 (11,3), Ubuntu 24.04, PipeWire 1.0.5, BlueZ 5.72, AirPods Pro 1
---

A week after [Claude fixed the Wi-Fi](/blog/2026-04-14-claude-revived-my-old-macbook/) on
my old MacBook Pro, it was the AirPods’ turn. They connected, they played, and every few
seconds they cut out.

Apple made both ends of that connection. Once the laptop runs Ubuntu, that counts for
nothing, and a laptop that can’t play music is back on its way to the drawer.

The Wi-Fi had at least failed with an error message. This time there was nothing to go on.

## Every log said it was fine

Claude started with the instruments. PipeWire, which handles the sound, counted no errors.
The kernel log was quiet. A trace of the Bluetooth traffic showed 108 clean
“packets delivered” reports in every 10 seconds of audio, and not one failure.

All of that was true, and the music still cut out. Claude can’t hear, so that part was my
job: it changed something, we played a test, and I said whether it was still dropping out.

It was, for quite a while. There was even a real bug along the way. The logs had errors that
matched [a known problem](https://github.com/bluez/bluez/issues/1093) with the AAC codec in
BlueZ, the Bluetooth software on Linux. Claude switched to a simpler codec, and the errors
went away. The dropouts didn’t.

If you search for this problem, you’ll be told to try the rest of what we tried:

- doubling the audio buffer from 42 ms to 85 ms
- running the CPU at full speed
- raising the priority of PipeWire’s audio thread
- turning off the headset profile
- turning Wi-Fi off, in case the two were getting in each other’s way

Each one sounds right. Some made the numbers look better, and I couldn’t hear a difference
with any of them.

## Asleep between packets

What was left was the link itself. Bluetooth has a power-saving feature called **sniff
mode**, which lets a connection doze when there’s nothing to send. The MacBook was using it in
the tiny gaps between audio packets. Waking up again took long enough for the AirPods to run
out of sound to play.

So every packet did arrive, only too late. The laptop had sent it, the AirPods had received it,
and neither had anything to report.

You can see whether yours does the same. Connect your headphones, play something, and find
their address:

```sh
bluetoothctl devices Connected
```

Then ask for the link policy, first the controller’s default and then the one on the live
connection. Put your own address in place of `AA:BB:CC:DD:EE:FF`:

```sh
hciconfig -a hci0 | grep 'Link policy'
sudo hcitool lp AA:BB:CC:DD:EE:FF
```

If either one says `SNIFF`, run `pw-top` while the sound cuts out. An `ERR` column that stays at
0 means the audio is leaving PipeWire on time, and the link is the likely culprit. If it climbs,
you have a different problem.

## Keeping it awake

Two commands turn sniff mode off, for new connections and for the one you have open:

```sh
sudo hciconfig hci0 lp NONE
sudo hcitool lp AA:BB:CC:DD:EE:FF NONE
```

We tested it with 40 seconds of pink noise, because a gap in steady noise is easy to hear. Before,
it dropped out again and again. After, it played clean.

That only lasts until Bluetooth restarts. To keep it, have systemd set it every time, in
`/etc/systemd/system/bluetooth.service.d/no-sniff.conf`:

```ini
[Service]
ExecStartPost=/bin/sh -c 'for i in 1 2 3 4 5; do /usr/bin/hciconfig hci0 lp NONE && break; sleep 1; done'
```

The loop is there because the controller may not be ready the moment the service starts.
Load it, and reconnect your headphones:

```sh
sudo systemctl daemon-reload
sudo systemctl restart bluetooth
```

Ask for the link policy again, and there should be nothing after the colon. It’s set on the
laptop and not on one pair of headphones, so the next pair you buy is covered too. The price is a
little more battery drain on the headphones while they’re connected and silent.

Claude also wrote everything down, including what didn’t help and why. The notes, the other settings
I kept and an install script are in
[airpods-linux-audio-fix](https://github.com/rgardam/airpods-linux-audio-fix).

The whole fix is one setting. Finding it took something with the patience to rule out everything
else, for the sake of a laptop that’s older than the AirPods.
