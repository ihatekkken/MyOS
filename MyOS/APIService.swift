//
//  APIService.swift
//  MyOS
//
//  Created by Ken on 2025/12/19.
//

import Foundation
import SwiftUI

class APIService: ObservableObject {
    static let shared = APIService()
    
    @AppStorage("serverIP") var serverIP: String = "192.168.1.100"
    
    var baseURL: String {
        return "http://\(serverIP):1111/api"
    }
    
    // MARK: - Generic Fetch
    func fetch<T: Decodable>(_ endpoint: String) async throws -> T {
        let urlString = baseURL + endpoint
        print("🌐 [GET] 请求: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            print("❌ URL 无效: \(urlString)")
            throw URLError(.badURL)
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [GET] 状态码: \(httpResponse.statusCode)")
            }
            
            if let jsonStr = String(data: data, encoding: .utf8) {
                print("📦 [GET] 响应数据: \(jsonStr)")
            }
            
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            print("❌ [GET] 错误: \(error)")
            throw error
        }
    }
    
    // MARK: - Generic Post/Put
    func post<T: Codable>(_ endpoint: String, body: T) async throws -> [T] {
        let urlString = baseURL + endpoint
        print("🌐 [POST] 请求: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 [POST] 状态码: \(httpResponse.statusCode)")
            }
            
            if let jsonStr = String(data: data, encoding: .utf8) {
                print("📦 [POST] 响应数据: \(jsonStr)")
            }
            
            let decoder = JSONDecoder()
            return try decoder.decode([T].self, from: data)
        } catch {
            print("❌ [POST] 错误: \(error)")
            throw error
        }
    }
    
    // MARK: - Generic Delete
    func delete<T: Decodable>(_ endpoint: String, id: String) async throws -> [T] {
        guard let url = URL(string: baseURL + endpoint + "/\(id)") else {
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let decoder = JSONDecoder()
        return try decoder.decode([T].self, from: data)
    }
}

// MARK: - Shared Models
struct SystemStatus: Codable {
    let cpuLoad: Double
    let memoryUsage: Double
    let diskUsage: Double
    let uptime: String
}

