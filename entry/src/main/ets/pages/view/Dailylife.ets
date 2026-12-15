// view/Dailylife.ets
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppTheme } from '../../tools/Theme';
import { prefUtil, PrefKeys } from '../../tools/PreferencesUtil';

/** 场景卡片数据模型 */
class SceneCardItem {
  /** 唯一标识 */
  key: string;
  /** 场景图标 */
  icon: Resource;
  /** 场景名称 */
  title: string;
  /** 使用量说明 */
  usage: string;

  constructor(key: string, icon: Resource, title: string, usage: string) {
    this.key = key;
    this.icon = icon;
    this.title = title;
    this.usage = usage;
  }
}

@Entry
@Component
export default struct Dailylife {
  /** 已展开显示的卡片数量（入场动画错峰） */
  @State revealCount: number = 0;
  /** 当前按压态卡片标识 */
  @State pressedKey: string = '';
  /** 拖拽过程中跟随手指的卡片 */
  @State draggingItem: SceneCardItem = new SceneCardItem('none', $r('app.media.ic_scene_home'), '', '');
  /** 场景列表（顺序可拖拽调整） */
  @State scenes: SceneCardItem[] = [
    new SceneCardItem('away', $r('app.media.ic_light_on'), '离家 · 回家', '大量用户都在使用'),
    new SceneCardItem('light', $r('app.media.ic_indoors'), '灯全关 · 人来灯亮', '大量用户都在使用'),
    new SceneCardItem('movie', $r('app.media.ic_projector'), '氛围 · 观影', '70万人已使用'),
    new SceneCardItem('air', $r('app.media.ic_leaf'), '结束运动 · 空气净化', '58万人已使用'),
    new SceneCardItem('laundry', $r('app.media.ic_somkebell'), '洗衣完成 · 不错过门铃', '1万人已使用'),
    new SceneCardItem('leak', $r('app.media.ic_humidity'), '漏水提醒 · 门窗提醒', '27万人已使用')
  ];

  aboutToAppear(): void {
    this.restoreOrder();
    for (let i = 1; i <= this.scenes.length; i++) {
      setTimeout(() => {
        this.revealCount = i;
      }, 60 * i);
    }
  }

  /** 跳转场景自动化配置页 */
  private gotoSceneConfig(): void {
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/SceneConfig'
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, 'Dailylife', '跳转场景配置页失败: %{public}s', JSON.stringify(err));
    });
  }

  /** 跳转设备配对引导页 */
  private gotoDevicePairing(): void {
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/DevicePairing'
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, 'Dailylife', '跳转配对引导页失败: %{public}s', JSON.stringify(err));
    });
  }

  /** 恢复上次拖拽保存的场景顺序 */
  private async restoreOrder(): Promise<void> {
    const saved = await prefUtil.getString(PrefKeys.SCENE_ORDER, '');
    if (saved.length === 0) {
      return;
    }
    let keys: string[] = [];
    try {
      keys = JSON.parse(saved) as string[];
    } catch (error) {
      hilog.warn(0x0000, 'Dailylife', '场景排序缓存解析失败，使用默认顺序');
      return;
    }
    const sorted: SceneCardItem[] = [];
    for (const key of keys) {
      const found = this.scenes.find((item: SceneCardItem) => item.key === key);
      if (found !== undefined) {
        sorted.push(found);
      }
    }
    for (const item of this.scenes) {
      if (!keys.includes(item.key)) {
        sorted.push(item);
      }
    }
    this.scenes = sorted;
  }

  /** 保存当前场景顺序 */
  private async saveOrder(): Promise<void> {
    const keys: string[] = this.scenes.map((item: SceneCardItem) => item.key);
    await prefUtil.setString(PrefKeys.SCENE_ORDER, JSON.stringify(keys));
  }

  /** 把 itemIndex 处的卡片移动到 insertIndex */
  private moveItem(itemIndex: number, insertIndex: number): void {
    if (itemIndex === insertIndex || itemIndex < 0 || insertIndex < 0) {
      return;
    }
    if (itemIndex >= this.scenes.length || insertIndex > this.scenes.length) {
      return;
    }
    const list: SceneCardItem[] = this.scenes.slice();
    const moved: SceneCardItem = list[itemIndex];
    list.splice(itemIndex, 1);
    list.splice(insertIndex, 0, moved);
    this.scenes = list;
  }

  /** 拖拽落位：交换数组位置并保存排序 */
  private handleItemDrop(event: ItemDragInfo, itemIndex: number, insertIndex: number,
    isSuccess: boolean): void {
    if (!isSuccess || insertIndex >= this.scenes.length) {
      return;
    }
    this.moveItem(itemIndex, insertIndex);
    this.saveOrder();
  }

  /** 拖拽过程中跟随手指的预览卡片 */
  @Builder
  dragPreviewCard() {
    Column() {
      Row() {
        Image(this.draggingItem.icon)
          .width(30)
          .height(30)
          .fillColor(AppTheme.BRAND_BLUE)
          .draggable(false)
      }
      .width(52)
      .height(52)
      .borderRadius(AppTheme.RADIUS_MD)
      .backgroundColor(AppTheme.ICON_TILE_BG)
      .justifyContent(FlexAlign.Center)

      Text(this.draggingItem.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppTheme.TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 8 })
    }
    .width(150)
    .padding(12)
    .borderRadius(AppTheme.RADIUS_LG)
    .backgroundColor(AppTheme.CARD_BG)
    .shadow(AppTheme.FLOATING_SHADOW)
  }

  /** 卡片入场透明度 */
  private cardOpacity(index: number): number {
    return index < this.revealCount ? 1 : 0;
  }

  /** 卡片入场位移 */
  private cardOffset(index: number): number {
    return index < this.revealCount ? 0 : 18;
  }

  /** 按压反馈处理 */
  private handleTouch(key: string, event: TouchEvent): void {
    if (event.type === TouchType.Down) {
      this.pressedKey = key;
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.pressedKey = '';
    }
  }

  /** 场景卡片 */
  @Builder
  sceneCard(item: SceneCardItem, index: number) {
    Column() {
      Column() {
        Row() {
          Row() {
            Image(item.icon)
              .width(24)
              .height(24)
              .fillColor(AppTheme.BRAND_BLUE)
              .draggable(false)
          }
          .width(44)
          .height(44)
          .borderRadius(AppTheme.RADIUS_MD)
          .backgroundColor(AppTheme.ICON_TILE_BG)
          .justifyContent(FlexAlign.Center)

          Blank()

          Image($r('app.media.ic_arrow_right'))
            .width(16)
            .height(16)
            .fillColor(AppTheme.TEXT_TERTIARY)
            .draggable(false)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(item.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT_PRIMARY)
          .margin({ top: AppTheme.SPACE_MD })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(item.usage)
          .fontSize(12)
          .fontColor(AppTheme.TEXT_TERTIARY)
          .margin({ top: AppTheme.SPACE_XS })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(14)
      .borderRadius(AppTheme.RADIUS_LG)
      .backgroundColor(AppTheme.CARD_BG)
      .shadow(AppTheme.CARD_SHADOW)
    }
    .width('100%')
    .scale({ x: this.pressedKey === item.key ? 0.96 : 1, y: this.pressedKey === item.key ? 0.96 : 1 })
    .opacity(this.cardOpacity(index))
    .translate({ y: this.cardOffset(index) })
    .animation({ duration: 220, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      this.handleTouch(item.key, event);
    })
    .onClick(() => {
      this.gotoSceneConfig();
    })
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Column() {
          Text('探索 我的智能')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT_PRIMARY)
          Text('一键切换场景，设备联动执行')
            .fontSize(12)
            .fontColor(AppTheme.TEXT_TERTIARY)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Image($r('app.media.ic_more'))
            .width(20)
            .height(20)
            .fillColor(AppTheme.TEXT_SECONDARY)
        }
        .width(38)
        .height(38)
        .borderRadius(AppTheme.RADIUS_PILL)
        .backgroundColor(AppTheme.CARD_BG)
        .shadow(AppTheme.CARD_SHADOW)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.gotoDevicePairing();
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: 20, right: 20, top: 16, bottom: 12 })

      // 主内容区域
      Scroll() {
        Column() {
          Row() {
            Text('推荐场景')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.TEXT_PRIMARY)
            Blank()
            Text('长按可拖动排序')
              .fontSize(11)
              .fontColor(AppTheme.TEXT_TERTIARY)
          }
          .width('100%')
          .margin({ bottom: 12 })

          Grid() {
            ForEach(this.scenes, (item: SceneCardItem, index: number) => {
              GridItem() {
                this.sceneCard(item, index)
              }
            }, (item: SceneCardItem) => item.key)
          }
          .columnsTemplate('1fr 1fr')
          .rowsGap(12)
          .columnsGap(12)
          .width('100%')
          .editMode(true)
          .supportAnimation(true)
          .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
            if (itemIndex >= 0 && itemIndex < this.scenes.length) {
              this.draggingItem = this.scenes[itemIndex];
            }
            return this.dragPreviewCard();
          })
          .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number,
            isSuccess: boolean) => {
            this.handleItemDrop(event, itemIndex, insertIndex, isSuccess);
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
