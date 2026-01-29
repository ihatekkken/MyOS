//
//  TimerTool.swift
//  MyOS - 计时器工具
//

import SwiftUI

// MARK: - 计时器工具
struct TimerTool: Tool {
    let id = "timer"
    let name = "计时器"
    let description = "倒计时与秒表"
    let icon = "timer"
    let category: ToolCategory = .time
    
    func makeView(themeColor: Color, backgroundMode: BackgroundMode) -> AnyView {
        AnyView(TimerView(themeColor: themeColor, backgroundMode: backgroundMode))
    }
}

// MARK: - 计时器视图
struct TimerView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @State private var selectedTab = 0
    @State private var seconds = 0
    @State private var isRunning = false
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "计时器")
                
                // Tab 切换
                Picker("模式", selection: $selectedTab) {
                    Text("倒计时").tag(0)
                    Text("秒表").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                
                Spacer()
                
                if selectedTab == 0 {
                    // 倒计时
                    VStack(spacing: 40) {
                        Text(timeString(from: seconds))
                            .font(.system(size: 60, weight: .bold, design: .rounded))
                            .foregroundStyle(themeColor)
                        
                        HStack(spacing: 20) {
                            Button("1分钟") {
                                seconds = 60
                            }
                            .buttonStyle(TimerButtonStyle(themeColor: themeColor))
                            
                            Button("5分钟") {
                                seconds = 300
                            }
                            .buttonStyle(TimerButtonStyle(themeColor: themeColor))
                            
                            Button("10分钟") {
                                seconds = 600
                            }
                            .buttonStyle(TimerButtonStyle(themeColor: themeColor))
                        }
                        
                        Button(isRunning ? "暂停" : "开始") {
                            isRunning.toggle()
                        }
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .background(themeColor)
                        .cornerRadius(16)
                    }
                } else {
                    // 秒表
                    VStack(spacing: 40) {
                        Text(timeString(from: seconds))
                            .font(.system(size: 60, weight: .bold, design: .rounded))
                            .foregroundStyle(themeColor)
                        
                        HStack(spacing: 20) {
                            Button(isRunning ? "停止" : "开始") {
                                isRunning.toggle()
                            }
                            .buttonStyle(TimerButtonStyle(themeColor: themeColor))
                            
                            Button("重置") {
                                isRunning = false
                                seconds = 0
                            }
                            .buttonStyle(TimerButtonStyle(themeColor: .gray))
                        }
                    }
                }
                
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
    }
    
    func timeString(from totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// 计时器按钮样式
struct TimerButtonStyle: ButtonStyle {
    let themeColor: Color
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(themeColor.opacity(configuration.isPressed ? 0.5 : 1))
            .cornerRadius(12)
    }
}

