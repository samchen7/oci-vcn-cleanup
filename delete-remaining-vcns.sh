#!/usr/bin/env bash
set -uo pipefail
export PATH="$HOME/lib/oracle-cli/bin:$PATH"

COMP="YOUR_TENANCY_OR_COMPARTMENT_OCID"
DELAY=8

VCN_IDS=$(oci network vcn list --compartment-id "$COMP" --all --query 'data[].id' --raw-output | tr -d '[]",' | xargs)
TOTAL=$(echo $VCN_IDS | wc -w | xargs)
echo "Found $TOTAL remaining VCNs"
echo "==============================="

N=0
for VCN_ID in $VCN_IDS; do
  N=$((N+1))
  echo ""
  echo "[$N/$TOTAL] VCN: $VCN_ID"

  # Clear route table rules
  for RTID in $(oci network route-table list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    oci network route-table update --rt-id "$RTID" --route-rules '[]' --force > /dev/null 2>&1 || true
    sleep $DELAY
  done

  # Delete subnets
  for SID in $(oci network subnet list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    echo "  Del subnet $SID"
    oci network subnet delete --subnet-id "$SID" --force 2>&1 || true
    sleep $DELAY
  done

  # Delete IGW
  for GID in $(oci network internet-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    echo "  Del IGW $GID"
    oci network internet-gateway delete --ig-id "$GID" --force 2>&1 || true
    sleep $DELAY
  done

  # Delete NAT
  for NID in $(oci network nat-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    echo "  Del NAT $NID"
    oci network nat-gateway delete --nat-gateway-id "$NID" --force 2>&1 || true
    sleep $DELAY
  done

  # Delete SGW
  for SGID in $(oci network service-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    echo "  Del SGW $SGID"
    oci network service-gateway delete --service-gateway-id "$SGID" --force 2>&1 || true
    sleep $DELAY
  done

  # Delete LPG
  for LID in $(oci network local-peering-gateway list --compartment-id "$COMP" --vcn-id "$VCN_ID" --all --query 'data[].id' --raw-output 2>/dev/null | tr -d '[]",' | xargs); do
    echo "  Del LPG $LID"
    oci network local-peering-gateway delete --local-peering-gateway-id "$LID" --force 2>&1 || true
    sleep $DELAY
  done

  # Delete VCN
  sleep 10
  echo "  Deleting VCN..."
  oci network vcn delete --vcn-id "$VCN_ID" --force 2>&1
  if [ $? -eq 0 ]; then
    echo "  [OK] [$N/$TOTAL]"
  else
    echo "  [FAIL] [$N/$TOTAL]"
  fi
  sleep 10
done

echo ""
echo "==============================="
sleep 5
REMAINING=$(oci network vcn list --compartment-id "$COMP" --all --query 'length(data)' --raw-output 2>&1)
echo "Final remaining VCNs: $REMAINING"
