/**
 * 应用初始化服务
 * 负责应用启动时的初始化工作
 */

import { DataService } from './DataService';
import { DatabaseManager } from '../database/DatabaseManager';
import { common } from '@kit.AbilityKit';

/**
 * 应用初始化服务类
 */
export class AppInitService {
  private static instance: AppInitService;
  private dataService: DataService;
  private dbManager: DatabaseManager;
  private isInitialized: boolean = false;

  private constructor() {
    this.dataService = DataService.getInstance();
    this.dbManager = DatabaseManager.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): AppInitService {
    if (!AppInitService.instance) {
      AppInitService.instance = new AppInitService();
    }
    return AppInitService.instance;
  }

  /**
   * 初始化应用
   */
  public async init(context: common.UIAbilityContext): Promise<void> {
    if (this.isInitialized) {
      return;
    }

    try {
      console.info('开始初始化应用...');
      
      // 初始化数据库
      await this.dbManager.initDatabase(context);
      console.info('数据库初始化完成');
      
      // 初始化数据服务
      await this.dataService.init(context);
      console.info('数据服务初始化完成');
      
      this.isInitialized = true;
      console.info('应用初始化完成');
    } catch (error) {
      console.error('应用初始化失败:', JSON.stringify(error));
      throw new Error('应用初始化失败');
    }
  }

  /**
   * 检查是否已初始化
   */
  public isAppInitialized(): boolean {
    return this.isInitialized;
  }

  /**
   * 获取数据服务实例
   */
  public getDataService(): DataService {
    return this.dataService;
  }

  /**
   * 获取数据库管理器实例
   */
  public getDatabaseManager(): DatabaseManager {
    return this.dbManager;
  }
}
