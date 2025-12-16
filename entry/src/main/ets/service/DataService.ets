/**
 * 数据服务层
 * 提供业务数据的CRUD操作
 */

import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { 
  HumanRecord, 
  Person, 
  EventType, 
  RelationshipType, 
  RecordType, 
  FilterCondition, 
  SortConfig,
  StatisticsData,
  PersonDetail,
  ReminderConfig,
  TemplateConfig,
  AppSettings,
  TimeRange,
  MonthlyTrend,
  EventTypeStat,
  RelationshipTypeStat,
  RangeItem
} from '../model/DataModels';
import { DatabaseManager } from '../database/DatabaseManager';

/**
 * 数据服务类
 */
export class DataService {
  private static instance: DataService;
  private dbManager: DatabaseManager;

  private constructor() {
    this.dbManager = DatabaseManager.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): DataService {
    if (!DataService.instance) {
      DataService.instance = new DataService();
    }
    return DataService.instance;
  }

  /**
   * 初始化数据服务
   */
  public async init(context: common.UIAbilityContext): Promise<void> {
    await this.dbManager.initDatabase(context);
  }

  // ==================== 人物管理 ====================

  /**
   * 添加人物
   */
  public async addPerson(person: Person): Promise<string> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    // 使用传入的ID或生成新ID
    const id = person.id || this.generateId();
    const now = Date.now();
    
    const insertSql = `
      INSERT INTO lelv_persons 
      (id, name, relationship_type, relationship_tags, phone, avatar, contact_id, create_time, update_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;

    await store.executeSql(insertSql, [
      id,
      person.name,
      person.relationshipType,
      JSON.stringify(person.relationshipTags),
      person.phone || null,
      person.avatar || null,
      person.contactId || null,
      person.createTime || now,
      now
    ]);

    return id;
  }

  /**
   * 更新人物信息
   */
  public async updatePerson(id: string, person: Person): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const updateSql = `
      UPDATE lelv_persons 
      SET name = ?, relationship_type = ?, relationship_tags = ?, phone = ?, avatar = ?, contact_id = ?, update_time = ?
      WHERE id = ?
    `;

    await store.executeSql(updateSql, [
      person.name,
      person.relationshipType,
      JSON.stringify(person.relationshipTags),
      person.phone || null,
      person.avatar || null,
      person.contactId || null,
      Date.now(),
      id
    ]);
  }

  /**
   * 删除人物
   */
  public async deletePerson(id: string): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    // 先删除相关的人情记录
    await store.executeSql('DELETE FROM lelv_human_records WHERE person_id = ?', [id]);
    // 再删除人物
    await store.executeSql('DELETE FROM lelv_persons WHERE id = ?', [id]);
  }

  /**
   * 清空所有人物（不删除记录）
   */
  public async deleteAllPersons(): Promise<number> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    // 先获取数量
    const persons = await this.getAllPersons();
    const count = persons.length;
    
    // 删除所有人物
    await store.executeSql('DELETE FROM lelv_persons');
    
    console.info(`已清空 ${count} 个人物`);
    return count;
  }

  /**
   * 获取所有人物
   */
  public async getAllPersons(): Promise<Person[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql('SELECT * FROM lelv_persons ORDER BY create_time DESC');
    return this.parsePersonsFromResultSet(resultSet);
  }

  /**
   * 根据ID获取人物
   */
  public async getPersonById(id: string): Promise<Person | null> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql('SELECT * FROM lelv_persons WHERE id = ?', [id]);
    const persons = this.parsePersonsFromResultSet(resultSet);
    return persons.length > 0 ? persons[0] : null;
  }

  // ==================== 人情记录管理 ====================

  /**
   * 添加人情记录
   */
  public async addRecord(record: HumanRecord): Promise<string> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    // 使用传入的ID或生成新ID
    const id = record.id || this.generateId();
    const now = Date.now();
    
    const insertSql = `
      INSERT INTO lelv_human_records 
      (id, type, event_type, custom_event_type, amount, event_time, person_id, location, remark, photos, custom_fields, create_time, update_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;

    await store.executeSql(insertSql, [
      id,
      record.type,
      record.eventType,
      record.customEventType || null,
      record.amount,
      record.eventTime,
      record.personId,
      record.location || null,
      record.remark || null,
      JSON.stringify(record.photos || []),
      this.stringifyCustomFields(record.customFields),
      record.createTime || now,
      now
    ]);

    return id;
  }

  /**
   * 更新人情记录
   */
  public async updateRecord(id: string, record: HumanRecord): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const updateSql = `
      UPDATE lelv_human_records 
      SET type = ?, event_type = ?, custom_event_type = ?, amount = ?, event_time = ?, 
          person_id = ?, location = ?, remark = ?, photos = ?, custom_fields = ?, update_time = ?
      WHERE id = ?
    `;

    await store.executeSql(updateSql, [
      record.type,
      record.eventType,
      record.customEventType || null,
      record.amount,
      record.eventTime,
      record.personId,
      record.location || null,
      record.remark || null,
      JSON.stringify(record.photos),
      this.stringifyCustomFields(record.customFields),
      Date.now(),
      id
    ]);
  }

  /**
   * 删除人情记录
   */
  public async deleteRecord(id: string): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    await store.executeSql('DELETE FROM lelv_human_records WHERE id = ?', [id]);
  }

  /**
   * 清空所有记录（比逐个删除更彻底）
   */
  public async deleteAllRecords(): Promise<number> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    // 先获取数量
    const records = await this.getAllRecords();
    const count = records.length;
    
    // 删除所有记录
    await store.executeSql('DELETE FROM lelv_human_records');
    
    console.info(`已清空 ${count} 条记录`);
    return count;
  }

  /**
   * 获取记录总数（直接查询，不使用JOIN，用于诊断）
   */
  public async getRecordCount(): Promise<number> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql('SELECT COUNT(*) as count FROM lelv_human_records');
    if (resultSet.goToFirstRow()) {
      return resultSet.getLong(0);
    }
    return 0;
  }

  /**
   * 获取人物总数（直接查询，不使用JOIN，用于诊断）
   */
  public async getPersonCount(): Promise<number> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql('SELECT COUNT(*) as count FROM lelv_persons');
    if (resultSet.goToFirstRow()) {
      return resultSet.getLong(0);
    }
    return 0;
  }

  /**
   * 获取所有人情记录
   */
  public async getAllRecords(filter?: FilterCondition, sort?: SortConfig): Promise<HumanRecord[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    let sql = `
      SELECT hr.*, p.name as person_name, p.relationship_type, p.avatar
      FROM lelv_human_records hr
      LEFT JOIN lelv_persons p ON hr.person_id = p.id
      WHERE 1=1
    `;
    const params: (string | number)[] = [];

    // 应用筛选条件
    if (filter) {
      if (filter.timeRange) {
        sql += ' AND hr.event_time BETWEEN ? AND ?';
        params.push(filter.timeRange.start, filter.timeRange.end);
      }
      if (filter.eventTypes && filter.eventTypes.length > 0) {
        const placeholders = filter.eventTypes.map(() => '?').join(',');
        sql += ` AND hr.event_type IN (${placeholders})`;
        params.push(...filter.eventTypes);
      }
      if (filter.relationshipTypes && filter.relationshipTypes.length > 0) {
        const placeholders = filter.relationshipTypes.map(() => '?').join(',');
        sql += ` AND p.relationship_type IN (${placeholders})`;
        params.push(...filter.relationshipTypes);
      }
      if (filter.amountRange) {
        sql += ' AND hr.amount BETWEEN ? AND ?';
        params.push(filter.amountRange.min, filter.amountRange.max);
      }
      if (filter.keywords) {
        sql += ' AND (hr.remark LIKE ? OR p.name LIKE ?)';
        const keyword = `%${filter.keywords}%`;
        params.push(keyword, keyword);
      }
    }

    // 应用排序
    if (sort) {
      let orderField: string;
      switch (sort.field) {
        case 'createTime':
          orderField = 'hr.create_time';
          break;
        case 'eventTime':
          orderField = 'hr.event_time';
          break;
        case 'amount':
          orderField = 'hr.amount';
          break;
        case 'name':
          orderField = 'p.name';
          break;
        default:
          orderField = 'hr.create_time';
      }
      sql += ` ORDER BY ${orderField} ${sort.order.toUpperCase()}`;
    } else {
      sql += ' ORDER BY hr.create_time DESC';
    }

    const resultSet = await store.querySql(sql, params);
    return this.parseRecordsFromResultSet(resultSet);
  }

  /**
   * 根据ID获取人情记录
   */
  public async getRecordById(id: string): Promise<HumanRecord | null> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql(`
      SELECT hr.*, p.name as person_name, p.relationship_type, p.avatar
      FROM lelv_human_records hr
      LEFT JOIN lelv_persons p ON hr.person_id = p.id
      WHERE hr.id = ?
    `, [id]);

    const records = this.parseRecordsFromResultSet(resultSet);
    return records.length > 0 ? records[0] : null;
  }

  // ==================== 统计功能 ====================

  /**
   * 获取统计数据
   */
  public async getStatistics(timeRange?: TimeRange): Promise<StatisticsData> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    let timeCondition = '';
    const params: (string | number)[] = [];
    
    if (timeRange) {
      timeCondition = 'WHERE event_time BETWEEN ? AND ?';
      params.push(timeRange.start, timeRange.end);
    }

    // 获取总收入
    const receivedResult = await store.querySql(`
      SELECT COALESCE(SUM(amount), 0) as total
      FROM lelv_human_records 
      ${timeCondition ? timeCondition + ' AND' : 'WHERE'} type = 'received'
    `, params);

    // 获取总支出
    const sentResult = await store.querySql(`
      SELECT COALESCE(SUM(amount), 0) as total
      FROM lelv_human_records 
      ${timeCondition ? timeCondition + ' AND' : 'WHERE'} type = 'sent'
    `, params);

    // 获取记录总数
    const countResult = await store.querySql(`
      SELECT COUNT(*) as count
      FROM lelv_human_records 
      ${timeCondition}
    `, params);

    // 获取人物总数
    const personCountResult = await store.querySql(`
      SELECT COUNT(DISTINCT person_id) as count
      FROM lelv_human_records 
      ${timeCondition}
    `, params);

    let totalReceived = 0;
    if (receivedResult.goToFirstRow()) {
      const totalIndex = receivedResult.getColumnIndex('total');
      if (totalIndex >= 0) {
        totalReceived = receivedResult.getDouble(totalIndex);
      }
    }

    let totalSent = 0;
    if (sentResult.goToFirstRow()) {
      const totalIndex = sentResult.getColumnIndex('total');
      if (totalIndex >= 0) {
        totalSent = sentResult.getDouble(totalIndex);
      }
    }

    let recordCount = 0;
    if (countResult.goToFirstRow()) {
      const countIndex = countResult.getColumnIndex('count');
      if (countIndex >= 0) {
        recordCount = countResult.getLong(countIndex);
      }
    }

    let personCount = 0;
    if (personCountResult.goToFirstRow()) {
      const countIndex = personCountResult.getColumnIndex('count');
      if (countIndex >= 0) {
        personCount = personCountResult.getLong(countIndex);
      }
    }

    return {
      totalReceived,
      totalSent,
      netAmount: totalReceived - totalSent,
      recordCount,
      personCount,
      monthlyTrend: await this.getMonthlyTrend()
    };
  }

  /**
   * 获取月度趋势数据
   */
  private async getMonthlyTrend(): Promise<MonthlyTrend[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql(`
      SELECT 
        strftime('%Y-%m', datetime(event_time/1000, 'unixepoch')) as month,
        SUM(CASE WHEN type = 'received' THEN amount ELSE 0 END) as received,
        SUM(CASE WHEN type = 'sent' THEN amount ELSE 0 END) as sent
      FROM lelv_human_records 
      WHERE event_time >= ?
      GROUP BY strftime('%Y-%m', datetime(event_time/1000, 'unixepoch'))
      ORDER BY month DESC
      LIMIT 12
    `, [Date.now() - 365 * 24 * 60 * 60 * 1000]);

    const trends: MonthlyTrend[] = [];
    while (resultSet.goToNextRow()) {
      trends.push({
        month: resultSet.getString(0),
        received: resultSet.getDouble(1),
        sent: resultSet.getDouble(2),
        net: resultSet.getDouble(1) - resultSet.getDouble(2)
      });
    }
    resultSet.close();

    return trends;
  }

  /**
   * 获取个人往来详情
   */
  public async getPersonDetail(personId: string): Promise<PersonDetail | null> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const person = await this.getPersonById(personId);
    if (!person) return null;

    // 获取该人物的所有记录
    const resultSet = await store.querySql(`
      SELECT * FROM lelv_human_records 
      WHERE person_id = ? 
      ORDER BY event_time DESC
    `, [personId]);

    const records = this.parseRecordsFromResultSet(resultSet);
    
    // 计算统计数据
    const totalReceived = records
      .filter(r => r.type === RecordType.RECEIVED)
      .reduce((sum, r) => sum + r.amount, 0);
    
    const totalSent = records
      .filter(r => r.type === RecordType.SENT)
      .reduce((sum, r) => sum + r.amount, 0);

    return {
      person,
      totalReceived,
      totalSent,
      netAmount: totalReceived - totalSent,
      recordCount: records.length,
      lastRecordTime: records.length > 0 ? records[0].eventTime : 0,
      records
    };
  }

  /**
   * 获取按事件类型的统计
   */
  public async getEventTypeStatistics(timeRange?: TimeRange): Promise<Map<string, EventTypeStat>> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    let timeCondition = '';
    const params: (string | number)[] = [];
    
    if (timeRange) {
      timeCondition = 'WHERE event_time BETWEEN ? AND ?';
      params.push(timeRange.start, timeRange.end);
    }

    const resultSet = await store.querySql(`
      SELECT event_type, SUM(amount) as total_amount, COUNT(*) as count
      FROM lelv_human_records 
      ${timeCondition}
      GROUP BY event_type
      ORDER BY total_amount DESC
    `, params);

    const stats = new Map<string, EventTypeStat>();
    while (resultSet.goToNextRow()) {
      const stat: EventTypeStat = {
        amount: resultSet.getDouble(1),
        count: resultSet.getLong(2)
      };
      stats.set(resultSet.getString(0), stat);
    }
    resultSet.close();

    return stats;
  }

  /**
   * 获取按关系类型的统计
   */
  public async getRelationshipTypeStatistics(timeRange?: TimeRange): Promise<Map<string, RelationshipTypeStat>> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    let timeCondition = '';
    const params: (string | number)[] = [];
    
    if (timeRange) {
      timeCondition = 'WHERE hr.event_time BETWEEN ? AND ?';
      params.push(timeRange.start, timeRange.end);
    }

    const resultSet = await store.querySql(`
      SELECT p.relationship_type, SUM(hr.amount) as total_amount, COUNT(*) as count
      FROM lelv_human_records hr
      LEFT JOIN lelv_persons p ON hr.person_id = p.id
      ${timeCondition}
      GROUP BY p.relationship_type
      ORDER BY total_amount DESC
    `, params);

    const stats = new Map<string, RelationshipTypeStat>();
    while (resultSet.goToNextRow()) {
      const stat: RelationshipTypeStat = {
        amount: resultSet.getDouble(1),
        count: resultSet.getLong(2)
      };
      stats.set(resultSet.getString(0), stat);
    }
    resultSet.close();

    return stats;
  }

  /**
   * 获取金额分布统计
   */
  public async getAmountDistribution(timeRange?: TimeRange): Promise<Map<string, number>> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    let timeCondition = '';
    const params: (string | number)[] = [];
    
    if (timeRange) {
      timeCondition = 'WHERE event_time BETWEEN ? AND ?';
      params.push(timeRange.start, timeRange.end);
    }

    const ranges: RangeItem[] = [
      { min: 0, max: 100, label: '100元以下', color: '#FF6B6B' },
      { min: 100, max: 500, label: '100-500元', color: '#4ECDC4' },
      { min: 500, max: 1000, label: '500-1000元', color: '#45B7D1' },
      { min: 1000, max: 2000, label: '1000-2000元', color: '#96CEB4' },
      { min: 2000, max: 5000, label: '2000-5000元', color: '#FFEAA7' },
      { min: 5000, max: 999999, label: '5000元以上', color: '#DDA0DD' }
    ];

    const distribution = new Map<string, number>();
    
    for (const range of ranges) {
      const resultSet = await store.querySql(`
        SELECT COUNT(*) as count
        FROM lelv_human_records 
        ${timeCondition ? timeCondition + ' AND' : 'WHERE'} amount >= ? AND amount < ?
      `, [...params, range.min, range.max]);

      let count = 0;
      if (resultSet.goToFirstRow()) {
        count = resultSet.getLong(0);
      }
      resultSet.close();
      
      distribution.set(range.label, count);
    }

    return distribution;
  }

  // ==================== 批量操作 ====================

  /**
   * 批量添加人物
   */
  public async batchAddPersons(persons: Person[]): Promise<string[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const ids: string[] = [];
    const now = Date.now();

    try {
      await store.beginTransaction();
      
      for (const person of persons) {
        const id = this.generateId();
        const insertSql = `
          INSERT INTO lelv_persons 
          (id, name, relationship_type, relationship_tags, phone, avatar, contact_id, create_time, update_time)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;

        await store.executeSql(insertSql, [
          id,
          person.name,
          person.relationshipType,
          JSON.stringify(person.relationshipTags),
          person.phone || null,
          person.avatar || null,
          person.contactId || null,
          now,
          now
        ]);
        
        ids.push(id);
      }
      
      await store.commit();
      console.info(`批量添加人物成功: ${ids.length}个`);
      return ids;
    } catch (error) {
      await store.rollback(void 0);
      console.error('批量添加人物失败:', JSON.stringify(error));
      throw new Error('批量添加人物失败');
    }
  }

  /**
   * 批量添加记录
   */
  public async batchAddRecords(records: HumanRecord[]): Promise<string[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const ids: string[] = [];
    const now = Date.now();

    try {
      await store.beginTransaction();
      
      for (const record of records) {
        const id = this.generateId();
        const insertSql = `
          INSERT INTO lelv_human_records 
          (id, type, event_type, custom_event_type, amount, event_time, person_id, location, remark, photos, custom_fields, create_time, update_time)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        `;

        await store.executeSql(insertSql, [
          id,
          record.type,
          record.eventType,
          record.customEventType || null,
          record.amount,
          record.eventTime,
          record.personId,
          record.location || null,
          record.remark || null,
          JSON.stringify(record.photos),
          this.stringifyCustomFields(record.customFields),
          now,
          now
        ]);
        
        ids.push(id);
      }
      
      await store.commit();
      console.info(`批量添加记录成功: ${ids.length}条`);
      return ids;
    } catch (error) {
      await store.rollback(void 0);
      console.error('批量添加记录失败:', JSON.stringify(error));
      throw new Error('批量添加记录失败');
    }
  }

  /**
   * 批量删除人物
   */
  public async batchDeletePersons(personIds: string[]): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    try {
      await store.beginTransaction();
      
      for (const personId of personIds) {
        // 先删除相关的人情记录
        await store.executeSql('DELETE FROM lelv_human_records WHERE person_id = ?', [personId]);
        // 再删除人物
        await store.executeSql('DELETE FROM lelv_persons WHERE id = ?', [personId]);
      }
      
      await store.commit();
      console.info(`批量删除人物成功: ${personIds.length}个`);
    } catch (error) {
      await store.rollback(void 0);
      console.error('批量删除人物失败:', JSON.stringify(error));
      throw new Error('批量删除人物失败');
    }
  }

  /**
   * 批量删除记录
   */
  public async batchDeleteRecords(recordIds: string[]): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    try {
      await store.beginTransaction();
      
      for (const recordId of recordIds) {
        await store.executeSql('DELETE FROM lelv_human_records WHERE id = ?', [recordId]);
      }
      
      await store.commit();
      console.info(`批量删除记录成功: ${recordIds.length}条`);
    } catch (error) {
      await store.rollback(void 0);
      console.error('批量删除记录失败:', JSON.stringify(error));
      throw new Error('批量删除记录失败');
    }
  }

  // ==================== 工具方法 ====================

  /**
   * 生成唯一ID
   */
  private generateId(): string {
    return Date.now().toString(36) + Math.random().toString(36).substr(2);
  }

  /**
   * 解析人物数据
   */
  private parsePersonsFromResultSet(resultSet: relationalStore.ResultSet): Person[] {
    const persons: Person[] = [];
    while (resultSet.goToNextRow()) {
      persons.push({
        id: resultSet.getString(0),
        name: resultSet.getString(1),
        relationshipType: resultSet.getString(2) as RelationshipType,
        relationshipTags: JSON.parse(resultSet.getString(3) || '[]') as string[],
        phone: resultSet.getString(4),
        avatar: resultSet.getString(5),
        contactId: resultSet.getString(6),
        createTime: resultSet.getLong(7),
        updateTime: resultSet.getLong(8)
      });
    }
    resultSet.close();
    return persons;
  }

  /**
   * 解析记录数据
   */
  private parseRecordsFromResultSet(resultSet: relationalStore.ResultSet): HumanRecord[] {
    const records: HumanRecord[] = [];
    
    while (resultSet.goToNextRow()) {
      // 由于使用了 LEFT JOIN，列的顺序是：
      // hr.id, hr.type, hr.event_type, hr.custom_event_type, hr.amount, hr.event_time, 
      // hr.person_id, hr.location, hr.remark, hr.photos, hr.custom_fields, hr.create_time, hr.update_time,
      // p.name as person_name, p.relationship_type, p.avatar
      
      // 获取人物关联字段（使用try-catch确保不影响主数据）
      let personName: string | undefined = undefined;
      let relationshipType: string | undefined = undefined;
      let avatar: string | undefined = undefined;
      
      try {
        // 尝试获取LEFT JOIN的字段（索引13, 14, 15）
        const value13 = resultSet.getString(13);
        const value14 = resultSet.getString(14);
        const value15 = resultSet.getString(15);
        
        personName = (value13 && value13 !== 'null' && value13 !== '0' && value13 !== '') ? value13 : undefined;
        relationshipType = (value14 && value14 !== 'null' && value14 !== '0' && value14 !== '') ? value14 : undefined;
        avatar = (value15 && value15 !== 'null' && value15 !== '0' && value15 !== '') ? value15 : undefined;
      } catch (error) {
        // 如果获取失败（可能没有JOIN），忽略错误继续
        console.warn('获取关联字段失败:', error);
      }
      
      const record: HumanRecord = {
        id: resultSet.getString(0),
        type: resultSet.getString(1) as RecordType,
        eventType: resultSet.getString(2) as EventType,
        customEventType: resultSet.getString(3),
        amount: resultSet.getDouble(4),
        eventTime: resultSet.getLong(5),
        personId: resultSet.getString(6),
        location: resultSet.getString(7),
        remark: resultSet.getString(8),
        photos: JSON.parse(resultSet.getString(9) || '[]') as string[],
        customFields: this.parseCustomFields(resultSet.getString(10) || '{}'),
        createTime: resultSet.getLong(11),
        updateTime: resultSet.getLong(12),
        // LEFT JOIN 的关联字段（可能为undefined）
        personName: personName,
        relationshipType: relationshipType,
        avatar: avatar
      };
      
      records.push(record);
    }
    resultSet.close();
    return records;
  }

  // ==================== 模板管理 ====================

  /**
   * 添加模板
   */
  public async addTemplate(template: TemplateConfig): Promise<string> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const id = this.generateId();
    const now = Date.now();
    
    const insertSql = `
      INSERT INTO lelv_templates 
      (id, name, event_type, amount, relationship_type, remark, is_default, create_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `;

    await store.executeSql(insertSql, [
      id,
      template.name,
      template.eventType,
      template.amount,
      template.relationshipType,
      template.remark || null,
      template.isDefault ? 1 : 0,
      now
    ]);

    return id;
  }

  /**
   * 获取所有模板
   */
  public async getAllTemplates(): Promise<TemplateConfig[]> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    const resultSet = await store.querySql('SELECT * FROM lelv_templates ORDER BY create_time DESC');
    return this.parseTemplatesFromResultSet(resultSet);
  }

  /**
   * 删除模板
   */
  public async deleteTemplate(id: string): Promise<void> {
    const store = this.dbManager.getStore();
    if (!store) throw new Error('数据库未初始化');

    await store.executeSql('DELETE FROM lelv_templates WHERE id = ?', [id]);
  }

  /**
   * 序列化自定义字段
   * 支持 Map 和普通对象两种类型
   */
  private stringifyCustomFields(customFields: Map<string, string> | Record<string, string> | undefined | null): string {
    try {
      // 处理 null 或 undefined
      if (!customFields) {
        return '[]';
      }
      
      // 如果是 Map 类型
      if (customFields instanceof Map) {
        return JSON.stringify(Array.from(customFields.entries()));
      }
      
      // 如果是普通对象
      if (typeof customFields === 'object') {
        const entries = Object.entries(customFields);
        return JSON.stringify(entries);
      }
      
      // 其他情况返回空数组
      return '[]';
    } catch (error) {
      console.error('序列化自定义字段失败:', error);
      return '[]';
    }
  }

  /**
   * 解析自定义字段
   */
  private parseCustomFields(jsonStr: string): Map<string, string> {
    try {
      const entries: [string, string][] = JSON.parse(jsonStr);
      const map = new Map<string, string>();
      if (Array.isArray(entries)) {
        entries.forEach((entry: [string, string]) => {
          map.set(entry[0], entry[1]);
        });
      }
      return map;
    } catch (error) {
      console.error('解析自定义字段失败:', error);
      return new Map<string, string>();
    }
  }

  /**
   * 解析模板数据
   */
  private parseTemplatesFromResultSet(resultSet: relationalStore.ResultSet): TemplateConfig[] {
    const templates: TemplateConfig[] = [];
    while (resultSet.goToNextRow()) {
      const template: TemplateConfig = {
        id: resultSet.getString(0),
        name: resultSet.getString(1),
        eventType: resultSet.getString(2) as EventType,
        amount: resultSet.getDouble(3),
        relationshipType: resultSet.getString(4) as RelationshipType,
        remark: resultSet.getString(5),
        isDefault: resultSet.getLong(6) === 1
      };
      templates.push(template);
    }
    resultSet.close();
    return templates;
  }
}
