/**
 * 数据库管理器
 * 负责数据库的创建、升级和数据操作
 */

import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { HumanRecord, Person, EventType, RelationshipType, RecordType } from '../model/DataModels';
import { common } from '@kit.AbilityKit';

/**
 * 数据库统计信息接口
 */
interface DatabaseStats {
  personCount: number;
  recordCount: number;
  totalSize: number;
  version: number;
}

/**
 * 数据库管理器类
 */
export class DatabaseManager {
  private static instance: DatabaseManager;
  private store: relationalStore.RdbStore | null = null;
  private readonly DB_NAME = 'lelv_human_relations.db';
  private readonly DB_VERSION = 2; // 升级到版本2
  private readonly CURRENT_VERSION_KEY = 'database_version';

  private constructor() {}

  /**
   * 获取单例实例
   */
  public static getInstance(): DatabaseManager {
    if (!DatabaseManager.instance) {
      DatabaseManager.instance = new DatabaseManager();
    }
    return DatabaseManager.instance;
  }

  /**
   * 初始化数据库
   */
  public async initDatabase(context: common.UIAbilityContext): Promise<void> {
    try {
      console.info('开始初始化数据库...');
      console.info('数据库名称:', this.DB_NAME);
      
      const config: relationalStore.StoreConfig = {
        name: this.DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      };

      console.info('创建数据库连接...');
      this.store = await relationalStore.getRdbStore(context, config);
      console.info('数据库连接创建成功');
      
      console.info('开始创建数据表...');
      await this.createTables();
      console.info('数据表创建完成');
      
      // 检查数据库版本并执行升级
      await this.checkAndUpgradeDatabase();
      
      console.info('数据库初始化成功');
    } catch (error) {
      console.error('数据库初始化失败:', JSON.stringify(error));
      console.error('错误类型:', typeof error);
      console.error('错误消息:', error.message);
      console.error('错误堆栈:', error.stack);
      
      throw new Error(`数据库初始化失败: ${error.message}`);
    }
  }

  /**
   * 创建数据表
   */
  private async createTables(): Promise<void> {
    if (!this.store) {
      throw new Error('数据库未初始化');
    }

    // 创建人物表
    const createPersonTable = `
      CREATE TABLE IF NOT EXISTS lelv_persons (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        relationship_type TEXT NOT NULL,
        relationship_tags TEXT,
        phone TEXT,
        avatar TEXT,
        contact_id TEXT,
        create_time INTEGER NOT NULL,
        update_time INTEGER NOT NULL
      )
    `;

    // 创建人情记录表
    const createRecordTable = `
      CREATE TABLE IF NOT EXISTS lelv_human_records (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        event_type TEXT NOT NULL,
        custom_event_type TEXT,
        amount REAL NOT NULL,
        event_time INTEGER NOT NULL,
        person_id TEXT NOT NULL,
        location TEXT,
        remark TEXT,
        photos TEXT,
        custom_fields TEXT,
        create_time INTEGER NOT NULL,
        update_time INTEGER NOT NULL,
        FOREIGN KEY (person_id) REFERENCES lelv_persons (id)
      )
    `;

    // 创建事件类型表
    const createEventTypeTable = `
      CREATE TABLE IF NOT EXISTS lelv_event_types (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        name TEXT NOT NULL,
        icon TEXT,
        color TEXT,
        is_custom INTEGER DEFAULT 0,
        create_time INTEGER NOT NULL
      )
    `;

    // 创建提醒表
    const createReminderTable = `
      CREATE TABLE IF NOT EXISTS lelv_reminders (
        id TEXT PRIMARY KEY,
        person_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        event_time INTEGER NOT NULL,
        reminder_time INTEGER NOT NULL,
        is_completed INTEGER DEFAULT 0,
        message TEXT,
        create_time INTEGER NOT NULL,
        FOREIGN KEY (person_id) REFERENCES lelv_persons (id)
      )
    `;

    // 创建模板表
    const createTemplateTable = `
      CREATE TABLE IF NOT EXISTS lelv_templates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        event_type TEXT NOT NULL,
        amount REAL NOT NULL,
        relationship_type TEXT NOT NULL,
        remark TEXT,
        is_default INTEGER DEFAULT 0,
        create_time INTEGER NOT NULL
      )
    `;

    // 创建应用设置表
    const createSettingsTable = `
      CREATE TABLE IF NOT EXISTS lelv_app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        update_time INTEGER NOT NULL
      )
    `;

    // 创建请酒提醒表
    const createDrinkReminderTable = `
      CREATE TABLE IF NOT EXISTS lelv_drink_reminders (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        remark TEXT,
        reminder_time INTEGER NOT NULL,
        status TEXT NOT NULL,
        create_time INTEGER NOT NULL,
        update_time INTEGER NOT NULL
      )
    `;

    await this.store.executeSql(createPersonTable);
    await this.store.executeSql(createRecordTable);
    await this.store.executeSql(createEventTypeTable);
    await this.store.executeSql(createReminderTable);
    await this.store.executeSql(createTemplateTable);
    await this.store.executeSql(createSettingsTable);
    await this.store.executeSql(createDrinkReminderTable);

    // 创建索引
    await this.createIndexes();
    
    // 初始化基础数据
    await this.initBaseData();
    
    // 添加示例数据（仅在数据库为空时）
    await this.initSampleData();
  }

  /**
   * 创建索引
   */
  private async createIndexes(): Promise<void> {
    if (!this.store) return;

    const indexes = [
      'CREATE INDEX IF NOT EXISTS idx_records_person_id ON lelv_human_records (person_id)',
      'CREATE INDEX IF NOT EXISTS idx_records_event_time ON lelv_human_records (event_time)',
      'CREATE INDEX IF NOT EXISTS idx_records_create_time ON lelv_human_records (create_time)',
      'CREATE INDEX IF NOT EXISTS idx_records_type ON lelv_human_records (type)',
      'CREATE INDEX IF NOT EXISTS idx_records_event_type ON lelv_human_records (event_type)',
      'CREATE INDEX IF NOT EXISTS idx_persons_relationship_type ON lelv_persons (relationship_type)',
      'CREATE INDEX IF NOT EXISTS idx_reminders_event_time ON lelv_reminders (event_time)',
      'CREATE INDEX IF NOT EXISTS idx_reminders_is_completed ON lelv_reminders (is_completed)',
      'CREATE INDEX IF NOT EXISTS idx_drink_reminders_reminder_time ON lelv_drink_reminders (reminder_time)',
      'CREATE INDEX IF NOT EXISTS idx_drink_reminders_status ON lelv_drink_reminders (status)'
    ];

    for (const index of indexes) {
      await this.store.executeSql(index);
    }
  }

  /**
   * 初始化基础数据
   */
  private async initBaseData(): Promise<void> {
    if (!this.store) return;

    // 1. 定义事件类型接口，明确每个属性的类型
    interface EventType {
      id: string;
      type: string;
      name: string;
      icon: string;
      color: string;
      is_custom: number;
    }

    // 2. 显式指定数组类型为 EventType[]
    const defaultEventTypes: EventType[] = [
      { id: '1', type: 'wedding', name: '婚礼', icon: '🎉', color: '#FF6B6B', is_custom: 0 },
      { id: '2', type: 'funeral', name: '丧礼', icon: '🕊️', color: '#4ECDC4', is_custom: 0 },
      { id: '3', type: 'birthday', name: '生日', icon: '🎂', color: '#45B7D1', is_custom: 0 },
      { id: '4', type: 'full_moon', name: '满月', icon: '👶', color: '#96CEB4', is_custom: 0 },
      { id: '5', type: 'graduation', name: '升学', icon: '🎓', color: '#FFEAA7', is_custom: 0 },
      { id: '6', type: 'moving', name: '乔迁', icon: '🏠', color: '#DDA0DD', is_custom: 0 },
      { id: '7', type: 'holiday', name: '节日', icon: '🎊', color: '#FFB347', is_custom: 0 },
      { id: '8', type: 'visit_sick', name: '探病', icon: '🏥', color: '#87CEEB', is_custom: 0 },
      { id: '9', type: 'other', name: '其他', icon: '📝', color: '#D3D3D3', is_custom: 0 }
    ];

    for (const eventType of defaultEventTypes) {
      const insertSql = `
        INSERT OR IGNORE INTO lelv_event_types 
        (id, type, name, icon, color, is_custom, create_time) 
        VALUES (?, ?, ?, ?, ?, ?, ?)
      `;
      await this.store.executeSql(insertSql, [
        eventType.id,
        eventType.type,
        eventType.name,
        eventType.icon,
        eventType.color,
        eventType.is_custom,
        Date.now()
      ]);
    }

    // 1. 定义设置项接口
    interface SettingItem {
      key: string;
      value: string; // 这里value统一为string类型（原数据中都是字符串值）
    }

    // 2. 显式指定数组类型
    const defaultSettings: SettingItem[] = [
      { key: 'theme', value: 'auto' },
      { key: 'fontSize', value: 'medium' },
      { key: 'viewMode', value: 'list' },
      { key: 'defaultRecordType', value: 'sent' },
      { key: 'autoBackup', value: 'true' },
      { key: 'biometricAuth', value: 'false' },
      { key: 'notificationEnabled', value: 'true' },
      { key: 'syncEnabled', value: 'false' }
    ];

    for (const setting of defaultSettings) {
      const insertSql = `
        INSERT OR IGNORE INTO lelv_app_settings 
        (key, value, update_time) 
        VALUES (?, ?, ?)
      `;
      await this.store.executeSql(insertSql, [setting.key, setting.value, Date.now()]);
    }
  }

  /**
   * 获取数据库实例
   */
  public getStore(): relationalStore.RdbStore | null {
    return this.store;
  }

  /**
   * 初始化示例数据
   */
  private async initSampleData(): Promise<void> {
    if (!this.store) return;

    try {
      // 检查是否已有数据
      const personCountResult = await this.store.querySql('SELECT COUNT(*) as count FROM lelv_persons');
      let personCount = 0;
      if (personCountResult.goToFirstRow()) {
        const countIndex = personCountResult.getColumnIndex('count');
        if (countIndex >= 0) {
          personCount = personCountResult.getLong(countIndex);
        }
      }

      // 禁止添加示例数据
      if (personCount > 0 || personCount === 0) {
        console.info('数据库已有数据，跳过示例数据初始化');
        return;
      }

      console.info('开始添加示例数据...');

      // 定义示例人物接口
      interface SamplePerson {
        id: string;
        name: string;
        relationshipType: string;
        relationshipTags: string[];
        phone: string;
        createTime: number;
        updateTime: number;
      }

      // 添加示例人物
      const samplePersons: SamplePerson[] = [
        {
          id: 'person_001',
          name: '张三',
          relationshipType: 'friend',
          relationshipTags: ['大学同学', '室友'],
          phone: '13800138001',
          createTime: Date.now() - 30 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 30 * 24 * 60 * 60 * 1000
        },
        {
          id: 'person_002',
          name: '李四',
          relationshipType: 'relative',
          relationshipTags: ['表弟'],
          phone: '13800138002',
          createTime: Date.now() - 25 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 25 * 24 * 60 * 60 * 1000
        },
        {
          id: 'person_003',
          name: '王五',
          relationshipType: 'colleague',
          relationshipTags: ['同事', '项目组'],
          phone: '13800138003',
          createTime: Date.now() - 20 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 20 * 24 * 60 * 60 * 1000
        },
        {
          id: 'person_004',
          name: '赵六',
          relationshipType: 'neighbor',
          relationshipTags: ['邻居'],
          phone: '13800138004',
          createTime: Date.now() - 15 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 15 * 24 * 60 * 60 * 1000
        }
      ];

      for (const person of samplePersons) {
        await this.store.executeSql(`
          INSERT INTO lelv_persons 
          (id, name, relationship_type, relationship_tags, phone, avatar, contact_id, create_time, update_time)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
          person.id,
          person.name,
          person.relationshipType,
          JSON.stringify(person.relationshipTags),
          person.phone,
          null,
          null,
          person.createTime,
          person.updateTime
        ]);
      }

      // 定义示例记录接口
      interface SampleRecord {
        id: string;
        type: string;
        eventType: string;
        amount: number;
        eventTime: number;
        personId: string;
        location: string;
        remark: string;
        createTime: number;
        updateTime: number;
      }

      // 添加示例记录
      const sampleRecords: SampleRecord[] = [
        {
          id: 'record_001',
          type: 'received',
          eventType: 'wedding',
          amount: 500,
          eventTime: Date.now() - 10 * 24 * 60 * 60 * 1000,
          personId: 'person_001',
          location: '北京饭店',
          remark: '张三结婚，随礼500元',
          createTime: Date.now() - 10 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 10 * 24 * 60 * 60 * 1000
        },
        {
          id: 'record_002',
          type: 'sent',
          eventType: 'birthday',
          amount: 200,
          eventTime: Date.now() - 8 * 24 * 60 * 60 * 1000,
          personId: 'person_002',
          location: '家里',
          remark: '李四生日，送红包200元',
          createTime: Date.now() - 8 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 8 * 24 * 60 * 60 * 1000
        },
        {
          id: 'record_003',
          type: 'received',
          eventType: 'holiday',
          amount: 300,
          eventTime: Date.now() - 5 * 24 * 60 * 60 * 1000,
          personId: 'person_003',
          location: '公司',
          remark: '王五春节红包',
          createTime: Date.now() - 5 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 5 * 24 * 60 * 60 * 1000
        },
        {
          id: 'record_004',
          type: 'sent',
          eventType: 'moving',
          amount: 1000,
          eventTime: Date.now() - 3 * 24 * 60 * 60 * 1000,
          personId: 'person_004',
          location: '新家',
          remark: '赵六乔迁之喜',
          createTime: Date.now() - 3 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 3 * 24 * 60 * 60 * 1000
        },
        {
          id: 'record_005',
          type: 'received',
          eventType: 'other',
          amount: 150,
          eventTime: Date.now() - 1 * 24 * 60 * 60 * 1000,
          personId: 'person_001',
          location: '咖啡厅',
          remark: '张三请客吃饭',
          createTime: Date.now() - 1 * 24 * 60 * 60 * 1000,
          updateTime: Date.now() - 1 * 24 * 60 * 60 * 1000
        }
      ];

      for (const record of sampleRecords) {
        await this.store.executeSql(`
          INSERT INTO lelv_human_records 
          (id, type, event_type, custom_event_type, amount, event_time, person_id, location, remark, photos, custom_fields, create_time, update_time)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
          record.id,
          record.type,
          record.eventType,
          null,
          record.amount,
          record.eventTime,
          record.personId,
          record.location,
          record.remark,
          JSON.stringify([]),
          JSON.stringify({}),
          record.createTime,
          record.updateTime
        ]);
      }

      // 定义示例请酒提醒接口
      interface SampleDrinkReminder {
        id: string;
        title: string;
        remark?: string;
        reminderTime: number;
        status: string;
        createTime: number;
        updateTime: number;
      }

      // 添加示例请酒提醒
      const sampleDrinkReminders: SampleDrinkReminder[] = [
        {
          id: 'drink_reminder_001',
          title: '张三请客',
          remark: '老同学聚会，记得带礼物',
          reminderTime: Date.now() + 2 * 24 * 60 * 60 * 1000, // 2天后
          status: 'pending',
          createTime: Date.now(),
          updateTime: Date.now()
        },
        {
          id: 'drink_reminder_002',
          title: '李四升学宴',
          remark: '考上了研究生，要去祝贺',
          reminderTime: Date.now() + 5 * 24 * 60 * 60 * 1000, // 5天后
          status: 'pending',
          createTime: Date.now(),
          updateTime: Date.now()
        },
        {
          id: 'drink_reminder_003',
          title: '王五生日',
          reminderTime: Date.now() + 7 * 24 * 60 * 60 * 1000, // 7天后
          status: 'pending',
          createTime: Date.now(),
          updateTime: Date.now()
        }
      ];

      for (const reminder of sampleDrinkReminders) {
        await this.store.executeSql(`
          INSERT INTO lelv_drink_reminders 
          (id, title, remark, reminder_time, status, create_time, update_time)
          VALUES (?, ?, ?, ?, ?, ?, ?)
        `, [
          reminder.id,
          reminder.title,
          reminder.remark || null,
          reminder.reminderTime,
          reminder.status,
          reminder.createTime,
          reminder.updateTime
        ]);
      }

      console.info('示例数据添加完成');
    } catch (error) {
      console.error('添加示例数据失败:', JSON.stringify(error));
    }
  }

  /**
   * 检查并升级数据库
   */
  private async checkAndUpgradeDatabase(): Promise<void> {
    if (!this.store) return;

    try {
      // 获取当前数据库版本
      const currentVersion = await this.getCurrentVersion();
      console.info(`当前数据库版本: ${currentVersion}, 目标版本: ${this.DB_VERSION}`);

      if (currentVersion < this.DB_VERSION) {
        console.info('开始数据库升级...');
        await this.upgradeDatabase(currentVersion, this.DB_VERSION);
        await this.setCurrentVersion(this.DB_VERSION);
        console.info('数据库升级完成');
      } else {
        console.info('数据库版本已是最新');
      }
    } catch (error) {
      console.error('数据库升级失败:', JSON.stringify(error));
      throw new Error('数据库升级失败');
    }
  }

  /**
   * 获取当前数据库版本
   */
  private async getCurrentVersion(): Promise<number> {
    if (!this.store) return 0;

    try {
      const resultSet = await this.store.querySql(
        'SELECT value FROM lelv_app_settings WHERE key = ?',
        [this.CURRENT_VERSION_KEY]
      );

      if (resultSet.goToFirstRow()) {
        const versionIndex = resultSet.getColumnIndex('value');
        if (versionIndex >= 0) {
          const version = resultSet.getLong(versionIndex);
          resultSet.close();
          return version;
        }
      }
      resultSet.close();
      return 0; // 默认版本0
    } catch (error) {
      console.warn('获取数据库版本失败，使用默认版本0:', error);
      return 0;
    }
  }

  /**
   * 设置当前数据库版本
   */
  private async setCurrentVersion(version: number): Promise<void> {
    if (!this.store) return;

    const now = Date.now();
    await this.store.executeSql(
      'INSERT OR REPLACE INTO lelv_app_settings (key, value, update_time) VALUES (?, ?, ?)',
      [this.CURRENT_VERSION_KEY, version.toString(), now]
    );
  }

  /**
   * 升级数据库
   */
  private async upgradeDatabase(fromVersion: number, toVersion: number): Promise<void> {
    if (!this.store) return;

    try {
      await this.store.beginTransaction();

      // 从版本1升级到版本2
      if (fromVersion < 2 && toVersion >= 2) {
        await this.upgradeToVersion2();
      }

      // 可以继续添加更多版本的升级逻辑
      // if (fromVersion < 3 && toVersion >= 3) {
      //   await this.upgradeToVersion3();
      // }

      await this.store.commit();
    } catch (error) {
      await this.store.rollback(void 0);
      throw new Error(`数据库升级失败: ${error.message || error}`);
    }
  }

  /**
   * 升级到版本2
   */
  private async upgradeToVersion2(): Promise<void> {
    if (!this.store) return;

    console.info('执行数据库升级到版本2...');

    // 添加新的索引以提升查询性能
    const newIndexes = [
      'CREATE INDEX IF NOT EXISTS idx_records_amount ON lelv_human_records (amount)',
      'CREATE INDEX IF NOT EXISTS idx_persons_name ON lelv_persons (name)',
      'CREATE INDEX IF NOT EXISTS idx_persons_phone ON lelv_persons (phone)',
      'CREATE INDEX IF NOT EXISTS idx_templates_relationship_type ON lelv_templates (relationship_type)',
      'CREATE INDEX IF NOT EXISTS idx_templates_event_type ON lelv_templates (event_type)'
    ];

    for (const indexSql of newIndexes) {
      await this.store.executeSql(indexSql);
    }

    // 添加新的字段（如果不存在）
    try {
      await this.store.executeSql(`
        ALTER TABLE lelv_human_records ADD COLUMN is_deleted INTEGER DEFAULT 0
      `);
    } catch (error) {
      // 字段可能已存在，忽略错误
      console.warn('添加is_deleted字段失败，可能已存在:', error);
    }

    try {
      await this.store.executeSql(`
        ALTER TABLE lelv_persons ADD COLUMN is_deleted INTEGER DEFAULT 0
      `);
    } catch (error) {
      // 字段可能已存在，忽略错误
      console.warn('添加is_deleted字段失败，可能已存在:', error);
    }

    console.info('数据库升级到版本2完成');
  }

  /**
   * 获取数据库统计信息
   */
  public async getDatabaseStats(): Promise<DatabaseStats> {
    if (!this.store) {
      throw new Error('数据库未初始化');
    }

    try {
      // 获取人物数量
      const personResult = await this.store.querySql('SELECT COUNT(*) as count FROM lelv_persons');
      let personCount = 0;
      if (personResult.goToFirstRow()) {
        const countIndex = personResult.getColumnIndex('count');
        if (countIndex >= 0) {
          personCount = personResult.getLong(countIndex);
        }
      }
      personResult.close();

      // 获取记录数量
      const recordResult = await this.store.querySql('SELECT COUNT(*) as count FROM lelv_human_records');
      let recordCount = 0;
      if (recordResult.goToFirstRow()) {
        const countIndex = recordResult.getColumnIndex('count');
        if (countIndex >= 0) {
          recordCount = recordResult.getLong(countIndex);
        }
      }
      recordResult.close();

      // 获取数据库版本
      const version = await this.getCurrentVersion();

      const stats: DatabaseStats = {
        personCount,
        recordCount,
        totalSize: personCount + recordCount, // 简化的总大小计算
        version
      };
      return stats;
    } catch (error) {
      console.error('获取数据库统计信息失败:', JSON.stringify(error));
      throw new Error('获取数据库统计信息失败');
    }
  }

  /**
   * 优化数据库性能
   */
  public async optimizeDatabase(): Promise<void> {
    if (!this.store) return;

    try {
      console.info('开始数据库性能优化...');
      
      // 执行VACUUM命令回收空间
      await this.store.executeSql('VACUUM');
      
      // 执行ANALYZE命令更新统计信息
      await this.store.executeSql('ANALYZE');
      
      console.info('数据库性能优化完成');
    } catch (error) {
      console.error('数据库性能优化失败:', JSON.stringify(error));
      throw new Error('数据库性能优化失败');
    }
  }

  /**
   * 关闭数据库连接
   */
  public async closeDatabase(): Promise<void> {
    if (this.store) {
      await this.store.close();
      this.store = null;
    }
  }
}
