//
//  TextTool.swift
//  MyOS - 文本工具
//

import SwiftUI

// MARK: - 文本工具
struct TextTool: Tool {
    let id = "text_tool"
    let name = "文本工具"
    let description = "编码/解码/格式化"
    let icon = "textformat"
    let category: ToolCategory = .text
    
    func makeView(themeColor: Color, backgroundMode: BackgroundMode) -> AnyView {
        AnyView(TextToolView(themeColor: themeColor, backgroundMode: backgroundMode))
    }
}

// MARK: - 文本工具视图
struct TextToolView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @State private var inputText: String = ""
    @State private var outputText: String = ""
    @State private var selectedOperation = 0
    
    let operations = ["大写", "小写", "反转", "字数统计"]
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "文本工具")
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 操作选择
                        Picker("操作", selection: $selectedOperation) {
                            ForEach(0..<operations.count, id: \.self) { index in
                                Text(operations[index]).tag(index)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 20)
                        
                        // 输入框
                        VStack(alignment: .leading, spacing: 12) {
                            Text("输入文本")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            TextEditor(text: $inputText)
                                .frame(height: 150)
                                .scrollContentBackground(.hidden)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .cornerRadius(12)
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 20)
                        
                        // 转换按钮
                        Button("转换") {
                            performOperation()
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 12)
                        .background(themeColor)
                        .cornerRadius(12)
                        
                        // 输出框
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("输出结果")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                                
                                Spacer()
                                
                                if !outputText.isEmpty {
                                    Button {
                                        UIPasteboard.general.string = outputText
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .foregroundStyle(themeColor)
                                    }
                                }
                            }
                            
                            Text(outputText.isEmpty ? "转换结果将显示在这里" : outputText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .frame(minHeight: 150, alignment: .topLeading)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .cornerRadius(12)
                                .foregroundStyle(outputText.isEmpty ? .white.opacity(0.3) : .white)
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.vertical, 20)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
    }
    
    func performOperation() {
        switch selectedOperation {
        case 0: // 大写
            outputText = inputText.uppercased()
        case 1: // 小写
            outputText = inputText.lowercased()
        case 2: // 反转
            outputText = String(inputText.reversed())
        case 3: // 字数统计
            let charCount = inputText.count
            let wordCount = inputText.split(separator: " ").count
            outputText = "字符数: \(charCount)\n单词数: \(wordCount)"
        default:
            outputText = inputText
        }
    }
}

