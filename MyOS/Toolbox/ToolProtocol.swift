//
//  ToolProtocol.swift
//  MyOS - 工具协议定义
//
//  统一的工具接口，所有工具都要遵循这个协议
//

import SwiftUI

// MARK: - 工具协议
/// 所有工具必须遵循此协议，确保统一的接口
protocol Tool: Identifiable {
    /// 工具唯一标识符
    var id: String { get }
    
    /// 工具名称
    var name: String { get }
    
    /// 工具描述
    var description: String { get }
    
    /// SF Symbol 图标名
    var icon: String { get }
    
    /// 工具分类（可选，用于未来分组）
    var category: ToolCategory { get }
    
    /// 是否需要网络连接
    var requiresNetwork: Bool { get }
    
    /// 工具的主视图
    @ViewBuilder
    func makeView(themeColor: Color, backgroundMode: BackgroundMode) -> AnyView
}

// MARK: - 工具分类
enum ToolCategory: String, CaseIterable {
    case conversion = "转换工具"
    case media = "媒体工具"
    case time = "时间工具"
    case text = "文本工具"
    case developer = "开发工具"
    case other = "其他"
    
    var icon: String {
        switch self {
        case .conversion: return "arrow.left.arrow.right"
        case .media: return "photo.on.rectangle.angled"
        case .time: return "clock"
        case .text: return "textformat"
        case .developer: return "chevron.left.forwardslash.chevron.right"
        case .other: return "square.grid.2x2"
        }
    }
}

// MARK: - 默认实现（简化工具创建）
extension Tool {
    var requiresNetwork: Bool { false }
    var category: ToolCategory { .other }
}

