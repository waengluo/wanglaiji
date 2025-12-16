/**
 * 主题服务
 * 提供主题颜色配置和管理
 */

import { ThemeColor } from '../model/DataModels';

/**
 * 主题服务类
 */
export class ThemeService {
  private static instance: ThemeService;

  private constructor() {}

  /**
   * 获取单例实例
   */
  public static getInstance(): ThemeService {
    if (!ThemeService.instance) {
      ThemeService.instance = new ThemeService();
    }
    return ThemeService.instance;
  }

  /**
   * 获取所有预设主题
   */
  public getPresetThemes(): ThemeColor[] {
    return [
      {
        id: 'red',
        name: '中国红',
        primaryColor: '#CA3A32',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#F5222D'
      },
      {
        id: 'blue',
        name: '天空蓝',
        primaryColor: '#1890FF',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#096DD9'
      },
      {
        id: 'green',
        name: '清新绿',
        primaryColor: '#52C41A',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#389E0D'
      },
      {
        id: 'purple',
        name: '优雅紫',
        primaryColor: '#722ED1',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#531DAB'
      },
      {
        id: 'orange',
        name: '活力橙',
        primaryColor: '#FA8C16',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#D46B08'
      },
      {
        id: 'pink',
        name: '浪漫粉',
        primaryColor: '#EB2F96',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#C41D7F'
      },
      {
        id: 'cyan',
        name: '青色',
        primaryColor: '#13C2C2',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#08979C'
      },
      {
        id: 'gold',
        name: '金色',
        primaryColor: '#FAAD14',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#D48806'
      },
      {
        id: 'volcano',
        name: '火山红',
        primaryColor: '#FA541C',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#D4380D'
      },
      {
        id: 'magenta',
        name: '品红',
        primaryColor: '#F759AB',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#C41D7F'
      },
      {
        id: 'lime',
        name: '青柠绿',
        primaryColor: '#A0D911',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#7CB305'
      },
      {
        id: 'gray',
        name: '简约灰',
        primaryColor: '#595959',
        backgroundColor: '#FFFFFF',
        textColor: '#262626',
        accentColor: '#434343'
      }
    ];
  }

  /**
   * 根据ID获取主题
   */
  public getThemeById(id: string): ThemeColor | null {
    const themes = this.getPresetThemes();
    return themes.find(theme => theme.id === id) || null;
  }

  /**
   * 获取默认主题（中国红）
   */
  public getDefaultTheme(): ThemeColor {
    return this.getPresetThemes()[0]; // 中国红
  }

  /**
   * 应用主题颜色
   */
  public applyTheme(themeId: string): ThemeColor {
    const theme = this.getThemeById(themeId);
    return theme || this.getDefaultTheme();
  }
}

