#!/usr/bin/env python3
"""Seed the Fixture Gmail connection idempotently (code-only, idempotent).

The Integrations screen marks a catalog app connected only when a connection row has
`connectorId === item.connectorId` and `provider === item.slug`, compared exactly. The offline
Composio catalog lists Gmail as slug "GMAIL" (and the app stores `item.slug` when a person
connects). Upstream moved the screenshot seed out of `cli/` into `screenshots/` and dropped the
Fixture Gmail Connection row; inject it idempotently right after `ensureMcpServer(...)`.
"""
import pathlib
import sys

path = pathlib.Path(sys.argv[1]) / "packages/testkit/src/screenshots/ios-screenshot-seed.ts"
t = path.read_text()
if 'displayName: "Fixture Gmail"' in t:
    print("seed connection already includes Fixture Gmail")
    raise SystemExit(0)

anchor = "    await ensureMcpServer(db.prisma, { ...me, botIds: [researcher.id, writer.id] });\n"
if anchor not in t:
    raise SystemExit("seed ensureMcpServer needle missing")

snippet = '''    const gmailConnection = await db.prisma.connection.findFirst({
      where: {
        spaceId: me.spaceId,
        userId: me.userId,
        connectorId: "composio",
        provider: "GMAIL",
        status: "connected",
      },
      select: { id: true },
    });
    if (!gmailConnection) {
      await db.prisma.connection.create({
        data: {
          spaceId: me.spaceId,
          userId: me.userId,
          connectorId: "composio",
          provider: "GMAIL",
          displayName: "Fixture Gmail",
          status: "connected",
        },
      });
    }
'''
path.write_text(t.replace(anchor, anchor + snippet, 1))
print("seed connection now injects Fixture Gmail (provider GMAIL)")
