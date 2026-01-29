//
//  ContentView.swift
//  MyOS
//
//  Created by Ken on 2025/12/19.
//

import SwiftUI
import AVKit

// MARK: - 背景模式枚举
enum BackgroundMode: String, CaseIterable {
    case orb = "光球"
    case particles = "星尘"
}

struct ContentView: View {
    // 全局主题色状态
    @State private var themeColor: Color = .blue
    // 背景模式
    @State private var backgroundMode: BackgroundMode = .orb
    
    // 首页服务器状态
    @State private var serverStatus: SystemStatus? = nil
    @State private var isServerOnline: Bool = false
    
    // 搜索相关
    @State private var searchText = ""
    @State private var isSearchFocused = false
    @ObservedObject private var toolRegistry = ToolRegistry.shared
    
    // 定时器用于更新系统状态
    @ObservedObject var apiService = APIService.shared
    
    // 首页刷新定时器
    let timer = Timer.publish(every: 10, on: .main, in: .common).autoconnect()
    
    // 定义两列自适应网格布局
    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 背景：环境光动画
                AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
                
                VStack(spacing: 0) {
                    // 自定义顶部导航栏
                    HStack(alignment: .center, spacing: 16) {
                        Text("MyOS")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        
                        // 服务器状态信息
                        NavigationLink(destination: ServerStatusDetailView(themeColor: themeColor, backgroundMode: backgroundMode)) {
                            HStack(spacing: 8) {
                                // 服务器图标
                                Image(systemName: "server.rack")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(isServerOnline ? Color.green.opacity(0.9) : Color.red.opacity(0.9))
                                
                                // 三个数值，不同颜色区分
                                if let status = serverStatus {
                                    HStack(spacing: 6) {
                                        Text("\(Int(status.cpuLoad))%")
                                            .foregroundStyle(Color.blue.opacity(0.5))
                                        
                                        Text("|").foregroundStyle(.white.opacity(0.1))
                                        
                                        Text("\(Int(status.memoryUsage))%")
                                            .foregroundStyle(Color.cyan.opacity(0.5))
                                        
                                        Text("|").foregroundStyle(.white.opacity(0.1))
                                        
                                        Text("\(Int(status.diskUsage))%")
                                            .foregroundStyle(Color.purple.opacity(0.5))
                                    }
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .lineLimit(1)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                        
                        Spacer()
                        
                        NavigationLink(destination: SettingsView(selectedColor: $themeColor, backgroundMode: $backgroundMode)) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(width: 44, height: 44)
                                .background(.white.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            // 分页功能区：支持左右翻页
                            TabView {
                                // 第一页：主功能
                                LazyVGrid(columns: columns, spacing: 16) {
                                    // 1. 保险箱卡片
                                    NavigationLink(destination: PasswordListView(themeColor: themeColor)) {
                                        FeatureCard(
                                            icon: "lock.shield.fill",
                                            color: themeColor,
                                            title: "保险箱",
                                            subtitle: "已锁定"
                                        )
                                    }
                                    .buttonStyle(BentoCardButtonStyle())
                                    
                                    // 2. 菜谱卡片
                                    NavigationLink(destination: RecipeBookView(themeColor: themeColor)) {
                                        FeatureCard(
                                            icon: "fork.knife",
                                            color: themeColor,
                                            title: "菜谱",
                                            subtitle: "私房美食"
                                        )
                                    }
                                    .buttonStyle(BentoCardButtonStyle())
                                    
                                    // 3. 工具箱
                                    NavigationLink(destination: ToolboxView(themeColor: themeColor, backgroundMode: backgroundMode)) {
                                        FeatureCard(
                                            icon: "wrench.and.screwdriver.fill",
                                            color: themeColor,
                                            title: "工具箱",
                                            subtitle: "\(ToolRegistry.shared.registeredTools.count) 个工具"
                                        )
                                    }
                                    .buttonStyle(BentoCardButtonStyle())
                                    
                                    // 4. 传输助手
                                    NavigationLink(destination: TransferView(themeColor: themeColor, backgroundMode: backgroundMode)) {
                                        FeatureCard(
                                            icon: "paperplane.fill",
                                            color: themeColor,
                                            title: "传输助手",
                                            subtitle: "PC 互传"
                                        )
                                    }
                                    .buttonStyle(BentoCardButtonStyle())
                                }
                                .padding(.horizontal, 20)
                                .padding(.bottom, 32)
                                
                                // 第二页：预留/新增功能
                                LazyVGrid(columns: columns, spacing: 16) {
                                    FeatureCard(
                                        icon: "sparkles",
                                        color: .purple,
                                        title: "AI 助手",
                                        subtitle: "敬请期待"
                                    )
                                    FeatureCard(
                                        icon: "calendar",
                                        color: .orange,
                                        title: "日程管理",
                                        subtitle: "规划生活"
                                    )
                                    FeatureCard(
                                        icon: "chart.bar.fill",
                                        color: .green,
                                        title: "资产统计",
                                        subtitle: "财务概览"
                                    )
                                    FeatureCard(
                                        icon: "plus.circle.fill",
                                        color: .gray.opacity(0.3),
                                        title: "更多",
                                        subtitle: "添加插件"
                                    )
                                }
                                .padding(.horizontal, 20)
                                .padding(.bottom, 32)
                            }
                            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
                            .frame(height: 410)
                            
                            // Media Feed 区域
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "play.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(.white.opacity(0.8))
                                    
                                    Text("Media Feed")
                                        .font(.system(size: 24, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, 20)
                                
                                NavigationLink(destination: MediaLibraryView(themeColor: themeColor, backgroundMode: backgroundMode)) {
                                    MovieCard(accentColor: themeColor)
                                }
                                .buttonStyle(BentoCardButtonStyle())
                                .padding(.horizontal, 20)
                            }
                            
                        }
                    .scrollContentBackground(.hidden)
                    
                    // 为底部悬浮搜索栏留出空间
                    Color.clear.frame(height: 120)
                }
            }
            
            // 悬浮搜索栏 & 结果
            VStack(spacing: 0) {
                Spacer()
                
                if isSearchFocused && !searchText.isEmpty {
                        // 搜索结果面板
                        VStack(alignment: .leading, spacing: 12) {
                            Text("工具建议")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.white.opacity(0.4))
                                .padding(.horizontal, 8)
                            
                            let results = toolRegistry.searchTools(keyword: searchText)
                            if results.isEmpty {
                                Text("未找到相关工具")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.3))
                                    .padding(.horizontal, 8)
                            } else {
                                ForEach(results.prefix(4), id: \.id) { tool in
                                    NavigationLink(destination: tool.makeView(themeColor: themeColor, backgroundMode: backgroundMode)) {
                                        HStack(spacing: 12) {
                                            Image(systemName: tool.icon)
                                                .font(.headline)
                                                .foregroundStyle(themeColor)
                                                .frame(width: 32, height: 32)
                                                .background(themeColor.opacity(0.1))
                                                .cornerRadius(8)
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(tool.name)
                                                    .font(.subheadline)
                                                    .fontWeight(.semibold)
                                                    .foregroundStyle(.white)
                                                Text(tool.description)
                                                    .font(.system(size: 10))
                                                    .foregroundStyle(.white.opacity(0.5))
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption2)
                                                .foregroundStyle(.white.opacity(0.3))
                                        }
                                        .padding(8)
                                        .background(.white.opacity(0.05))
                                        .cornerRadius(12)
                                    }
                                }
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(24)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(.white.opacity(0.1), lineWidth: 0.5)
                        )
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    
                    HStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(isSearchFocused ? themeColor : .white.opacity(0.4))
                            .font(.system(size: 18, weight: .semibold))
                        
                        TextField("搜索 App 或工具...", text: $searchText, onEditingChanged: { focused in
                            withAnimation(.spring()) {
                                isSearchFocused = focused
                            }
                        })
                        .textFieldStyle(.plain)
                        .foregroundStyle(.white)
                        .font(.system(size: 16, weight: .medium))
                        
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.white.opacity(0.2))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .cornerRadius(22)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(isSearchFocused ? themeColor.opacity(0.5) : .white.opacity(0.1), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12) // 系统 safeArea 会自动叠加
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
                }
            }
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            fetchHomeStatus()
        }
        .onReceive(timer) { _ in
            fetchHomeStatus()
        }
    }
    
    private func fetchHomeStatus() {
        Task {
            do {
                let status: SystemStatus = try await apiService.fetch("/status")
                withAnimation {
                    self.serverStatus = status
                    self.isServerOnline = true
                }
            } catch {
                withAnimation {
                    self.isServerOnline = false
                }
            }
        }
    }
}

// MARK: - 通用导航栏组件
struct MyOSNavigationBar<TrailingContent: View>: View {
    let title: String
    let trailingContent: TrailingContent
    @Environment(\.dismiss) private var dismiss
    
    init(title: String, @ViewBuilder trailing: () -> TrailingContent = { EmptyView() }) {
        self.title = title
        self.trailingContent = trailing()
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // 返回按钮
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.8))
            }
            
            // 标题
            Text(title)
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            
            Spacer()
            
            // 右侧内容
            trailingContent
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
        .padding(.bottom, 16)
    }
}


// MARK: - 右滑返回手势修饰符
struct SwipeBackGesture: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    
    func body(content: Content) -> some View {
        content
            .gesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .global)
                    .onEnded { value in
                        // 检测向右滑动
                        let deltaX = value.translation.width
                        let deltaY = abs(value.translation.height)
                        
                        // 条件：向右滑动 > 60pt + 垂直偏移不大 < 50pt
                        if deltaX > 25 && deltaY < 100 {
                            dismiss()
                        }
                    }
            )
    }
}

extension View {
    func swipeBackGesture() -> some View {
        modifier(SwipeBackGesture())
    }
}

// MARK: - 动态环境背景 (支持光球/粒子两种模式)
struct AmbientBackgroundView: View {
    var themeColor: Color
    var mode: BackgroundMode = .orb
    @State private var animate = false
    
    var body: some View {
        ZStack {
            // 深邃黑底色
            Color.black.ignoresSafeArea()
            
            switch mode {
            case .orb:
                // 光球模式
                OrbBackgroundLayer(themeColor: themeColor, animate: animate)
            case .particles:
                // 粒子模式
                ParticleFieldView()
            }
        }
        .drawingGroup()
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 25).repeatForever(autoreverses: false)) {
                animate = true
            }
        }
    }
}

// MARK: - 光球背景层
struct OrbBackgroundLayer: View {
    var themeColor: Color
    var animate: Bool
    
    var body: some View {
        ZStack {
            Circle()
                .fill(themeColor.opacity(0.4))
                .frame(width: 350, height: 350)
                .blur(radius: 80)
                .offset(x: -100, y: -200)
                .rotationEffect(.degrees(animate ? 360 : 0))
            
            Circle()
                .fill(themeColor.opacity(0.2))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: 120, y: 200)
                .rotationEffect(.degrees(animate ? -360 : 0))
        }
    }
}

// MARK: - 粒子数据模型
struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var color: Color
    var speedX: CGFloat
    var speedY: CGFloat
    var flickerSpeed: Double
}

// MARK: - 粒子场视图
struct ParticleFieldView: View {
    @State private var particles: [Particle] = []
    @State private var flickerPhase: Bool = false
    
    let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                for particle in particles {
                    let rect = CGRect(
                        x: particle.x - particle.size / 2,
                        y: particle.y - particle.size / 2,
                        width: particle.size,
                        height: particle.size
                    )
                    
                    // 绘制粒子光晕
                    context.fill(
                        Circle().path(in: rect.insetBy(dx: -1, dy: -1)),
                        with: .color(particle.color.opacity(particle.opacity * 0.3))
                    )
                    
                    // 绘制粒子核心
                    context.fill(
                        Circle().path(in: rect),
                        with: .color(particle.color.opacity(particle.opacity))
                    )
                }
            }
        .onAppear {
                initializeParticles(in: geo.size)
            }
            .onReceive(timer) { _ in
                updateParticles(in: geo.size)
            }
        }
    }
    
    private func initializeParticles(in size: CGSize) {
        var newParticles: [Particle] = []
        
        // 20 个白色粒子
        for _ in 0..<200 {
            newParticles.append(createParticle(in: size, color: .white))
        }
        
        // 3 个暗红色粒子
        for _ in 0..<39 {
            newParticles.append(createParticle(in: size, color: Color(red: 0.6, green: 0.15, blue: 0.15)))
        }
        
        particles = newParticles
    }
    
    private func createParticle(in size: CGSize, color: Color) -> Particle {
        Particle(
            x: CGFloat.random(in: 0...size.width),
            y: CGFloat.random(in: 0...size.height),
            size: CGFloat.random(in: 1.5...3.0),
            opacity: Double.random(in: 0.3...0.8),
            color: color,
            speedX: CGFloat.random(in: -0.3...0.3),
            speedY: CGFloat.random(in: -0.3...0.3),
            flickerSpeed: Double.random(in: 0.02...0.05)
        )
    }
    
    private func updateParticles(in size: CGSize) {
        for i in particles.indices {
            // 移动
            particles[i].x += particles[i].speedX
            particles[i].y += particles[i].speedY
            
            // 边界检测 (环绕)
            if particles[i].x < 0 { particles[i].x = size.width }
            if particles[i].x > size.width { particles[i].x = 0 }
            if particles[i].y < 0 { particles[i].y = size.height }
            if particles[i].y > size.height { particles[i].y = 0 }
            
            // 闪烁效果
            let flickerDelta = Double.random(in: -particles[i].flickerSpeed...particles[i].flickerSpeed)
            particles[i].opacity = max(0.2, min(0.9, particles[i].opacity + flickerDelta))
            
            // 随机微调速度 (更自然的漂浮)
            if Int.random(in: 0...100) < 5 {
                particles[i].speedX += CGFloat.random(in: -0.1...0.1)
                particles[i].speedY += CGFloat.random(in: -0.1...0.1)
                particles[i].speedX = max(-0.5, min(0.5, particles[i].speedX))
                particles[i].speedY = max(-0.5, min(0.5, particles[i].speedY))
            }
        }
    }
}

// MARK: - 密码数据模型
struct PasswordEntry: Identifiable, Codable, Equatable {
    var id: String
    var siteName: String      // 网站名称
    var username: String      // 用户名
    var password: String      // 密码
    var iconLetter: String    // 图标字母（默认取首字母）
    var remarks: String       // 备注
    
    // 便捷初始化器，自动设置 iconLetter
    init(id: String = UUID().uuidString, siteName: String, username: String, password: String, iconLetter: String? = nil, remarks: String = "") {
        self.id = id
        self.siteName = siteName
        self.username = username
        self.password = password
        self.iconLetter = iconLetter ?? String(siteName.prefix(1).uppercased())
        self.remarks = remarks
    }
}

// MARK: - 密码列表页面
struct PasswordListView: View {
    var themeColor: Color = .blue
    @ObservedObject var apiService = APIService.shared
    
    // 数据源（从本地加载）
    @AppStorage("passwords_data") private var passwordsData: String = "[]"
    @State private var passwords: [PasswordEntry] = []
    
    // 搜索文本
    @State private var searchText = ""
    // 提示状态
    @State private var showCopyToast = false
    @State private var showBackupAlert = false
    @State private var showRestoreAlert = false
    @State private var alertMessage = ""
    
    // 编辑器状态
    @State private var showingEditor = false
    @State private var editingEntry = PasswordEntry(siteName: "", username: "", password: "")
    @State private var isNewEntry = true
    
    // 中文转拼音首字母
    private func getPinyinInitial(_ text: String) -> String {
        guard let firstChar = text.first else { return "#" }
        let str = String(firstChar)
        
        // 只判断A-Z英文字母（不使用 CharacterSet.letters，因为它包含所有Unicode字母）
        let uppercased = str.uppercased()
        if uppercased.rangeOfCharacter(from: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZ")) != nil {
            return uppercased
        }
        
        // 中文转拼音
        let mutableString = NSMutableString(string: str) as CFMutableString
        CFStringTransform(mutableString, nil, kCFStringTransformToLatin, false)
        CFStringTransform(mutableString, nil, kCFStringTransformStripDiacritics, false)
        
        let pinyin = mutableString as String
        let firstPinyin = String(pinyin.prefix(1)).uppercased()
        
        // 确保返回A-Z或#
        if firstPinyin.rangeOfCharacter(from: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZ")) != nil {
            return firstPinyin
        }
        return "#"
    }
    
    // 过滤后的数据
    var filteredPasswords: [PasswordEntry] {
        if searchText.isEmpty {
            return passwords.sorted { $0.siteName < $1.siteName }
        } else {
            return passwords.filter { 
                $0.siteName.localizedCaseInsensitiveContains(searchText) || 
                $0.username.localizedCaseInsensitiveContains(searchText)
            }.sorted { $0.siteName < $1.siteName }
        }
    }
    
    // 按拼音首字母分组的数据
    var groupedPasswords: [(key: String, value: [PasswordEntry])] {
        let grouped = Dictionary(grouping: filteredPasswords) { entry in
            getPinyinInitial(entry.siteName)
        }
        return grouped.sorted { $0.key < $1.key }
    }
    
    // 所有索引字母
    let alphabet = (65...90).map { String(UnicodeScalar($0)!) }
    
    var body: some View {
        ZStack {
            // 背景
            AmbientBackgroundView(themeColor: themeColor)
            
            VStack(spacing: 0) {
                // 导航栏
                MyOSNavigationBar(title: "保险箱") {
                    HStack(spacing: 8) {
                        // 新增按钮
                        Button {
                            isNewEntry = true
                            editingEntry = PasswordEntry(siteName: "", username: "", password: "")
                            showingEditor = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(
                                    Circle()
                                        .fill(themeColor)
                                        .shadow(color: themeColor.opacity(0.6), radius: 8)
                                )
                        }
                        
                        // 更多菜单
                        Menu {
                            Button {
                                backupToServer()
                            } label: {
                                Label("备份到云端", systemImage: "icloud.and.arrow.up")
                            }
                            
                            Button {
                                restoreFromServer()
                            } label: {
                                Label("从云端同步", systemImage: "arrow.triangle.2.circlepath")
                            }
                            
                            Divider()
                            
                            Button {
                                // TODO: 导出功能
                            } label: {
                                Label("导出密码", systemImage: "square.and.arrow.up")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(width: 44, height: 44)
                        }
                    }
                }
                
                // 搜索框
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.white.opacity(0.5))
                    TextField("搜索网站或用户名", text: $searchText)
                        .foregroundStyle(.white)
                        .submitLabel(.done)
                }
                .padding(12)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(12)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                
                // 列表
            ScrollViewReader { proxy in
                List {
                    ForEach(groupedPasswords, id: \.key) { section in
                            Section(header: Text(section.key).foregroundStyle(.white.opacity(0.6)).id(section.key)) {
                            ForEach(section.value) { entry in
                                    PasswordRowView(entry: entry, themeColor: themeColor)
                                        .listRowBackground(Color.gray.opacity(0.15))
                                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 40))
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            // 点击复制密码
                                    UIPasteboard.general.string = entry.password
                                    withAnimation {
                                        showCopyToast = true
                                    }
                                    // 1.5秒后自动隐藏
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                        withAnimation {
                                            showCopyToast = false
                                        }
                                    }
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                deleteEntry(entry)
                                } label: {
                                                Label("删除", systemImage: "trash")
                                            }
                                            
                                            Button {
                                                isNewEntry = false
                                                editingEntry = entry
                                                showingEditor = true
                                } label: {
                                                Label("编辑", systemImage: "pencil")
                                            }
                                            .tint(.orange)
                                        }
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .scrollDismissesKeyboard(.interactively) // 滑动时收回键盘
                    .overlay(alignment: .trailing) {
                        // 右侧 A-Z 选择器 (使用 overlay 避免遮挡)
                if searchText.isEmpty {
                            VStack(spacing: 3) {
                        ForEach(alphabet, id: \.self) { letter in
                            Text(letter)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(groupedPasswords.contains(where: { $0.key == letter }) ? themeColor : Color.gray.opacity(0.3))
                                        .frame(width: 16, height: 12)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                            // 收回键盘
                                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                    if groupedPasswords.contains(where: { $0.key == letter }) {
                                        withAnimation {
                                            proxy.scrollTo(letter, anchor: .top)
                                        }
                                    }
                                }
                        }
                    }
                    .padding(.trailing, 4)
                        }
                    }
                }
            }
            
            // Toast 通知层
            if showCopyToast {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("密码已复制")
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.3), radius: 8)
                    .padding(.bottom, 100)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(999)
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
        .onAppear {
            loadLocalPasswords()
        }
        .onTapGesture {
            // 点击空白处收回键盘
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .alert(alertMessage, isPresented: $showBackupAlert) {
            Button("好", role: .cancel) { }
        }
        .alert(alertMessage, isPresented: $showRestoreAlert) {
            Button("好", role: .cancel) { }
        }
        .sheet(isPresented: $showingEditor) {
            PasswordEditorSheet(
                entry: $editingEntry,
                isNew: isNewEntry,
                themeColor: themeColor,
                onSave: saveEntry,
                onCancel: { showingEditor = false }
            )
        }
    }
    
    // MARK: - Local Storage
    private func loadLocalPasswords() {
        if let data = passwordsData.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([PasswordEntry].self, from: data) {
            passwords = decoded
        }
    }
    
    private func saveLocalPasswords() {
        if let encoded = try? JSONEncoder().encode(passwords),
           let jsonString = String(data: encoded, encoding: .utf8) {
            passwordsData = jsonString
        }
    }
    
    // MARK: - Actions
    private func deleteEntry(_ entry: PasswordEntry) {
        passwords.removeAll { $0.id == entry.id }
        saveLocalPasswords()
    }
    
    private func saveEntry() {
        guard !editingEntry.siteName.trimmingCharacters(in: .whitespaces).isEmpty else {
            showingEditor = false
            return
        }
        
        // 自动更新 iconLetter
        if editingEntry.iconLetter.isEmpty {
            editingEntry.iconLetter = String(editingEntry.siteName.prefix(1).uppercased())
        }
        
        if isNewEntry {
            // 使用 UUID 保证全局唯一
            editingEntry.id = UUID().uuidString
            passwords.append(editingEntry)
        } else {
            if let index = passwords.firstIndex(where: { $0.id == editingEntry.id }) {
                passwords[index] = editingEntry
            }
        }
        
        saveLocalPasswords()
        showingEditor = false
    }
    
    // MARK: - Cloud Sync
    private func backupToServer() {
        Task {
            do {
                // 批量上传所有密码到服务器
                for password in passwords {
                    let _: [PasswordEntry] = try await apiService.post("/passwords", body: password)
                }
                await MainActor.run {
                    alertMessage = "✅ 备份成功！已上传 \(passwords.count) 条密码"
                    showBackupAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "❌ 备份失败：\(error.localizedDescription)"
                    showBackupAlert = true
                }
            }
        }
    }
    
    private func restoreFromServer() {
        Task {
            do {
                let fetched: [PasswordEntry] = try await apiService.fetch("/passwords")
                await MainActor.run {
                    // 智能合并：云端数据与本地数据合并
                    var merged = passwords
                    var addedCount = 0
                    
                    for cloudPassword in fetched {
                        // 检查本地是否已存在相同 ID
                        if !merged.contains(where: { $0.id == cloudPassword.id }) {
                            // 本地没有，添加
                            merged.append(cloudPassword)
                            addedCount += 1
                        }
                        // 如果本地已有相同 ID，保留本地版本（本地优先）
                    }
                    
                    self.passwords = merged
                    saveLocalPasswords()
                    alertMessage = "✅ 同步成功！从云端导入 \(addedCount) 条新密码"
                    showRestoreAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "❌ 同步失败：\(error.localizedDescription)"
                    showRestoreAlert = true
                }
            }
        }
    }
}

// MARK: - 密码行视图
struct PasswordRowView: View {
    let entry: PasswordEntry
    let themeColor: Color
    
    var body: some View {
        HStack(spacing: 14) {
            // 图标 (首字母)
            ZStack {
                Circle()
                    .fill(themeColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Text(entry.iconLetter)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(themeColor)
            }
            
            // 信息
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.siteName)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(entry.username)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
                if !entry.remarks.isEmpty {
                    Text(entry.remarks)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 密码编辑弹窗
struct PasswordEditorSheet: View {
    @Binding var entry: PasswordEntry
    let isNew: Bool
    let themeColor: Color
    let onSave: () -> Void
    let onCancel: () -> Void
    
    @State private var showPassword = false
    
    var body: some View {
        ZStack {
            // 深色背景
            Color.black.opacity(0.95).ignoresSafeArea()
            
            // 背景光晕
            Circle()
                .fill(themeColor.opacity(0.25))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: -80, y: -150)
            
            VStack(spacing: 0) {
                // 顶部栏
                HStack {
                    Button("取消") { onCancel() }
                        .foregroundStyle(.white.opacity(0.6))
                    
                    Spacer()
                    
                    Text(isNew ? "新增密码" : "编辑密码")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    Spacer()
                    
                    Button("保存") { onSave() }
                        .fontWeight(.semibold)
                        .foregroundStyle(themeColor)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)
                
                // 表单内容
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        // 图标预览
                        HStack {
                            Spacer()
                            ZStack {
                                Circle()
                                    .fill(themeColor.opacity(0.2))
                                    .frame(width: 80, height: 80)
                                
                                Text(entry.iconLetter.isEmpty ? "?" : entry.iconLetter)
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(themeColor)
                            }
                            Spacer()
                        }
                        .padding(.bottom, 8)
                        
                        // 网站名称
                        PasswordInputField(
                            label: "网站名称",
                            text: $entry.siteName,
                            themeColor: themeColor,
                            placeholder: "例如：GitHub"
                        )
                        .onChange(of: entry.siteName) { _, newValue in
                            entry.iconLetter = String(newValue.prefix(1).uppercased())
                        }
                        
                        // 用户名
                        PasswordInputField(
                            label: "用户名",
                            text: $entry.username,
                            themeColor: themeColor,
                            placeholder: "邮箱或用户名"
                        )
                        
                        // 密码
                        VStack(alignment: .leading, spacing: 12) {
                            Text("密码".uppercased())
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.4))
                                .tracking(1)
                            
                            HStack {
                                if showPassword {
                                    TextField("", text: $entry.password)
                                        .font(.body)
                                        .foregroundStyle(.white)
                                } else {
                                    SecureField("", text: $entry.password)
                                        .font(.body)
                                        .foregroundStyle(.white)
                                }
                                
                                Button {
                                    showPassword.toggle()
                                } label: {
                                    Image(systemName: showPassword ? "eye.slash" : "eye")
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                            }
                            
                            Rectangle()
                                .fill(themeColor)
                                .frame(height: 1)
                                .shadow(color: themeColor.opacity(0.8), radius: 4, x: 0, y: 0)
                        }
                        
                        // 备注
                        VStack(alignment: .leading, spacing: 12) {
                            Text("备注".uppercased())
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.4))
                                .tracking(1)
                            
                            ZStack(alignment: .topLeading) {
                                if entry.remarks.isEmpty {
                                    Text("可选")
                                        .foregroundStyle(.white.opacity(0.25))
                                        .padding(.top, 8)
                                        .padding(.leading, 4)
                                }
                                
                                TextEditor(text: $entry.remarks)
                                    .font(.body)
                                    .foregroundStyle(.white)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 60)
                            }
                            
                            Rectangle()
                                .fill(themeColor)
                                .frame(height: 1)
                                .shadow(color: themeColor.opacity(0.8), radius: 4, x: 0, y: 0)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 密码输入框组件
struct PasswordInputField: View {
    let label: String
    @Binding var text: String
    let themeColor: Color
    var placeholder: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(label.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.4))
                .tracking(1)
            
            TextField(placeholder, text: $text)
                .font(.body)
                .foregroundStyle(.white)
                .submitLabel(.next)
            
            Rectangle()
                .fill(themeColor)
                .frame(height: 1)
                .shadow(color: themeColor.opacity(0.8), radius: 4, x: 0, y: 0)
        }
    }
}

// MARK: - 设置页面
struct SettingsView: View {
    @Binding var selectedColor: Color
    @Binding var backgroundMode: BackgroundMode
    @ObservedObject var apiService = APIService.shared
    
    let colors: [(Color, String)] = [
        (.blue, "深海蓝"),
        (.orange, "活力橙"),
        (.purple, "赛博紫"),
        (.green, "极光绿"),
        (.pink, "霓虹粉"),
        (.red, "熔岩红")
    ]
    
    var body: some View {
        ZStack {
            // 背景
            AmbientBackgroundView(themeColor: selectedColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "设置")
                
                // 内容
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // 网络配置
                        VStack(alignment: .leading, spacing: 16) {
                            Text("服务器连接")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.5))
                                .textCase(.uppercase)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("服务器 IP 地址")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                                
                                TextField("192.168.1.100", text: $apiService.serverIP)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(8)
                                    .foregroundStyle(.white)
                            }
                            .padding(16)
                            .background(.ultraThinMaterial)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(.white.opacity(0.1), lineWidth: 0.5)
                            )
                        }
                        .padding(.horizontal, 20)

                        // 外观风格
                        VStack(alignment: .leading, spacing: 16) {
                            Text("外观风格")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.5))
                                .textCase(.uppercase)
                            
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 20) {
                        ForEach(colors, id: \.1) { colorPair in
                            VStack(spacing: 8) {
                                Circle()
                                    .fill(colorPair.0)
                                                .frame(width: 50, height: 50)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selectedColor == colorPair.0 ? 3 : 0)
                                    )
                                                .shadow(color: selectedColor == colorPair.0 ? colorPair.0.opacity(0.6) : .clear, radius: 8)
                                    .onTapGesture {
                                        withAnimation {
                                            selectedColor = colorPair.0
                                        }
                                    }
                                
                                Text(colorPair.1)
                                    .font(.caption)
                                    .foregroundStyle(selectedColor == colorPair.0 ? .white : .gray)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.1), lineWidth: 0.5)
                        )
                        
                        // 背景模式
                        VStack(alignment: .leading, spacing: 16) {
                            Text("背景效果")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.5))
                                .textCase(.uppercase)
                            
                            HStack(spacing: 16) {
                                ForEach(BackgroundMode.allCases, id: \.self) { mode in
                                    Button {
                                        withAnimation {
                                            backgroundMode = mode
                                        }
                                    } label: {
                                        VStack(spacing: 8) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color.black)
                                                    .frame(width: 80, height: 60)
                                                
                                                if mode == .orb {
                                                    // 光球预览
                                                    Circle()
                                                        .fill(selectedColor.opacity(0.5))
                                                        .frame(width: 30, height: 30)
                                                        .blur(radius: 8)
                                                } else {
                                                    // 粒子预览
                                                    HStack(spacing: 8) {
                                                        Circle().fill(.white).frame(width: 3, height: 3)
                                                        Circle().fill(.white.opacity(0.5)).frame(width: 2, height: 2)
                                                        Circle().fill(Color(red: 0.6, green: 0.15, blue: 0.15)).frame(width: 2, height: 2)
                                                    }
                                                }
                                            }
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(backgroundMode == mode ? selectedColor : .white.opacity(0.2), lineWidth: backgroundMode == mode ? 2 : 0.5)
                                            )
                                            
                                            Text(mode.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(backgroundMode == mode ? .white : .gray)
                                        }
                                    }
                                }
                                
                                Spacer()
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.1), lineWidth: 0.5)
                        )
                        
                        // 关于
                        VStack(alignment: .leading, spacing: 16) {
                            Text("关于")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.5))
                                .textCase(.uppercase)
                            
                HStack {
                    Text("版本")
                                    .foregroundStyle(.white)
                    Spacer()
                    Text("1.0.5 OLED")
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.1), lineWidth: 0.5)
                        )
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - 1. 影音卡片组件
struct MovieCard: View {
    var accentColor: Color
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 背景：模拟海报渐变
            LinearGradient(
                colors: [accentColor.opacity(0.5), accentColor.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // 装饰：大播放图标背景
            Image(systemName: "play.circle.fill")
                .font(.system(size: 100))
                .foregroundStyle(.white.opacity(0.05))
                .offset(x: 40, y: -30)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            
            // 内容
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "play.fill")
                        .font(.system(size: 10))
                    Text("CONTINUE")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.2), lineWidth: 0.5))
                
                Spacer()
                
                Text("Interstellar")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    Text("Sci-Fi")
                    Text("•")
                    Text("2h 49m")
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                
                // 进度条
                ProgressView(value: 0.7)
                    .tint(.white)
                    .padding(.top, 8)
            }
            .padding(20)
        }
        .frame(height: 180)
        .frame(maxWidth: .infinity) // 确保填满宽度
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
    }
}

// MARK: - 2. 通用功能卡片
struct FeatureCard: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            // 背景装饰图标（放大、半透明）
            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundStyle(color.opacity(0.08))
                .offset(x: 30, y: 30)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .rotationEffect(.degrees(-10))
            
            VStack(alignment: .leading) {
                // 主图标
                Image(systemName: icon)
                    .font(.largeTitle)
                    .foregroundStyle(color)
                    .padding(.top, 4)
                
                Spacer()
                
                // 文字区域
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .padding(16)
        }
        .frame(height: 180) // 统一高度
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
    }
}

// MARK: - 3. 服务器状态卡片
struct ServerStatusCard: View {
    var accentColor: Color = .white
    var cpuLoad: Double = 0
    var isOnline: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 头部：标题与状态灯
            HStack {
                Label {
                    Text("Server")
                        .fontWeight(.medium)
                } icon: {
                    Image(systemName: "server.rack")
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
                
                Spacer()
                
                Circle()
                    .fill(isOnline ? .green : .red)
                    .frame(width: 6, height: 6)
                    .shadow(color: (isOnline ? Color.green : Color.red).opacity(0.6), radius: 4)
            }
            
            Spacer()
            
            // 核心数据展示
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                if isOnline {
                    Text("\(Int(cpuLoad))")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text("%")
                        .font(.title3)
                        .foregroundStyle(accentColor)
                        .offset(y: -4)
                } else {
                    Text("--")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.3))
                    Text("%")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.3))
                        .offset(y: -4)
                }
            }
            
            Text(isOnline ? "CPU Load" : "OFFLINE")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(isOnline ? accentColor.opacity(0.8) : .red.opacity(0.8))
                .textCase(.uppercase)
                .tracking(1)
                
            // 底部装饰线条
            Capsule()
                .fill(LinearGradient(
                    colors: isOnline 
                        ? [accentColor, accentColor.opacity(0.1)] 
                        : [.red, .red.opacity(0.1)],
                    startPoint: .leading, 
                    endPoint: .trailing
                ))
                .frame(height: 4)
                .padding(.top, 12)
        }
        .padding(20)
        .frame(height: 180) // 统一高度
        .frame(maxWidth: .infinity) // 确保填满宽度
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
    }
}

// MARK: - 自定义按钮样式 (实现原生按下缩放效果)
struct BentoCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
            .contentShape(Rectangle()) // 确保全域可点击
    }
}

// MARK: - 影音库页面
// MARK: - 媒体模型
struct MediaItem: Identifiable, Codable {
    let id: String
    let title: String
    let filename: String
    let size: Int
    let time: String
    let thumb_url: String?
}

struct MediaLibraryView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @StateObject private var apiService = APIService.shared
    @State private var mediaList: [MediaItem] = []
    @State private var isLoading = false
    @State private var selectedMedia: MediaItem?
    @State private var downloadProgress: [String: Double] = [:] // filename -> progress (0.0 to 1.0)
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "影音库")
                
                ScrollView {
                    if isLoading && mediaList.isEmpty {
                        ProgressView()
                            .tint(.white)
                            .padding(.top, 40)
                    } else if mediaList.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "film.stack")
                                .font(.system(size: 60))
                                .foregroundStyle(.white.opacity(0.1))
                            Text("库中空空如也\n在服务器 media_library 目录下添加视频")
                                .multilineTextAlignment(.center)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(.top, 100)
                    } else {
                        VStack(alignment: .leading, spacing: 24) {
                            Text("全部影片")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 20)
                            
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                                ForEach(mediaList) { item in
                                    MediaCardView(
                                        item: item,
                                        themeColor: themeColor,
                                        downloadProgress: downloadProgress[item.filename],
                                        action: {
                                            selectedMedia = item
                                        },
                                        downloadAction: { item in
                                            downloadMedia(item)
                                        }
                                    )
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.top, 12)
                        .padding(.bottom, 40)
                    }
                }
                .refreshable {
                    await fetchMediaList()
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
        .onAppear {
            Task {
                await fetchMediaList()
            }
        }
        .fullScreenCover(item: $selectedMedia) { item in
            VideoPlayerView(filename: item.filename)
                .ignoresSafeArea()
        }
    }
    
    func fetchMediaList() async {
        isLoading = true
        do {
            let url = URL(string: "\(apiService.baseURL)/media/list")!
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode([MediaItem].self, from: data)
            await MainActor.run {
                self.mediaList = decoded
                self.isLoading = false
            }
        } catch {
            print("Failed to fetch media list: \(error)")
            await MainActor.run { self.isLoading = false }
        }
    }
    
    /// 下载媒体文件到本地（带进度）
    func downloadMedia(_ item: MediaItem) {
        let urlString = "\(apiService.baseURL)/media/stream/\(item.filename)"
        guard let url = URL(string: urlString) else { return }
        
        // 初始化进度
        downloadProgress[item.filename] = 0.0
        
        Task {
            do {
                // 创建下载任务并监听进度
                let session = URLSession(configuration: .default, delegate: DownloadDelegate(filename: item.filename, progressUpdate: { progress in
                    Task { @MainActor in
                        self.downloadProgress[item.filename] = progress
                    }
                }), delegateQueue: nil)
                
                let (tempURL, _) = try await session.download(from: url)
                let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
                let localURL = cacheDir.appendingPathComponent(item.filename)
                
                if FileManager.default.fileExists(atPath: localURL.path) {
                    try FileManager.default.removeItem(at: localURL)
                }
                try FileManager.default.moveItem(at: tempURL, to: localURL)
                
                await MainActor.run {
                    // 下载完成，移除进度
                    self.downloadProgress.removeValue(forKey: item.filename)
                    // 强制刷新 UI
                    self.mediaList = self.mediaList
                }
            } catch {
                print("Download media error: \(error)")
                await MainActor.run {
                    self.downloadProgress.removeValue(forKey: item.filename)
                }
            }
        }
    }
}

// 视频播放器视图
struct VideoPlayerView: View {
    let filename: String
    @Environment(\.dismiss) var dismiss
    
    private var videoURL: URL {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(filename)
        
        if FileManager.default.fileExists(atPath: localURL.path) {
            return localURL
        }
        return URL(string: "\(APIService.shared.baseURL)/media/stream/\(filename)")!
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            VideoPlayer(player: AVPlayer(url: videoURL))
                .onAppear {
                    // 可以在这里开启自动播放逻辑
                }
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(20)
            }
        }
        .background(Color.black)
    }
}

// 媒体卡片组件
struct MediaCardView: View {
    let item: MediaItem
    let themeColor: Color
    let downloadProgress: Double?
    let action: () -> Void
    let downloadAction: (MediaItem) -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                // 封面
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.05))
                            .aspectRatio(16/9, contentMode: .fit)
                        
                        if let thumbUrl = item.thumb_url {
                            let fullURL = thumbUrl.hasPrefix("http") ? thumbUrl : "\(APIService.shared.baseURL)\(thumbUrl)"
                            if let url = URL(string: fullURL) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    case .failure(_):
                                        Image(systemName: "photo")
                                            .font(.title2)
                                            .foregroundStyle(.white.opacity(0.3))
                                    case .empty:
                                        ProgressView()
                                            .tint(.white.opacity(0.3))
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .aspectRatio(16/9, contentMode: .fill)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                        } else {
                            Image(systemName: "play.fill")
                                .font(.title2)
                                .foregroundStyle(themeColor.opacity(0.5))
                        }
                        
                        // 播放按钮或下载进度
                        if let progress = downloadProgress {
                            // 显示下载进度
                            ZStack {
                                Circle()
                                    .stroke(Color.white.opacity(0.3), lineWidth: 3)
                                    .frame(width: 44, height: 44)
                                
                                Circle()
                                    .trim(from: 0, to: progress)
                                    .stroke(themeColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .frame(width: 44, height: 44)
                                    .rotationEffect(.degrees(-90))
                                    .animation(.linear(duration: 0.3), value: progress)
                                
                                Text("\(Int(progress * 100))%")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        } else {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white)
                                        .offset(x: 1)
                                )
                        }
                    }
                    
                    // 下载状态标记
                    Image(systemName: isDownloaded(item) ? "checkmark.circle.fill" : "icloud.and.arrow.down")
                        .font(.system(size: 14))
                        .foregroundStyle(isDownloaded(item) ? .green : .white.opacity(0.5))
                        .padding(6)
                        .background(.black.opacity(0.3))
                        .clipShape(Circle())
                        .padding(8)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.1), lineWidth: 0.5)
                )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    
                    Text("Video • \(formatSize(item.size))")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.horizontal, 4)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            if !isDownloaded(item) {
                Button {
                    downloadAction(item)
                } label: {
                    Label("下载到本地", systemImage: "icloud.and.arrow.down")
                }
            } else {
                Button(role: .destructive) {
                    removeDownload(item)
                } label: {
                    Label("删除本地缓存", systemImage: "trash")
                }
            }
        }
    }
    
    func isDownloaded(_ item: MediaItem) -> Bool {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(item.filename)
        return FileManager.default.fileExists(atPath: localURL.path)
    }
    
    func removeDownload(_ item: MediaItem) {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(item.filename)
        try? FileManager.default.removeItem(at: localURL)
    }
    
    func formatSize(_ bytes: Int) -> String {
        let mb = Double(bytes) / (1024 * 1024)
        if mb < 1024 { return String(format: "%.1f MB", mb) }
        let gb = mb / 1024
        return String(format: "%.1f GB", gb)
    }
}

// MARK: - 服务器状态页面
struct ServerStatusDetailView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    @ObservedObject var apiService = APIService.shared
    
    // Remote 数据
    @State private var cpuLoad: Double = 0
    @State private var memoryUsage: Double = 0
    @State private var diskUsage: Double = 0
    @State private var uptime: String = "连接中..."
    @State private var isOnline = false
    
    // 定时器
    let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "服务器") {
                    // 状态指示
                    HStack(spacing: 6) {
                        Circle()
                        .fill(isOnline ? .green : .red)
                        .frame(width: 8, height: 8)
                        Text(isOnline ? "在线" : "离线")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.gray.opacity(0.3))
                    .clipShape(Capsule())
                }
                
                ScrollView {
                    VStack(spacing: 20) {
                        // CPU
                        ServerMetricCard(
                            title: "CPU 负载",
                            value: "\(Int(cpuLoad))%",
                            icon: "cpu",
                            progress: cpuLoad / 100,
                            themeColor: themeColor
                        )
                        
                        // 内存
                        ServerMetricCard(
                            title: "内存使用",
                            value: "\(Int(memoryUsage))%",
                            icon: "memorychip",
                            progress: memoryUsage / 100,
                            themeColor: themeColor
                        )
                        
                        // 磁盘
                        ServerMetricCard(
                            title: "磁盘空间",
                            value: "\(Int(diskUsage))%",
                            icon: "externaldrive",
                            progress: diskUsage / 100,
                            themeColor: themeColor
                        )
                        
                        // 网络信息
                        VStack(alignment: .leading, spacing: 12) {
                            Text("网络信息")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.5))
                                .textCase(.uppercase)
                            
                            HStack {
                                Text("IP 地址")
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(apiService.serverIP)
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            
                            HStack {
                                Text("运行时间")
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(uptime)
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.1), lineWidth: 0.5)
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
        .onAppear {
            fetchStatus()
        }
        .onReceive(timer) { _ in
            fetchStatus()
        }
    }
    
    private func fetchStatus() {
        Task {
            do {
                let status: SystemStatus = try await apiService.fetch("/status")
                withAnimation {
                    self.cpuLoad = status.cpuLoad
                    self.memoryUsage = status.memoryUsage
                    self.diskUsage = status.diskUsage
                    self.uptime = status.uptime
                    self.isOnline = true
                }
            } catch {
                self.isOnline = false
                print("Status fetch error: \(error)")
            }
        }
    }
}

// MARK: - 下载进度代理
class DownloadDelegate: NSObject, URLSessionDownloadDelegate {
    let filename: String
    let progressUpdate: (Double) -> Void
    
    init(filename: String, progressUpdate: @escaping (Double) -> Void) {
        self.filename = filename
        self.progressUpdate = progressUpdate
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        progressUpdate(progress)
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        // 下载完成，进度会在主函数中处理
    }
}

// 服务器指标卡片
struct ServerMetricCard: View {
    let title: String
    let value: String
    let icon: String
    let progress: Double
    let themeColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            // 图标
            ZStack {
                Circle()
                    .fill(themeColor.opacity(0.15))
                    .frame(width: 50, height: 50)
                
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(themeColor)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Text(value)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
                
                ProgressView(value: progress)
                    .tint(progress > 0.8 ? .red : (progress > 0.6 ? .orange : themeColor))
            }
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

#Preview {
    ContentView()
}
