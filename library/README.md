# Library

The hardware the work ran on, and the firmware images it was read from.

## Lab systems

| System | CPU | CMS |
|---|---|---|
| Blue Coat SG210 appliance | Crusoe TM5900 | 4.5.2 |
| HP t5710 thin client | Crusoe TM5700 | 4.5.2 |
| HP t5700 thin client | Crusoe TM5800 | 4.4.1 |
| Fujitsu LifeBook | Crusoe TM5800 | 4.2.6 |
| Compaq TC1000 tablet | Crusoe TM5800 | 4.3.4 |
| Hitachi FLORA-ie55mi webpad | Crusoe TM3200 | 3.0.9 |
| Efficeon TM8000 system | Efficeon TM8000 | 6.0.4 |

The two HP units are easy to confuse: the t5710 holds a TM5700, the t5700 a TM5800.

## CMS images

| Build | Target CPU | Source |
|---|---|---|
| 3.0.9#1 | TM3200 | Hitachi FLORA webpad |
| 4.1.7#3 | TM5400 | IBT IB104P appliance ROM |
| 4.2.6 | TM5800 | Fujitsu LifeBook recovery media |
| 4.3.4 | TM5800 | Compaq TC1000 tablet |
| 4.4.0#3 | TM5700 / TM5800 | HP update package SP23689 |
| 4.4.1#4 | TM5800 | HP t5700 thin client |
| 62.0.1-4.4.0#1 | TM5800 (TC1000) | HP update package SP24459 |
| 4.5.2#1 | TM5700 / TM5900 | HP t5710 / Blue Coat SG210 |
| 6.0.4#6 | Efficeon TM8000 | Efficeon TM8000 system |

`4.4.03` and `4.4.0#3` are one build; the release uses the build stamp `4.4.0#3`. The TM8000 payload is deflate with a preset dictionary and does not inflate to a flat image, so every result on it is a hardware measurement rather than a static read.

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
