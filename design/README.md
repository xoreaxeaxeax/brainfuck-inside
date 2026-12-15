# Research design

This research was started as a loose experiment in how well LLMs can handle
large reverse engineering tasks.  To tinker with that, we ran an autonomous
agent fleet driving a dozen physical Transmeta machines behind a jump server,
around the clock for a month. 

## Lab setup

![A stack of Blue Coat SG210 appliances, cabled at the front](lab-setup.png)

Much of the work ran on the setup above: a stack of Blue Coat SG210 proxy
appliances, on a network PDU, PXE booting from a shared NFS rootfs, each
appliance with its serial line captured host-side.  These systems keep their
ethernet port behind a relay that we didn't bother reverse engineering, instead
using a USB-dongle for network communication.

That setup did well for reverse engineering and exploit development, but the
lack of variety hampered the vulnerability research stages.  For VR, we
used a more heterogeneous workbench, with the [library](../library/README.md)
cataloging the breadth of the machines, their CPU models, and the CMS firmware
builds read from them.

## The agent fleet

In the project, small teams of agents were set up to each work on a specific
reverse-engineering track.  Forty-six tracks ran in all; a track owned one
question: reverse engineering the native VLIW instruction set and the CMS x86
decoder, exploitation from the warm-reset foothold through the `CPUID` primitive
to the new instruction, vulnerability research across the signed update
path, the debug channel, and System Management Mode, etc. — alongside tracks
that brought parts up, built the shared tools, and wrote the release.

Each track's state lived in the repo (charter, roadmap, research log, findings),
highlights and major findings were itemized separately, allowing agents to
quickly find key information or get up-to-speed on a track with minimal context
pollution. The physical transmeta machines were managed with a checkout system,
so agents could lock and release DUTs as needed for their work. To limit
incorrect conclusions or research paths being closed prematurely, agent claims carry a
`[CONFIRMED]`/`[INFERRED]`/`[SPECULATION]` tag, applied unevenly in practice;
closing a research path required agents to first propose and refute rival
explanations for the observed behavior.  Clean-context adversarial reviews were
triggered by consequence rather than by schedule, and required before a finding
left the project.  Agents were asked to
search prior art with a tool before adding a finding to a track, which cut
rediscovery where it was followed.

Along with the primary research tracks, a variety of other agents contributed
to moving the research forward:

- **Chaos monkey.** One track did nothing but re-examine other agents'
conclusions and look for ways to reopen research threads that had been closed;
this kept research paths from being abandoned or pigeonholed.
- **Management.** A management agent was useful for consolidating research
results from the various agents, resolving agent overlap and disputes, and
prioritizing the limited lab hardware.
- **Crawler.** An agent was dedicated to crawling the web for relevant firmware,
executables, datasheets, patents, etc.  Much of what it found was not readily
available from a simple Google search, and enabled various tests and insights
that would not have been available otherwise.
- **Research Lead.** The research lead did little research itself, but
identified new paths to explore and kept track of where agents were hitting
diminishing returns.
- **Reporter.** Maintains the ongoing reports summarizing the key findings and
impacts, for human review as research progresses.

![distribution of agent work](agents-over-time-dark.svg)

[Back to the overview](../README.md)

## The results

Overall, the project was an interesting experiment in vibe-RE/VR. Much of the
human work was in the fleet design, redirecting from rabbit-holes, and, more
than anything, unblocking stuck research with manual review. As the fleet design
grew more stable, it became much easier to see the vulnerability opportunities
and guide agents towards the most promising paths.  We were getting close to the 
"fully autonomous" goal by the end, but never quite got there: which is maybe
good, because RE/VR just aren't as fun when machines are doing all the work.

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
