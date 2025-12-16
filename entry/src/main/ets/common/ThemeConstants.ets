/**
 * 主题常量
 * 提供全局主题颜色访问
 */

import { ThemeService } from '../service/ThemeService';
import { AutoBackupService } from '../service/AutoBackupService';
import { ThemeColor } from '../model/DataModels';

/**
 * 主题常量管理类
 */
export class ThemeConstants {
  private static currentTheme: ThemeColor | null = null;
  private static lastUpdateTime: number = 0;
  private static readonly CACHE_DURATION = 100; // 缓存有效期100ms

  /**
   * 获取当前主题
   */
  public static getCurrentTheme(): ThemeColor {
    const now = Date.now();
    
    // 如果缓存过期或不存在，重新加载
    if (!ThemeConstants.currentTheme || (now - ThemeConstants.lastUpdateTime) > ThemeConstants.CACHE_DURATION) {
      const autoBackupService = AutoBackupService.getInstance();
      const settings = autoBackupService.getSettings();
      const themeId = settings?.themeColorId || 'red';
      
      const themeService = ThemeService.getInstance();
      ThemeConstants.currentTheme = themeService.getThemeById(themeId) || themeService.getDefaultTheme();
      ThemeConstants.lastUpdateTime = now;
      
      console.info('ThemeConstants: 加载主题 -', ThemeConstants.currentTheme.name, ThemeConstants.currentTheme.primaryColor);
    }
    
    return ThemeConstants.currentTheme;
  }

  /**
   * 设置当前主题
   */
  public static setCurrentTheme(theme: ThemeColor) {
    ThemeConstants.currentTheme = theme;
    ThemeConstants.lastUpdateTime = Date.now();
    console.info('ThemeConstants: 设置主题 -', theme.name, theme.primaryColor);
  }

  /**
   * 强制刷新主题（清除缓存）
   */
  public static refreshTheme(): void {
    ThemeConstants.currentTheme = null;
    ThemeConstants.lastUpdateTime = 0;
    console.info('ThemeConstants: 刷新主题缓存');
  }

  /**
   * 获取主色调
   */
  public static getPrimaryColor(): string {
    return ThemeConstants.getCurrentTheme().primaryColor;
  }

  /**
   * 获取强调色
   */
  public static getAccentColor(): string {
    return ThemeConstants.getCurrentTheme().accentColor;
  }

  /**
   * 获取背景色
   */
  public static getBackgroundColor(): string {
    return ThemeConstants.getCurrentTheme().backgroundColor;
  }

  /**
   * 获取文字色
   */
  public static getTextColor(): string {
    return ThemeConstants.getCurrentTheme().textColor;
  }

  /**
   * 获取浅色背景色（主题色的浅色版本）
   * 通过颜色混合创建柔和的背景色
   */
  public static getLightBackgroundColor(): string {
    const primaryColor = ThemeConstants.getPrimaryColor();
    
    // 根据不同的主题色返回对应的浅色背景
    const lightColorMap: Record<string, string> = {
      '#F5222D': '#FFF1F0',  // 红色 → 浅红
      '#FA8C16': '#FFF7E6',  // 橙色 → 浅橙
      '#FAAD14': '#FFFBE6',  // 金色 → 浅金
      '#52C41A': '#F6FFED',  // 绿色 → 浅绿
      '#13C2C2': '#E6FFFB',  // 青色 → 浅青
      '#1890FF': '#E6F7FF',  // 蓝色 → 浅蓝
      '#2F54EB': '#F0F5FF',  // 深蓝 → 浅深蓝
      '#722ED1': '#F9F0FF',  // 紫色 → 浅紫
      '#EB2F96': '#FFF0F6',  // 洋红 → 浅洋红
    };
    
    // 如果有预定义的浅色，使用预定义的；否则生成一个
    if (lightColorMap[primaryColor]) {
      return lightColorMap[primaryColor];
    }
    
    // 降级方案：使用透明度
    return primaryColor + '26';  // 15%透明度
  }
}

