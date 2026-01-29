//
//  ToolboxView.swift
//  MyOS - 工具箱主页
//
//  从 ToolRegistry 动态加载所有工具
//

import SwiftUI

// MARK: - 工具箱主页
struct ToolboxView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    // 从注册中心获取所有工具
    private let tools = ToolRegistry.shared.getAllTools()
    
    // 搜索功能（可选）
    @State private var searchText = ""
    
    // 过滤后的工具
    var filteredTools: [any Tool] {
        if searchText.isEmpty {
            return tools
        } else {
            return ToolRegistry.shared.searchTools(keyword: searchText)
        }
    }
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "工具箱") {
                    // 右上角显示工具数量
                    Text("\(tools.count) 个")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.gray.opacity(0.3))
                        .clipShape(Capsule())
                }
                
                // 搜索框（可选功能）
                if tools.count > 6 {
                    SearchBar(text: $searchText, themeColor: themeColor)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                }
                
                // 工具网格
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(filteredTools, id: \.id) { tool in
                            NavigationLink {
                                // 动态创建工具视图
                                tool.makeView(themeColor: themeColor, backgroundMode: backgroundMode)
                            } label: {
                                ToolCardView(
                                    tool: tool,
                                    themeColor: themeColor
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
    }
}

// MARK: - 工具卡片（支持协议）
struct ToolCardView: View {
    let tool: any Tool
    let themeColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            // 图标
            ZStack {
                Circle()
                    .fill(themeColor.opacity(0.15))
                    .frame(width: 50, height: 50)
                
                Image(systemName: tool.icon)
                    .font(.title2)
                    .foregroundStyle(themeColor)
            }
            
            // 信息
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(tool.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    if tool.requiresNetwork {
                        Image(systemName: "wifi")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }
                
                Text(tool.description)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
    }
}

// MARK: - 搜索框组件
struct SearchBar: View {
    @Binding var text: String
    let themeColor: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.white.opacity(0.5))
            
            TextField("搜索工具", text: $text)
                .foregroundStyle(.white)
                .accentColor(themeColor)
            
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }
}

