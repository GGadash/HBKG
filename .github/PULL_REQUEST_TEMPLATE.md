## Summary
Describe the changes made and which milestone or issue they address.

## Checklist
- [ ] Follows IEC 61672 / ISO 1996 rules (no synthetic A/C/Z weighting offsets; derived values clearly flagged)
- [ ] Distinguishes Cumulative (`Total`), Short-Term (`Leq,1s`), and Instantaneous (`LF` / `LS` / `LI`) metrics
- [ ] `dart analyze lib test` reports zero errors/warnings
- [ ] `flutter test` passes on all affected tests
- [ ] Relevant documentation (`README.md`, `docs/`, Wiki) updated if needed
