/**
 * 深色模式常量
 * 提供深色模式下的颜色配置
 */

export class DarkModeConstants {
  // 背景色
  static readonly BACKGROUND_PRIMARY_LIGHT = '#FFFFFF';
  static readonly BACKGROUND_PRIMARY_DARK = '#000000';
  static readonly BACKGROUND_SECONDARY_LIGHT = '#F8F9FA';
  static readonly BACKGROUND_SECONDARY_DARK = '#1A1A1A';
  static readonly BACKGROUND_CARD_LIGHT = '#FFFFFF';
  static readonly BACKGROUND_CARD_DARK = '#262626';

  // 文字颜色
  static readonly TEXT_PRIMARY_LIGHT = '#000000';
  static readonly TEXT_PRIMARY_DARK = '#FFFFFF';
  static readonly TEXT_SECONDARY_LIGHT = '#666666';
  static readonly TEXT_SECONDARY_DARK = '#A6A6A6';
  static readonly TEXT_TERTIARY_LIGHT = '#999999';
  static readonly TEXT_TERTIARY_DARK = '#737373';

  // 分隔线颜色
  static readonly DIVIDER_LIGHT = '#E8E8E8';
  static readonly DIVIDER_DARK = '#404040';

  // 输入框颜色
  static readonly INPUT_BG_LIGHT = '#F5F5F5';
  static readonly INPUT_BG_DARK = '#333333';
  static readonly INPUT_TEXT_LIGHT = '#000000';
  static readonly INPUT_TEXT_DARK = '#FFFFFF';
  static readonly INPUT_PLACEHOLDER_LIGHT = '#999999';
  static readonly INPUT_PLACEHOLDER_DARK = '#737373';

  // 按钮颜色（普通按钮，不影响主题色按钮）
  static readonly BUTTON_BG_LIGHT = '#F0F0F0';
  static readonly BUTTON_BG_DARK = '#333333';
  static readonly BUTTON_TEXT_LIGHT = '#333333';
  static readonly BUTTON_TEXT_DARK = '#FFFFFF';

  // 对话框颜色
  static readonly DIALOG_BG_LIGHT = '#FFFFFF';
  static readonly DIALOG_BG_DARK = '#1F1F1F';
  static readonly DIALOG_TITLE_LIGHT = '#000000';
  static readonly DIALOG_TITLE_DARK = '#FFFFFF';
  static readonly DIALOG_TEXT_LIGHT = '#333333';
  static readonly DIALOG_TEXT_DARK = '#E0E0E0';

  // 标题栏图标颜色
  static readonly ICON_PRIMARY_LIGHT = '#FFFFFF';
  static readonly ICON_PRIMARY_DARK = '#FFFFFF';
  static readonly ICON_SECONDARY_LIGHT = '#666666';
  static readonly ICON_SECONDARY_DARK = '#A6A6A6';

  /**
   * 获取背景色（主要）
   * @param isDarkMode 是否为深色模式
   * @returns 背景色
   */
  static getBackgroundPrimary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.BACKGROUND_PRIMARY_DARK : DarkModeConstants.BACKGROUND_PRIMARY_LIGHT;
  }

  /**
   * 获取背景色（次要）
   * @param isDarkMode 是否为深色模式
   * @returns 背景色
   */
  static getBackgroundSecondary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.BACKGROUND_SECONDARY_DARK : DarkModeConstants.BACKGROUND_SECONDARY_LIGHT;
  }

  /**
   * 获取卡片背景色
   * @param isDarkMode 是否为深色模式
   * @returns 背景色
   */
  static getBackgroundCard(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.BACKGROUND_CARD_DARK : DarkModeConstants.BACKGROUND_CARD_LIGHT;
  }

  /**
   * 获取主文字颜色
   * @param isDarkMode 是否为深色模式
   * @returns 文字颜色
   */
  static getTextPrimary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.TEXT_PRIMARY_DARK : DarkModeConstants.TEXT_PRIMARY_LIGHT;
  }

  /**
   * 获取次要文字颜色
   * @param isDarkMode 是否为深色模式
   * @returns 文字颜色
   */
  static getTextSecondary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.TEXT_SECONDARY_DARK : DarkModeConstants.TEXT_SECONDARY_LIGHT;
  }

  /**
   * 获取第三级文字颜色
   * @param isDarkMode 是否为深色模式
   * @returns 文字颜色
   */
  static getTextTertiary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.TEXT_TERTIARY_DARK : DarkModeConstants.TEXT_TERTIARY_LIGHT;
  }

  /**
   * 获取分隔线颜色
   * @param isDarkMode 是否为深色模式
   * @returns 分隔线颜色
   */
  static getDivider(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.DIVIDER_DARK : DarkModeConstants.DIVIDER_LIGHT;
  }

  /**
   * 获取输入框背景色
   * @param isDarkMode 是否为深色模式
   * @returns 输入框背景色
   */
  static getInputBackground(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.INPUT_BG_DARK : DarkModeConstants.INPUT_BG_LIGHT;
  }

  /**
   * 获取输入框文字颜色
   * @param isDarkMode 是否为深色模式
   * @returns 输入框文字颜色
   */
  static getInputText(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.INPUT_TEXT_DARK : DarkModeConstants.INPUT_TEXT_LIGHT;
  }

  /**
   * 获取输入框占位符颜色
   * @param isDarkMode 是否为深色模式
   * @returns 输入框占位符颜色
   */
  static getInputPlaceholder(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.INPUT_PLACEHOLDER_DARK : DarkModeConstants.INPUT_PLACEHOLDER_LIGHT;
  }

  /**
   * 获取对话框背景色
   * @param isDarkMode 是否为深色模式
   * @returns 对话框背景色
   */
  static getDialogBackground(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.DIALOG_BG_DARK : DarkModeConstants.DIALOG_BG_LIGHT;
  }

  /**
   * 获取对话框标题颜色
   * @param isDarkMode 是否为深色模式
   * @returns 对话框标题颜色
   */
  static getDialogTitle(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.DIALOG_TITLE_DARK : DarkModeConstants.DIALOG_TITLE_LIGHT;
  }

  /**
   * 获取对话框文字颜色
   * @param isDarkMode 是否为深色模式
   * @returns 对话框文字颜色
   */
  static getDialogText(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.DIALOG_TEXT_DARK : DarkModeConstants.DIALOG_TEXT_LIGHT;
  }

  /**
   * 获取图标颜色（主要）
   * @param isDarkMode 是否为深色模式
   * @returns 图标颜色
   */
  static getIconPrimary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.ICON_PRIMARY_DARK : DarkModeConstants.ICON_PRIMARY_LIGHT;
  }

  /**
   * 获取图标颜色（次要）
   * @param isDarkMode 是否为深色模式
   * @returns 图标颜色
   */
  static getIconSecondary(isDarkMode: boolean): string {
    return isDarkMode ? DarkModeConstants.ICON_SECONDARY_DARK : DarkModeConstants.ICON_SECONDARY_LIGHT;
  }
}

