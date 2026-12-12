#!/usr/bin/env python3
"""E2E-only: the scripted model can stream a reply slowly, so the simulator can film the chat
avatar while it speaks. A message containing "talk slowly for N seconds" is answered word by word
over N seconds. A scripted run never publishes live reply text (run-progress.ts flushProgress and
run-turn.ts streamText skip it), so with E2E_STREAM_SCRIPTED=1 in the API's environment both let
scripted text through as thread.progress events, as a real model's would be (run 47058759358
showed "speaking" never fires without it). Applied by sim-v37-ui-e2e.sh to the test server's source
only; never in an IPA/OTA. Idempotent. Usage: patch-scripted-slow-reply.py <src-tree>"""
import pathlib, sys

root = pathlib.Path(sys.argv[1])


def patch_streaming():
    stream = root / "packages/adapters/src/runs/lifecycle/run-progress.ts"
    t = stream.read_text()
    if "E2E_STREAM_SCRIPTED" not in t:
        a = "    ctx.scripted ||\n    !reply.pendingProgress ||"
        if t.count(a) != 1:
            raise SystemExit(f"patch failed: flushProgress needle in {stream}")
        stream.write_text(t.replace(a, "    (ctx.scripted && !process.env.E2E_STREAM_SCRIPTED) ||\n    !reply.pendingProgress ||", 1))
    turn = root / "packages/adapters/src/runs/turn/run-turn.ts"
    t = turn.read_text()
    if "E2E_STREAM_SCRIPTED" not in t:
        a = "  if (!ctx.scripted && reply.pendingProgress && now - reply.lastProgressAt >= 250) {"
        if t.count(a) != 1:
            raise SystemExit(f"patch failed: streamText needle in {turn}")
        turn.write_text(t.replace(a, "  if (\n    (!ctx.scripted || process.env.E2E_STREAM_SCRIPTED) &&\n    reply.pendingProgress &&\n    now - reply.lastProgressAt >= 250\n  ) {", 1))
    print("patched live streaming for scripted runs")


patch_streaming()
path = root / "packages/adapters/src/runtime/scripted-runtime.ts"
text = path.read_text()
MARK = "talk slowly for"
if MARK in text:
    print("already patched", path)
    sys.exit(0)
needle = "      const hangMs = relaysOutcome\n"
if needle not in text:
    raise SystemExit(f"patch failed: needle not found in {path}")
block = '''      const slowly = relaysOutcome
        ? undefined
        : /\\btalk slowly for (\\d+) seconds?\\b/i.exec(prompt.replace(REPLY_CONTEXT, ""))?.[1];
      if (slowly) {
        const words = "Here is the plan, step by step, so you can follow along while I write it out for you. "
          .repeat(4)
          .trim()
          .split(" ");
        const each = (Number(slowly) * 1000) / words.length;
        let said = "";
        for (const word of words) {
          if (controller.signal.aborted || signal.aborted) break;
          const piece = said ? ` ${word}` : word;
          said += piece;
          yield { type: "text", text: piece };
          await abortableDelay(each, controller.signal);
        }
        yield { type: "done", text: said };
        return;
      }
'''
path.write_text(text.replace(needle, block + needle, 1))
print("patched", path)
