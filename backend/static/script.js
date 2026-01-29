// DOM Elements
const dropZone = document.getElementById('drop-zone');
const fileInput = document.getElementById('file-input');
const fileList = document.getElementById('file-list');
const fileCount = document.getElementById('file-count');
const wsStatus = document.getElementById('ws-status');
const toastContainer = document.getElementById('toast-container');
const mobileUploadBtn = document.getElementById('mobile-upload-btn');
const sendTextBtn = document.getElementById('send-text-btn');
const textModal = document.getElementById('text-modal');
const textInput = document.getElementById('text-input');
const confirmSendText = document.getElementById('confirm-send-text');

// Get session_id from URL
const urlParams = new URLSearchParams(window.location.search);
const sessionId = urlParams.get('session_id') || 'default';

let socket;
let accessCode = localStorage.getItem('transfer_access_code') || '';

// Initialize
document.addEventListener('DOMContentLoaded', () => {
    initAuthUI();
    setupWebSocket();
    fetchFileList(); // This will trigger login UI if code is missing/invalid

    // Login button listener
    document.getElementById('login-btn').addEventListener('click', () => {
        const input = document.getElementById('login-code-input');
        const code = input.value.trim();
        if (code.length === 4) {
            accessCode = code;
            localStorage.setItem('transfer_access_code', code);
            document.getElementById('access-code-input').value = code;
            fetchFileList();
        }
    });

    // Enter key to login
    document.getElementById('login-code-input').addEventListener('keypress', (e) => {
        if (e.key === 'Enter') document.getElementById('login-btn').click();
    });
});

function initAuthUI() {
    const header = document.querySelector('header');
    const authBar = document.createElement('div');
    authBar.className = 'auth-bar';
    authBar.innerHTML = `
        <i class="fas fa-shield-alt"></i>
        <input type="text" id="access-code-input" placeholder="输入 4 位验证码" maxlength="4" value="${accessCode}">
    `;
    header.appendChild(authBar);

    document.getElementById('access-code-input').addEventListener('input', (e) => {
        accessCode = e.target.value;
        localStorage.setItem('transfer_access_code', accessCode);
    });
}


// Fetch File List
async function fetchFileList() {
    if (!accessCode) {
        showLoginUI();
        return;
    }

    try {
        const response = await fetch(`/api/transfer/list?session_id=${sessionId}&code=${accessCode}`);

        if (response.status === 403) {
            showLoginUI(true);
            return;
        }

        const files = await response.json();
        hideLoginUI();
        renderFileList(files);
    } catch (error) {
        console.error('Failed to fetch file list:', error);
        showToast('获取文件列表失败', 'error');
    }
}

function showLoginUI(isError = false) {
    const overlay = document.getElementById('login-overlay');
    overlay.style.display = 'flex';
    if (isError) {
        document.getElementById('login-error').style.display = 'block';
        document.getElementById('login-code-input').classList.add('shake');
        setTimeout(() => document.getElementById('login-code-input').classList.remove('shake'), 500);
    }
}

function hideLoginUI() {
    document.getElementById('login-overlay').style.display = 'none';
    document.getElementById('login-error').style.display = 'none';
}

// Render File List
function renderFileList(files) {
    if (!files.length) {
        fileList.innerHTML = `
            <div class="loading-state">
                <i class="fas fa-folder-open" style="font-size: 3rem; margin-bottom: 1rem; opacity: 0.3;"></i>
                <p>暂无文件，快来上传吧！</p>
            </div>
        `;
        fileCount.textContent = '0';
        return;
    }

    fileCount.textContent = files.length;
    fileList.innerHTML = files.map(file => {
        const typeIcon = getTypeIcon(file.type);
        const sizeStr = formatBytes(file.size);
        const dateStr = formatDate(file.time);

        let thumbHtml = '';
        if (file.thumb_url) {
            thumbHtml = `<img src="${file.thumb_url}" alt="${file.name}">`;
        } else {
            thumbHtml = `<i class="${typeIcon}"></i>`;
        }

        return `
            <div class="file-card" onclick="downloadFile('${file.name}')">
                <div class="file-thumb">
                    ${thumbHtml}
                    <div class="type-icon"><i class="${typeIcon}"></i></div>
                </div>
                <div class="file-info">
                    <div class="file-name" title="${file.name}">${file.name}</div>
                    <div class="file-meta">
                        <span>${sizeStr}</span>
                        <span>${dateStr}</span>
                    </div>
                </div>
            </div>
        `;
    }).join('');
}

// File Type Icons Mapping
function getTypeIcon(type) {
    switch (type) {
        case 'image': return 'fas fa-file-image';
        case 'video': return 'fas fa-file-video';
        case 'pdf': return 'fas fa-file-pdf';
        case 'word': return 'fas fa-file-word';
        case 'txt': return 'fas fa-file-alt';
        default: return 'fas fa-file';
    }
}

// WebSocket Setup
function setupWebSocket() {
    const protocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    const wsUrl = `${protocol}//${window.location.host}/ws/transfer`;

    socket = new WebSocket(wsUrl);

    socket.onopen = () => {
        wsStatus.classList.add('connected');
        wsStatus.querySelector('.status-text').textContent = '实时在线';
    };

    socket.onclose = () => {
        wsStatus.classList.remove('connected');
        wsStatus.querySelector('.status-text').textContent = '连接断开';
        // Try to reconnect after 5 seconds
        setTimeout(setupWebSocket, 5000);
    };

    socket.onmessage = (event) => {
        console.log('WS Message received:', event.data);
        const data = JSON.parse(event.data);
        if (data.type === 'refresh') {
            fetchFileList();
            showToast('列表已更新');
        } else if (data.type === 'auth_invalidated') {
            console.warn('Auth invalidated! Locking screen.');
            showToast('验证码已刷新，请重新输入', 'error');
            accessCode = '';
            document.getElementById('access-code-input').value = '';
            document.getElementById('login-code-input').value = '';
            localStorage.removeItem('transfer_access_code');
            showLoginUI();
        }
    };
}

// Handle Uploads
async function uploadFiles(files) {
    if (!files.length) return;

    if (!accessCode) {
        showToast('请输入 4 位验证码才能上传', 'error');
        return;
    }

    for (const file of files) {
        const formData = new FormData();
        formData.append('file', file);

        try {
            showToast(`正在上传: ${file.name}...`);
            const response = await fetch(`/api/transfer/upload?session_id=${sessionId}&code=${accessCode}`, {
                method: 'POST',
                body: formData
            });

            if (response.ok) {
                // WebSocket will trigger refresh for others, but let's refresh locally too to be sure
                fetchFileList();
            } else {
                showToast(`上传失败: ${file.name}`, 'error');
            }
        } catch (error) {
            console.error('Upload error:', error);
            showToast(`上传出错: ${file.name}`, 'error');
        }
    }
}

// Download File
function downloadFile(filename) {
    window.open(`/api/transfer/download/${filename}?session_id=${sessionId}&code=${accessCode}`, '_blank');
}

// Toast Notification
function showToast(message, type = 'info') {
    const toast = document.createElement('div');
    toast.className = `toast ${type}`;
    toast.textContent = message;
    toastContainer.appendChild(toast);

    setTimeout(() => {
        toast.style.opacity = '0';
        setTimeout(() => toast.remove(), 300);
    }, 3000);
}

// Helper: Format Bytes
function formatBytes(bytes, decimals = 2) {
    if (bytes === 0) return '0 Bytes';
    const k = 1024;
    const dm = decimals < 0 ? 0 : decimals;
    const sizes = ['Bytes', 'KB', 'MB', 'GB', 'TB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(dm)) + ' ' + sizes[i];
}

// Helper: Format Date
function formatDate(isoString) {
    const date = new Date(isoString);
    const now = new Date();
    const diff = now - date;

    if (diff < 60000) return '刚刚';
    if (diff < 3600000) return `${Math.floor(diff / 60000)}分钟前`;
    if (diff < 86400000) return `${Math.floor(diff / 3600000)}小时前`;

    return date.toLocaleDateString('zh-CN', { month: 'short', day: 'numeric' });
}

// Drag & Drop Listeners
dropZone.addEventListener('dragover', (e) => {
    e.preventDefault();
    dropZone.classList.add('drag-over');
});

dropZone.addEventListener('dragleave', () => {
    dropZone.classList.remove('drag-over');
});

dropZone.addEventListener('drop', (e) => {
    e.preventDefault();
    dropZone.classList.remove('drag-over');
    uploadFiles(e.dataTransfer.files);
});

dropZone.addEventListener('click', () => fileInput.click());
fileInput.addEventListener('change', () => uploadFiles(fileInput.files));

// Mobile Handlers
if (mobileUploadBtn) {
    mobileUploadBtn.addEventListener('click', () => fileInput.click());
}

if (sendTextBtn) {
    sendTextBtn.addEventListener('click', () => {
        textModal.classList.add('active');
        textInput.focus();
    });
}

function closeModal() {
    textModal.classList.remove('active');
    textInput.value = '';
}

// Send Text logic (simple as file upload for now, or just a placeholder message)
confirmSendText.addEventListener('click', async () => {
    const text = textInput.value.trim();
    if (!text) return;

    const blob = new Blob([text], { type: 'text/plain' });
    const file = new File([blob], `note_${Date.now()}.txt`);

    await uploadFiles([file]);
    closeModal();
});

// Close modal when clicking outside
textModal.addEventListener('click', (e) => {
    if (e.target === textModal) closeModal();
});
