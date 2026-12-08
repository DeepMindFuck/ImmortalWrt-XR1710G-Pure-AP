## Summary
- What does this PR fix or add?

## Verification Checklist
- [ ] Passed `bash scripts/pure-ap/privacy-audit.sh` (zero personal IPs, MACs, passwords, or private network scripts)
- [ ] Passed `bash scripts/pure-ap/verify-gates.sh` (all 8 offline anti-brick gates including ARM64 `net_device` ABI check)
- [ ] Preserved upstream attribution and `GPL-2.0-only` license headers
- [ ] Tested on real Gemtek XR1710G hardware (please attach `ap-health-check.sh` summary)
