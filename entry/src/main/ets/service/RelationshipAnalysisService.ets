/**
 * 关系分析服务
 * 提供关系亲密度分析、往来频次统计等功能
 */

import { DataService } from './DataService';
import { Person, HumanRecord, RecordType, RelationshipType } from '../model/DataModels';

/**
 * 关系亲密度数据
 */
export interface RelationshipIntimacy {
  // 人物ID
  personId: string;
  
  // 人物姓名
  personName: string;
  
  // 关系类型
  relationshipType: RelationshipType;
  
  // 亲密度评分 (0-100)
  intimacyScore: number;
  
  // 往来次数
  interactionCount: number;
  
  // 往来总金额
  totalAmount: number;
  
  // 平均金额
  averageAmount: number;
  
  // 最近往来时间
  lastInteractionTime: number;
  
  // 往来频率（次/月）
  frequency: number;
  
  // 收支平衡度 (-1到1，0最平衡)
  balanceRatio: number;
  
  // 关系状态（活跃/正常/冷淡）
  status: string;
  
  // 评级（S/A/B/C/D）
  grade: string;
}

/**
 * 往来频次数据
 */
export interface InteractionFrequency {
  // 时间段（年-月）
  period: string;
  
  // 收到次数
  receivedCount: number;
  
  // 送出次数
  sentCount: number;
  
  // 总次数
  totalCount: number;
  
  // 总金额
  totalAmount: number;
}

/**
 * 时间线事件
 */
export interface TimelineEvent {
  // 事件ID
  id: string;
  
  // 人物姓名
  personName: string;
  
  // 事件类型
  eventType: string;
  
  // 记录类型（收到/送出）
  recordType: RecordType;
  
  // 金额
  amount: number;
  
  // 时间
  time: number;
  
  // 备注
  remark?: string;
}

/**
 * 关系热力图数据
 */
export interface RelationshipHeatmap {
  // 关系类型
  relationshipType: RelationshipType;
  
  // 人数
  personCount: number;
  
  // 往来次数
  interactionCount: number;
  
  // 总金额
  totalAmount: number;
  
  // 平均亲密度
  averageIntimacy: number;
  
  // 活跃人数
  activeCount: number;
}

/**
 * 关系分析服务
 */
export class RelationshipAnalysisService {
  private static instance: RelationshipAnalysisService;
  private dataService: DataService;

  private constructor() {
    this.dataService = DataService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): RelationshipAnalysisService {
    if (!RelationshipAnalysisService.instance) {
      RelationshipAnalysisService.instance = new RelationshipAnalysisService();
    }
    return RelationshipAnalysisService.instance;
  }

  /**
   * 计算关系亲密度
   */
  public async calculateIntimacy(personId: string): Promise<RelationshipIntimacy | null> {
    try {
      const person = await this.dataService.getPersonById(personId);
      if (!person) {
        return null;
      }

      // 获取所有记录并过滤
      const allRecords = await this.dataService.getAllRecords();
      const records = allRecords.filter(r => r.personId === personId);

      if (records.length === 0) {
        return null;
      }

      // 按时间排序
      records.sort((a, b) => b.eventTime - a.eventTime);

      // 计算统计数据
      let totalAmount = 0;
      let receivedAmount = 0;
      let sentAmount = 0;
      let receivedCount = 0;
      let sentCount = 0;

      for (let i = 0; i < records.length; i++) {
        const record = records[i];
        totalAmount += record.amount;
        if (record.type === RecordType.RECEIVED) {
          receivedAmount += record.amount;
          receivedCount++;
        } else {
          sentAmount += record.amount;
          sentCount++;
        }
      }

      const interactionCount = records.length;
      const averageAmount = Math.round(totalAmount / interactionCount);
      const lastInteractionTime = records[0].eventTime;

      // 计算往来频率（次/月）
      const firstInteractionTime = records[records.length - 1].eventTime;
      const timeSpanMonths = Math.max(1, (lastInteractionTime - firstInteractionTime) / (30 * 24 * 60 * 60 * 1000));
      const frequency = Math.round((interactionCount / timeSpanMonths) * 10) / 10;

      // 计算收支平衡度
      const maxAmount = Math.max(receivedAmount, sentAmount);
      const balanceRatio = maxAmount > 0 ? (sentAmount - receivedAmount) / maxAmount : 0;

      // 计算亲密度评分 (0-100)
      const intimacyScore = this.calculateIntimacyScore(
        interactionCount,
        totalAmount,
        frequency,
        lastInteractionTime,
        balanceRatio
      );

      // 确定关系状态
      const daysSinceLastInteraction = Math.floor((Date.now() - lastInteractionTime) / (24 * 60 * 60 * 1000));
      let status = '正常';
      if (daysSinceLastInteraction < 90) {
        status = '活跃';
      } else if (daysSinceLastInteraction > 365) {
        status = '冷淡';
      }

      // 确定评级
      const grade = this.getGrade(intimacyScore);

      const result: RelationshipIntimacy = {
        personId: personId,
        personName: person.name,
        relationshipType: person.relationshipType as RelationshipType,
        intimacyScore: intimacyScore,
        interactionCount: interactionCount,
        totalAmount: totalAmount,
        averageAmount: averageAmount,
        lastInteractionTime: lastInteractionTime,
        frequency: frequency,
        balanceRatio: balanceRatio,
        status: status,
        grade: grade
      };

      return result;
    } catch (error) {
      console.error('计算关系亲密度失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 计算亲密度评分
   */
  private calculateIntimacyScore(
    interactionCount: number,
    totalAmount: number,
    frequency: number,
    lastInteractionTime: number,
    balanceRatio: number
  ): number {
    let score = 0;

    // 1. 往来次数 (30分)
    if (interactionCount >= 20) {
      score += 30;
    } else if (interactionCount >= 10) {
      score += 25;
    } else if (interactionCount >= 5) {
      score += 20;
    } else if (interactionCount >= 3) {
      score += 15;
    } else {
      score += 10;
    }

    // 2. 往来金额 (20分)
    if (totalAmount >= 10000) {
      score += 20;
    } else if (totalAmount >= 5000) {
      score += 16;
    } else if (totalAmount >= 2000) {
      score += 12;
    } else if (totalAmount >= 1000) {
      score += 8;
    } else {
      score += 4;
    }

    // 3. 往来频率 (20分)
    if (frequency >= 2) {
      score += 20;
    } else if (frequency >= 1) {
      score += 16;
    } else if (frequency >= 0.5) {
      score += 12;
    } else if (frequency >= 0.2) {
      score += 8;
    } else {
      score += 4;
    }

    // 4. 时效性 (20分)
    const daysSinceLastInteraction = Math.floor((Date.now() - lastInteractionTime) / (24 * 60 * 60 * 1000));
    if (daysSinceLastInteraction < 30) {
      score += 20;
    } else if (daysSinceLastInteraction < 90) {
      score += 16;
    } else if (daysSinceLastInteraction < 180) {
      score += 12;
    } else if (daysSinceLastInteraction < 365) {
      score += 8;
    } else {
      score += 4;
    }

    // 5. 收支平衡度 (10分)
    const absBalance = Math.abs(balanceRatio);
    if (absBalance <= 0.2) {
      score += 10; // 非常平衡
    } else if (absBalance <= 0.4) {
      score += 8;
    } else if (absBalance <= 0.6) {
      score += 6;
    } else {
      score += 4;
    }

    return Math.min(100, score);
  }

  /**
   * 获取评级
   */
  private getGrade(score: number): string {
    if (score >= 90) {
      return 'S';
    } else if (score >= 80) {
      return 'A';
    } else if (score >= 70) {
      return 'B';
    } else if (score >= 60) {
      return 'C';
    } else {
      return 'D';
    }
  }

  /**
   * 获取所有人的亲密度排名
   */
  public async getIntimacyRanking(): Promise<RelationshipIntimacy[]> {
    try {
      const persons = await this.dataService.getAllPersons();
      const intimacyList: RelationshipIntimacy[] = [];

      for (let i = 0; i < persons.length; i++) {
        const person = persons[i];
        const intimacy = await this.calculateIntimacy(person.id);
        if (intimacy) {
          intimacyList.push(intimacy);
        }
      }

      // 按亲密度评分降序排序
      intimacyList.sort((a, b) => b.intimacyScore - a.intimacyScore);

      return intimacyList;
    } catch (error) {
      console.error('获取亲密度排名失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取往来频次统计
   */
  public async getInteractionFrequency(personId?: string): Promise<InteractionFrequency[]> {
    try {
      let allRecords = await this.dataService.getAllRecords();
      
      // 如果指定人物ID，过滤该人物的记录
      if (personId) {
        allRecords = allRecords.filter(r => r.personId === personId);
      }

      // 按月份分组统计
      const frequencyMap = new Map<string, InteractionFrequency>();

      for (let i = 0; i < allRecords.length; i++) {
        const record = allRecords[i];
        const date = new Date(record.eventTime);
        const period = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;

        if (!frequencyMap.has(period)) {
          const newFreq: InteractionFrequency = {
            period: period,
            receivedCount: 0,
            sentCount: 0,
            totalCount: 0,
            totalAmount: 0
          };
          frequencyMap.set(period, newFreq);
        }

        const freq = frequencyMap.get(period)!;
        freq.totalCount++;
        freq.totalAmount += record.amount;

        if (record.type === RecordType.RECEIVED) {
          freq.receivedCount++;
        } else {
          freq.sentCount++;
        }
      }

      // 转换为数组并按时间排序
      const result: InteractionFrequency[] = Array.from(frequencyMap.values());
      result.sort((a, b) => a.period.localeCompare(b.period));

      return result;
    } catch (error) {
      console.error('获取往来频次失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取互动时间线
   */
  public async getTimeline(personId?: string, limit?: number): Promise<TimelineEvent[]> {
    try {
      let allRecords = await this.dataService.getAllRecords();
      
      // 如果指定人物ID，过滤该人物的记录
      if (personId) {
        allRecords = allRecords.filter(r => r.personId === personId);
      }

      // 按时间倒序排序
      allRecords.sort((a, b) => b.eventTime - a.eventTime);

      // 限制数量
      if (limit && limit > 0) {
        allRecords = allRecords.slice(0, limit);
      }

      // 转换为时间线事件
      const timeline: TimelineEvent[] = [];
      
      for (let i = 0; i < allRecords.length; i++) {
        const record = allRecords[i];
        const person = await this.dataService.getPersonById(record.personId);
        
        const event: TimelineEvent = {
          id: record.id,
          personName: person ? person.name : '未知',
          eventType: record.eventType,
          recordType: record.type,
          amount: record.amount,
          time: record.eventTime,
          remark: record.remark
        };
        
        timeline.push(event);
      }

      return timeline;
    } catch (error) {
      console.error('获取互动时间线失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取关系热力图数据
   */
  public async getRelationshipHeatmap(): Promise<RelationshipHeatmap[]> {
    try {
      const persons = await this.dataService.getAllPersons();
      const heatmapMap = new Map<RelationshipType, RelationshipHeatmap>();

      // 初始化所有关系类型
      const relationshipTypes = [
        RelationshipType.RELATIVE,
        RelationshipType.FRIEND,
        RelationshipType.CLASSMATE,
        RelationshipType.COLLEAGUE,
        RelationshipType.LEADER,
        RelationshipType.NEIGHBOR,
        RelationshipType.OTHER
      ];

      for (let i = 0; i < relationshipTypes.length; i++) {
        const type = relationshipTypes[i];
        const heatmap: RelationshipHeatmap = {
          relationshipType: type,
          personCount: 0,
          interactionCount: 0,
          totalAmount: 0,
          averageIntimacy: 0,
          activeCount: 0
        };
        heatmapMap.set(type, heatmap);
      }

      // 统计每个关系类型的数据
      let totalIntimacyScores = new Map<RelationshipType, number>();
      
      for (let i = 0; i < persons.length; i++) {
        const person = persons[i];
        const type = person.relationshipType as RelationshipType;
        const heatmap = heatmapMap.get(type);
        
        if (heatmap) {
          heatmap.personCount++;

          // 获取该人物的亲密度数据
          const intimacy = await this.calculateIntimacy(person.id);
          if (intimacy) {
            heatmap.interactionCount += intimacy.interactionCount;
            heatmap.totalAmount += intimacy.totalAmount;

            // 累加亲密度评分
            const currentScore = totalIntimacyScores.get(type) || 0;
            totalIntimacyScores.set(type, currentScore + intimacy.intimacyScore);

            // 统计活跃人数（亲密度>=70分）
            if (intimacy.intimacyScore >= 70) {
              heatmap.activeCount++;
            }
          }
        }
      }

      // 计算平均亲密度
      for (const entry of heatmapMap.entries()) {
        const type = entry[0];
        const heatmap = entry[1];
        const totalScore = totalIntimacyScores.get(type) || 0;
        if (heatmap.personCount > 0) {
          heatmap.averageIntimacy = Math.round(totalScore / heatmap.personCount);
        }
      }

      // 转换为数组并按人数排序
      const result: RelationshipHeatmap[] = Array.from(heatmapMap.values());
      result.sort((a, b) => b.personCount - a.personCount);

      return result;
    } catch (error) {
      console.error('获取关系热力图数据失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取关系类型名称
   */
  public getRelationshipTypeName(type: RelationshipType): string {
    switch (type) {
      case RelationshipType.RELATIVE:
        return '亲戚';
      case RelationshipType.FRIEND:
        return '朋友';
      case RelationshipType.CLASSMATE:
        return '同学';
      case RelationshipType.COLLEAGUE:
        return '同事';
      case RelationshipType.LEADER:
        return '领导';
      case RelationshipType.NEIGHBOR:
        return '邻居';
      case RelationshipType.OTHER:
        return '其他';
      default:
        return '未知';
    }
  }

  /**
   * 获取评级颜色
   */
  public getGradeColor(grade: string): string {
    switch (grade) {
      case 'S':
        return '#FF6B6B'; // 红色
      case 'A':
        return '#4ECDC4'; // 青色
      case 'B':
        return '#45B7D1'; // 蓝色
      case 'C':
        return '#FFA726'; // 橙色
      case 'D':
        return '#BDBDBD'; // 灰色
      default:
        return '#BDBDBD';
    }
  }

  /**
   * 获取状态颜色
   */
  public getStatusColor(status: string): string {
    switch (status) {
      case '活跃':
        return '#52C41A'; // 绿色
      case '正常':
        return '#1890FF'; // 蓝色
      case '冷淡':
        return '#FF4D4F'; // 红色
      default:
        return '#8C8C8C';
    }
  }
}
