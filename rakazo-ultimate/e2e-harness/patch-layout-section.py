#!/usr/bin/env python3
"""The avatar-layout section: four flows, a hierarchy dump after each, a long-named bot (code-only, idempotent).

check-header-layout.py compares frames, which Maestro's selectors cannot, so each layout flow ends
at a rest state and the screenshot CLI saves `maestro hierarchy` (bounds included) for it:

  layout-bot -> layout-keyboard -> layout-long-name -> layout-group, in one app session
  (the first signs in; a later flow must not relaunch, the E2E store is memory only).

Seed: with E2E_LAYOUT_FIXTURES=1 the fixture account also owns a bot whose name is far longer than
the pill (RAKAZO_SCREENSHOT_LONGNAME_BOT_ID). Without it nothing else changes, so the v37 sections'
screens keep their bot list.
"""
import pathlib
import sys

SRC = pathlib.Path(sys.argv[1])
seed_path = SRC / "packages/testkit/src/screenshots/ios-screenshot-seed.ts"
cli_path = SRC / "packages/testkit/src/screenshots/ios-app-screenshots.ts"
FLOWS = ("bot", "keyboard", "long-name", "group")


def replace_once(text: str, old: str, new: str, what: str) -> str:
    if old not in text:
        raise SystemExit(f"layout patch: {what} needle missing")
    return text.replace(old, new, 1)


# ---- seed ---------------------------------------------------------------------------------------
seed = seed_path.read_text()
if "longNameBotId" in seed:
    print("seed already has the long-named bot")
else:
    seed = replace_once(
        seed,
        "  /** A bot whose thread shows the cards a bot sends when it needs something. */\n  cardsBotId: string;\n",
        "  /** A bot whose thread shows the cards a bot sends when it needs something. */\n  cardsBotId: string;\n"
        "  /** A bot with a name far longer than the header's pill (only with E2E_LAYOUT_FIXTURES=1). */\n"
        "  longNameBotId: string;\n",
        "fixture interface",
    )
    seed = replace_once(
        seed,
        "    // After the plan, since a bot only runs for an account with billing access.\n",
        "    const longNameBot =\n"
        '      process.env.E2E_LAYOUT_FIXTURES === "1"\n'
        "        ? await ensureBot(input.apiUrl, populated.headers, bots, {\n"
        '            name: "Professor Maximilian Alexander von Hohenzollern-Sigmaringen III",\n'
        '            title: "Long name",\n'
        '            description: "A bot whose name is longer than the chat header\'s pill.",\n'
        "          })\n"
        "        : undefined;\n"
        "    // After the plan, since a bot only runs for an account with billing access.\n",
        "bot creation",
    )
    seed = replace_once(
        seed,
        "      cardsBotId: support.id,\n    };",
        '      cardsBotId: support.id,\n      longNameBotId: longNameBot?.id ?? "",\n    };',
        "fixture return",
    )
    seed_path.write_text(seed)
    print("seed: long-named bot added")

# ---- screenshot CLI -----------------------------------------------------------------------------
cli = cli_path.read_text()
if "captureLayoutFlows" in cli:
    print("screenshot CLI already runs the layout flows")
    raise SystemExit(0)
if "dumpHierarchy" not in cli:
    raise SystemExit("layout patch: run patch-harness-hierarchy.py first")
cli = replace_once(
    cli,
    "        RAKAZO_SCREENSHOT_CARDS_BOT_ID: fixture.cardsBotId,\n",
    "        RAKAZO_SCREENSHOT_CARDS_BOT_ID: fixture.cardsBotId,\n"
    "        RAKAZO_SCREENSHOT_LONGNAME_BOT_ID: fixture.longNameBotId,\n",
    "fixture env",
)
cli = replace_once(
    cli,
    '      if (section.id === "thread-errors") {\n        await captureIosProviderLimitError(databaseUrl, botId, capture);\n      } else {',
    '      if (section.id === "thread-errors") {\n        await captureIosProviderLimitError(databaseUrl, botId, capture);\n'
    '      } else if (section.id === "avatar-layout") {\n'
    "        await captureLayoutFlows({ udid, outDir, work, env });\n"
    "      } else {",
    "section dispatch",
)
fn = '''
/**
 * The avatar-layout section: its flows run one after another in the same app session, and the
 * screen each ends on is saved as hierarchy-layout-<name>.json (bounds included) for
 * e2e-harness/check-header-layout.py. The first flow that fails stops the section (the later ones
 * continue from its screen), after its own hierarchy is saved.
 */
async function captureLayoutFlows(input: {
  udid: string;
  outDir: string;
  work: string;
  env: Record<string, string>;
}) {
  const { udid, outDir, work, env } = input;
  for (const name of %(flows)s) {
    try {
      await runProcess(
        "maestro",
        [
          "--udid",
          udid,
          "test",
          "--no-ansi",
          "--flatten-debug-output",
          "--debug-output",
          path.join(work, "debug"),
          "--test-output-dir",
          path.join(work, "out"),
          ...Object.entries(env).flatMap(([key, value]) => ["-e", `${key}=${value}`]),
          path.join(CATALOG_DIR, "flows", `layout-${name}.yaml`),
        ],
        process.env,
      );
    } finally {
      await dumpHierarchy(udid, path.join(outDir, `hierarchy-layout-${name}.json`));
    }
  }
}
''' % {"flows": "[" + ", ".join(f'"{f}"' for f in FLOWS) + "] as const"}
marker = "\nasync function captureSections("
cli = replace_once(cli, marker, fn + marker, "captureSections marker")
cli_path.write_text(cli)
print("screenshot CLI: avatar-layout flows + hierarchy dumps added")
