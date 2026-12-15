// DevicePairing.ets — 设备配对引导页（Phase 3.5）
// 三种添加方式：BLE 蓝牙配网 / 配对码绑定 / 手动输入 IP
// 已绑定设备列表支持解绑
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  PairedDevice,
  loadPairedDevices,
  addPairedDevice,
  removePairedDevice,
} from '../tools/AppModels';
import { AppTheme } from '../tools/Theme';

const TAG = 'DevicePairing';

@Entry
@Component
struct DevicePairing {
  @State pairedDevices: PairedDevice[] = [];
  @State pairCodeInput: string = '';
  @State manualName: string = '';
  @State manualAddress: string = '';
  @State manualPort: string = '';

  aboutToAppear(): void {
    this.refreshPairedDevices();
  }

  private async refreshPairedDevices(): Promise<void> {
    this.pairedDevices = await loadPairedDevices();
  }

  // ==================== 添加方式 ====================

  private gotoBleDiscovery(): void {
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/DeviceDiscovery'
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, TAG, '跳转设备发现页失败: %{public}s', JSON.stringify(err));
    });
  }

  private async bindByPairCode(): Promise<void> {
    const code = this.pairCodeInput.trim();
    if (!code) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入设备二维码上的配对码' });
      return;
    }
    const device = new PairedDevice();
    device.deviceId = code;
    device.name = '配对码设备 ' + code;
    device.source = 'paircode';
    device.boundAt = Date.now();
    const added = await addPairedDevice(device);
    this.getUIContext().getPromptAction().showToast({
      message: added ? '绑定成功' : '该设备已绑定过'
    });
    if (added) {
      this.pairCodeInput = '';
      this.refreshPairedDevices();
    }
  }

  private async bindManual(): Promise<void> {
    const port = parseInt(this.manualPort, 10);
    if (!this.manualName || !this.manualAddress || isNaN(port)) {
      this.getUIContext().getPromptAction().showToast({ message: '请完整输入设备名称、IP 和端口' });
      return;
    }
    const device = new PairedDevice();
    device.deviceId = this.manualAddress + ':' + port.toString();
    device.name = this.manualName;
    device.address = this.manualAddress;
    device.port = port;
    device.source = 'manual';
    device.boundAt = Date.now();
    const added = await addPairedDevice(device);
    this.getUIContext().getPromptAction().showToast({
      message: added ? '设备已添加' : '该设备已添加过'
    });
    if (added) {
      this.manualName = '';
      this.manualAddress = '';
      this.manualPort = '';
      this.refreshPairedDevices();
    }
  }

  private async unbind(device: PairedDevice): Promise<void> {
    await removePairedDevice(device.deviceId);
    this.refreshPairedDevices();
    this.getUIContext().getPromptAction().showToast({ message: '已解绑 ' + device.name });
  }

  // ==================== UI ====================

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })

        Text('添加设备')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(24)
      }
      .width('100%')
      .padding(16)

      Scroll() {
        Column() {
          // 方式一：BLE 配网
          Column() {
            Row() {
              Image($r('app.media.ic_link'))
                .width(32)
                .height(32)
                .margin({ right: 12 })

              Column() {
                Text('蓝牙配网 (BLE)')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.TEXT_PRIMARY)
                Text('扫描附近待配网设备，适合新设备首次接入')
                  .fontSize(12)
                  .fontColor($r('app.color.graphite_grey'))
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Image($r('app.media.ic_arrow_right'))
                .width(18)
                .height(18)
            }
            .width('100%')
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .onClick(() => {
            this.gotoBleDiscovery();
          })

          // 方式二：配对码绑定
          Column() {
            Row() {
              Image($r('app.media.ic_face'))
                .width(32)
                .height(32)
                .margin({ right: 12 })

              Column() {
                Text('扫码 / 配对码绑定')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.TEXT_PRIMARY)
                Text('使用系统相机扫描设备二维码，将配对码输入绑定')
                  .fontSize(12)
                  .fontColor($r('app.color.graphite_grey'))
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')

            Row() {
              TextInput({ placeholder: '输入设备配对码' })
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .onChange((value: string) => {
                  this.pairCodeInput = value;
                })

              Button('绑定')
                .fontSize(13)
                .height(36)
                .margin({ left: 8 })
                .backgroundColor(AppTheme.BRAND_GREEN)
                .onClick(() => {
                  this.bindByPairCode();
                })
            }
            .width('100%')
            .margin({ top: 12 })
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .margin({ top: 12 })

          // 方式三：手动输入
          Column() {
            Row() {
              Image($r('app.media.ic_sensor'))
                .width(32)
                .height(32)
                .margin({ right: 12 })

              Column() {
                Text('手动输入')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.TEXT_PRIMARY)
                Text('已知设备 IP 与端口时直接添加')
                  .fontSize(12)
                  .fontColor($r('app.color.graphite_grey'))
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')

            TextInput({ placeholder: '设备名称（如：客厅传感器）' })
              .height(40)
              .fontSize(14)
              .margin({ top: 12 })
              .onChange((value: string) => {
                this.manualName = value;
              })

            Row() {
              TextInput({ placeholder: 'IP 地址' })
                .layoutWeight(3)
                .height(40)
                .fontSize(14)
                .onChange((value: string) => {
                  this.manualAddress = value;
                })

              TextInput({ placeholder: '端口' })
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .margin({ left: 8 })
                .onChange((value: string) => {
                  this.manualPort = value;
                })
            }
            .width('100%')
            .margin({ top: 10 })

            Button('添加设备')
              .width('100%')
              .height(40)
              .fontSize(14)
              .margin({ top: 12 })
              .backgroundColor(AppTheme.BRAND_GREEN)
              .onClick(() => {
                this.bindManual();
              })
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .margin({ top: 12 })

          // 已绑定设备列表
          if (this.pairedDevices.length > 0) {
            Column() {
              Text('已绑定设备 (' + this.pairedDevices.length + ')')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .width('100%')

              ForEach(this.pairedDevices, (item: PairedDevice) => {
                Row() {
                  Column() {
                    Text(item.name)
                      .fontSize(15)
                      .fontColor(AppTheme.TEXT_PRIMARY)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(item.deviceId + ' · 来源 ' + item.source)
                      .fontSize(12)
                      .fontColor($r('app.color.graphite_grey'))
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Button('解绑')
                    .fontSize(13)
                    .height(30)
                    .backgroundColor(AppTheme.TEXT_SECONDARY)
                    .onClick(() => {
                      this.unbind(item);
                    })
                }
                .width('100%')
                .padding(12)
                .backgroundColor(AppTheme.PAGE_BG)
                .borderRadius(8)
                .margin({ top: 8 })
              }, (item: PairedDevice) => item.deviceId + item.boundAt.toString())
            }
            .padding(16)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
            .width('100%')
            .margin({ top: 12, bottom: 30 })
          }
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
