// Installed only in the temporary iOS simulator review bundle by sim-screens.sh.
import * as SplashScreen from "expo-splash-screen";
import { useEffect } from "react";
import { Settings, Text, View } from "react-native";
import { frontDeskLedgerTasks } from "../lib/ledger-tasks";
import { useMobileTokens } from "../lib/native/native";
import { publicHelperCaption } from "../lib/thread/duet-status";
import { AvatarReviewGallery as OriginalGallery } from "./avatar-review-gallery-base";
import { ThreadWorkingFooter } from "./thread/thread-list-controls";

const actions = ["搜索 示例", "读文件 示例", "写文件 示例", "用连接的应用 示例", "正在处理"];

function HelperReview() {
  const tokens = useMobileTokens();
  useEffect(() => {
    void SplashScreen.hideAsync().catch(() => undefined);
  }, []);
  return (
    <View
      testID="helper-progress-review"
      style={{ flex: 1, backgroundColor: tokens.background, paddingTop: 88, paddingHorizontal: 18 }}
    >
      <Text style={{ color: tokens.foreground, fontWeight: "600", fontSize: 21 }}>
        助手任务 · 模拟器测试
      </Text>
      <Text style={{ color: tokens.mutedForeground, marginTop: 8, marginBottom: 20 }}>
        以下是同一个位置的五种状态
      </Text>
      {actions.map((action) => {
        const rows = frontDeskLedgerTasks(
          [
            {
              id: "review-task",
              status: "running",
              title: "示例任务",
              cardMessageId: "review-card",
              progress: `2/5 · 整理资料 · ${action}`,
              steps: [],
              createdAt: "2026-01-01T00:00:00Z",
            },
          ],
          "review-bot",
        );
        const caption = publicHelperCaption(rows, "review-bot");
        return (
          <ThreadWorkingFooter
            key={action}
            direct
            atBottom
            bots={[]}
            label="示例任务"
            runStatus="completed"
            helper={caption ? { key: caption.key, open: () => undefined } : undefined}
          />
        );
      })}
    </View>
  );
}

export function AvatarReviewGallery() {
  return Settings.get("RakazoHelperReview") === "enabled" ? <HelperReview /> : <OriginalGallery />;
}
