/**
 * 字体大小全局常量
 * 用于管理应用全局字体大小设置
 */

import { AutoBackupService } from '../service/AutoBackupService';

/**
 * 字体大小配置
 */
export interface FontSizeConfig {
  id: 'small' | 'medium' | 'large';
  name: string;
  baseSize: number;        // 基础字体大小
  titleSize: number;       // 标题字体大小
  headingSize: number;     // 大标题字体大小
  captionSize: number;     // 说明文字大小
  buttonSize: number;      // 按钮文字大小
}

/**
 * 字体大小常量管理类
 */
export class FontSizeConstants {
  // 缓存机制：防止频繁读取配置
  private static currentConfig: FontSizeConfig | null = null;
  private static lastUpdateTime: number = 0;
  private static readonly CACHE_DURATION = 100; // 缓存100毫秒

  /**
   * 预设字体大小配置
   */
  private static readonly FONT_SIZE_CONFIGS: Map<string, FontSizeConfig> = FontSizeConstants.initConfigs();

  /**
   * 初始化字体大小配置
   */
  private static initConfigs(): Map<string, FontSizeConfig> {
    const configs = new Map<string, FontSizeConfig>();
    
    const smallConfig: FontSizeConfig = {
      id: 'small',
      name: '小',
      baseSize: 13,
      titleSize: 16,
      headingSize: 20,
      captionSize: 11,
      buttonSize: 13
    };
    configs.set('small', smallConfig);
    
    const mediumConfig: FontSizeConfig = {
      id: 'medium',
      name: '中',
      baseSize: 14,
      titleSize: 18,
      headingSize: 22,
      captionSize: 12,
      buttonSize: 14
    };
    configs.set('medium', mediumConfig);
    
    const largeConfig: FontSizeConfig = {
      id: 'large',
      name: '大',
      baseSize: 16,
      titleSize: 20,
      headingSize: 24,
      captionSize: 14,
      buttonSize: 16
    };
    configs.set('large', largeConfig);
    
    return configs;
  }

  /**
   * 获取当前字体大小配置
   */
  static getCurrentConfig(): FontSizeConfig {
    const now = Date.now();
    
    // 如果缓存有效，直接返回
    if (FontSizeConstants.currentConfig && (now - FontSizeConstants.lastUpdateTime) < FontSizeConstants.CACHE_DURATION) {
      return FontSizeConstants.currentConfig;
    }

    // 从设置中读取
    try {
      const autoBackupService = AutoBackupService.getInstance();
      const settings = autoBackupService.getSettings();
      const fontSizeId = settings?.fontSize || 'medium';
      
      FontSizeConstants.currentConfig = FontSizeConstants.FONT_SIZE_CONFIGS.get(fontSizeId) || FontSizeConstants.FONT_SIZE_CONFIGS.get('medium')!;
      FontSizeConstants.lastUpdateTime = now;
      
      return FontSizeConstants.currentConfig;
    } catch (error) {
      console.error('获取字体大小配置失败:', error);
      return FontSizeConstants.FONT_SIZE_CONFIGS.get('medium')!;
    }
  }

  /**
   * 设置当前字体大小配置
   */
  static setCurrentConfig(fontSizeId: 'small' | 'medium' | 'large') {
    const config = FontSizeConstants.FONT_SIZE_CONFIGS.get(fontSizeId);
    if (config) {
      FontSizeConstants.currentConfig = config;
      FontSizeConstants.lastUpdateTime = Date.now();
    }
  }

  /**
   * 刷新字体大小配置（强制重新读取）
   */
  static refreshConfig() {
    FontSizeConstants.lastUpdateTime = 0;
    FontSizeConstants.getCurrentConfig();
  }

  /**
   * 获取基础字体大小
   */
  static getBaseSize(): number {
    return FontSizeConstants.getCurrentConfig().baseSize;
  }

  /**
   * 获取标题字体大小
   */
  static getTitleSize(): number {
    return FontSizeConstants.getCurrentConfig().titleSize;
  }

  /**
   * 获取大标题字体大小
   */
  static getHeadingSize(): number {
    return FontSizeConstants.getCurrentConfig().headingSize;
  }

  /**
   * 获取说明文字大小
   */
  static getCaptionSize(): number {
    return FontSizeConstants.getCurrentConfig().captionSize;
  }

  /**
   * 获取按钮文字大小
   */
  static getButtonSize(): number {
    return FontSizeConstants.getCurrentConfig().buttonSize;
  }

  /**
   * 获取所有预设配置
   */
  static getAllConfigs(): FontSizeConfig[] {
    return Array.from(FontSizeConstants.FONT_SIZE_CONFIGS.values());
  }

  /**
   * 根据ID获取配置
   */
  static getConfigById(id: string): FontSizeConfig | null {
    return FontSizeConstants.FONT_SIZE_CONFIGS.get(id) || null;
  }
}

