#!/bin/bash
# Waits until the machine is calm, at most five minutes. A fresh simulator does
# a lot of work of its own after it starts, and on a small CI machine that can
# stop every app on it for a minute, so a test run then says nothing.
load() { sysctl -n vm.loadavg | awk '{print int($2)}'; }
for _ in $(seq 1 60); do
  [ "$(load)" -lt 5 ] && break
  sleep 5
done
echo "load $(sysctl -n vm.loadavg) after ${SECONDS} s"
