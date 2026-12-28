# GPU temperature limiter for the DGX Spark

A small script that slows the graphics chip down when the Spark is too hot, and gives the
speed back when it is cool.

- **Machine:** DGX Spark (`turing`, connect with `ssh dgx`)
- **Files:** `~/github/gpu-temp-limit/` on the Spark
- **Written:** 26 December 2026, by Claude

## Why it exists

On 26 December 2026 the Spark crashed and restarted while making 3D models with TRELLIS.2. The
cause isn't proven, but heat is possible: the graphics chip was at 86 °C a few minutes before.
In a later run it reached 89 °C, with about 95 °C on the hottest board sensor. The machine's own
critical limit for the board is 104.8 °C.

Other owners report the same crash: the Spark loses power suddenly under heavy load, with
nothing in the logs. They stopped it by never letting the graphics chip go above 2200 MHz. So
this script does that too. See the
[report](https://github.com/tonyd2wild/DGX-Spark-Hard-Poweroff-Fix) and the
[NVIDIA forum](https://forums.developer.nvidia.com/t/gb10-abruptly-powers-off-under-heavy-gpu-load-nvidia-smi-lgc-300-2200-prevents-it/384492).

## Install

In a normal terminal on the Mac:

```bash
ssh -t dgx 'sudo bash ~/github/gpu-temp-limit/install.sh'
```

It asks for the Spark's administrator password. At the end it should say `active (running)`.

## Check it

```bash
ssh dgx systemctl is-active gpu-temp-limit
```

It should answer `active`. To see what it has been doing:

```bash
ssh dgx journalctl -u gpu-temp-limit -n 20 --no-pager
```

To see the temperature and speed now:

```bash
ssh dgx nvidia-smi --query-gpu=temperature.gpu,clocks.gr,utilization.gpu --format=csv
```

## How it works

It checks the temperature every 3 seconds.

| Situation | What it does |
| --- | --- |
| Chip at 80 °C or more, or board at 90 °C or more | One step slower |
| 5 °C or more above either limit | Two steps slower |
| Both at least 7 °C below the limits, for 10 checks (about 30 seconds) | One step faster |
| It can't read the chip's or the board's temperature | Slows down, to be safe |

The steps are: 2200, 1900, 1600, 1300, 1000, 700 MHz. It never goes above 2200 MHz, even when
cool. One owner measured about 5% less speed with this cap.

It uses NVIDIA's own commands: `nvidia-smi -lgc` to limit the speed and `nvidia-smi -rgc` to
remove the limit.

## Change the limits

On the Spark, edit `/etc/default/gpu-temp-limit`:

```bash
GPU_MAX=80
BOARD_MAX=90
```

Then restart it:

```bash
sudo systemctl restart gpu-temp-limit
```

## Stop or remove it

Stop it until the next restart. This also removes the speed limit:

```bash
ssh -t dgx sudo systemctl stop gpu-temp-limit
```

Remove it completely:

```bash
ssh -t dgx 'sudo bash ~/github/gpu-temp-limit/install.sh remove'
```

## The files

| File | What it does |
| --- | --- |
| `gpu-temp-limit` | The script itself |
| `gpu-temp-limit.service` | Starts it with the Spark and keeps it running |
| `install.sh` | Installs or removes it |

The installer creates these on the Spark:

- `/usr/local/sbin/gpu-temp-limit`
- `/etc/systemd/system/gpu-temp-limit.service`
- `/etc/default/gpu-temp-limit`

## Good to know

- It slows down **everything** that uses the graphics chip while it is hot, including Basalt.
- It never closes a program.
- The temperature can go a little over the limits before it reacts.
- It is an extra protection. It doesn't replace fresh air around the machine.
- Its decisions were tested with pretend temperatures. The real speed limit still had to be
  tested when this was written.

## If something goes wrong

- **"This chip refused a speed limit":** the script stops and changes nothing.
- **`Unit gpu-temp-limit.service could not be found`:** it isn't installed. Run the install
  command again.
- **The Spark stays slow after stopping it:** run `ssh -t dgx sudo nvidia-smi -rgc`.

## Emergency copy

The three files are also saved next to this note, in the folder `gpu-temp-limit`. To put them
back on the Spark from the Mac:

```bash
cd "/Users/alessioricco/Documents/The Brain/Personal Knowledge/dgx"
ssh dgx mkdir -p github
scp -r gpu-temp-limit dgx:github/
ssh -t dgx 'sudo bash ~/github/gpu-temp-limit/install.sh'
```

If you change the scripts on the Spark, copy them here again.
