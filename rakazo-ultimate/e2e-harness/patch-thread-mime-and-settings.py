#!/usr/bin/env python3
"""Install mimeType sanitization + fixture seed fix into the prepared src tree.

Maestro flow YAML is owned by apply-e2e-flow-overlays.py overlays — not this script.
"""
import pathlib
import shutil
import sys

src = pathlib.Path(sys.argv[1])  # .../rakazo-ultimate/src
fixes = pathlib.Path(__file__).resolve().parent / "fixes"

# 1) sanitize helper + test
api = src / "apps/api/src"
shutil.copy(fixes / "sanitize-message-blocks.ts", api / "sanitize-message-blocks.ts")
shutil.copy(fixes / "sanitize-message-blocks.test.ts", api / "sanitize-message-blocks.test.ts")
print("installed sanitize-message-blocks.ts")

# 2) wire toThreadMessage. Upstream 23e38e36 keeps the message-page builder under threads/.
pages = api / "threads/thread-message-pages.ts"
t = pages.read_text()
if "sanitizeMessageBlocksForClient" not in t:
    old = 'import { MessageBlock as MessageBlockSchema, peerReceiptMarksUnread } from "@rakazo/contracts";\n'
    if old not in t:
        raise SystemExit("thread-message-pages import needle missing")
    t = t.replace(
        old,
        old + 'import { sanitizeMessageBlocksForClient } from "../sanitize-message-blocks.js";\n',
        1,
    )
    old2 = "    blocks: storedMessageBlocks(row),\n"
    if old2 not in t:
        raise SystemExit("blocks assign needle missing")
    t = t.replace(old2, "    blocks: sanitizeMessageBlocksForClient(storedMessageBlocks(row)),\n", 1)
    pages.write_text(t)
    print("wired toThreadMessage")
else:
    print("toThreadMessage already wired")

# 3) fixture image stack + mimeType. Upstream 23e38e36 moved cli/ios-screenshot-seed.ts ->
# screenshots/ios-screenshot-seed.ts and dropped ensureImageStackMessage ("Fixture picture stack"),
# which flows/thread.yaml needs for 04b-image-stack and 04c-image-viewer-paged. Restore it idempotently
# with mimeType: "image/png" intact (or patch mimeType if an inline imageIds stack already exists).
seed = src / "packages/testkit/src/screenshots/ios-screenshot-seed.ts"
if not seed.exists():
    print("screenshot seed not in this tree; mimeType patch skipped")
    raise SystemExit(0)
st = seed.read_text()
old = """      ...input.imageIds.map((artifactId, index) => ({
        kind: "image" as const,
        artifactId,
        name: `stack-${index + 1}.png`,
      })),"""
new = """      ...input.imageIds.map((artifactId, index) => ({
        kind: "image" as const,
        artifactId,
        name: `stack-${index + 1}.png`,
        mimeType: "image/png",
      })),"""
if 'mimeType: "image/png"' in st and "stack-${index + 1}.png" in st and "Fixture picture stack" in st and old not in st:
    print("seed ensureImageStackMessage + mimeType already present")
elif old in st:
    seed.write_text(st.replace(old, new, 1))
    print("seed mimeType patched")
elif "Fixture picture stack" not in st:
    upload_anchor = '  const image = await upload(IMAGE_NAME, "image/png", chartPng());\n'
    upload_extra = '  const imageTwo = await upload("launch-chart-2.png", "image/png", chartPng());\n'
    call_anchor = "    await ensureRequestCards(db.prisma, { threadId: support.threadId, botId: support.id });\n"
    call_extra = """    await ensureImageStackMessage(db.prisma, {
      threadId: researcher.threadId,
      botId: researcher.id,
      imageIds: [image.id, imageTwo.id],
    });
"""
    fn_anchor = "export async function seedIosScreenshotFixture("
    fn_def = '''async function ensureImageStackMessage(
  prisma: ReturnType<typeof createDb>["prisma"],
  input: { threadId: string; botId: string; imageIds: string[] },
) {
  const marker = "Fixture picture stack";
  const messages = await prisma.message.findMany({
    where: { threadId: input.threadId },
    select: { blocks: true },
  });
  if (messages.some((message) => JSON.stringify(message.blocks).includes(marker))) return;
  await createThreadMessage(prisma, {
    threadId: input.threadId,
    role: "bot",
    botId: input.botId,
    blocks: [
      { kind: "text", text: marker },
      ...input.imageIds.map((artifactId, index) => ({
        kind: "image" as const,
        artifactId,
        name: `stack-${index + 1}.png`,
        mimeType: "image/png",
      })),
    ],
  });
}

'''
    if upload_anchor not in st:
        raise SystemExit("seed image upload anchor not found")
    if call_anchor not in st:
        raise SystemExit("seed ensureRequestCards call anchor not found")
    if fn_anchor not in st:
        raise SystemExit("seedIosScreenshotFixture fn anchor not found")
    if "launch-chart-2.png" not in st:
        st = st.replace(upload_anchor, upload_anchor + upload_extra, 1)
    if "ensureImageStackMessage(" not in st:
        st = st.replace(call_anchor, call_anchor + call_extra, 1)
    if "async function ensureImageStackMessage(" not in st:
        st = st.replace(fn_anchor, fn_def + fn_anchor, 1)
    seed.write_text(st)
    print("seed ensureImageStackMessage + mimeType patched")
else:
    raise SystemExit("seed image stack map not found")

# Settings / thread Maestro YAML lives in e2e-harness/overlays/ and is applied by
# apply-e2e-flow-overlays.py — do not needle-rewrite those flows here.
