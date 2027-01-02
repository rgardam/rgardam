---
title: Claude reverse-engineered my meat thermometer
summary: My smoker runs on open source software. My new thermometer didn’t work with it, and nobody had written down how it talks. Claude listened in and worked it out.
date: 2026-04-20
updated: 2027-01-02
topic: hardware
---

[PiFire](https://github.com/nebhead/PiFire) turns a Raspberry Pi into the brain of a pellet
smoker. It feeds the pellets, runs the fan, watches the temperatures and puts it all on a web
page. It’s open source, so when something is missing, you can add it.

Then I got an Inkbird INT-14-BW: four wireless probes, and each one measures the
meat at its tip and the air around it at the other end. It’s just what you want in a smoker
full of food. PiFire had no idea what it was.

It sends its readings over Bluetooth, and I couldn’t find any public documentation for how. So
the numbers I wanted were already in the air, and the only places to see them were the
thermometer’s own screen and its own app. Neither knows anything about the fire.

## Listening for something that looks like a temperature

PiFire already speaks to older Inkbirds. They want a short handshake, and then they send the
readings in a known layout. This one uses a layout of its own.

So Claude wrote [a small tool](https://github.com/rgardam/PiFire/blob/main/tools/bt_int14bw_probe_bleak.py)
that connects to the thermometer, subscribes to every channel it offers, and writes down whatever
comes out. You could stare at that log for a whole evening. Instead, the tool reads each message
as if it were a row of temperatures, and asks one question: would these numbers make sense near
food? Between -20 and 300 °C counts as sensible. A channel that gets that right twice is very
likely the one you’re after.

It was `0xFF01`, and the message is 18 bytes long. This is an example with one probe missing:

```text
7a 02  36 04   probe 1   tip 63.4 °C   air 107.8 °C
c8 02  51 04   probe 2   tip 71.2 °C   air 110.5 °C
fe 7f  fe 7f   probe 3   not there
4c 02  44 04   probe 4   tip 58.8 °C   air 109.2 °C
00 01          status
```

Each pair of bytes is a number in tenths of a degree, with the small byte first, so `7a 02` is
`0x027A`, or 634. The trap is `fe 7f`. Read it like the others and you get 3,276.6 °C. It’s how
the thermometer says that a probe has a flat battery or isn’t paired, so the driver has to
turn it into “no reading” before PiFire sees it.

## The battery is stranger

Bluetooth has a standard place for a battery level, `0x2A19`, and it’s meant to hold one number
from 0 to 100. Inkbird put five bytes there: a header, a counter and three percentages. For
four probes.

We don’t know yet which percentage belongs to which probe. Rather than guess, the driver shows
PiFire the lowest one that isn’t zero. You want to know when a probe is about to die, and it’s no
great loss if you have to check which.

## Two programs, one Bluetooth adapter

The first version of the tool used `bluepy`, the library that PiFire’s older Bluetooth drivers
are built on. It talks straight to the Bluetooth hardware, and so does the service that Linux
already runs for that. They get in each other’s way, and in Docker that was enough to stop it
working.

The driver uses [bleak](https://github.com/hbldh/bleak) instead, which asks the Linux service to
do the talking, so the two get along. Being able to run in Docker matters more than it sounds. Claude set PiFire up in a container with the grill
hardware faked, so you can change a driver and try it on any Linux machine, and nobody has to
light a fire to find a typo.

## Use it for the food, not for the fire

The driver is in [my fork of PiFire](https://github.com/rgardam/PiFire). Pick “Inkbird INT-14-BW”
in the setup wizard, and you get eight readings. Make the tips your food probes, and add the air
readings as extras, to see how hot it is right beside each piece of meat.

Keep a wired probe in charge of the grill itself. If the thermometer drops its connection,
the driver goes on showing the last temperature it heard until it’s back. For a brisket, that’s
annoying. For something that decides how much fuel to add, it’s the wrong kind of calm.

If you have another Inkbird that PiFire doesn’t know, start with the same tool. The first command
finds the address, and the second one listens:

```sh
python3 tools/bt_int14bw_probe_bleak.py scan
python3 tools/bt_int14bw_probe_bleak.py listen AA:BB:CC:DD:EE:FF
```

Then compare the log with the thermometer’s own screen, and hold the tip of one probe in your hand.
The number that climbs with it is the one you want.

A thermometer like this used to stay a closed box until its maker felt like opening it. Now it
takes the box, and something patient enough to listen to it.
