/**
 * 年度报告服务
 * 生成年度人情往来数据报告
 */

import { DataService } from './DataService';
import { RelationshipAnalysisService } from './RelationshipAnalysisService';
import { HumanRecord, RecordType, EventType, RelationshipType } from '../model/DataModels';

/**
 * 年度报告数据
 */
export interface AnnualReport {
  // 报告年份
  year: number;
  
  // 基础统计
  basicStats: AnnualBasicStats;
  
  // 亮点数据
  highlights: AnnualHighlight[];
  
  // 月度数据
  monthlyData: MonthlyData[];
  
  // 关系洞察
  relationshipInsights: RelationshipInsight[];
  
  // 事件统计
  eventStats: EventStat[];
  
  // 个人成就
  achievements: Achievement[];
}

/**
 * 年度基础统计
 */
export interface AnnualBasicStats {
  // 总收入
  totalReceived: number;
  
  // 总支出
  totalSent: number;
  
  // 净差额
  netAmount: number;
  
  // 记录总数
  totalRecords: number;
  
  // 人物总数
  totalPersons: number;
  
  // 平均每笔金额
  averageAmount: number;
  
  // 最大单笔
  maxAmount: number;
  
  // 最小单笔
  minAmount: number;
}

/**
 * 年度亮点
 */
export interface AnnualHighlight {
  // 图标
  icon: string;
  
  // 标题
  title: string;
  
  // 数值
  value: string;
  
  // 描述
  description: string;
  
  // 颜色
  color: string;
}

/**
 * 月度数据
 */
export interface MonthlyData {
  // 月份
  month: number;
  
  // 收入
  received: number;
  
  // 支出
  sent: number;
  
  // 记录数
  count: number;
}

/**
 * 关系洞察
 */
export interface RelationshipInsight {
  // 类型
  type: string;
  
  // 标题
  title: string;
  
  // 描述
  description: string;
  
  // 人物列表
  persons: string[];
}

/**
 * 事件统计
 */
export interface EventStat {
  // 事件类型
  eventType: EventType;
  
  // 事件名称
  eventName: string;
  
  // 次数
  count: number;
  
  // 金额
  amount: number;
  
  // 占比
  percentage: number;
}

/**
 * 成就
 */
export interface Achievement {
  // 图标
  icon: string;
  
  // 名称
  name: string;
  
  // 描述
  description: string;
  
  // 是否达成
  achieved: boolean;
}

/**
 * 年度报告服务
 */
export class AnnualReportService {
  private static instance: AnnualReportService;
  private dataService: DataService;
  private relationshipService: RelationshipAnalysisService;

  private constructor() {
    this.dataService = DataService.getInstance();
    this.relationshipService = RelationshipAnalysisService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): AnnualReportService {
    if (!AnnualReportService.instance) {
      AnnualReportService.instance = new AnnualReportService();
    }
    return AnnualReportService.instance;
  }

  /**
   * 生成年度报告
   */
  public async generateReport(year: number): Promise<AnnualReport> {
    try {
      // 获取年度数据
      const yearStart = new Date(year, 0, 1, 0, 0, 0, 0).getTime();
      const yearEnd = new Date(year, 11, 31, 23, 59, 59, 999).getTime();
      
      const allRecords = await this.dataService.getAllRecords();
      const yearRecords = allRecords.filter(record => 
        record.eventTime >= yearStart && record.eventTime <= yearEnd
      );

      // 生成各项数据
      const basicStats = this.calculateBasicStats(yearRecords);
      const highlights = this.generateHighlights(yearRecords, basicStats);
      const monthlyData = this.calculateMonthlyData(yearRecords, year);
      const relationshipInsights = await this.generateRelationshipInsights(yearRecords);
      const eventStats = this.calculateEventStats(yearRecords);
      const achievements = this.calculateAchievements(yearRecords, basicStats);

      const report: AnnualReport = {
        year: year,
        basicStats: basicStats,
        highlights: highlights,
        monthlyData: monthlyData,
        relationshipInsights: relationshipInsights,
        eventStats: eventStats,
        achievements: achievements
      };

      return report;
    } catch (error) {
      console.error('生成年度报告失败:', JSON.stringify(error));
      throw new Error('Failed to generate annual report');
    }
  }

  /**
   * 计算基础统计
   */
  private calculateBasicStats(records: HumanRecord[]): AnnualBasicStats {
    let totalReceived = 0;
    let totalSent = 0;
    let amounts: number[] = [];
    const personIds = new Set<string>();

    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      amounts.push(record.amount);
      personIds.add(record.personId);

      if (record.type === RecordType.RECEIVED) {
        totalReceived += record.amount;
      } else {
        totalSent += record.amount;
      }
    }

    const totalRecords = records.length;
    const averageAmount = totalRecords > 0 ? Math.round((totalReceived + totalSent) / totalRecords) : 0;
    const maxAmount = amounts.length > 0 ? Math.max(...amounts) : 0;
    const minAmount = amounts.length > 0 ? Math.min(...amounts) : 0;

    const stats: AnnualBasicStats = {
      totalReceived: totalReceived,
      totalSent: totalSent,
      netAmount: totalReceived - totalSent,
      totalRecords: totalRecords,
      totalPersons: personIds.size,
      averageAmount: averageAmount,
      maxAmount: maxAmount,
      minAmount: minAmount
    };

    return stats;
  }

  /**
   * 生成亮点数据
   */
  private generateHighlights(records: HumanRecord[], stats: AnnualBasicStats): AnnualHighlight[] {
    const highlights: AnnualHighlight[] = [];

    // 总往来金额
    highlights.push({
      icon: '💰',
      title: '总往来金额',
      value: `¥${Math.round(stats.totalReceived + stats.totalSent)}`,
      description: `今年共${stats.totalRecords}笔往来`,
      color: '#FF6B6B'
    });

    // 往来人数
    highlights.push({
      icon: '👥',
      title: '往来人数',
      value: `${stats.totalPersons}人`,
      description: '维系了珍贵的人际关系',
      color: '#4ECDC4'
    });

    // 收支状态
    const balanceStatus = stats.netAmount >= 0 ? '盈余' : '亏欠';
    highlights.push({
      icon: stats.netAmount >= 0 ? '📈' : '📉',
      title: '收支状态',
      value: `${balanceStatus}¥${Math.abs(Math.round(stats.netAmount))}`,
      description: stats.netAmount >= 0 ? '人缘不错哦' : '注意回礼平衡',
      color: stats.netAmount >= 0 ? '#52C41A' : '#FFA726'
    });

    // 平均金额
    highlights.push({
      icon: '📊',
      title: '平均金额',
      value: `¥${stats.averageAmount}`,
      description: '每笔往来的平均数额',
      color: '#45B7D1'
    });

    return highlights;
  }

  /**
   * 计算月度数据
   */
  private calculateMonthlyData(records: HumanRecord[], year: number): MonthlyData[] {
    const monthlyMap = new Map<number, MonthlyData>();

    // 初始化12个月
    for (let month = 1; month <= 12; month++) {
      const data: MonthlyData = {
        month: month,
        received: 0,
        sent: 0,
        count: 0
      };
      monthlyMap.set(month, data);
    }

    // 统计每月数据
    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      const date = new Date(record.eventTime);
      const month = date.getMonth() + 1;
      const data = monthlyMap.get(month);

      if (data) {
        data.count++;
        if (record.type === RecordType.RECEIVED) {
          data.received += record.amount;
        } else {
          data.sent += record.amount;
        }
      }
    }

    return Array.from(monthlyMap.values());
  }

  /**
   * 生成关系洞察
   */
  private async generateRelationshipInsights(records: HumanRecord[]): Promise<RelationshipInsight[]> {
    const insights: RelationshipInsight[] = [];

    try {
      // 获取亲密度排名
      const intimacyRanking = await this.relationshipService.getIntimacyRanking();

      // 最亲密的人
      if (intimacyRanking.length > 0) {
        const topPersons = intimacyRanking.slice(0, 3).map(item => item.personName);
        insights.push({
          type: 'top_intimacy',
          title: '最亲密的人',
          description: '今年往来最频繁、关系最紧密的朋友',
          persons: topPersons
        });
      }

      // 需要关注的关系
      const needAttention = intimacyRanking.filter(item => item.status === '冷淡');
      if (needAttention.length > 0) {
        const persons = needAttention.slice(0, 3).map(item => item.personName);
        insights.push({
          type: 'need_attention',
          title: '需要关注的关系',
          description: '这些朋友很久没联系了，记得问候一下',
          persons: persons
        });
      }

      // 新增关系
      const allPersons = await this.dataService.getAllPersons();
      const newPersons = allPersons.filter(person => {
        const createYear = new Date(person.createTime || 0).getFullYear();
        return createYear === new Date().getFullYear();
      });
      
      if (newPersons.length > 0) {
        const persons = newPersons.slice(0, 5).map(p => p.name);
        insights.push({
          type: 'new_relationships',
          title: '新增关系',
          description: `今年认识了${newPersons.length}位新朋友`,
          persons: persons
        });
      }
    } catch (error) {
      console.error('生成关系洞察失败:', JSON.stringify(error));
    }

    return insights;
  }

  /**
   * 计算事件统计
   */
  private calculateEventStats(records: HumanRecord[]): EventStat[] {
    const eventMap = new Map<EventType, EventStat>();
    let totalAmount = 0;

    // 统计每种事件类型
    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      totalAmount += record.amount;

      if (!eventMap.has(record.eventType)) {
        const stat: EventStat = {
          eventType: record.eventType,
          eventName: this.getEventTypeName(record.eventType),
          count: 0,
          amount: 0,
          percentage: 0
        };
        eventMap.set(record.eventType, stat);
      }

      const stat = eventMap.get(record.eventType)!;
      stat.count++;
      stat.amount += record.amount;
    }

    // 计算占比
    const stats = Array.from(eventMap.values());
    for (let i = 0; i < stats.length; i++) {
      const stat = stats[i];
      stat.percentage = totalAmount > 0 ? Math.round((stat.amount / totalAmount) * 100) : 0;
    }

    // 按金额降序排序
    stats.sort((a, b) => b.amount - a.amount);

    return stats;
  }

  /**
   * 计算成就
   */
  private calculateAchievements(records: HumanRecord[], stats: AnnualBasicStats): Achievement[] {
    const achievements: Achievement[] = [];

    // 记录达人
    achievements.push({
      icon: '📝',
      name: '记录达人',
      description: `记录了${stats.totalRecords}笔往来`,
      achieved: stats.totalRecords >= 50
    });

    // 社交之星
    achievements.push({
      icon: '🌟',
      name: '社交之星',
      description: `维系了${stats.totalPersons}位朋友`,
      achieved: stats.totalPersons >= 20
    });

    // 礼尚往来
    achievements.push({
      icon: '🤝',
      name: '礼尚往来',
      description: '收支基本平衡',
      achieved: Math.abs(stats.netAmount) <= stats.totalReceived * 0.2
    });

    // 慷慨大方
    achievements.push({
      icon: '🎁',
      name: '慷慨大方',
      description: `送出了¥${Math.round(stats.totalSent)}`,
      achieved: stats.totalSent >= 5000
    });

    // 人缘王者
    achievements.push({
      icon: '👑',
      name: '人缘王者',
      description: `收到了¥${Math.round(stats.totalReceived)}`,
      achieved: stats.totalReceived >= 5000
    });

    // 细致入微
    achievements.push({
      icon: '✨',
      name: '细致入微',
      description: '坚持记录每一笔往来',
      achieved: stats.totalRecords >= 100
    });

    return achievements;
  }

  /**
   * 获取事件类型名称
   */
  private getEventTypeName(type: EventType): string {
    switch (type) {
      case EventType.WEDDING:
        return '婚礼';
      case EventType.FUNERAL:
        return '丧礼';
      case EventType.BIRTHDAY:
        return '生日';
      case EventType.FULL_MOON:
        return '满月';
      case EventType.GRADUATION:
        return '升学';
      case EventType.MOVING:
        return '乔迁';
      case EventType.HOLIDAY:
        return '节日';
      case EventType.VISIT_SICK:
        return '探病';
      case EventType.OTHER:
        return '其他';
      default:
        return '未知';
    }
  }

  /**
   * 生成报告文本（用于分享）
   */
  public generateReportText(report: AnnualReport): string {
    const text = `
📊 ${report.year}年人情往来年度报告

━━━━━━━━━━━━━━━━━━━━━━

💰 基础数据
• 总往来：${report.basicStats.totalRecords}笔
• 往来人数：${report.basicStats.totalPersons}人
• 总收入：¥${Math.round(report.basicStats.totalReceived)}
• 总支出：¥${Math.round(report.basicStats.totalSent)}
• 净差额：¥${Math.round(report.basicStats.netAmount)}

━━━━━━━━━━━━━━━━━━━━━━

✨ 年度亮点
${report.highlights.map(h => `${h.icon} ${h.title}：${h.value}\n   ${h.description}`).join('\n')}

━━━━━━━━━━━━━━━━━━━━━━

🎯 事件统计
${report.eventStats.map((e, i) => `${i + 1}. ${e.eventName}：${e.count}次 ¥${Math.round(e.amount)} (${e.percentage}%)`).join('\n')}

━━━━━━━━━━━━━━━━━━━━━━

🏆 达成成就
${report.achievements.filter(a => a.achieved).map(a => `${a.icon} ${a.name} - ${a.description}`).join('\n')}

━━━━━━━━━━━━━━━━━━━━━━

感谢有你们的陪伴，让${report.year}年充满温暖！
`;
    return text;
  }
}
