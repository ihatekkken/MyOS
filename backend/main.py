import json
import os
import psutil
import time
import shutil
from datetime import datetime
from typing import List, Optional, Dict
from fastapi import FastAPI, HTTPException, Body, UploadFile, File, WebSocket, WebSocketDisconnect
from pydantic import BaseModel
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
import aiofiles
from PIL import Image
import subprocess
import uvicorn

app = FastAPI()

# 获取当前 main.py 所在的绝对目录
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "static")
DATA_DIR = os.path.join(BASE_DIR, "data")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- Data Models ---

class PasswordEntry(BaseModel):
    id: str
    siteName: str
    username: str
    password: str
    iconLetter: str
    remarks: str = ""

class Recipe(BaseModel):
    id: str
    title: str
    ingredients: str
    steps: str

class SystemStatus(BaseModel):
    cpuLoad: float
    memoryUsage: float
    diskUsage: float
    uptime: str

# --- Persistence Helpers ---

PASSWORDS_FILE = os.path.join(DATA_DIR, "passwords.json")
RECIPES_FILE = os.path.join(DATA_DIR, "recipes.json")
TRANSFER_DIR = os.path.join(DATA_DIR, "transfer_box")
MEDIA_DIR = os.path.join(DATA_DIR, "media_library")
MEDIA_THUMB_DIR = os.path.join(MEDIA_DIR, "thumbnails")
THUMBNAIL_DIR = os.path.join(TRANSFER_DIR, "thumbnails")

# 确保必要的目录存在
os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(TRANSFER_DIR, exist_ok=True)
os.makedirs(MEDIA_DIR, exist_ok=True)
os.makedirs(MEDIA_THUMB_DIR, exist_ok=True)
os.makedirs(THUMBNAIL_DIR, exist_ok=True)
os.makedirs(STATIC_DIR, exist_ok=True)

def load_data(filepath, default):
    if not os.path.exists(filepath):
        return default
    try:
        with open(filepath, "r", encoding="utf-8") as f:
            return json.load(f)
    except:
        return default

def save_data(filepath, data):
    with open(filepath, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)

# --- Initial Data ---

initial_passwords = [
    {"id": "1", "siteName": "Apple ID", "username": "ken@icloud.com", "password": "Password123!", "iconLetter": "A", "remarks": "主账号"},
    {"id": "2", "siteName": "GitHub", "username": "ken_dev", "password": "GitPassWord#99", "iconLetter": "G", "remarks": "开发账号"},
]

initial_recipes = [
    {
        "id": "1", 
        "title": "番茄炒蛋", 
        "ingredients": "番茄 2个\n鸡蛋 3个\n葱花 适量\n盐 少许", 
        "steps": "1. 鸡蛋打散，加少许盐搅匀\n2. 热锅冷油，倒入蛋液炒至凝固盛出\n3. 番茄切块，下锅炒出汁\n4. 加入炒好的鸡蛋翻炒均匀\n5. 撒葱花出锅"
    }
]

# Ensure data files exist
if not os.path.exists(PASSWORDS_FILE):
    save_data(PASSWORDS_FILE, initial_passwords)
if not os.path.exists(RECIPES_FILE):
    save_data(RECIPES_FILE, initial_recipes)

# --- Endpoints ---

@app.get("/")
def read_root():
    return {"status": "MyOS Server Running"}

# 1. System Status
@app.get("/api/status", response_model=SystemStatus)
def get_system_status():
    cpu = psutil.cpu_percent(interval=None)
    memory = psutil.virtual_memory().percent
    disk = psutil.disk_usage('/').percent
    
    # Calculate uptime
    boot_time = psutil.boot_time()
    uptime_seconds = time.time() - boot_time
    days = int(uptime_seconds // (24 * 3600))
    hours = int((uptime_seconds % (24 * 3600)) // 3600)
    uptime_str = f"{days}天 {hours}小时"
    
    return SystemStatus(
        cpuLoad=cpu,
        memoryUsage=memory,
        diskUsage=disk,
        uptime=uptime_str
    )

# 2. Passwords
@app.get("/api/passwords", response_model=List[PasswordEntry])
def get_passwords():
    return load_data(PASSWORDS_FILE, [])

@app.post("/api/passwords", response_model=List[PasswordEntry])
def add_password(entry: PasswordEntry):
    data = load_data(PASSWORDS_FILE, [])
    
    # 前端已用 UUID，不再重新分配 ID
    # Check if exists, update if so (simple logic)
    existing = next((i for i, x in enumerate(data) if x["id"] == entry.id), None)
    if existing is not None:
        data[existing] = entry.dict()
    else:
        data.append(entry.dict())
    save_data(PASSWORDS_FILE, data)
    return data

@app.delete("/api/passwords/{item_id}", response_model=List[PasswordEntry])
def delete_password(item_id: str):
    data = load_data(PASSWORDS_FILE, [])
    data = [x for x in data if x["id"] != item_id]
    save_data(PASSWORDS_FILE, data)
    return data

# 3. Recipes
@app.get("/api/recipes", response_model=List[Recipe])
def get_recipes():
    return load_data(RECIPES_FILE, [])

@app.post("/api/recipes", response_model=List[Recipe])
def add_recipe(recipe: Recipe):
    data = load_data(RECIPES_FILE, [])
    
    # 前端已用 UUID，不再重新分配 ID
    existing = next((i for i, x in enumerate(data) if x["id"] == recipe.id), None)
    if existing is not None:
        data[existing] = recipe.dict()
    else:
        data.append(recipe.dict())
    save_data(RECIPES_FILE, data)
    return data

@app.delete("/api/recipes/{item_id}", response_model=List[Recipe])
def delete_recipe(item_id: str):
    data = load_data(RECIPES_FILE, [])
    data = [x for x in data if x["id"] != item_id]
    save_data(RECIPES_FILE, data)
    return data

# --- File Transfer Assistant Module ---

class ConnectionManager:
    def __init__(self):
        self.active_connections: List[WebSocket] = []

    async def library_connect(self, websocket: WebSocket):
        await websocket.accept()
        self.active_connections.append(websocket)

    def disconnect(self, websocket: WebSocket):
        self.active_connections.remove(websocket)

    async def broadcast(self, message: dict):
        for connection in self.active_connections:
            try:
                await connection.send_json(message)
            except:
                pass

manager = ConnectionManager()

# --- Auth Status (Dynamic Access Code) ---
import random
import string

def generate_code():
    return ''.join(random.choices(string.digits, k=4))

auth_codes = {
    "default": generate_code()
}

def get_file_type(filename: str) -> str:
    ext = os.path.splitext(filename)[1].lower()
    if ext in ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp']:
        return 'image'
    elif ext in ['.mp4', '.mov', '.avi', '.mkv', '.webm']:
        return 'video'
    elif ext in ['.pdf']:
        return 'pdf'
    elif ext in ['.doc', '.docx']:
        return 'word'
    elif ext in ['.txt']:
        return 'txt'
    return 'other'

def generate_thumbnail(file_path: str, filename: str):
    file_type = get_file_type(filename)
    thumb_name = f"thumb_{filename}.jpg"
    thumb_path = os.path.join(THUMBNAIL_DIR, thumb_name)
    
    if os.path.exists(thumb_path):
        return thumb_name

    try:
        if file_type == 'image':
            with Image.open(file_path) as img:
                img.thumbnail((200, 200))
                img.save(thumb_path, "JPEG")
            return thumb_name
        elif file_type == 'video':
            # Try ffmpeg
            cmd = [
                'ffmpeg', '-i', file_path, 
                '-ss', '00:00:01', 
                '-vframes', '1', 
                '-vf', 'scale=200:-1', 
                thumb_path, '-y'
            ]
            subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if os.path.exists(thumb_path):
                return thumb_name
    except Exception as e:
        print(f"Thumbnail generation error: {e}")
    
    return None

@app.post("/api/transfer/upload")
async def upload_file(file: UploadFile = File(...), session_id: str = "default", code: str = None):
    # Check access code
    if code != auth_codes.get(session_id):
        raise HTTPException(status_code=403, detail="Invalid access code. Check your MyOS App.")

    # Ensure session directory exists
    session_dir = os.path.join(TRANSFER_DIR, session_id)
    session_thumb_dir = os.path.join(session_dir, "thumbnails")
    os.makedirs(session_thumb_dir, exist_ok=True)
    
    # Ensure filename is safe
    safe_filename = "".join([c for c in file.filename if c.isalnum() or c in "._- "]).strip()
    if not safe_filename:
        safe_filename = f"unnamed_{int(time.time())}"
        
    file_path = os.path.join(session_dir, safe_filename)
    
    # Handle duplicate filenames
    base, ext = os.path.splitext(safe_filename)
    counter = 1
    while os.path.exists(file_path):
        safe_filename = f"{base}_{counter}{ext}"
        file_path = os.path.join(session_dir, safe_filename)
        counter += 1

    try:
        async with aiofiles.open(file_path, 'wb') as f:
            content = await file.read()
            await f.write(content)
        
        # Generate thumbnail
        generate_thumbnail_v2(file_path, safe_filename, session_thumb_dir)
        
        # Broadcast update (could be filtered by session in a more advanced version)
        await manager.broadcast({"type": "refresh", "session_id": session_id, "message": f"File {safe_filename} uploaded"})
        
        return {"status": "success", "filename": safe_filename, "session_id": session_id}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

def generate_thumbnail_v2(file_path: str, filename: str, thumb_dir: str):
    file_type = get_file_type(filename)
    thumb_name = f"thumb_{filename}.jpg"
    thumb_path = os.path.join(thumb_dir, thumb_name)
    
    if os.path.exists(thumb_path):
        return thumb_name

    try:
        if file_type == 'image':
            with Image.open(file_path) as img:
                img.thumbnail((200, 200))
                img.save(thumb_path, "JPEG")
            return thumb_name
        elif file_type == 'video':
            cmd = [
                'ffmpeg', '-i', file_path, 
                '-ss', '00:00:01', 
                '-vframes', '1', 
                '-vf', 'scale=200:-1', 
                thumb_path, '-y'
            ]
            subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if os.path.exists(thumb_path):
                return thumb_name
    except Exception as e:
        print(f"Thumbnail generation error: {e}")
    
    return None

@app.get("/api/transfer/list")
def list_files(session_id: str = "default", code: str = None):
    # Check access code
    if code != auth_codes.get(session_id):
        raise HTTPException(status_code=403, detail="Invalid access code")

    session_dir = os.path.join(TRANSFER_DIR, session_id)
    if not os.path.exists(session_dir):
        return []
        
    files = []
    for filename in os.listdir(session_dir):
        if filename == "thumbnails" or filename.startswith("."):
            continue
            
        file_path = os.path.join(session_dir, filename)
        if os.path.isdir(file_path):
            continue
            
        stats = os.stat(file_path)
        file_type = get_file_type(filename)
        
        thumb_path = os.path.join(session_dir, "thumbnails", f"thumb_{filename}.jpg")
        has_thumb = os.path.exists(thumb_path)
        
        files.append({
            "name": filename,
            "size": stats.st_size,
            "time": datetime.fromtimestamp(stats.st_mtime).isoformat(),
            "type": file_type,
            "thumb_url": f"/api/transfer/thumbnail/{filename}?session_id={session_id}" if has_thumb else None
        })
    
    files.sort(key=lambda x: x['time'], reverse=True)
    return files

@app.get("/api/transfer/download/{filename}")
def download_file(filename: str, session_id: str = "default", code: str = None):
    # Check access code
    if code != auth_codes.get(session_id):
        raise HTTPException(status_code=403, detail="Invalid access code")
        
    file_path = os.path.join(TRANSFER_DIR, session_id, filename)
    if not os.path.exists(file_path):
        raise HTTPException(status_code=404, detail="File not found")
    return FileResponse(file_path, filename=filename)

@app.get("/api/transfer/thumbnail/{filename}")
def get_thumbnail(filename: str, session_id: str = "default"):
    thumb_path = os.path.join(TRANSFER_DIR, session_id, "thumbnails", f"thumb_{filename}.jpg")
    if not os.path.exists(thumb_path):
        return JSONResponse(status_code=404, content={"detail": "Thumbnail not found"})
    return FileResponse(thumb_path)

@app.delete("/api/transfer/delete/{filename}")
async def delete_file(filename: str, session_id: str = "default", code: str = None):
    # Check access code
    if code != auth_codes.get(session_id):
        raise HTTPException(status_code=403, detail="Invalid access code")

    session_dir = os.path.join(TRANSFER_DIR, session_id)
    file_path = os.path.join(session_dir, filename)
    thumb_path = os.path.join(session_dir, "thumbnails", f"thumb_{filename}.jpg")
    
    if not os.path.exists(file_path):
        raise HTTPException(status_code=404, detail="File not found")
        
    try:
        os.remove(file_path)
        if os.path.exists(thumb_path):
            os.remove(thumb_path)
            
        await manager.broadcast({"type": "refresh", "session_id": session_id, "message": f"File {filename} deleted"})
        return {"status": "success", "message": f"File {filename} deleted"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/transfer/auth_status")
def get_auth_status(session_id: str = "default"):
    # Return the current code (only intended for the iOS app to call)
    return {"code": auth_codes.get(session_id)}

@app.post("/api/transfer/refresh_code")
async def refresh_code(session_id: str = "default"):
    new_code = generate_code()
    auth_codes[session_id] = new_code
    # Notify web clients that current code is invalidated
    await manager.broadcast({"type": "auth_invalidated", "session_id": session_id})
    return {"status": "success", "code": new_code}

@app.websocket("/ws/transfer")
async def websocket_endpoint(websocket: WebSocket):
    await manager.library_connect(websocket)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(websocket)

# --- Media Library Endpoints ---

@app.get("/api/media/list")
def list_media():
    if not os.path.exists(MEDIA_DIR):
        return []
    
    media_files = []
    for filename in os.listdir(MEDIA_DIR):
        if filename.startswith(".") or filename == "thumbnails":
            continue
            
        file_path = os.path.join(MEDIA_DIR, filename)
        if not os.path.isfile(file_path):
            continue
            
        file_type = get_file_type(filename)
        if file_type != 'video':
            continue
            
        stats = os.stat(file_path)
        
        # Ensure thumbnail exists
        thumb_name = f"thumb_{filename}.jpg"
        thumb_path = os.path.join(MEDIA_THUMB_DIR, thumb_name)
        if not os.path.exists(thumb_path):
            generate_thumbnail_v2(file_path, filename, MEDIA_THUMB_DIR)
            
        media_files.append({
            "id": filename,
            "title": os.path.splitext(filename)[0],
            "filename": filename,
            "size": stats.st_size,
            "time": datetime.fromtimestamp(stats.st_mtime).isoformat(),
            "thumb_url": f"/api/media/thumbnail/{filename}" if os.path.exists(thumb_path) else None
        })
    
    media_files.sort(key=lambda x: x['time'], reverse=True)
    return media_files

@app.get("/api/media/thumbnail/{filename}")
def get_media_thumbnail(filename: str):
    thumb_path = os.path.join(MEDIA_THUMB_DIR, f"thumb_{filename}.jpg")
    if not os.path.exists(thumb_path):
        raise HTTPException(status_code=404, detail="Thumbnail not found")
    return FileResponse(thumb_path)

@app.get("/api/media/stream/{filename}")
def stream_media(filename: str):
    file_path = os.path.join(MEDIA_DIR, filename)
    if not os.path.exists(file_path):
        raise HTTPException(status_code=404, detail="Media not found")
    return FileResponse(file_path)

# --- Serving Frontend & Static Files ---
app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")

@app.get("/transfer")
def get_transfer_page():
    index_path = os.path.join(STATIC_DIR, "index.html")
    if not os.path.exists(index_path):
        return JSONResponse(status_code=404, content={"detail": f"Frontend index.html not found at {index_path}"})
    return FileResponse(index_path)

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=1111)

