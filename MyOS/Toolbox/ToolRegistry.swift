//
//  ToolRegistry.swift
//  MyOS - 工具注册中心
//
//  统一管理所有工具的注册和获取
//

import Foundation
import SwiftUI

// MARK: - 工具注册中心
class ToolRegistry: ObservableObject {
    /// 单例
    static let shared = ToolRegistry()
    
    /// 已注册的工具列表
    @Published private(set) var registeredTools: [any Tool] = []
    
    private init() {
        // 自动注册所有工具
        registerDefaultTools()
    }
    
    /// 注册默认工具
    private func registerDefaultTools() {
        // 🔧 在这里注册所有工具
        // 新增工具时，只需在这里添加一行代码！
        register(UnitConverterTool())
        register(QRCodeTool())
        register(TimerTool())
        register(TextTool())
        
        // 🆕 未来新增工具：
        // register(JsonFormatterTool())
        // register(Base64Tool())
        // register(ColorPickerTool())
        // register(MarkdownPreviewTool())
    }
    
    /// 注册工具
    func register(_ tool: any Tool) {
        // 检查是否已存在
        if !registeredTools.contains(where: { $0.id == tool.id }) {
            registeredTools.append(tool)
        }
    }
    
    /// 获取所有工具
    func getAllTools() -> [any Tool] {
        return registeredTools
    }
    
    /// 根据分类获取工具
    func getTools(by category: ToolCategory) -> [any Tool] {
        return registeredTools.filter { $0.category == category }
    }
    
    /// 根据ID获取工具
    func getTool(by id: String) -> (any Tool)? {
        return registeredTools.first { $0.id == id }
    }
    
    /// 搜索工具
    func searchTools(keyword: String) -> [any Tool] {
        let lowercased = keyword.lowercased()
        return registeredTools.filter {
            $0.name.lowercased().contains(lowercased) ||
            $0.description.lowercased().contains(lowercased)
        }
    }
}

