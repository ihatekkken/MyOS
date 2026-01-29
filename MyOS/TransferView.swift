import SwiftUI
import PhotosUI
import QuickLook

// MARK: - 文件模型
struct TransferFile: Identifiable, Codable {
    var id: String { name }
    let name: String
    let size: Int
    let time: String
    let type: String
    let thumb_url: String?
}

// MARK: - 传输助手视图
struct TransferView: View {
    var themeColor: Color
    var backgroundMode: BackgroundMode
    
    @StateObject private var apiService = APIService.shared
    @State private var files: [TransferFile] = []
    @State private var isUploading = false
    @State private var showTextModal = false
    @State private var noteText = ""
    @State private var isLoading = false
    
    // 访问代码
    @State private var accessCode = "----"
    
    // 照片选择
    @State private var selectedItems: [PhotosPickerItem] = []
    
    // 预览状态
    @State private var previewURL: URL?
    
    // 自动刷新定时器
    let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            AmbientBackgroundView(themeColor: themeColor, mode: backgroundMode)
            
            VStack(spacing: 0) {
                MyOSNavigationBar(title: "文件传输") {
                    // 访问码按钮 (点击刷新)
                    Button {
                        refreshAuthCode()
                    } label: {
                        HStack(spacing: 4) {
                            Text("验证码:")
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.4))
                            Text(accessCode)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(themeColor)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .opacity(isLoading ? 0.5 : 1.0)
                }
                
                // 顶部操作区
                HStack(spacing: 16) {
                    PhotosPicker(selection: $selectedItems, matching: .any(of: [.images, .videos])) {
                        VStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                            Text("上传媒体")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.ultraThinMaterial)
                        .cornerRadius(16)
                        .foregroundStyle(themeColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(themeColor.opacity(0.3), lineWidth: 0.5)
                        )
                    }
                    .onChange(of: selectedItems) { _ in
                        uploadMedia()
                    }
                    
                    ActionButton(title: "发送文本", icon: "keyboard", color: .blue) {
                        showTextModal = true
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                
                // 文件列表
                ScrollView {
                    if isLoading && files.isEmpty {
                        ProgressView()
                            .padding(.top, 40)
                    } else if files.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "tray.and.arrow.down")
                                .font(.system(size: 60))
                                .foregroundStyle(
                                    LinearGradient(colors: [themeColor, themeColor.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .padding(.bottom, 10)
                            
                            Text("传输列表空空如也")
                                .font(.headline)
                                .foregroundStyle(.white)
                            
                            Text("在电脑浏览器打开下方地址即可互传文件\n或在此处上传照片到电脑")
                                .multilineTextAlignment(.center)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(.top, 80)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(files) { file in
                                FileCard(file: file, themeColor: themeColor) {
                                    previewFile(file)
                                }
                                .contextMenu {
                                    // 分享功能
                                    Button {
                                        shareFile(file)
                                    } label: {
                                        Label("分享 / 保存", systemImage: "square.and.arrow.up")
                                    }
                                    
                                    // 复制功能（针对文本或文件名）
                                    Button {
                                        copyFileContentOrName(file)
                                    } label: {
                                        Label(file.type == "txt" ? "复制文本内容" : "复制文件名", systemImage: "doc.on.doc")
                                    }
                                    
                                    if !isCached(file) {
                                        Button {
                                            downloadFileToCache(file)
                                        } label: {
                                            Label("离线下载", systemImage: "icloud.and.arrow.down")
                                        }
                                    }
                                    
                                    Divider()
                                    
                                    Button(role: .destructive) {
                                        let generator = UINotificationFeedbackGenerator()
                                        generator.notificationOccurred(.warning)
                                        deleteFile(file)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 120) // 底部留白
                    }
                }
                .refreshable {
                    let generator = UISelectionFeedbackGenerator()
                    generator.selectionChanged()
                    loadFiles()
                }
            }
            
            // 文本发送弹窗
            if showTextModal {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { showTextModal = false }
                
                VStack(spacing: 20) {
                    Text("发送文本到 PC")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    TextEditor(text: $noteText)
                        .frame(height: 120)
                        .cornerRadius(8)
                        .padding(4)
                        .background(Color.white.opacity(0.1))
                    
                    HStack(spacing: 20) {
                        Button("取消") { showTextModal = false }
                            .foregroundStyle(.white.opacity(0.6))
                        
                        Button("发送") {
                            sendText()
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(themeColor)
                        .cornerRadius(20)
                        .foregroundStyle(.white)
                    }
                }
                .padding(24)
                .background(.ultraThinMaterial)
                .cornerRadius(24)
                .padding(.horizontal, 40)
            }
            
            // 上传进度指示
            if isUploading {
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                        Text("正在传输至云端...")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                    }
                    .padding(32)
                    .background(.ultraThinMaterial)
                    .cornerRadius(24)
                }
                .transition(.opacity)
            }
        }
        .navigationBarBackButtonHidden(true)
        .swipeBackGesture()
        .onAppear { 
            Task {
                await fetchAuthStatus()
                loadFiles()
            }
        }
        .onReceive(timer) { _ in
            loadFiles(silent: true)
        }
        .quickLookPreview($previewURL)
        .interactiveDismissDisabled(false) // 允许下拉关闭预览
    }
    
    // MARK: - Actions
    func loadFiles(silent: Bool = false) {
        if !silent { isLoading = true }
        
        Task {
            do {
                let urlString = "\(apiService.baseURL)/transfer/list?session_id=default&code=\(accessCode)"
                guard let url = URL(string: urlString) else { return }
                
                let (data, _) = try await URLSession.shared.data(from: url)
                let decoded = try JSONDecoder().decode([TransferFile].self, from: data)
                
                await MainActor.run {
                    self.files = decoded
                    self.isLoading = false
                }
            } catch {
                print("Failed to load files: \(error)")
                await MainActor.run { self.isLoading = false }
            }
        }
    }
    
    func sendText() {
        guard !noteText.isEmpty else { return }
        let textToSend = noteText
        showTextModal = false
        noteText = ""
        
        Task {
            do {
                let urlString = "\(apiService.baseURL)/transfer/upload?session_id=default&code=\(accessCode)"
                guard let url = URL(string: urlString) else { return }
                
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                
                let boundary = "Boundary-\(UUID().uuidString)"
                request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
                
                let filename = "note_\(Int(Date().timeIntervalSince1970)).txt"
                var body = Data()
                body.append("--\(boundary)\r\n".data(using: .utf8)!)
                body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
                body.append("Content-Type: text/plain\r\n\r\n".data(using: .utf8)!)
                body.append(textToSend.data(using: .utf8)!)
                body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
                
                request.httpBody = body
                
                let (_, response) = try await URLSession.shared.upload(for: request, from: body)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    loadFiles()
                }
            } catch {
                print("Failed to send text: \(error)")
            }
        }
    }
    
    /// 预览文件（仅打开本地缓存）
    func previewFile(_ file: TransferFile) {
        let fileManager = FileManager.default
        let cacheDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(file.name)
        
        if fileManager.fileExists(atPath: localURL.path) {
            // 本地已有，直接打开
            self.previewURL = localURL
        } else {
            // 提示用户需要先下载
            showToast("请先下载文件到本地")
        }
    }
    
    /// 下载文件到本地缓存（手动触发）
    func downloadFileToCache(_ file: TransferFile) {
        let fileManager = FileManager.default
        let cacheDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(file.name)
        
        // 如果已经存在，直接返回
        if fileManager.fileExists(atPath: localURL.path) {
            showToast("文件已在本地")
            return
        }
        
        let urlString = "\(apiService.baseURL)/transfer/download/\(file.name)?session_id=default&code=\(accessCode)"
        guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else { return }
        
        isLoading = true
        showToast("开始下载...")
        
        Task {
            do {
                let (tempURL, response) = try await URLSession.shared.download(from: url)
                
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                    await MainActor.run { 
                        isLoading = false
                        showToast("下载失败")
                    }
                    return
                }
                
                if fileManager.fileExists(atPath: localURL.path) {
                    try fileManager.removeItem(at: localURL)
                }
                try fileManager.moveItem(at: tempURL, to: localURL)
                
                await MainActor.run {
                    self.isLoading = false
                    showToast("下载完成")
                    // 刷新UI以更新状态图标
                    self.files = self.files
                }
            } catch {
                print("Download error: \(error)")
                await MainActor.run { 
                    isLoading = false
                    showToast("下载出错")
                }
            }
        }
    }
    
    /// 显示提示消息
    func showToast(_ message: String) {
        // 简单的打印，你可以后续添加真正的 toast UI
        print("Toast: \(message)")
    }
    
    
    func uploadMedia() {
        guard !selectedItems.isEmpty else { return }
        let items = selectedItems
        selectedItems = [] // 重置
        
        Task {
            for item in items {
                do {
                    if let data = try await item.loadTransferable(type: Data.self) {
                        let ext = item.supportedContentTypes.first?.preferredFilenameExtension ?? "jpg"
                        let filename = "ios_upload_\(Int(Date().timeIntervalSince1970)).\(ext)"
                        try await performUpload(data: data, filename: filename, mimeType: item.supportedContentTypes.first?.preferredMIMEType ?? "image/jpeg")
                    }
                } catch {
                    print("Load transferable error: \(error)")
                }
            }
            loadFiles()
        }
    }
    
    private func performUpload(data: Data, filename: String, mimeType: String) async throws {
        await MainActor.run { isUploading = true }
        
        let urlString = "\(apiService.baseURL)/transfer/upload?session_id=default&code=\(accessCode)"
        guard let url = URL(string: urlString) else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // 移除自动保存到本地的操作，改为手动控制下载
        // let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        // let localURL = cacheDir.appendingPathComponent(filename)
        // try? data.write(to: localURL)
        
        let (_, response) = try await URLSession.shared.upload(for: request, from: body)
        
        await MainActor.run { 
            isUploading = false
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            }
        }
    }
    
    func deleteFile(_ file: TransferFile) {
        let urlString = "\(apiService.baseURL)/transfer/delete/\(file.name)?session_id=default&code=\(accessCode)"
        guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else { return }
        
        Task {
            var request = URLRequest(url: url)
            request.httpMethod = "DELETE"
            
            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    await MainActor.run {
                        withAnimation {
                            files.removeAll { $0.id == file.id }
                        }
                    }
                }
            } catch {
                print("Delete error: \(error)")
            }
        }
    }
    
    @MainActor
    func fetchAuthStatus() async {
        do {
            let urlString = "\(apiService.baseURL)/transfer/auth_status?session_id=default"
            guard let url = URL(string: urlString) else { return }
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode([String: String].self, from: data)
            self.accessCode = decoded["code"] ?? "----"
        } catch {
            print("Fetch auth error: \(error)")
        }
    }
    
    func refreshAuthCode() {
        // 添加触感反馈
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        Task {
            do {
                let urlString = "\(apiService.baseURL)/transfer/refresh_code?session_id=default"
                guard let url = URL(string: urlString) else { return }
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                let (data, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    let decoded = try JSONDecoder().decode([String: String].self, from: data)
                    await MainActor.run {
                        self.accessCode = decoded["code"] ?? "----"
                    }
                }
            } catch {
                print("Refresh auth error: \(error)")
            }
        }
    }

    // MARK: - 新增便捷功能
    
    /// 复制文件内容（如果是文本）或文件名
    func copyFileContentOrName(_ file: TransferFile) {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
        
        if file.type == "txt" {
            // 下载并复制内容
            Task {
                let urlString = "\(apiService.baseURL)/transfer/download/\(file.name)?session_id=default&code=\(accessCode)"
                guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else { return }
                
                try? await MainActor.run { self.isLoading = true }
                if let (tempURL, _) = try? await URLSession.shared.download(from: url),
                   let content = try? String(contentsOf: tempURL) {
                    UIPasteboard.general.string = content
                    // 触感反馈
                    let successGen = UINotificationFeedbackGenerator()
                    successGen.notificationOccurred(.success)
                }
                try? await MainActor.run { self.isLoading = false }
            }
        } else {
            // 只复制文件名
            UIPasteboard.general.string = file.name
        }
    }
    
    /// 分享文件
    func shareFile(_ file: TransferFile) {
        Task {
            let urlString = "\(apiService.baseURL)/transfer/download/\(file.name)?session_id=default&code=\(accessCode)"
            guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "") else { return }
            
            try? await MainActor.run { self.isLoading = true }
            if let (tempURL, _) = try? await URLSession.shared.download(from: url) {
                // 必须移动到持久路径才能分享
                let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
                let localURL = cacheDir.appendingPathComponent(file.name)
                try? FileManager.default.removeItem(at: localURL)
                try? FileManager.default.moveItem(at: tempURL, to: localURL)
                
                await MainActor.run {
                    self.isLoading = false
                    let av = UIActivityViewController(activityItems: [localURL], applicationActivities: nil)
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let rootVC = windowScene.windows.first?.rootViewController {
                        rootVC.present(av, animated: true)
                    }
                }
            }
        }
    }
    
    /// 检查文件是否已缓存到本地
    func isCached(_ file: TransferFile) -> Bool {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(file.name)
        return FileManager.default.fileExists(atPath: localURL.path)
    }
}

// MARK: - Subviews
struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.ultraThinMaterial)
            .cornerRadius(16)
            .foregroundStyle(color)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(color.opacity(0.3), lineWidth: 0.5)
            )
        }
    }
}

struct FileCard: View {
    let file: TransferFile
    let themeColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        Rectangle()
                            .fill(Color.white.opacity(0.05))
                        
                        if let thumbUrl = file.thumb_url, let url = URL(string: "\(APIService.shared.baseURL)\(thumbUrl.replacingOccurrences(of: "/api", with: ""))") {
                            AsyncImage(url: url) { image in
                                image.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                ProgressView().scaleEffect(0.8)
                            }
                        } else {
                            Image(systemName: fileIcon(for: file.type))
                                .font(.system(size: 30))
                                .foregroundStyle(.white.opacity(0.3))
                        }
                    }
                    .frame(height: 100)
                    .clipped()
                    
                    // 状态指示图标（增强可见性）
                    ZStack {
                        Circle()
                            .fill(isLocal(file) ? Color.green.opacity(0.9) : Color.blue.opacity(0.9))
                            .frame(width: 24, height: 24)
                        
                        Image(systemName: isLocal(file) ? "checkmark" : "icloud.and.arrow.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                    .padding(8)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(file.name)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    
                    Text(formatSize(file.size))
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(8)
            }
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(.white.opacity(0.1), lineWidth: 0.5)
            )
        }
    }
    
    func isLocal(_ file: TransferFile) -> Bool {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let localURL = cacheDir.appendingPathComponent(file.name)
        return FileManager.default.fileExists(atPath: localURL.path)
    }
    
    func fileIcon(for type: String) -> String {
        switch type {
        case "image": return "photo"
        case "video": return "video.fill"
        case "pdf": return "doc.richtext.fill"
        case "word": return "doc.text.fill"
        case "txt": return "text.alignleft"
        default: return "doc.fill"
        }
    }
    
    func formatSize(_ bytes: Int) -> String {
        let kb = Double(bytes) / 1024
        if kb < 1024 { return String(format: "%.1f KB", kb) }
        let mb = kb / 1024
        return String(format: "%.1f MB", mb)
    }
}
