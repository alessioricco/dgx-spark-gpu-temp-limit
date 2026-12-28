# DGX Spark GPU temperature limiter

A small Bash service that adjusts the GPU clock when the DGX Spark gets hot. It lowers the
clock in steps as temperatures rise and gradually restores it as the system cools.

## Why use it?

Some DGX Spark owners have reported sudden power-offs under heavy GPU load. One reported
workaround is to cap the GPU clock at 2200 MHz. This service applies that cap and reduces the
clock further when GPU or board temperatures exceed configurable limits. See the
[DGX Spark hard-poweroff report](https://github.com/tonyd2wild/DGX-Spark-Hard-Poweroff-Fix)
and the related
[NVIDIA Developer Forums discussion](https://forums.developer.nvidia.com/t/gb10-abruptly-powers-off-under-heavy-gpu-load-nvidia-smi-lgc-300-2200-prevents-it/384492).

The 2200 MHz cap is reported to have a modest performance impact (about 5% in one user's
measurement). Results will vary by workload.

## How it works

The service checks temperatures every 3 seconds and changes the GPU clock using `nvidia-smi`.
It reads the GPU temperature from `nvidia-smi` and the highest temperature reported by the
system thermal zones.

| Condition | Action |
| --- | --- |
| GPU temperature reaches 80 °C, or board temperature reaches 90 °C | Lower the clock by one step |
| Either temperature is at least 5 °C above its limit | Lower the clock by two steps |
| Both temperatures are at least 7 °C below their limits for 10 consecutive checks | Raise the clock by one step |
| GPU or board temperature cannot be read | Treat it as hot and lower the clock by two steps |

The default clock steps are 2200, 1900, 1600, 1300, 1000, and 700 MHz. The service does not
raise the clock above 2200 MHz, even when the system is cool. On shutdown it removes the clock
limit.

The service throttles GPU workloads rather than stopping applications. Temperature can exceed
a limit briefly before the next check or before the system cools. This is an additional safeguard,
not a substitute for adequate airflow.

## Requirements

- NVIDIA DGX Spark
- Bash, systemd, and `nvidia-smi`
- Administrative privileges to install and run the service

## Install

Clone this repository, enter it, and run the installer:

```bash
git clone https://github.com/alessioricco/dgx-spark-gpu-temp-limit.git
cd dgx-spark-gpu-temp-limit
sudo bash gpu-temp-limit/install.sh
```

The installer copies the script and systemd unit into their system locations, creates the
default configuration if one does not already exist, and enables and starts the service.

## Check status and temperatures

Check whether the service is running:

```bash
systemctl is-active gpu-temp-limit
```

View recent service logs:

```bash
sudo journalctl -u gpu-temp-limit -n 20 --no-pager
```

View the current GPU temperature, graphics clock, and utilization:

```bash
nvidia-smi --query-gpu=temperature.gpu,clocks.gr,utilization.gpu --format=csv
```

## Configure temperature limits

Edit `/etc/default/gpu-temp-limit`. The defaults are:

```bash
GPU_MAX=80
BOARD_MAX=90
```

`GPU_MAX` is the GPU temperature limit in °C; `BOARD_MAX` is the board thermal-zone limit in
°C. After changing the values, restart the service:

```bash
sudo systemctl restart gpu-temp-limit
```

The script also supports `COOL_BY` (degrees below both limits before recovery), `COOL_FOR`
(consecutive cool checks before raising the clock), `EVERY` (seconds between checks), and
`SPEEDS` (the descending clock steps in MHz). These can also be set in the configuration file.

## Stop or uninstall

Stop the service and remove its current GPU clock limit:

```bash
sudo systemctl stop gpu-temp-limit
```

To uninstall the service and remove its installed files and configuration:

```bash
sudo bash gpu-temp-limit/install.sh remove
```

If a clock limit remains after stopping the service, clear it manually:

```bash
sudo nvidia-smi -rgc
```

## Repository files

| File | Purpose |
| --- | --- |
| `gpu-temp-limit/gpu-temp-limit` | Temperature monitoring and clock adjustment script |
| `gpu-temp-limit/gpu-temp-limit.service` | systemd unit that runs and supervises the script |
| `gpu-temp-limit/install.sh` | Installer and uninstaller |

## Troubleshooting

- **“This chip refused a speed limit”**: the script could not apply its initial clock limit and
  exits without starting.
- **“Unit gpu-temp-limit.service could not be found”**: the service is not installed; run the
  install command.
- **The GPU remains slow after stopping the service**: run `sudo nvidia-smi -rgc` to remove
  the clock limit.
