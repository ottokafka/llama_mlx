import Vapor

@main
struct Server {
    static func main() async throws {
        var env = try Environment.detect()
        try LoggingSystem.bootstrap(from: &env)
        
        // FIX: Use async Application.make instead of synchronous init
        let app = try await Application.make(env)
        
        do {
            app.http.server.configuration.port = 8080
            app.routes.defaultMaxBodySize = "1gb"
            
            let modelId = "sleepy186247/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-mlx-8Bit"
            app.logger.info("Initializing MLX Model: \(modelId)...")
            
            try await ModelManager.shared.load(modelId: modelId)
            app.logger.info("Local LLM Loaded successfully.")
            
            try setupRoutes(app)
            
            // FIX: Use async execute() instead of run()
            try await app.execute()
            
        } catch {
            app.logger.error("Server failed: \(error)")
            // FIX: Use asyncShutdown()
            try await app.asyncShutdown()
            throw error
        }
        
        // Ensure proper async cleanup when shutting down normally
        try await app.asyncShutdown()
    }
}

func setupRoutes(_ app: Application) throws {
    app.post("v1", "chat", "completions") { req async throws -> Response in
        let chatReq = try req.content.decode(OpenAIChatRequest.self)
        
        let isStream = chatReq.stream ?? false
        let model = chatReq.model ?? "local-mlx-model"
        let temp = chatReq.temperature ?? 0.7
        let maxTokens = chatReq.max_tokens ?? 200000
        let enableThinking = chatReq.chat_template_kwargs?.enable_thinking ?? false
        
        let messages = chatReq.messages.map { ["role": $0.role, "content": $0.content] }
        
        if isStream {
            let res = Response(status: .ok)
            res.headers.contentType = HTTPMediaType(type: "text", subType: "event-stream")
            
            res.body = .init(stream: { writer in
                Task {
                    do {
                        let id = "chatcmpl-\(UUID().uuidString)"
                        let created = Int(Date().timeIntervalSince1970)
                        
                        var isFirst = true
                        
                        _ = try await ModelManager.shared.generate(
                            messages: messages,
                            temperature: temp,
                            maxTokens: maxTokens,
                            enableThinking: enableThinking
                        ) { chunk in
                            let delta = OpenAIStreamChunk.Choice.Delta(
                                role: isFirst ? "assistant" : nil,
                                content: chunk
                            )
                            isFirst = false
                            
                            let chunkResponse = OpenAIStreamChunk(
                                id: id, created: created, model: model,
                                choices: [.init(index: 0, delta: delta, finish_reason: nil)]
                            )
                            
                            if let data = try? JSONEncoder().encode(chunkResponse),
                               let jsonString = String(data: data, encoding: .utf8) {
                                _ = writer.write(.buffer(ByteBuffer(string: "data: \(jsonString)\n\n")))
                            }
                        }
                        
                        let finishResponse = OpenAIStreamChunk(
                            id: id, created: created, model: model,
                            choices: [.init(index: 0, delta: .init(role: nil, content: nil), finish_reason: "stop")]
                        )
                        if let data = try? JSONEncoder().encode(finishResponse),
                           let jsonString = String(data: data, encoding: .utf8) {
                            _ = writer.write(.buffer(ByteBuffer(string: "data: \(jsonString)\n\n")))
                        }
                        
                        _ = writer.write(.buffer(ByteBuffer(string: "data: [DONE]\n\n")))
                        _ = writer.write(.end)
                        
                    } catch {
                        app.logger.error("Generation streaming failed: \(error)")
                        _ = writer.write(.end)
                    }
                }
            })
            
            return res
            
        } else {
            let id = "chatcmpl-\(UUID().uuidString)"
            let created = Int(Date().timeIntervalSince1970)
            
            let fullText = try await ModelManager.shared.generate(
                messages: messages,
                temperature: temp,
                maxTokens: maxTokens,
                enableThinking: enableThinking,
                streamChunkHandler: nil
            )
            
            let response = OpenAIChatResponse(
                id: id,
                created: created,
                model: model,
                choices: [.init(index: 0, message: .init(role: "assistant", content: fullText), finish_reason: "stop")],
                usage: .init(prompt_tokens: 0, completion_tokens: 0, total_tokens: 0)
            )
            
            return try await response.encodeResponse(for: req)
        }
    }
}

// MARK: - OpenAI Spec DTOs

struct OpenAIChatRequest: Codable {
    struct Message: Codable {
        let role: String
        let content: String
    }
    struct ChatTemplateKwargs: Codable {
        let enable_thinking: Bool?
    }
    let model: String?
    let messages: [Message]
    let temperature: Float?
    let max_tokens: Int?
    let stream: Bool?
    let chat_template_kwargs: ChatTemplateKwargs?
}

struct OpenAIChatResponse: Content {
    struct Choice: Codable {
        let index: Int
        let message: OpenAIChatRequest.Message
        let finish_reason: String?
    }
    struct Usage: Codable {
        let prompt_tokens: Int
        let completion_tokens: Int
        let total_tokens: Int
    }
    let id: String
    // FIX: Make this a `var` to silence Codable warnings
    var object: String = "chat.completion"
    let created: Int
    let model: String
    let choices: [Choice]
    let usage: Usage
}

struct OpenAIStreamChunk: Codable {
    struct Choice: Codable {
        struct Delta: Codable {
            let role: String?
            let content: String?
        }
        let index: Int
        let delta: Delta
        let finish_reason: String?
    }
    let id: String
    // FIX: Make this a `var` to silence Codable warnings
    var object: String = "chat.completion.chunk"
    let created: Int
    let model: String
    let choices: [Choice]
}