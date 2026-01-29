//
//  RecipeBookView.swift
//  MyOS
//
//  Created by Ken on 2025/12/19.
//

import SwiftUI

// MARK: - 数据模型
struct Recipe: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var ingredients: String
    var steps: String
    
    init(id: String = UUID().uuidString, title: String, ingredients: String, steps: String) {
        self.id = id
        self.title = title
        self.ingredients = ingredients
        self.steps = steps
    }
}

// MARK: - 菜谱管理主视图
struct RecipeBookView: View {
    var themeColor: Color
    
    // 数据源（从本地加载）
    @AppStorage("recipes_data") private var recipesData: String = "[]"
    @State private var recipes: [Recipe] = []
    @ObservedObject var apiService = APIService.shared
    
    // Sheet 状态
    @State private var showingEditor = false
    @State private var showingDetail = false
    @State private var editingRecipe = Recipe(title: "", ingredients: "", steps: "")
    @State private var selectedRecipe: Recipe?
    @State private var isNewRecipe = true
    
    // 提示状态
    @State private var showBackupAlert = false
    @State private var showRestoreAlert = false
    @State private var alertMessage = ""
    
    // 成功动画状态
    @State private var showSuccessFlash = false
    
    var body: some View {
        ZStack {
            // 背景
            AmbientBackgroundView(themeColor: themeColor)
            
            // 主内容
            VStack(spacing: 0) {
                // 导航栏
                MyOSNavigationBar(title: "菜谱") {
                    HStack(spacing: 8) {
                        // 霓虹 "+" 按钮
                        Button {
                            isNewRecipe = true
                            editingRecipe = Recipe(title: "", ingredients: "", steps: "")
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
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white.opacity(0.8))
                                .frame(width: 44, height: 44)
                        }
                    }
                }
                .padding(.bottom, 16)
                
                // 菜谱列表
                if recipes.isEmpty {
                    // 空状态
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "fork.knife")
                            .font(.system(size: 50))
                            .foregroundStyle(themeColor.opacity(0.5))
                        Text("暂无菜谱")
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(recipes) { recipe in
                            RecipeRowView(recipe: recipe, themeColor: themeColor)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .onTapGesture {
                                    selectedRecipe = recipe
                                    showingDetail = true
                                }
                        }
                        .onDelete(perform: deleteRecipe)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            
            // 成功闪烁层
            if showSuccessFlash {
                themeColor
                    .opacity(0.3)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
        .onAppear {
            loadLocalRecipes()
        }
        .alert(alertMessage, isPresented: $showBackupAlert) {
            Button("好", role: .cancel) { }
        }
        .alert(alertMessage, isPresented: $showRestoreAlert) {
            Button("好", role: .cancel) { }
        }
        .sheet(isPresented: $showingEditor) {
            RecipeEditorSheet(
                recipe: $editingRecipe,
                isNew: isNewRecipe,
                themeColor: themeColor,
                onSave: saveRecipe,
                onCancel: { showingEditor = false }
            )
        }
        .sheet(isPresented: $showingDetail) {
            if let recipe = selectedRecipe {
                RecipeDetailView(
                    recipe: recipe,
                    themeColor: themeColor,
                    onEdit: {
                        showingDetail = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            isNewRecipe = false
                            editingRecipe = recipe
                            showingEditor = true
                        }
                    },
                    onClose: { showingDetail = false }
                )
            }
        }
    }
    
    // MARK: - Local Storage
    private func loadLocalRecipes() {
        if let data = recipesData.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([Recipe].self, from: data) {
            recipes = decoded
        }
    }
    
    private func saveLocalRecipes() {
        if let encoded = try? JSONEncoder().encode(recipes),
           let jsonString = String(data: encoded, encoding: .utf8) {
            recipesData = jsonString
        }
    }
    
    // MARK: - Actions
    private func deleteRecipe(at offsets: IndexSet) {
        recipes.remove(atOffsets: offsets)
        saveLocalRecipes()
    }
    
    private func saveRecipe() {
        guard !editingRecipe.title.trimmingCharacters(in: .whitespaces).isEmpty else {
            showingEditor = false
            return
        }
        
        if isNewRecipe {
            // 使用 UUID 保证全局唯一
            editingRecipe.id = UUID().uuidString
            recipes.insert(editingRecipe, at: 0)
        } else {
            if let index = recipes.firstIndex(where: { $0.id == editingRecipe.id }) {
                recipes[index] = editingRecipe
            }
        }
        
        saveLocalRecipes()
        showingEditor = false
        triggerSuccessFeedback()
    }
    
    // MARK: - Cloud Sync
    private func backupToServer() {
        Task {
            do {
                // 批量上传所有菜谱到服务器
                for recipe in recipes {
                    let _: [Recipe] = try await apiService.post("/recipes", body: recipe)
                }
                await MainActor.run {
                    alertMessage = "✅ 备份成功！已上传 \(recipes.count) 个菜谱"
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
                let fetched: [Recipe] = try await apiService.fetch("/recipes")
                await MainActor.run {
                    // 智能合并：云端数据与本地数据合并
                    var merged = recipes
                    var addedCount = 0
                    
                    for cloudRecipe in fetched {
                        // 检查本地是否已存在相同 ID
                        if !merged.contains(where: { $0.id == cloudRecipe.id }) {
                            // 本地没有，添加
                            merged.append(cloudRecipe)
                            addedCount += 1
                        }
                        // 如果本地已有相同 ID，保留本地版本（本地优先）
                    }
                    
                    self.recipes = merged
                    saveLocalRecipes()
                    alertMessage = "✅ 同步成功！从云端导入 \(addedCount) 个新菜谱"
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
    
    private func triggerSuccessFeedback() {
        // 触觉反馈（可能会产生系统日志噪音，不影响功能）
        // let generator = UIImpactFeedbackGenerator(style: .medium)
        // generator.impactOccurred()
        
        // 霓虹闪烁动画
        withAnimation(.easeIn(duration: 0.1)) {
            showSuccessFlash = true
        }
        withAnimation(.easeOut(duration: 0.4).delay(0.1)) {
            showSuccessFlash = false
        }
    }
}

// MARK: - 菜谱详情查看页面
struct RecipeDetailView: View {
    let recipe: Recipe
    let themeColor: Color
    let onEdit: () -> Void
    let onClose: () -> Void
    
    var ingredientsList: [String] {
        recipe.ingredients.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
    
    var stepsList: [String] {
        recipe.steps.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
    
    var body: some View {
        ZStack {
            // 深色背景
            Color.black.ignoresSafeArea()
            
            // 背景光晕
            Circle()
                .fill(themeColor.opacity(0.2))
                .frame(width: 400, height: 400)
                .blur(radius: 120)
                .offset(x: -100, y: -200)
            
            VStack(spacing: 0) {
                // 顶部栏
                HStack {
                    Button {
                        onClose()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(width: 44, height: 44)
                    }
                    
                    Spacer()
                    
                    Button {
                        onEdit()
                    } label: {
                        Image(systemName: "pencil")
                            .font(.title3)
                            .foregroundStyle(themeColor)
                            .frame(width: 44, height: 44)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)
                
                // 滚动内容
                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        // 菜名标题
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "fork.knife.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(themeColor)
                                
                                Text(recipe.title)
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                            }
                            
                            Rectangle()
                                .fill(themeColor.opacity(0.3))
                                .frame(height: 2)
                                .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                        
                        // 食材清单
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(spacing: 8) {
                                Image(systemName: "basket.fill")
                                    .foregroundStyle(themeColor)
                                Text("食材清单")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                            }
                            
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(Array(ingredientsList.enumerated()), id: \.offset) { index, ingredient in
                                    HStack(alignment: .top, spacing: 12) {
                                        Circle()
                                            .fill(themeColor)
                                            .frame(width: 8, height: 8)
                                            .padding(.top, 6)
                                        
                                        Text(ingredient)
                                            .font(.body)
                                            .foregroundStyle(.white.opacity(0.9))
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .padding(20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(themeColor.opacity(0.3), lineWidth: 1)
                                    )
                            )
                        }
                        .padding(.horizontal, 24)
                        
                        // 烹饪步骤
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(spacing: 8) {
                                Image(systemName: "list.number")
                                    .foregroundStyle(themeColor)
                                Text("烹饪步骤")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                            }
                            
                            VStack(alignment: .leading, spacing: 20) {
                                ForEach(Array(stepsList.enumerated()), id: \.offset) { index, step in
                                    HStack(alignment: .top, spacing: 16) {
                                        // 步骤编号
                                        ZStack {
                                            Circle()
                                                .fill(themeColor.opacity(0.2))
                                                .frame(width: 32, height: 32)
                                            
                                            Text("\(index + 1)")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(themeColor)
                                        }
                                        
                                        // 步骤内容
                                        Text(step)
                                            .font(.body)
                                            .foregroundStyle(.white.opacity(0.9))
                                            .fixedSize(horizontal: false, vertical: true)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(16)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(.ultraThinMaterial)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(.white.opacity(0.1), lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 列表行视图 (便当盒风格)
struct RecipeRowView: View {
    let recipe: Recipe
    let themeColor: Color
    
    var body: some View {
        HStack(spacing: 14) {
            // 图标
            ZStack {
                Circle()
                    .fill(themeColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Image(systemName: "fork.knife")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(themeColor)
            }
            
            // 信息
            VStack(alignment: .leading, spacing: 4) {
                Text(recipe.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                
                Text(recipe.ingredients.replacingOccurrences(of: "\n", with: " · "))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(14)
        // TODO: 发布时换回 .ultraThinMaterial
        .background(Color.gray.opacity(0.3))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white.opacity(0.1), lineWidth: 0.5)
        )
    }
}

// MARK: - 编辑弹窗
struct RecipeEditorSheet: View {
    @Binding var recipe: Recipe
    let isNew: Bool
    let themeColor: Color
    let onSave: () -> Void
    let onCancel: () -> Void
    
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
                    
                    Text(isNew ? "新增菜谱" : "编辑菜谱")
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
                    VStack(alignment: .leading, spacing: 32) {
                        // 菜名
                        NeonInputField(
                            label: "菜名",
                            text: $recipe.title,
                            themeColor: themeColor,
                            isMultiline: false
                        )
                        
                        // 食材
                        NeonInputField(
                            label: "食材",
                            text: $recipe.ingredients,
                            themeColor: themeColor,
                            isMultiline: true,
                            placeholder: "每行一种食材..."
                        )
                        
                        // 步骤
                        NeonInputField(
                            label: "烹饪步骤",
                            text: $recipe.steps,
                            themeColor: themeColor,
                            isMultiline: true,
                            placeholder: "详细描述烹饪步骤..."
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 霓虹输入框组件
struct NeonInputField: View {
    let label: String
    @Binding var text: String
    let themeColor: Color
    var isMultiline: Bool = false
    var placeholder: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 标签
            Text(label.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.4))
                .tracking(1)
            
            // 输入区域
            if isMultiline {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .foregroundStyle(.white.opacity(0.25))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                    }
                    
                    TextEditor(text: $text)
                        .font(.body)
                        .foregroundStyle(.white)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 100)
                }
            } else {
                TextField(placeholder, text: $text)
                    .font(.title3)
                    .foregroundStyle(.white)
            }
            
            // 霓虹底线
            Rectangle()
                .fill(themeColor)
                .frame(height: 1)
                .shadow(color: themeColor.opacity(0.8), radius: 4, x: 0, y: 0)
        }
    }
}

// MARK: - 预览
#Preview {
    NavigationStack {
        RecipeBookView(themeColor: .cyan)
    }
    .preferredColorScheme(.dark)
}




