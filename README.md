# Delete All VCNs in an Oracle Cloud Compartment

Batch delete all VCNs and their dependencies (subnets, route tables, gateways) in an Oracle Cloud compartment via OCI CLI.

## Prerequisites

- [OCI CLI](https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm) installed and configured with `oci setup config`
- Permissions to delete network resources in the target compartment

## Configuration

**You must set your own OCID:**

Find the line `COMP=` in the script and replace the placeholder with your **Tenancy OCID** or **Compartment OCID** (the compartment whose VCNs you want to delete).

- Tenancy OCID format: `ocid1.tenancy.oc1..aaaaaaaa...`
- Compartment OCID format: `ocid1.compartment.oc1..aaaaaaaa...`

In the OCI Console: **Identity & Security → Compartments** or **Governance → Tenancy Information** to view or copy OCIDs.

**Security:** Do not commit real OCIDs to the repository. Prefer passing them via environment variables or avoid committing scripts that contain real values after local use.

## Scripts

| Script | Description |
|--------|-------------|
| `delete-all-vcns-v3.sh` | Runs in phases: clears all subnets and routes first, then deletes all gateways, then VCNs. Includes 120-second cooldown between phases to avoid API rate limits when there are many VCNs. |
| `delete-remaining-vcns.sh` | Processes one VCN at a time: clears dependencies and deletes each VCN before moving to the next. Simpler logic, suited for fewer VCNs or cleaning up leftovers. |

Use either script. If the first run does not remove everything, run the same or the other script again to clean up remaining VCNs.

## Usage

```bash
chmod +x delete-all-vcns-v3.sh   # or delete-remaining-vcns.sh
./delete-all-vcns-v3.sh          # or ./delete-remaining-vcns.sh
```

Scripts print progress; runtime depends on the number of VCNs and resources and may be long.

## Notes

- Deletion is irreversible. Confirm there are no network resources you need to keep in the compartment before running.
- If OCI CLI is not on your default PATH, the scripts use `$HOME/lib/oracle-cli/bin`; adjust the `PATH` in the script if needed.

## License

MIT — see [LICENSE](LICENSE).
