/**
 * 运行时权限申请助手
 * ACCESS_BLUETOOTH 为 user_grant 权限，使用 BLE 功能前需动态申请
 */
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PermHelper';

/**
 * 申请蓝牙权限（ohos.permission.ACCESS_BLUETOOTH）
 * @returns 是否授权成功
 */
export async function ensureBluetoothPermission(context: Context): Promise<boolean> {
  const permissions: Array<Permissions> = ['ohos.permission.ACCESS_BLUETOOTH'];
  try {
    const atManager = abilityAccessCtrl.createAtManager();
    const result = await atManager.requestPermissionsFromUser(context, permissions);
    if (result.authResults.length > 0 && result.authResults[0] === 0) {
      hilog.info(0x0000, TAG, '蓝牙权限已授权');
      return true;
    }
    hilog.warn(0x0000, TAG, '蓝牙权限被拒绝');
    return false;
  } catch (error) {
    const errMsg = error instanceof Error ? error.message : JSON.stringify(error);
    hilog.error(0x0000, TAG, '蓝牙权限申请失败: %{public}s', errMsg);
    return false;
  }
}
