# Proofs of concept

| poc | defect | severity | needs |
|---|---|---|---|
| [`one-key`](one-key/README.md) | [Never-rotated signing key](../vulnerabilities/README.md#never-rotated-signing-key-low) | low | images you supply |
| [`arena-overflow`](arena-overflow/README.md) | [Pre-authentication arena overflow](../vulnerabilities/README.md#pre-authentication-arena-overflow-high) | high | nothing, to build the container |
| [`status-oracle`](status-oracle/README.md) | [Forgeable platform-compat gate and status oracle](../vulnerabilities/README.md#forgeable-platform-compat-gate-and-status-oracle-medium) | medium | nothing, to build the header |
| [`erase-descriptor`](erase-descriptor/README.md) | [Flash-program path with no signature check](../vulnerabilities/README.md#flash-program-path-with-no-signature-check-high) and [Unsigned sector-erase descriptor](../vulnerabilities/README.md#unsigned-sector-erase-descriptor-high) | high | a part's firmware data, which you supply |
| [`toctou-window`](toctou-window/README.md) | [Check-time/use-time payload gap](../vulnerabilities/README.md#check-timeuse-time-payload-gap-critical) | critical | an image you supply |
| [`tom-shrink`](tom-shrink/README.md) | [CMS memory and SMRAM exposed](../vulnerabilities/README.md#cms-memory-and-smram-exposed-by-shrinking-the-reservation-critical) | critical | a part, ring 0 |
| [`smram-sentinel`](smram-sentinel/README.md) | [Persistent write into SMM handler's segment](../vulnerabilities/README.md#persistent-write-into-the-smm-handlers-segment-high) | high | a part, ring 0 |
| [`resume-plant`](resume-plant/README.md) | [Resume descriptor is trusted](../vulnerabilities/README.md#resume-descriptor-is-trusted-critical) | critical | a part, ring 0, a switchable outlet |
| [`smm-exec`](smm-exec/README.md) | [SMM code execution](../vulnerabilities/README.md#smm-code-execution-critical) | critical | a part, ring 0, a power cycle between attempts |
| [`promotion-cost`](promotion-cost/README.md) | the [performance](../performance/README.md) chapter's interpret-against-translate cost | — | a part, no privilege |

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
