/**
 * 请酒提醒服务
 * 负责请酒提醒的增删改查操作
 */

import { relationalStore } from '@kit.ArkData';
import { DrinkReminder, DrinkReminderStatus } from '../model/DataModels';
import { DatabaseManager } from '../database/DatabaseManager';

/**
 * 创建请酒提醒的输入参数
 */
export interface CreateDrinkReminderInput {
  title: string;
  remark?: string;
  reminderTime: number;
  status: DrinkReminderStatus;
}

/**
 * 更新请酒提醒的输入参数
 */
export interface UpdateDrinkReminderInput {
  title?: string;
  remark?: string;
  reminderTime?: number;
  status?: DrinkReminderStatus;
}

/**
 * 提醒统计信息
 */
export interface ReminderStats {
  totalCount: number;
  pendingCount: number;
  completedCount: number;
  overdueCount: number;
}

/**
 * 请酒提醒服务类
 */
export class DrinkReminderService {
  private static instance: DrinkReminderService;
  private dbManager: DatabaseManager;

  private constructor() {
    this.dbManager = DatabaseManager.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): DrinkReminderService {
    if (!DrinkReminderService.instance) {
      DrinkReminderService.instance = new DrinkReminderService();
    }
    return DrinkReminderService.instance;
  }

  /**
   * 添加请酒提醒
   */
  public async addReminder(input: CreateDrinkReminderInput): Promise<DrinkReminder> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const now = Date.now();
    const id = `drink_reminder_${now}_${Math.random().toString(36).substr(2, 9)}`;
    
    const newReminder: DrinkReminder = {
      id,
      title: input.title,
      remark: input.remark,
      reminderTime: input.reminderTime,
      status: input.status,
      createTime: now,
      updateTime: now
    };

    const sql = `
      INSERT INTO lelv_drink_reminders 
      (id, title, remark, reminder_time, status, create_time, update_time)
      VALUES (?, ?, ?, ?, ?, ?, ?)
    `;

    await store.executeSql(sql, [
      newReminder.id,
      newReminder.title,
      newReminder.remark || null,
      newReminder.reminderTime,
      newReminder.status,
      newReminder.createTime,
      newReminder.updateTime
    ]);

    return newReminder;
  }

  /**
   * 更新请酒提醒
   */
  public async updateReminder(id: string, updates: UpdateDrinkReminderInput): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const now = Date.now();
    const setClauses: string[] = [];
    const values: Array<string | number | null> = [];

    if (updates.title !== undefined) {
      setClauses.push('title = ?');
      values.push(updates.title);
    }
    if (updates.remark !== undefined) {
      setClauses.push('remark = ?');
      values.push(updates.remark || null);
    }
    if (updates.reminderTime !== undefined) {
      setClauses.push('reminder_time = ?');
      values.push(updates.reminderTime);
    }
    if (updates.status !== undefined) {
      setClauses.push('status = ?');
      values.push(updates.status);
    }

    setClauses.push('update_time = ?');
    values.push(now);
    values.push(id);

    const sql = `
      UPDATE lelv_drink_reminders 
      SET ${setClauses.join(', ')} 
      WHERE id = ?
    `;

    await store.executeSql(sql, values);
  }

  /**
   * 删除请酒提醒
   */
  public async deleteReminder(id: string): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const sql = 'DELETE FROM lelv_drink_reminders WHERE id = ?';
    await store.executeSql(sql, [id]);
  }

  /**
   * 根据ID获取请酒提醒
   */
  public async getReminderById(id: string): Promise<DrinkReminder | null> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const sql = 'SELECT * FROM lelv_drink_reminders WHERE id = ?';
    const resultSet = await store.querySql(sql, [id]);

    if (resultSet.goToFirstRow()) {
      const reminder = this.parseResultSet(resultSet);
      resultSet.close();
      return reminder;
    }

    resultSet.close();
    return null;
  }

  /**
   * 获取所有请酒提醒
   * @param status 可选的状态筛选
   * @param limit 限制返回数量
   */
  public async getAllReminders(status?: DrinkReminderStatus, limit?: number): Promise<DrinkReminder[]> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    let sql = 'SELECT * FROM lelv_drink_reminders';
    const params: Array<string | number> = [];

    if (status) {
      sql += ' WHERE status = ?';
      params.push(status);
    }

    sql += ' ORDER BY reminder_time ASC';

    if (limit) {
      sql += ' LIMIT ?';
      params.push(limit);
    }

    const resultSet = await store.querySql(sql, params);
    const reminders: DrinkReminder[] = [];

    while (resultSet.goToNextRow()) {
      reminders.push(this.parseResultSet(resultSet));
    }

    resultSet.close();
    return reminders;
  }

  /**
   * 获取即将到来的提醒（未来7天内）
   */
  public async getUpcomingReminders(): Promise<DrinkReminder[]> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const now = Date.now();
    const sevenDaysLater = now + 7 * 24 * 60 * 60 * 1000;

    const sql = `
      SELECT * FROM lelv_drink_reminders 
      WHERE status = ? AND reminder_time >= ? AND reminder_time <= ?
      ORDER BY reminder_time ASC
    `;

    const resultSet = await store.querySql(sql, [DrinkReminderStatus.PENDING, now, sevenDaysLater]);
    const reminders: DrinkReminder[] = [];

    while (resultSet.goToNextRow()) {
      reminders.push(this.parseResultSet(resultSet));
    }

    resultSet.close();
    return reminders;
  }

  /**
   * 获取已过期但未完成的提醒
   */
  public async getOverdueReminders(): Promise<DrinkReminder[]> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    const now = Date.now();

    const sql = `
      SELECT * FROM lelv_drink_reminders 
      WHERE status = ? AND reminder_time < ?
      ORDER BY reminder_time DESC
    `;

    const resultSet = await store.querySql(sql, [DrinkReminderStatus.PENDING, now]);
    const reminders: DrinkReminder[] = [];

    while (resultSet.goToNextRow()) {
      reminders.push(this.parseResultSet(resultSet));
    }

    resultSet.close();
    return reminders;
  }

  /**
   * 标记提醒为已完成
   */
  public async completeReminder(id: string): Promise<void> {
    const updates: UpdateDrinkReminderInput = { status: DrinkReminderStatus.COMPLETED };
    await this.updateReminder(id, updates);
  }

  /**
   * 标记提醒为已取消
   */
  public async cancelReminder(id: string): Promise<void> {
    const updates: UpdateDrinkReminderInput = { status: DrinkReminderStatus.CANCELLED };
    await this.updateReminder(id, updates);
  }

  /**
   * 解析查询结果集
   */
  private parseResultSet(resultSet: relationalStore.ResultSet): DrinkReminder {
    const idIndex = resultSet.getColumnIndex('id');
    const titleIndex = resultSet.getColumnIndex('title');
    const remarkIndex = resultSet.getColumnIndex('remark');
    const reminderTimeIndex = resultSet.getColumnIndex('reminder_time');
    const statusIndex = resultSet.getColumnIndex('status');
    const createTimeIndex = resultSet.getColumnIndex('create_time');
    const updateTimeIndex = resultSet.getColumnIndex('update_time');

    const reminder: DrinkReminder = {
      id: resultSet.getString(idIndex),
      title: resultSet.getString(titleIndex),
      remark: resultSet.isColumnNull(remarkIndex) ? undefined : resultSet.getString(remarkIndex),
      reminderTime: resultSet.getLong(reminderTimeIndex),
      status: resultSet.getString(statusIndex) as DrinkReminderStatus,
      createTime: resultSet.getLong(createTimeIndex),
      updateTime: resultSet.getLong(updateTimeIndex)
    };

    return reminder;
  }

  /**
   * 获取提醒统计信息
   */
  public async getReminderStats(): Promise<ReminderStats> {
    const store = this.dbManager.getStore();
    if (!store) {
      throw new Error('数据库未初始化');
    }

    // 获取总数
    const totalResult = await store.querySql('SELECT COUNT(*) as count FROM lelv_drink_reminders');
    let totalCount = 0;
    if (totalResult.goToFirstRow()) {
      const countIndex = totalResult.getColumnIndex('count');
      if (countIndex >= 0) {
        totalCount = totalResult.getLong(countIndex);
      }
    }
    totalResult.close();

    // 获取待处理数量
    const pendingResult = await store.querySql(
      'SELECT COUNT(*) as count FROM lelv_drink_reminders WHERE status = ?',
      [DrinkReminderStatus.PENDING]
    );
    let pendingCount = 0;
    if (pendingResult.goToFirstRow()) {
      const countIndex = pendingResult.getColumnIndex('count');
      if (countIndex >= 0) {
        pendingCount = pendingResult.getLong(countIndex);
      }
    }
    pendingResult.close();

    // 获取已完成数量
    const completedResult = await store.querySql(
      'SELECT COUNT(*) as count FROM lelv_drink_reminders WHERE status = ?',
      [DrinkReminderStatus.COMPLETED]
    );
    let completedCount = 0;
    if (completedResult.goToFirstRow()) {
      const countIndex = completedResult.getColumnIndex('count');
      if (countIndex >= 0) {
        completedCount = completedResult.getLong(countIndex);
      }
    }
    completedResult.close();

    // 获取已过期数量
    const now = Date.now();
    const overdueResult = await store.querySql(
      'SELECT COUNT(*) as count FROM lelv_drink_reminders WHERE status = ? AND reminder_time < ?',
      [DrinkReminderStatus.PENDING, now]
    );
    let overdueCount = 0;
    if (overdueResult.goToFirstRow()) {
      const countIndex = overdueResult.getColumnIndex('count');
      if (countIndex >= 0) {
        overdueCount = overdueResult.getLong(countIndex);
      }
    }
    overdueResult.close();

    const stats: ReminderStats = {
      totalCount,
      pendingCount,
      completedCount,
      overdueCount
    };
    
    return stats;
  }
}

