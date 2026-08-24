#!/bin/bash
set -e

mkdir -p /opt/cpu-stress

cat > /opt/cpu-stress/stress.py << 'PYEOF'
#!/usr/bin/env python3
"""CPU stress simulator - spins up one busy-loop worker per core."""
import argparse
import multiprocessing
import signal
import time


def burn_cpu(stop_event):
    while not stop_event.is_set():
        x = 0
        for _ in range(2_000_000):
            x += 1


def main():
    parser = argparse.ArgumentParser(description="Simulate high CPU load")
    parser.add_argument("--duration", type=int, default=0,
                         help="Seconds to run (0 = run until stopped)")
    parser.add_argument("--workers", type=int, default=0,
                         help="Worker processes (0 = one per vCPU)")
    args = parser.parse_args()

    workers = args.workers if args.workers > 0 else multiprocessing.cpu_count()
    print(f"Starting {workers} CPU-burning workers "
          f"({'until stopped' if args.duration == 0 else str(args.duration) + 's'})")

    manager = multiprocessing.Manager()
    stop_event = manager.Event()
    procs = [multiprocessing.Process(target=burn_cpu, args=(stop_event,))
             for _ in range(workers)]

    def handle_signal(signum, frame):
        stop_event.set()

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)

    for p in procs:
        p.start()

    if args.duration > 0:
        time.sleep(args.duration)
        stop_event.set()
    else:
        while not stop_event.is_set():
            time.sleep(5)

    for p in procs:
        p.join()

    print("Stress test complete.")


if __name__ == "__main__":
    main()
PYEOF

chmod +x /opt/cpu-stress/stress.py

cat > /etc/systemd/system/cpu-stress.service << 'UNITEOF'
[Unit]
Description=CPU stress simulator for CloudWatch/ASG demo

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/cpu-stress/stress.py --duration 0
Restart=no

[Install]
WantedBy=multi-user.target
UNITEOF

systemctl daemon-reload
# Service is installed but NOT started automatically - start it manually per instance to test.
