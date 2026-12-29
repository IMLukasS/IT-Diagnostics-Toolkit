# Troubleshooting example: shadow copy error

**Found:** The toolkit reported Volsnap event ID 36 for C:.

**Meaning:** Shadow copies were aborted because their storage could not grow past its limit.

**Checked:** `vssadmin list shadowstorage` showed a 5.57 GB (1%) maximum and 0 bytes used.

**Fix:** Raised the maximum shadow copy storage from 5.57 GB to 13.9 GB (shown as 5%) and created a test restore point.

**Verified:** `vssadmin list shadows` listed one shadow copy, created 12/29/2026 at 4:41 PM, and used storage rose from 0 bytes to 48 MB.

**Note:** Restore points are not a backup of personal files.