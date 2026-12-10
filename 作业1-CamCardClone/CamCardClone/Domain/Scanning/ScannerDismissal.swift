/// 扫描页与确认表单之间的关闭规则（纯逻辑，可在无 UIKit 的平台上回归）。
///
/// 识别成功（已产出结构化字段）时，确认表单的关闭（保存或取消）都结束本次扫描流程；
/// 去向由调用方决定：保存 → 新名片详情（Week 7 审核反馈 A-5 / B #4），取消 → 名片夹。
/// 识别失败后转「手动录入」时，表单关闭同样结束扫描（T20：取消后名片夹仍为空）。
/// 识别失败且没有打开表单时，扫描页必须保留，供用户重试或改用手动录入。
/// 当前 `ScannerView` 用 item 驱动的 sheet 直接处理该状态；本规则保留给无 UI 的回归与文档。
public enum ScannerDismissal {
    public static func shouldCloseScannerAfterEdit(sessionReady: Bool, isManualEntry: Bool) -> Bool {
        sessionReady || isManualEntry
    }
}
