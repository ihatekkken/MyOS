//
//  UnitConverterTool.swift
//  MyOS - 单位换算工具
//

import SwiftUI

// MARK: - 单位换算工具
struct UnitConverterTool: Tool {
    let id = "unit_converter"
    let name = "单位换算"
    let description = "长度/重量/温度转换"
    let icon = "ruler"
    let category: ToolCategory = .conversion
    
    func makeView(themeColor: Color, backgroundMode: BackgroundMode) -> AnyView {
        AnyView(UnitConverterView(themeColor: themeColor, backgroundMode: backgroundMode))
    }
}

// MARK: - 单位换算视图
struct UnitConverterView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @State private var inputValue: String = ""
    @State private var selectedCategory = 0
    @State private var fromUnit = 0
    @State private var toUnit = 1
    
    let categories = ["长度", "重量", "温度"]
    let lengthUnits = ["米", "千米", "厘米", "英尺", "英里"]
    let weightUnits = ["千克", "克", "磅", "盎司"]
    let tempUnits = ["摄氏度", "华氏度", "开尔文"]
    
    var currentUnits: [String] {
        switch selectedCategory {
        case 0: return lengthUnits
        case 1: return weightUnits
        case 2: return tempUnits
        default: return []
        }
    }
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "单位换算")
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 分类选择器
                        Picker("分类", selection: $selectedCategory) {
                            ForEach(0..<categories.count, id: \.self) { index in
                                Text(categories[index]).tag(index)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 20)
                        
                        // 输入框
                        VStack(alignment: .leading, spacing: 12) {
                            Text("输入数值")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            TextField("0", text: $inputValue)
                                .keyboardType(.decimalPad)
                                .font(.title)
                                .foregroundStyle(.white)
                                .padding()
                                .background(.ultraThinMaterial)
                                .cornerRadius(12)
                        }
                        .padding(.horizontal, 20)
                        
                        // 单位选择
                        VStack(spacing: 16) {
                            HStack {
                                Text("从")
                                    .foregroundStyle(.white.opacity(0.6))
                                Picker("从", selection: $fromUnit) {
                                    ForEach(0..<currentUnits.count, id: \.self) { index in
                                        Text(currentUnits[index]).tag(index)
                                    }
                                }
                                .pickerStyle(.menu)
                                .accentColor(themeColor)
                            }
                            
                            Image(systemName: "arrow.down")
                                .foregroundStyle(themeColor)
                            
                            HStack {
                                Text("到")
                                    .foregroundStyle(.white.opacity(0.6))
                                Picker("到", selection: $toUnit) {
                                    ForEach(0..<currentUnits.count, id: \.self) { index in
                                        Text(currentUnits[index]).tag(index)
                                    }
                                }
                                .pickerStyle(.menu)
                                .accentColor(themeColor)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // 结果显示（简化版）
                        VStack(alignment: .leading, spacing: 12) {
                            Text("转换结果")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            Text(inputValue.isEmpty ? "0" : inputValue)
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .foregroundStyle(themeColor)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.ultraThinMaterial)
                                .cornerRadius(12)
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
}

