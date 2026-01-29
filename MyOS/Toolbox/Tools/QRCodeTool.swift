//
//  QRCodeTool.swift
//  MyOS - 二维码工具
//

import SwiftUI

// MARK: - 二维码工具
struct QRCodeTool: Tool {
    let id = "qrcode"
    let name = "二维码"
    let description = "扫描与生成二维码"
    let icon = "qrcode"
    let category: ToolCategory = .media
    
    func makeView(themeColor: Color, backgroundMode: BackgroundMode) -> AnyView {
        AnyView(QRCodeView(themeColor: themeColor, backgroundMode: backgroundMode))
    }
}

// MARK: - 二维码视图
struct QRCodeView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @State private var inputText: String = ""
    @State private var selectedTab = 0
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "二维码")
                
                // Tab 切换
                Picker("模式", selection: $selectedTab) {
                    Text("生成").tag(0)
                    Text("扫描").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                
                if selectedTab == 0 {
                    // 生成二维码
                    ScrollView {
                        VStack(spacing: 24) {
                            TextField("输入文本或链接", text: $inputText)
                                .textFieldStyle(.roundedBorder)
                                .padding(.horizontal, 20)
                            
                            if !inputText.isEmpty {
                                Rectangle()
                                    .fill(.ultraThinMaterial)
                                    .frame(width: 200, height: 200)
                                    .cornerRadius(16)
                                    .overlay(
                                        Text("📱\n二维码预览")
                                            .multilineTextAlignment(.center)
                                            .foregroundStyle(.white.opacity(0.5))
                                    )
                                
                                Text("长按保存图片")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        .padding(.vertical, 40)
                    }
                } else {
                    // 扫描二维码
                    VStack(spacing: 24) {
                        Spacer()
                        
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 250, height: 250)
                            .cornerRadius(16)
                            .overlay(
                                VStack(spacing: 12) {
                                    Image(systemName: "viewfinder")
                                        .font(.system(size: 60))
                                        .foregroundStyle(themeColor)
                                    Text("对准二维码扫描")
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                            )
                        
                        Button("打开相机") {
                            // TODO: 调用相机扫描
                        }
                        .foregroundStyle(themeColor)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
    }
}

