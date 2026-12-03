#!/usr/bin/env python3
"""E2E-only: the scripted model can stream a reply slowly, so the simulator can film the chat
avatar while it speaks. A message containing "talk slowly for N seconds" is answered word by word
over N seconds. Applied by sim-v37-ui-e2e.sh to the server's test runtime only; never in an IPA/OTA.
Idempotent. Usage: patch-scripted-slow-reply.py <src-tree>"""
import pathlib, sys

path = pathlib.Path(sys.argv[1]) / "packages/adapters/src/scripted-runtime.ts"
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
