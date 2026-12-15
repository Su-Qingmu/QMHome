// components/TcpConnectPanel.ets — 可复用 TCP 连接面板
// 封装 IP/端口输入、连接/断开按钮与状态展示，统一管理连接状态
// 地址与端口通过 Preferences 持久化，下次进入自动回填
import { Server, TcpState } from '../../tools/server';
import { prefUtil, PrefKeys } from '../../tools/PreferencesUtil';
import { AppTheme } from '../../tools/Theme';

@Component
export struct TcpConnectPanel {
  server: Server = new Server(); // 由父组件传入
  onConnected: () => void = () => {
  };
  onDisconnected: () => void = () => {
  };
  @State statusText: string = TcpState.DISCONNECTED;
  @State addressInput: string = '';
  @State portInput: string = '';

  aboutToAppear(): void {
    this.server.setOnStatusChange((status: string) => {
      this.statusText = status;
      if (status === TcpState.CONNECTED) {
        this.onConnected();
      } else if (status === TcpState.DISCONNECTED || status.startsWith(TcpState.ERROR)) {
        this.onDisconnected();
      }
    });
    this.statusText = this.server.connectionStatus;
    this.loadSavedEndpoint();
  }

  aboutToDisappear(): void {
    this.server.setOnStatusChange(null);
  }

  /** 回填上次使用的地址与端口 */
  private async loadSavedEndpoint(): Promise<void> {
    const addr = await prefUtil.getString(PrefKeys.TCP_ADDRESS, '');
    const port = await prefUtil.getNumber(PrefKeys.TCP_PORT, 0);
    if (addr) {
      this.addressInput = addr;
    }
    if (port > 0) {
      this.portInput = port.toString();
    }
  }

  /** 记住本次使用的地址与端口 */
  private async saveEndpoint(address: string, port: number): Promise<void> {
    await prefUtil.setString(PrefKeys.TCP_ADDRESS, address);
    await prefUtil.setNumber(PrefKeys.TCP_PORT, port);
  }

  private connect(): void {
    const port = parseInt(this.portInput, 10);
    if (!this.addressInput || isNaN(port)) {
      this.statusText = TcpState.ERROR + ': 请输入IP和端口';
      return;
    }
    this.saveEndpoint(this.addressInput, port);
    this.server.TCPServer(this.addressInput, port);
  }

  private disconnect(): void {
    this.server.disconnect();
  }

  private isConnectedNow(): boolean {
    return this.statusText === TcpState.CONNECTED;
  }

  build() {
    Column() {
      Row() {
        Row()
          .width(10)
          .height(10)
          .borderRadius(5)
          .backgroundColor(this.isConnectedNow() ? AppTheme.STATUS_ONLINE : AppTheme.STATUS_OFFLINE)
          .margin({ right: 8 })

        Text('连接状态')
          .fontSize(14)
          .fontColor(AppTheme.TEXT_PRIMARY)

        Blank()

        Text(this.statusText)
          .fontSize(13)
          .fontColor(this.isConnectedNow() ? AppTheme.STATUS_ONLINE : AppTheme.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        TextInput({ placeholder: 'IP 地址' })
          .layoutWeight(3)
          .height(40)
          .fontSize(14)
          .backgroundColor(AppTheme.CARD_BG_ALT)
          .borderRadius(AppTheme.RADIUS_SM)
          .onChange((value: string) => {
            this.addressInput = value;
          })

        TextInput({ placeholder: '端口' })
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .backgroundColor(AppTheme.CARD_BG_ALT)
          .borderRadius(AppTheme.RADIUS_SM)
          .margin({ left: 8 })
          .onChange((value: string) => {
            this.portInput = value;
          })
      }
      .width('100%')

      if (this.isConnectedNow()) {
        Button('断开连接')
          .width('100%')
          .height(40)
          .fontSize(14)
          .margin({ top: 12 })
          .backgroundColor(AppTheme.STATUS_ERROR)
          .fontColor(Color.White)
          .borderRadius(AppTheme.RADIUS_SM)
          .onClick(() => {
            this.disconnect();
          })
      } else {
        Button('连接')
          .width('100%')
          .height(40)
          .fontSize(14)
          .margin({ top: 12 })
          .backgroundColor(AppTheme.BRAND_BLUE)
          .fontColor(Color.White)
          .borderRadius(AppTheme.RADIUS_SM)
          .onClick(() => {
            this.connect();
          })
      }
    }
    .padding(16)
    .backgroundColor(AppTheme.CARD_BG)
    .borderRadius(AppTheme.RADIUS_LG)
    .shadow(AppTheme.CARD_SHADOW)
    .width('100%')
  }
}
