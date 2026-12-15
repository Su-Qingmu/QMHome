/**
 * 全局设计令牌（Design Token）
 *
 * - 颜色一律通过资源引用（$r），深色模式由 resources/dark/element/color.json 自动覆盖
 * - 圆角 / 间距 / 阴影集中管理，保证多页面视觉一致
 * - 禁止在页面里硬编码颜色与尺寸，统一从这里取
 */

/** 构造品牌线性渐变（科技蓝 → 翡翠绿） */
function buildBrandGradient(): LinearGradient {
  const colors: Array<[ResourceColor, number]> = [];
  colors.push([$r('app.color.brand_gradient_start'), 0.0]);
  colors.push([$r('app.color.brand_gradient_end'), 1.0]);
  const gradient: LinearGradient = {
    angle: 135,
    colors: colors
  };
  return gradient;
}

/** 构造卡片阴影 */
function buildCardShadow(): ShadowOptions {
  const shadow: ShadowOptions = {
    radius: 14,
    color: $r('app.color.shadow_soft'),
    offsetX: 0,
    offsetY: 4
  };
  return shadow;
}

/** 构造悬浮卡片阴影（按压/聚焦态） */
function buildFloatingShadow(): ShadowOptions {
  const shadow: ShadowOptions = {
    radius: 20,
    color: $r('app.color.shadow_strong'),
    offsetX: 0,
    offsetY: 8
  };
  return shadow;
}

const BRAND_GRADIENT_VALUE: LinearGradient = buildBrandGradient();
const CARD_SHADOW_VALUE: ShadowOptions = buildCardShadow();
const FLOATING_SHADOW_VALUE: ShadowOptions = buildFloatingShadow();

/** 全局主题令牌 */
export class AppTheme {
  /** 页面级背景 */
  static readonly PAGE_BG: ResourceColor = $r('app.color.page_background');
  /** 卡片背景 */
  static readonly CARD_BG: ResourceColor = $r('app.color.card_background');
  /** 次级卡片背景（状态胶囊等） */
  static readonly CARD_BG_ALT: ResourceColor = $r('app.color.card_background_alt');
  /** 主文字色 */
  static readonly TEXT_PRIMARY: ResourceColor = $r('app.color.text_primary');
  /** 次文字色 */
  static readonly TEXT_SECONDARY: ResourceColor = $r('app.color.text_secondary');
  /** 弱文字色 */
  static readonly TEXT_TERTIARY: ResourceColor = $r('app.color.text_tertiary');
  /** 品牌蓝（主色） */
  static readonly BRAND_BLUE: ResourceColor = $r('app.color.brand_blue');
  /** 品牌绿（辅色 / 在线态） */
  static readonly BRAND_GREEN: ResourceColor = $r('app.color.brand_green');
  /** 分割线 */
  static readonly DIVIDER: ResourceColor = $r('app.color.divider_color');
  /** 在线状态色 */
  static readonly STATUS_ONLINE: ResourceColor = $r('app.color.status_online');
  /** 离线状态色 */
  static readonly STATUS_OFFLINE: ResourceColor = $r('app.color.status_offline');
  /** 警告状态色 */
  static readonly STATUS_WARNING: ResourceColor = $r('app.color.status_warning');
  /** 异常状态色 */
  static readonly STATUS_ERROR: ResourceColor = $r('app.color.status_error');
  /** 标签胶囊背景 */
  static readonly CHIP_BG: ResourceColor = $r('app.color.chip_background');
  /** 底部导航栏背景 */
  static readonly TAB_BAR_BG: ResourceColor = $r('app.color.tab_bar_background');
  /** 图标底衬背景 */
  static readonly ICON_TILE_BG: ResourceColor = $r('app.color.icon_tile_background');
  /** 品牌色之上的前景色 */
  static readonly ON_BRAND: ResourceColor = $r('app.color.on_brand');
  /** 品牌色之上的弱前景色 */
  static readonly ON_BRAND_MUTED: ResourceColor = $r('app.color.on_brand_muted');

  /** 小圆角 */
  static readonly RADIUS_SM: number = 8;
  /** 中圆角 */
  static readonly RADIUS_MD: number = 14;
  /** 大圆角 */
  static readonly RADIUS_LG: number = 18;
  /** 超大圆角（头部卡片） */
  static readonly RADIUS_XL: number = 24;
  /** 胶囊圆角 */
  static readonly RADIUS_PILL: number = 999;

  /** 极小间距 */
  static readonly SPACE_XS: number = 4;
  /** 小间距 */
  static readonly SPACE_SM: number = 8;
  /** 中间距 */
  static readonly SPACE_MD: number = 12;
  /** 大间距 */
  static readonly SPACE_LG: number = 16;
  /** 特大间距 */
  static readonly SPACE_XL: number = 24;

  /** 品牌渐变 */
  static readonly BRAND_GRADIENT: LinearGradient = BRAND_GRADIENT_VALUE;
  /** 卡片阴影 */
  static readonly CARD_SHADOW: ShadowOptions = CARD_SHADOW_VALUE;
  /** 悬浮阴影 */
  static readonly FLOATING_SHADOW: ShadowOptions = FLOATING_SHADOW_VALUE;
}
