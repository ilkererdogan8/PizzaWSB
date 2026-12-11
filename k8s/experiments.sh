#!/usr/bin/env bash
# Task 3 - Part 2: Kubernetes core advantages experiment (run in the Killercoda terminal or locally).
# Usage:  bash k8s/experiments.sh        (from the repository root)
# Every step pauses so you can take a screenshot. Output is also saved to k8s-logs/.
set -u
APP=pizzawsb-app
LOG=k8s-logs
mkdir -p "$LOG"

step() { echo; echo "================= $1 ================="; }
pause() { read -r -p ">>> Take a screenshot, then press Enter to continue..." _; }
run() { echo "\$ $*"; "$@"; }

step "0. Deploy manifests"
run kubectl apply -f k8s/
run kubectl rollout status deployment/postgres-db --timeout=180s
run kubectl rollout status deployment/$APP --timeout=240s
run kubectl get nodes -o wide | tee "$LOG/00_nodes.txt"
run kubectl get all -o wide | tee "$LOG/00_get_all.txt"
pause

step "1. SELF-HEALING - delete the app pod"
POD=$(kubectl get pods -l app=$APP -o jsonpath='{.items[0].metadata.name}')
run kubectl get pods -l app=$APP | tee "$LOG/01_before.txt"
run kubectl delete pod "$POD" --wait=false
sleep 2
run kubectl get pods -l app=$APP | tee "$LOG/01_after_delete.txt"
run kubectl rollout status deployment/$APP --timeout=180s
run kubectl get pods -l app=$APP -o wide | tee "$LOG/01_recovered.txt"
pause

step "2. ROLLING UPDATE - APP_VERSION 1.0 -> 2.0 (zero downtime)"
CLUSTER_IP=$(kubectl get svc $APP -o jsonpath='{.spec.clusterIP}')
# Probe the service during the update: every request must succeed (HTTP 200)
( for i in $(seq 1 60); do curl -s -o /dev/null -w "%{http_code} " "http://$CLUSTER_IP/health"; sleep 0.5; done; echo ) > "$LOG/02_availability.txt" &
PROBE=$!
run kubectl set env deployment/$APP APP_VERSION=2.0
run kubectl rollout status deployment/$APP --timeout=240s | tee "$LOG/02_rollout_status.txt"
wait $PROBE
echo "HTTP codes during the rolling update:"; cat "$LOG/02_availability.txt"
run kubectl rollout history deployment/$APP | tee "$LOG/02_history.txt"
run kubectl get rs -l app=$APP | tee "$LOG/02_replicasets.txt"
curl -s "http://$CLUSTER_IP/health"; echo
pause

step "3. HORIZONTAL SCALING - 1 -> 3 replicas"
run kubectl scale deployment/$APP --replicas=3
run kubectl rollout status deployment/$APP --timeout=240s
run kubectl get pods -l app=$APP -o wide | tee "$LOG/03_pods.txt"
run kubectl describe service $APP | tee "$LOG/03_service.txt"
run kubectl get endpoints $APP | tee "$LOG/03_endpoints.txt"
echo "Load-balancing test - 'host' = pod that answered:"
for i in $(seq 1 12); do curl -s "http://$CLUSTER_IP/health"; echo; done | tee "$LOG/03_load_balancing.txt"
pause

step "4. EVENT LOG (chronological)"
run kubectl get events --sort-by='.metadata.creationTimestamp' | tee "$LOG/04_events.txt"
echo
echo "Done. Logs saved in $LOG/"
