#!/usr/bin/env bash
set -uo pipefail
export PATH="$HOME/lib/oracle-cli/bin:$PATH"

COMP="YOUR_TENANCY_OR_COMPARTMENT_OCID"
DELAY=10

safe_run() {
  "$@" 2>/dev/null || true
  sleep $DELAY
}

get_ids() {
  local raw
  raw=$("$@" 2>/dev/null)
  echo "$raw" | tr -d '[]",' | xargs
}

echo "=== Phase 0: Get all VCN IDs ==="
VCN_IDS=$(get_ids oci network vcn list --compartment-id "$COMP" --all --query 'data[].id' --raw-output)
TOTAL=$(echo $VCN_IDS | wc -w | xargs)
echo "Found $TOTAL VCNs"
echo ""

echo "=== Phase 1: Clear route rules + delete subnets ==="
N=0
for VCN_ID in $VCN_IDS; do
  N=$((N+1))
  echo "[$N/$TOTAL] Clearing routes & subnets for $VCN_ID"

  for RTID in $(get_ids oci network route-table list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    safe_run oci network route-table update --rt-id "$RTID" --route-rules '[]' --force
  done

  for SID in $(get_ids oci network subnet list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    echo "  Deleting subnet $SID"
    safe_run oci network subnet delete --subnet-id "$SID" --force
  done
done

echo ""
echo "Waiting 120s for rate limit cooldown..."
sleep 120

echo "=== Phase 2: Delete all gateways ==="
N=0
for VCN_ID in $VCN_IDS; do
  N=$((N+1))
  echo "[$N/$TOTAL] Deleting gateways for $VCN_ID"

  for GID in $(get_ids oci network internet-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    echo "  IGW $GID"
    safe_run oci network internet-gateway delete --ig-id "$GID" --force
  done

  for NID in $(get_ids oci network nat-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    echo "  NAT $NID"
    safe_run oci network nat-gateway delete --nat-gateway-id "$NID" --force
  done

  for SGID in $(get_ids oci network service-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    echo "  SGW $SGID"
    safe_run oci network service-gateway delete --service-gateway-id "$SGID" --force
  done

  for LID in $(get_ids oci network local-peering-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output); do
    echo "  LPG $LID"
    safe_run oci network local-peering-gateway delete --local-peering-gateway-id "$LID" --force
  done

  sleep 5
done

echo ""
echo "Waiting 120s for rate limit cooldown..."
sleep 120

echo "=== Phase 3: Delete VCNs ==="
N=0
SUCCESS=0
FAIL=0
for VCN_ID in $VCN_IDS; do
  N=$((N+1))
  echo "[$N/$TOTAL] Deleting VCN $VCN_ID ..."
  oci network vcn delete --vcn-id "$VCN_ID" --force 2>/dev/null
  if [ $? -eq 0 ]; then
    echo "  [OK]"
    SUCCESS=$((SUCCESS+1))
  else
    echo "  [FAIL]"
    FAIL=$((FAIL+1))
  fi
  sleep 15
done

echo ""
echo "==============================="
echo "Deleted: $SUCCESS  Failed: $FAIL"
sleep 10
REMAINING=$(oci network vcn list --compartment-id "$COMP" --all --query 'length(data)' --raw-output 2>&1)
echo "Remaining VCNs: $REMAINING"
